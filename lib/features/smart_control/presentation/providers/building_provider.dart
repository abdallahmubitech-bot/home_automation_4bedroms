import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/result.dart';
import '../../domain/entities/building_snapshot.dart';
import '../../domain/entities/device.dart';
import '../../domain/entities/room.dart';
import '../../domain/entities/scene.dart';
import '../../domain/repositories/building_repository.dart';
import 'di_providers.dart';

/// Immutable UI state of the whole building profile.
class BuildingState {
  const BuildingState({
    this.isLoading = true,
    this.loadError,
    this.rooms = const <Room>[],
    this.devices = const <Device>[],
    this.scenes = const <Scene>[],
  });

  final bool isLoading;
  final String? loadError;
  final List<Room> rooms;
  final List<Device> devices;
  final List<Scene> scenes;

  BuildingState copyWith({
    bool? isLoading,
    String? loadError,
    bool clearLoadError = false,
    List<Room>? rooms,
    List<Device>? devices,
    List<Scene>? scenes,
  }) {
    return BuildingState(
      isLoading: isLoading ?? this.isLoading,
      loadError: clearLoadError ? null : (loadError ?? this.loadError),
      rooms: rooms ?? this.rooms,
      devices: devices ?? this.devices,
      scenes: scenes ?? this.scenes,
    );
  }

  BuildingSnapshot toSnapshot() => BuildingSnapshot(
        rooms: rooms,
        devices: devices,
        scenes: scenes,
      );

  // ------------------------------------------------------------ lookups --
  Room? roomById(String id) {
    for (final Room room in rooms) {
      if (room.id == id) return room;
    }
    return null;
  }

  Device? deviceById(String id) {
    for (final Device device in devices) {
      if (device.id == id) return device;
    }
    return null;
  }

  Scene? sceneById(String id) {
    for (final Scene scene in scenes) {
      if (scene.id == id) return scene;
    }
    return null;
  }

  List<Device> devicesForRoom(String? roomId) => roomId == null
      ? devices
      : devices.where((Device device) => device.roomId == roomId).toList();

  // ---------------------------------------------------------- analytics --
  int get lightsOn =>
      devices.where((Device d) => d.isBulb && d.isOn).length;

  int get lightsTotal => devices.where((Device d) => d.isBulb).length;

  int get socketsOn =>
      devices.where((Device d) => d.isSocket && d.isOn).length;

  int get socketsTotal => devices.where((Device d) => d.isSocket).length;

  int get onlineNodes =>
      devices.map((Device d) => d.espNodeIp).toSet().length;

  /// Active load in watts across every ON device.
  double get activeWatts => devices
      .where((Device d) => d.isOn && d.wattageRating != null)
      .fold(0.0, (double sum, Device d) => sum + (d.wattageRating ?? 0));

  /// Unique "summary" line for the greeting header.
  String get statusSummary =>
      '$lightsOn Lights On • $socketsOn Sockets Active';
}

/// Owns the persisted profile and every structural mutation (CRUD).
///
/// Runtime relay state (`isOn` / `isOnline`) is patched in memory only —
/// it is reconciled from the ESP32s on every sync instead of spamming
/// `shared_preferences` writes.
class BuildingNotifier extends StateNotifier<BuildingState> {
  BuildingNotifier(this._repository) : super(const BuildingState());

  final BuildingRepository _repository;
  bool _loadStarted = false;

  /// Loads the profile (seeding defaults on first run). Idempotent.
  Future<void> load() async {
    if (_loadStarted) return;
    _loadStarted = true;
    state = const BuildingState();

    final result = await _repository.load();
    switch (result) {
      case Ok(:final value):
        state = BuildingState(
          isLoading: false,
          rooms: value.rooms,
          devices: value.devices,
          scenes: value.scenes,
        );
      case Err(:final failure):
        state = BuildingState(isLoading: false, loadError: failure.message);
    }
  }

  /// Forces a fresh load (used by the error-state Retry button).
  Future<void> reload() async {
    _loadStarted = false;
    await load();
  }

  Future<void> _persist() async {
    await _repository.save(state.toSnapshot());
  }

  // ---------------------------------------------------------------- CRUD --
  void addRoom(Room room) {
    state = state.copyWith(
      rooms: <Room>[...state.rooms, room],
      clearLoadError: true,
    );
    _persist();
  }

  void updateRoom(Room updated) {
    state = state.copyWith(
      rooms: state.rooms
          .map((Room room) => room.id == updated.id ? updated : room)
          .toList(),
    );
    _persist();
  }

  /// Deletes a room together with its devices and any scene actions that
  /// referenced them (callers show a confirmation dialog first).
  void deleteRoom(String roomId) {
    final Set<String> removedDeviceIds = state.devices
        .where((Device device) => device.roomId == roomId)
        .map((Device device) => device.id)
        .toSet();

    state = state.copyWith(
      rooms: state.rooms.where((Room room) => room.id != roomId).toList(),
      devices: state.devices
          .where((Device device) => device.roomId != roomId)
          .toList(),
      scenes: _pruneScenes(state.scenes, removedDeviceIds),
    );
    _persist();
  }

  void addDevice(Device device) {
    state = state.copyWith(
      devices: <Device>[...state.devices, device],
      clearLoadError: true,
    );
    _persist();
  }

  void updateDevice(Device updated) {
    state = state.copyWith(
      devices: state.devices
          .map((Device device) => device.id == updated.id ? updated : device)
          .toList(),
    );
    _persist();
  }

  void deleteDevice(String deviceId) {
    state = state.copyWith(
      devices: state.devices
          .where((Device device) => device.id != deviceId)
          .toList(),
      scenes: _pruneScenes(state.scenes, <String>{deviceId}),
    );
    _persist();
  }

  void addScene(Scene scene) {
    state = state.copyWith(
      scenes: <Scene>[...state.scenes, scene],
      clearLoadError: true,
    );
    _persist();
  }

  void updateScene(Scene updated) {
    state = state.copyWith(
      scenes: state.scenes
          .map((Scene scene) => scene.id == updated.id ? updated : scene)
          .toList(),
    );
    _persist();
  }

  void deleteScene(String sceneId) {
    state = state.copyWith(
      scenes: state.scenes.where((Scene scene) => scene.id != sceneId).toList(),
    );
    _persist();
  }

  /// Bulk-repoints every device from one ESP node IP to another
  /// (used by the Hub Manager in Settings).
  Future<void> replaceNodeIp({
    required String oldIp,
    required String newIp,
  }) async {
    if (oldIp == newIp) return;
    state = state.copyWith(
      devices: state.devices
          .map((Device device) =>
              device.espNodeIp == oldIp
                  ? device.copyWith(espNodeIp: newIp)
                  : device)
          .toList(),
    );
    await _persist();
  }

  // ------------------------------------------------------- runtime state --
  /// Optimistic / reconciling patch — never persisted.
  void applyDevicePatch(
    String deviceId, {
    bool? isOn,
    bool? isOnline,
  }) {
    final int index =
        state.devices.indexWhere((Device device) => device.id == deviceId);
    if (index == -1) return;

    final List<Device> devices = <Device>[...state.devices];
    devices[index] = devices[index].copyWith(isOn: isOn, isOnline: isOnline);
    state = state.copyWith(devices: devices);
  }

  /// Applies a node's `/state` payload to every device on that node.
  void applyNodeStates(
    String nodeIp,
    Map<int, bool> channelStates, {
    required bool online,
  }) {
    bool changed = false;
    final List<Device> devices = <Device>[...state.devices];
    for (int i = 0; i < devices.length; i++) {
      final Device device = devices[i];
      if (device.espNodeIp != nodeIp) continue;
      final bool? target = channelStates[device.relayChannel];
      if (target == null) continue;
      if (device.isOn != target || device.isOnline != online) {
        devices[i] = device.copyWith(isOn: target, isOnline: online);
        changed = true;
      }
    }
    if (changed) state = state.copyWith(devices: devices);
  }

  /// Marks every device on [nodeIp] offline (state kept for rollback UI).
  void markNodeOffline(String nodeIp) {
    bool changed = false;
    final List<Device> devices = <Device>[...state.devices];
    for (int i = 0; i < devices.length; i++) {
      if (devices[i].espNodeIp == nodeIp && devices[i].isOnline) {
        devices[i] = devices[i].copyWith(isOnline: false);
        changed = true;
      }
    }
    if (changed) state = state.copyWith(devices: devices);
  }

  List<Scene> _pruneScenes(List<Scene> scenes, Set<String> removedIds) {
    if (removedIds.isEmpty) return scenes;
    return scenes.map((Scene scene) {
      final Map<String, bool> actions = Map<String, bool>.from(
        scene.deviceActions,
      )..removeWhere((String id, bool _) => removedIds.contains(id));
      return scene.copyWith(deviceActions: actions);
    }).toList();
  }
}

/// Provides the loaded building profile.
final StateNotifierProvider<BuildingNotifier, BuildingState> buildingProvider =
    StateNotifierProvider<BuildingNotifier, BuildingState>(
  (ref) => BuildingNotifier(ref.watch(buildingRepositoryProvider)),
);
