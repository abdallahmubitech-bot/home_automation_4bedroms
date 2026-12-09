/// Contract for reaching ESP32-CAM hardware.
///
/// Scaffold only — returns "no cameras" until the cameras module is
/// implemented. Swap in a real MJPEG/HTTP implementation later without
/// changing anything above the repository.
abstract class CameraRemoteDataSource {
  Future<List<Map<String, dynamic>>> fetchCameraConfigs();
}

class StubCameraRemoteDataSource implements CameraRemoteDataSource {
  const StubCameraRemoteDataSource();

  @override
  Future<List<Map<String, dynamic>>> fetchCameraConfigs() async {
    // No ESP32-CAM nodes configured yet.
    return const <Map<String, dynamic>>[];
  }
}
