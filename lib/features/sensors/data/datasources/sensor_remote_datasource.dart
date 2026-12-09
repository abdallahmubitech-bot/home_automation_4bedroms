/// Contract for reaching ESP32 sensor nodes.
///
/// Scaffold only — returns no readings until the sensors module ships.
abstract class SensorRemoteDataSource {
  Future<List<Map<String, dynamic>>> fetchLatestReadings();
}

class StubSensorRemoteDataSource implements SensorRemoteDataSource {
  const StubSensorRemoteDataSource();

  @override
  Future<List<Map<String, dynamic>>> fetchLatestReadings() async {
    return const <Map<String, dynamic>>[];
  }
}
