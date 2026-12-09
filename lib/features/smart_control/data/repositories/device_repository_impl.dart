import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../domain/repositories/device_control_repository.dart';
import '../datasources/esp32_remote_datasource.dart';

/// [DeviceControlRepository] backed by [Esp32RemoteDataSource] (HTTP today;
/// MQTT/WebSocket/cloud can be swapped in behind the same interface).
class DeviceRepositoryImpl implements DeviceControlRepository {
  DeviceRepositoryImpl(this._remote);

  final Esp32RemoteDataSource _remote;

  @override
  Future<Result<void>> setRelay({
    required String espNodeIp,
    required int relayChannel,
    required bool state,
  }) async {
    try {
      await _remote.setRelayState(
        espNodeIp: espNodeIp,
        channel: relayChannel,
        state: state,
      );
      return const Result<void>.ok(null);
    } on Esp32DataException catch (e) {
      return Result<void>.err(_map(e));
    } catch (e) {
      return Result<void>.err(
        UnexpectedFailure('Unexpected relay error: $e'),
      );
    }
  }

  @override
  Future<Result<NodeRelayStates>> fetchRelayStates({
    required String espNodeIp,
  }) async {
    try {
      final Map<int, bool> states =
          await _remote.fetchRelayStates(espNodeIp: espNodeIp);
      return Result<NodeRelayStates>.ok(
        NodeRelayStates(
          espNodeIp: espNodeIp,
          channelStates: states,
          fetchedAt: DateTime.now(),
        ),
      );
    } on Esp32DataException catch (e) {
      return Result<NodeRelayStates>.err(_map(e));
    } catch (e) {
      return Result<NodeRelayStates>.err(
        UnexpectedFailure('Unexpected state read error: $e'),
      );
    }
  }

  Failure _map(Esp32DataException e) {
    switch (e.kind) {
      case Esp32DataExceptionKind.timeout:
        return TimeoutFailure(e.message, nodeIp: e.nodeIp);
      case Esp32DataExceptionKind.unreachable:
        return UnreachableFailure(e.message, nodeIp: e.nodeIp);
      case Esp32DataExceptionKind.httpError:
      case Esp32DataExceptionKind.malformed:
        return ProtocolFailure(e.message, nodeIp: e.nodeIp);
    }
  }
}
