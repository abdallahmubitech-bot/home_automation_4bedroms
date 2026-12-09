import '../../../../core/errors/result.dart';

/// Hardware-facing contract for controlling ESP32 relay nodes.
///
/// The UI layer only ever talks to this interface — swapping the HTTP
/// implementation for MQTT/WebSocket/cloud later requires a single new
/// class and zero presentation changes.
abstract class DeviceControlRepository {
  /// Switches one relay channel on/off.
  ///
  /// Endpoint contract: `GET http://<espNodeIp>/relay?ch=<n>&state=<0|1>`
  Future<Result<void>> setRelay({
    required String espNodeIp,
    required int relayChannel,
    required bool state,
  });

  /// Reads the full relay map of a node.
  ///
  /// Endpoint contract: `GET http://<espNodeIp>/state` returning JSON such
  /// as `{"ch":[0,1,0,...],"uptime":123}`.
  Future<Result<NodeRelayStates>> fetchRelayStates({
    required String espNodeIp,
  });
}

/// Snapshot returned by a node's `/state` endpoint.
class NodeRelayStates {
  const NodeRelayStates({
    required this.espNodeIp,
    required this.channelStates,
    required this.fetchedAt,
  });

  final String espNodeIp;

  /// relayChannel -> on/off.
  final Map<int, bool> channelStates;
  final DateTime fetchedAt;
}
