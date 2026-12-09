import 'package:flutter_test/flutter_test.dart';
import 'package:homecore/core/errors/failures.dart';
import 'package:homecore/core/errors/result.dart';
import 'package:homecore/features/smart_control/domain/entities/device.dart';
import 'package:homecore/features/smart_control/domain/entities/scene.dart';
import 'package:homecore/features/smart_control/domain/repositories/device_control_repository.dart';
import 'package:homecore/features/smart_control/domain/usecases/activate_scene_usecase.dart';
import 'package:homecore/features/smart_control/domain/usecases/set_devices_state_usecase.dart';

class _FakeRepository implements DeviceControlRepository {
  _FakeRepository({this.failChannels = const <int>{}});

  final Set<int> failChannels;
  final List<(String, int, bool)> commands = <(String, int, bool)>[];

  @override
  Future<Result<void>> setRelay({
    required String espNodeIp,
    required int relayChannel,
    required bool state,
  }) async {
    commands.add((espNodeIp, relayChannel, state));
    if (failChannels.contains(relayChannel)) {
      return const Result<void>.err(
        UnreachableFailure('node down', nodeIp: '192.168.4.1'),
      );
    }
    return const Result<void>.ok(null);
  }

  @override
  Future<Result<NodeRelayStates>> fetchRelayStates({
    required String espNodeIp,
  }) async {
    return const Result<NodeRelayStates>.err(
      UnreachableFailure('not used'),
    );
  }
}

void main() {
  const Device lamp = Device(
    id: 'lamp',
    name: 'Lamp',
    roomId: 'r1',
    type: DeviceType.bulb,
    espNodeIp: '192.168.4.1',
    relayChannel: 0,
    isOn: false,
  );
  const Device tv = Device(
    id: 'tv',
    name: 'TV Socket',
    roomId: 'r1',
    type: DeviceType.socket,
    espNodeIp: '192.168.4.1',
    relayChannel: 2,
    isOn: false,
  );

  test('applies only the actions present in the scene', () async {
    final _FakeRepository repo = _FakeRepository();
    final ActivateSceneUseCase useCase = ActivateSceneUseCase(
      SetDevicesStateUseCase(repo),
    );

    const Scene scene = Scene(
      id: 's1',
      name: 'Lights On',
      description: '',
      deviceActions: <String, bool>{'lamp': true},
    );

    final ActivateSceneOutcome outcome = await useCase(
      scene: scene,
      devices: const <Device>[lamp, tv],
    );

    expect(outcome.appliedCount, 1);
    expect(outcome.staleCount, 0);
    expect(outcome.allSucceeded, isTrue);
    expect(repo.commands, <(String, int, bool)>[
      ('192.168.4.1', 0, true),
    ]);
  });

  test('skips actions referencing deleted devices', () async {
    final _FakeRepository repo = _FakeRepository();
    final ActivateSceneUseCase useCase = ActivateSceneUseCase(
      SetDevicesStateUseCase(repo),
    );

    const Scene scene = Scene(
      id: 's2',
      name: 'Stale',
      description: '',
      deviceActions: <String, bool>{'deleted-device': true, 'tv': false},
    );

    final ActivateSceneOutcome outcome = await useCase(
      scene: scene,
      devices: const <Device>[lamp, tv],
    );

    expect(outcome.appliedCount, 1);
    expect(outcome.staleCount, 1);
    expect(repo.commands.single.$3, isFalse);
  });

  test('reports per-device failures', () async {
    final _FakeRepository repo = _FakeRepository(failChannels: <int>{2});
    final ActivateSceneUseCase useCase = ActivateSceneUseCase(
      SetDevicesStateUseCase(repo),
    );

    const Scene scene = Scene(
      id: 's3',
      name: 'Both',
      description: '',
      deviceActions: <String, bool>{'lamp': true, 'tv': true},
    );

    final ActivateSceneOutcome outcome = await useCase(
      scene: scene,
      devices: const <Device>[lamp, tv],
    );

    expect(outcome.appliedCount, 2);
    expect(outcome.allSucceeded, isFalse);
    expect(outcome.batch.failureCount, 1);
    expect(outcome.batch.failures.keys, contains('tv'));
    expect(outcome.batch.successCount, 1);
  });
}
