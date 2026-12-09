import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/api_client.dart';
import '../../data/datasources/esp32_remote_datasource.dart';
import '../../data/datasources/local_storage_datasource.dart';
import '../../data/repositories/building_repository_impl.dart';
import '../../data/repositories/device_repository_impl.dart';
import '../../domain/repositories/building_repository.dart';
import '../../domain/repositories/device_control_repository.dart';
import '../../domain/usecases/activate_scene_usecase.dart';
import '../../domain/usecases/set_devices_state_usecase.dart';
import '../../domain/usecases/sync_device_states_usecase.dart';
import '../../domain/usecases/toggle_device_usecase.dart';

/// Dependency-injection wiring for the smart_control feature.
///
/// UI code imports this file to reach `buildingProvider` /
/// `deviceControlProvider` (declared next to their notifiers) while the
/// notifiers themselves only depend on the abstractions wired here.

/// Overridden in `main()` with `await SharedPreferences.getInstance()`
/// (and in tests with `SharedPreferences.setMockInitialValues`).
final Provider<SharedPreferences> sharedPreferencesProvider =
    Provider<SharedPreferences>((Ref<SharedPreferences> ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden before use',
  );
});

/// Shared HTTP client (closed when the container disposes).
final Provider<ApiClient> apiClientProvider = Provider<ApiClient>((ref) {
  final ApiClient client = ApiClient();
  ref.onDispose(client.close);
  return client;
});

final Provider<Esp32RemoteDataSource> esp32RemoteDataSourceProvider =
    Provider<Esp32RemoteDataSource>(
  (ref) => HttpEsp32RemoteDataSource(ref.watch(apiClientProvider)),
);

final Provider<LocalStorageDataSource> localStorageDataSourceProvider =
    Provider<LocalStorageDataSource>(
  (ref) => LocalStorageDataSource(ref.watch(sharedPreferencesProvider)),
);

// ------------------------------------------------------------ repositories --
final Provider<DeviceControlRepository> deviceControlRepositoryProvider =
    Provider<DeviceControlRepository>(
  (ref) => DeviceRepositoryImpl(ref.watch(esp32RemoteDataSourceProvider)),
);

final Provider<BuildingRepository> buildingRepositoryProvider =
    Provider<BuildingRepository>(
  (ref) => BuildingRepositoryImpl(ref.watch(localStorageDataSourceProvider)),
);

// --------------------------------------------------------------- usecases --
final Provider<ToggleDeviceUseCase> toggleDeviceUseCaseProvider =
    Provider<ToggleDeviceUseCase>(
  (ref) => ToggleDeviceUseCase(ref.watch(deviceControlRepositoryProvider)),
);

final Provider<SetDevicesStateUseCase> setDevicesStateUseCaseProvider =
    Provider<SetDevicesStateUseCase>(
  (ref) => SetDevicesStateUseCase(ref.watch(deviceControlRepositoryProvider)),
);

final Provider<ActivateSceneUseCase> activateSceneUseCaseProvider =
    Provider<ActivateSceneUseCase>(
  (ref) => ActivateSceneUseCase(ref.watch(setDevicesStateUseCaseProvider)),
);

final Provider<SyncDeviceStatesUseCase> syncDeviceStatesUseCaseProvider =
    Provider<SyncDeviceStatesUseCase>(
  (ref) =>
      SyncDeviceStatesUseCase(ref.watch(deviceControlRepositoryProvider)),
);

// ------------------------------------------------------------- behaviour ---
/// Periodic full-state sync cadence.
///
/// Override with `Duration.zero` to disable the timer (unit tests).
final Provider<Duration> autoSyncIntervalProvider =
    Provider<Duration>((ref) => const Duration(seconds: 20));
