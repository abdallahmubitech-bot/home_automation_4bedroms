import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/result.dart';
import '../../data/datasources/sensor_remote_datasource.dart';
import '../../data/repositories/sensor_repository_impl.dart';
import '../../domain/entities/sensor_reading.dart';
import '../../domain/repositories/sensor_repository.dart';

final Provider<SensorRemoteDataSource> sensorRemoteDataSourceProvider =
    Provider<SensorRemoteDataSource>(
  (ref) => const StubSensorRemoteDataSource(),
);

final Provider<SensorRepository> sensorRepositoryProvider =
    Provider<SensorRepository>(
  (ref) => SensorRepositoryImpl(ref.watch(sensorRemoteDataSourceProvider)),
);

/// Latest sensor readings (empty until sensor nodes are deployed).
final FutureProvider<List<SensorReading>> sensorReadingsProvider =
    FutureProvider<List<SensorReading>>((ref) async {
  final result =
      await ref.watch(sensorRepositoryProvider).getLatestReadings();
  return switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure.message,
  };
});
