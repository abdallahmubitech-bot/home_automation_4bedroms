import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../domain/entities/device.dart';
import '../../domain/entities/scene.dart';
import '../../domain/repositories/device_control_repository.dart';
import '../../domain/usecases/activate_scene_usecase.dart';
import '../../domain/usecases/set_devices_state_usecase.dart';
import '../../domain/usecases/sync_device_states_usecase.dart';
import '../../domain/usecases/toggle_device_usecase.dart';
import 'building_provider.dart';
import 'di_providers.dart';

/// Runtime control status: in-flight toggles, sync bookkeeping, errors.
class ControlState {
  const ControlState({
    this.pendingDeviceIds = const <String>{},
    this.isSyncing = false,
    this.lastSyncAt,
    this.lastError,
  });

  final Set<String> pendingDeviceIds;
  final bool isSyncing;
  final DateTime? lastSyncAt;
  final String? lastError;

  ControlState copyWith({
    Set<String>? pendingDeviceIds,
    bool? isSyncing,
    DateTime? lastSyncAt,
    String? lastError,
    bool clearError = false,
  }) {
    return ControlState(
      pendingDeviceIds: pendingDeviceIds ?? this.pendingDeviceIds,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }

  bool isPending(String deviceId) => pendingDeviceIds.contains(deviceId);

  bool get hasPending => pendingDeviceIds.isNotEmpty;
}

/// Orchestrates every ESP32 interaction with **optimistic updates**:
///
/// 1. patch the UI immediately,
/// 2. send the HTTP command,
/// 3. roll back + mark the node offline on timeout/failure,
/// 4. periodically reconcile the whole building via `/state`.
class DeviceControlNotifier extends StateNotifier<ControlState> {
  DeviceControlNotifier({
    required Ref<Object?> ref,
    required ToggleDeviceUseCase toggleDevice,
    required SetDevicesStateUseCase setDevicesState,
    required ActivateSceneUseCase activateScene,
    required SyncDeviceStatesUseCase syncDeviceStates,
    required Duration autoSyncInterval,
  })  : _ref = ref,
        _toggleDevice = toggleDevice,
        _setDevicesState = setDevicesState,
        _activateScene = activateScene,
        _syncDeviceStates = syncDeviceStates,
        super(const ControlState()) {
    if (autoSyncInterval > Duration.zero) {
      _syncTimer = Timer.periodic(autoSyncInterval, (Timer timer) {
        if (!state.isSyncing) {
          // Fire-and-forget: errors are captured in state.
          unawaited(syncNow());
        }
      });
    }
  }

  final Ref<Object?> _ref;
  final ToggleDeviceUseCase _toggleDevice;
  final SetDevicesStateUseCase _setDevicesState;
  final ActivateSceneUseCase _activateScene;
  final SyncDeviceStatesUseCase _syncDeviceStates;
  Timer? _syncTimer;

  BuildingNotifier get _building => _ref.read(buildingProvider.notifier);

  // ------------------------------------------------------------- toggles --
  /// Optimistically toggles [device]; returns `null` on success or the
  /// failure message (after rollback) on error.
  Future<String?> toggleDevice(Device device) async {
    if (state.pendingDeviceIds.contains(device.id)) return null;

    final bool target = !device.isOn;
    _addPending(device.id);
    try {
      _building.applyDevicePatch(device.id, isOn: target);

      final result = await _toggleDevice(device);
      switch (result) {
        case Ok():
          _building.applyDevicePatch(device.id, isOn: target, isOnline: true);
          state = state.copyWith(clearError: true);
          return null;
        case Err(:final failure):
          _rollback(device.id, desiredIsOn: !target, failure: failure);
          return failure.message;
      }
    } finally {
      _removePending(device.id);
    }
  }

  /// Applies an explicit state to a group of devices (room quick actions,
  /// master away mode…). Returns the aggregated [BatchOutcome] with
  /// failures already rolled back.
  Future<BatchOutcome> setDevicesState(
    List<Device> devices,
    bool target,
  ) async {
    if (devices.isEmpty) return BatchOutcome.empty;

    final Map<String, bool> previous = <String, bool>{
      for (final Device device in devices) device.id: device.isOn,
    };
    _addPendingAll(previous.keys);

    try {
      for (final String id in previous.keys) {
        _building.applyDevicePatch(id, isOn: target);
      }

      final BatchOutcome outcome = await _setDevicesState(devices, target);

      outcome.succeeded.forEach((Device device) {
        _building.applyDevicePatch(device.id, isOn: target, isOnline: true);
      });
      outcome.failures.forEach((String deviceId, Failure failure) {
        _rollback(
          deviceId,
          desiredIsOn: previous[deviceId] ?? !target,
          failure: failure,
        );
      });
      state = state.copyWith(
        clearError: outcome.allSucceeded,
        lastError: outcome.allSucceeded ? null : _firstFailure(outcome),
      );
      return outcome;
    } finally {
      _removePendingAll(previous.keys);
    }
  }

  /// Activates a scene optimistically, then confirms on the hardware.
  Future<ActivateSceneOutcome?> activateScene(Scene scene) async {
    final BuildingState buildingState = _ref.read(buildingProvider);
    if (buildingState.devices.isEmpty) return null;

    final Map<String, Device> devicesById = <String, Device>{
      for (final Device device in buildingState.devices) device.id: device,
    };

    final Map<String, bool> previous = <String, bool>{};
    final List<String> touched = <String>[];
    scene.deviceActions.forEach((String deviceId, bool target) {
      final Device? device = devicesById[deviceId];
      if (device == null) return;
      previous[deviceId] = device.isOn;
      touched.add(deviceId);
      _building.applyDevicePatch(deviceId, isOn: target);
    });

    if (touched.isEmpty) {
      return ActivateSceneOutcome(
        scene: scene,
        batch: BatchOutcome.empty,
        appliedCount: 0,
        staleCount: scene.actionCount,
      );
    }

    _addPendingAll(touched);
    try {
      final ActivateSceneOutcome outcome = await _activateScene(
        scene: scene,
        devices: buildingState.devices,
      );

      outcome.batch.succeeded.forEach((Device device) {
        _building.applyDevicePatch(
          device.id,
          isOn: scene.deviceActions[device.id] ?? device.isOn,
          isOnline: true,
        );
      });
      outcome.batch.failures.forEach((String deviceId, Failure failure) {
        _rollback(
          deviceId,
          desiredIsOn: previous[deviceId] ?? false,
          failure: failure,
        );
      });
      state = state.copyWith(
        clearError: outcome.batch.allSucceeded,
        lastError:
            outcome.batch.allSucceeded ? null : _firstFailure(outcome.batch),
      );
      return outcome;
    } finally {
      _removePendingAll(touched);
    }
  }

  // ---------------------------------------------------------------- sync --
  /// Fetches `/state` from every hub and reconciles the UI.
  Future<void> syncNow() async {
    if (state.isSyncing) return;
    state = state.copyWith(isSyncing: true, clearError: true);

    try {
      final BuildingState buildingState = _ref.read(buildingProvider);
      final outcome = await _syncDeviceStates(buildingState.devices);

      outcome.nodeStates.forEach((String nodeIp, NodeRelayStates states) {
        _building.applyNodeStates(
          nodeIp,
          states.channelStates,
          online: true,
        );
      });
      outcome.nodeFailures.forEach((String nodeIp, Failure failure) {
        _building.markNodeOffline(nodeIp);
      });

      final int failedNodes = outcome.nodeFailures.length;
      state = state.copyWith(
        isSyncing: false,
        lastSyncAt: DateTime.now(),
        clearError: failedNodes == 0,
        lastError: failedNodes == 0
            ? null
            : '$failedNodes hub${failedNodes > 1 ? 's' : ''} unreachable',
      );
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        lastSyncAt: DateTime.now(),
        lastError: 'Sync failed: $e',
      );
    }
  }

  // ------------------------------------------------------------- helpers --
  void _rollback(String deviceId, {required bool desiredIsOn, required Failure failure}) {
    _building.applyDevicePatch(
      deviceId,
      isOn: desiredIsOn,
      isOnline: failure is TimeoutFailure || failure is UnreachableFailure
          ? false
          : true,
    );
    state = state.copyWith(lastError: failure.message);
  }

  String? _firstFailure(BatchOutcome outcome) {
    if (outcome.failures.isEmpty) return null;
    final Failure failure = outcome.failures.values.first;
    return failure.message;
  }

  void _addPending(String id) {
    state = state.copyWith(
      pendingDeviceIds: <String>{...state.pendingDeviceIds, id},
    );
  }

  void _removePending(String id) {
    final Set<String> next = <String>{...state.pendingDeviceIds}..remove(id);
    state = state.copyWith(pendingDeviceIds: next);
  }

  void _addPendingAll(Iterable<String> ids) {
    state = state.copyWith(
      pendingDeviceIds: <String>{...state.pendingDeviceIds, ...ids},
    );
  }

  void _removePendingAll(Iterable<String> ids) {
    final Set<String> next = <String>{...state.pendingDeviceIds};
    next.removeAll(ids);
    state = state.copyWith(pendingDeviceIds: next);
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }
}

/// Provides the control/sync status.
final StateNotifierProvider<DeviceControlNotifier, ControlState>
    deviceControlProvider =
    StateNotifierProvider<DeviceControlNotifier, ControlState>(
  (ref) => DeviceControlNotifier(
    ref: ref,
    toggleDevice: ref.watch(toggleDeviceUseCaseProvider),
    setDevicesState: ref.watch(setDevicesStateUseCaseProvider),
    activateScene: ref.watch(activateSceneUseCaseProvider),
    syncDeviceStates: ref.watch(syncDeviceStatesUseCaseProvider),
    autoSyncInterval: ref.watch(autoSyncIntervalProvider),
  ),
);
