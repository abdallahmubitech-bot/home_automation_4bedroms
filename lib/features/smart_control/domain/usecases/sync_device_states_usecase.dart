import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../entities/device.dart';
import '../repositories/device_control_repository.dart';

/// Aggregated result of a full building state sync.
class SyncOutcome {
  const SyncOutcome({
    required this.nodeStates,
    required this.nodeFailures,
  });

  /// espNodeIp -> fetched relay map.
  final Map<String, NodeRelayStates> nodeStates;

  /// espNodeIp -> failure.
  final Map<String, Failure> nodeFailures;

  static const SyncOutcome empty = SyncOutcome(
    nodeStates: <String, NodeRelayStates>{},
    nodeFailures: <String, Failure>{},
  );

  bool get allNodesOk => nodeFailures.isEmpty;
}

/// Reads `/state` from every unique ESP32 node referenced by the device
/// list so the UI reflects physical wall-switch changes.
class SyncDeviceStatesUseCase {
  const SyncDeviceStatesUseCase(this._repository);

  final DeviceControlRepository _repository;

  Future<SyncOutcome> call(List<Device> devices) async {
    final Set<String> nodes = <String>{
      for (final Device device in devices) device.espNodeIp,
    };
    if (nodes.isEmpty) return SyncOutcome.empty;

    final List<SyncOutcome> outcomes = await Future.wait(
      nodes.map((String nodeIp) async {
        final result = await _repository.fetchRelayStates(espNodeIp: nodeIp);
        switch (result) {
          case Ok(:final value):
            return SyncOutcome(
              nodeStates: <String, NodeRelayStates>{nodeIp: value},
              nodeFailures: <String, Failure>{},
            );
          case Err(:final failure):
            return SyncOutcome(
              nodeStates: <String, NodeRelayStates>{},
              nodeFailures: <String, Failure>{nodeIp: failure},
            );
        }
      }),
    );

    final Map<String, NodeRelayStates> nodeStates =
        <String, NodeRelayStates>{};
    final Map<String, Failure> nodeFailures = <String, Failure>{};
    for (final SyncOutcome outcome in outcomes) {
      nodeStates.addAll(outcome.nodeStates);
      nodeFailures.addAll(outcome.nodeFailures);
    }
    return SyncOutcome(nodeStates: nodeStates, nodeFailures: nodeFailures);
  }
}
