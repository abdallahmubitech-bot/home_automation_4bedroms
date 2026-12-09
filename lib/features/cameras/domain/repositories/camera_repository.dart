import '../../../../core/errors/result.dart';
import '../entities/camera.dart';

/// Contract for camera discovery + snapshots.
///
/// The scaffold ships a no-op implementation; a future ESP32-CAM module
/// implements it without touching the presentation layer.
abstract class CameraRepository {
  /// Returns all configured cameras.
  Future<Result<List<Camera>>> getCameras();

  /// Fetches a JPEG snapshot for [camera].
  Future<Result<List<int>>> getSnapshot(Camera camera);
}
