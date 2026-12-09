import '../entities/device.dart';
import '../entities/scene.dart';
import 'set_devices_state_usecase.dart';

/// Result of activating a scene.
class ActivateSceneOutcome {
  const ActivateSceneOutcome({
    required this.scene,
    required this.batch,
    required this.appliedCount,
    required this.staleCount,
  });

  final Scene scene;
  final BatchOutcome batch;

  /// Devices that received a command.
  final int appliedCount;

  /// Scene actions pointing at devices that no longer exist.
  final int staleCount;

  bool get allSucceeded => batch.allSucceeded;
}

/// Applies a [Scene]'s action map to the current device list.
///
/// Actions referencing deleted devices are skipped (and counted) instead
/// of failing the whole activation.
class ActivateSceneUseCase {
  const ActivateSceneUseCase(this._setDevicesState);

  final SetDevicesStateUseCase _setDevicesState;

  Future<ActivateSceneOutcome> call({
    required Scene scene,
    required List<Device> devices,
  }) async {
    final Map<String, Device> devicesById = <String, Device>{
      for (final Device device in devices) device.id: device,
    };

    final List<Device> onTargets = <Device>[];
    final List<Device> offTargets = <Device>[];
    int staleCount = 0;

    scene.deviceActions.forEach((String deviceId, bool targetState) {
      final Device? device = devicesById[deviceId];
      if (device == null) {
        staleCount++;
        return;
      }
      if (targetState) {
        onTargets.add(device);
      } else {
        offTargets.add(device);
      }
    });

    final int appliedCount = onTargets.length + offTargets.length;
    if (appliedCount == 0) {
      return ActivateSceneOutcome(
        scene: scene,
        batch: BatchOutcome.empty,
        appliedCount: 0,
        staleCount: staleCount,
      );
    }

    final List<BatchOutcome> outcomes = await Future.wait(<Future<BatchOutcome>>[
      if (onTargets.isNotEmpty)
        _setDevicesState(onTargets, true),
      if (offTargets.isNotEmpty)
        _setDevicesState(offTargets, false),
    ]);

    final BatchOutcome batch = outcomes.fold<BatchOutcome>(
      BatchOutcome.empty,
      (BatchOutcome acc, BatchOutcome next) => acc.merge(next),
    );

    return ActivateSceneOutcome(
      scene: scene,
      batch: batch,
      appliedCount: appliedCount,
      staleCount: staleCount,
    );
  }
}
