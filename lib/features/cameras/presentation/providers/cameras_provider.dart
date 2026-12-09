import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/result.dart';
import '../../data/datasources/camera_remote_datasource.dart';
import '../../data/repositories/camera_repository_impl.dart';
import '../../domain/entities/camera.dart';
import '../../domain/repositories/camera_repository.dart';

final Provider<CameraRemoteDataSource> cameraRemoteDataSourceProvider =
    Provider<CameraRemoteDataSource>(
  (ref) => StubCameraRemoteDataSource(),
);

final Provider<CameraRepository> cameraRepositoryProvider =
    Provider<CameraRepository>(
  (ref) => CameraRepositoryImpl(ref.watch(cameraRemoteDataSourceProvider)),
);

/// Configured cameras (empty until the ESP32-CAM module lands).
final FutureProvider<List<Camera>> camerasProvider =
    FutureProvider<List<Camera>>((ref) async {
  final result = await ref.watch(cameraRepositoryProvider).getCameras();
  return switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure.message,
  };
});
