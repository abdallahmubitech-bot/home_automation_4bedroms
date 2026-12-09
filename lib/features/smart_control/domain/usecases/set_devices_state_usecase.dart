import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../entities/device.dart';
import '../repositories/device_control_repository.dart';

/// Aggregated result of a multi-device command (room actions, away mode…).
class BatchOutcome {
  const BatchOutcome({
    required this.succeeded,
    required this.failures,
  });

  final List<Device> succeeded;

  /// deviceId -> failure.
  final Map<String, Failure> failures;

  static const BatchOutcome empty =
      BatchOutcome(succeeded: <Device>[], failures: <String, Failure>{});

  int get successCount => succeeded.length;

  int get failureCount => failures.length;

  bool get allSucceeded => failures.isEmpty;

  BatchOutcome merge(BatchOutcome other) => BatchOutcome(
        succeeded: <Device>[...succeeded, ...other.succeeded],
        failures: <String, Failure>{...failures, ...other.failures},
      );
}

/// Sets an explicit state on a list of devices.
///
/// Commands are serialised *per ESP node* (a small MCU should not receive
/// a burst of parallel requests) while different nodes run in parallel.
class SetDevicesStateUseCase {
  const SetDevicesStateUseCase(this._repository);

  final DeviceControlRepository _repository;

  Future<BatchOutcome> call(List<Device> devices, bool state) async {
    if (devices.isEmpty) return BatchOutcome.empty;

    final Map<String, List<Device>> byNode = <String, List<Device>>{};
    for (final Device device in devices) {
      byNode.putIfAbsent(device.espNodeIp, () => <Device>[]).add(device);
    }

    final List<BatchOutcome> outcomes = await Future.wait(
      byNode.entries.map((entry) async {
        final List<Device> succeeded = <Device>[];
        final Map<String, Failure> failures = <String, Failure>{};
        for (final Device device in entry.value) {
          final result = await _repository.setRelay(
            espNodeIp: device.espNodeIp,
            relayChannel: device.relayChannel,
            state: state,
          );
          switch (result) {
            case Ok():
              succeeded.add(device);
            case Err(:final failure):
              failures[device.id] = failure;
          }
        }
        return BatchOutcome(succeeded: succeeded, failures: failures);
      }),
    );

    return outcomes.fold<BatchOutcome>(
      BatchOutcome.empty,
      (BatchOutcome acc, BatchOutcome next) => acc.merge(next),
    );
  }
}
