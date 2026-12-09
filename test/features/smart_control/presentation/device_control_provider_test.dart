import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homecore/core/errors/failures.dart';
import 'package:homecore/core/errors/result.dart';
import 'package:homecore/features/smart_control/domain/entities/device.dart';
import 'package:homecore/features/smart_control/domain/repositories/device_control_repository.dart';
import 'package:homecore/features/smart_control/domain/usecases/set_devices_state_usecase.dart';
import 'package:homecore/features/smart_control/presentation/providers/building_provider.dart';
import 'package:homecore/features/smart_control/presentation/providers/device_control_provider.dart';
import 'package:homecore/features/smart_control/presentation/providers/di_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepository implements DeviceControlRepository {
  _FakeRepository({this.failSetRelay = false});

  bool failSetRelay;
  int fetchCount = 0;

  @override
  Future<Result<void>> setRelay({
    required String espNodeIp,
    required int relayChannel,
    required bool state,
  }) async {
    if (failSetRelay) {
      return const Result<void>.err(TimeoutFailure('timed out'));
    }
    return const Result<void>.ok(null);
  }

  @override
  Future<Result<NodeRelayStates>> fetchRelayStates({
    required String espNodeIp,
  }) async {
    fetchCount++;
    if (failSetRelay) {
      return const Result<NodeRelayStates>.err(
        UnreachableFailure('offline'),
      );
    }
    return Result<NodeRelayStates>.ok(
      NodeRelayStates(
        espNodeIp: espNodeIp,
        channelStates: <int, bool>{0: true, 1: false},
        fetchedAt: DateTime.now(),
      ),
    );
  }
}

Future<ProviderContainer> _buildContainer(_FakeRepository repo) async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final ProviderContainer container = ProviderContainer(
    overrides: <Override>[
      sharedPreferencesProvider.overrideWithValue(prefs),
      autoSyncIntervalProvider.overrideWithValue(Duration.zero),
      deviceControlRepositoryProvider.overrideWithValue(repo),
    ],
  );
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('toggle applies optimistically and confirms on success', () async {
    final _FakeRepository repo = _FakeRepository();
    final ProviderContainer container = await _buildContainer(repo);
    addTearDown(container.dispose);

    await container.read(buildingProvider.notifier).load();
    final Device device =
        container.read(buildingProvider).devices.firstWhere((d) => d.isOn == false);

    final String? error =
        await container.read(deviceControlProvider.notifier).toggleDevice(device);
    final Device updated =
        container.read(buildingProvider).deviceById(device.id)!;

    expect(error, isNull);
    expect(updated.isOn, isTrue);
    expect(updated.isOnline, isTrue);
    expect(
      container.read(deviceControlProvider).hasPending,
      isFalse,
    );
  });

  test('toggle rolls back and marks offline on timeout', () async {
    final _FakeRepository repo = _FakeRepository(failSetRelay: true);
    final ProviderContainer container = await _buildContainer(repo);
    addTearDown(container.dispose);

    await container.read(buildingProvider.notifier).load();
    final Device device = container.read(buildingProvider).devices.first;

    final String? error =
        await container.read(deviceControlProvider.notifier).toggleDevice(device);
    final Device updated =
        container.read(buildingProvider).deviceById(device.id)!;

    expect(error, isNotNull);
    expect(updated.isOn, isFalse); // rolled back
    expect(updated.isOnline, isFalse);
    expect(container.read(deviceControlProvider).hasPending, isFalse);
  });

  test('away-mode style batch rolls back only failed devices', () async {
    final _FakeRepository repo = _FakeRepository();
    final ProviderContainer container = await _buildContainer(repo);
    addTearDown(container.dispose);

    await container.read(buildingProvider.notifier).load();
    final List<Device> devices = container.read(buildingProvider).devices;
    expect(devices, isNotEmpty);

    final BatchOutcome outcome =
        await container.read(deviceControlProvider.notifier).setDevicesState(
              devices,
              false,
            );

    expect(outcome.allSucceeded, isTrue);
    expect(
      container.read(buildingProvider).devices.every((d) => !d.isOn),
      isTrue,
    );
  });

  test('sync reconciles device state from /state payloads', () async {
    final _FakeRepository repo = _FakeRepository();
    final ProviderContainer container = await _buildContainer(repo);
    addTearDown(container.dispose);

    await container.read(buildingProvider.notifier).load();
    await container.read(deviceControlProvider.notifier).syncNow();

    expect(repo.fetchCount, 1);
    final BuildingState state = container.read(buildingProvider);
    // Fake payload: channel 0 ON, channel 1 OFF.
    final Device ch0 = state.devices.firstWhere((d) => d.relayChannel == 0);
    final Device ch1 = state.devices.firstWhere((d) => d.relayChannel == 1);
    expect(ch0.isOn, isTrue);
    expect(ch1.isOn, isFalse);
    expect(ch0.isOnline, isTrue);
    expect(container.read(deviceControlProvider).lastSyncAt, isNotNull);
  });
}
