import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../domain/entities/sensor_reading.dart';
import '../../domain/repositories/sensor_repository.dart';
import '../datasources/sensor_remote_datasource.dart';

/// Scaffold implementation of [SensorRepository].
class SensorRepositoryImpl implements SensorRepository {
  SensorRepositoryImpl(this._remote);

  final SensorRemoteDataSource _remote;

  @override
  Future<Result<List<SensorReading>>> getLatestReadings() async {
    try {
      final List<Map<String, dynamic>> rows =
          await _remote.fetchLatestReadings();
      return Result<List<SensorReading>>.ok(
        rows
            .map(
              (Map<String, dynamic> json) => SensorReading(
                id: json['id'] as String,
                kind: SensorKind.fromString(json['kind'] as String? ?? ''),
                value: (json['value'] as num).toDouble(),
                nodeIp: json['nodeIp'] as String,
                roomId: json['roomId'] as String?,
                recordedAt: DateTime.parse(json['recordedAt'] as String),
              ),
            )
            .toList(),
      );
    } catch (_) {
      return const Result<List<SensorReading>>.err(
        UnexpectedFailure('Sensor read failed'),
      );
    }
  }
}
