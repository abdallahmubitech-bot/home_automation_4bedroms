import '../../../../core/errors/result.dart';
import '../entities/device.dart';
import '../repositories/device_control_repository.dart';

/// Toggles a single device to its opposite state on the ESP32 node.
///
/// Returns the *target* state on success so the caller can keep its
/// optimistic UI update, or the [Failure] for rollback.
class ToggleDeviceUseCase {
  const ToggleDeviceUseCase(this._repository);

  final DeviceControlRepository _repository;

  Future<Result<bool>> call(Device device) async {
    final bool target = !device.isOn;
    final Result<void> result = await _repository.setRelay(
      espNodeIp: device.espNodeIp,
      relayChannel: device.relayChannel,
      state: target,
    );
    return result.map((_) => target);
  }
}
