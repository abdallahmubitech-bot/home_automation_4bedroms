import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../domain/entities/camera.dart';
import '../../domain/repositories/camera_repository.dart';
import '../datasources/camera_remote_datasource.dart';

/// Scaffold implementation of [CameraRepository].
class CameraRepositoryImpl implements CameraRepository {
  CameraRepositoryImpl(this._remote);

  final CameraRemoteDataSource _remote;

  @override
  Future<Result<List<Camera>>> getCameras() async {
    try {
      final List<Map<String, dynamic>> configs =
          await _remote.fetchCameraConfigs();
      return Result<List<Camera>>.ok(
        configs
            .map(
              (Map<String, dynamic> json) => Camera(
                id: json['id'] as String,
                name: json['name'] as String,
                streamUrl: json['streamUrl'] as String,
                roomId: json['roomId'] as String,
              ),
            )
            .toList(),
      );
    } catch (_) {
      return const Result<List<Camera>>.err(
        UnexpectedFailure('Camera discovery failed'),
      );
    }
  }

  @override
  Future<Result<List<int>>> getSnapshot(Camera camera) async {
    return const Result<List<int>>.err(
      UnreachableFailure('ESP32-CAM snapshots are not wired up yet'),
    );
  }
}
