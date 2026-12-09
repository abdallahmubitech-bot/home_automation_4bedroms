import '../../../../core/errors/result.dart';
import '../entities/sensor_reading.dart';

/// Contract for environmental / electrical sensor data.
///
/// Scaffold — a future `Esp32SensorRepository` (HTTP polling or MQTT)
/// implements this against temperature/voltage nodes.
abstract class SensorRepository {
  /// Latest reading per sensor.
  Future<Result<List<SensorReading>>> getLatestReadings();
}
