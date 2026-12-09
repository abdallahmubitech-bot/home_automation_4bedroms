import 'package:flutter_test/flutter_test.dart';
import 'package:homecore/core/errors/failures.dart';
import 'package:homecore/core/errors/result.dart';
import 'package:homecore/features/smart_control/domain/entities/device.dart';
import 'package:homecore/features/smart_control/domain/repositories/device_control_repository.dart';
import 'package:homecore/features/smart_control/domain/usecases/toggle_device_usecase.dart';

class _FakeRepository implements DeviceControlRepository {
  _FakeRepository({this.fail = false});

  bool fail;
  final List<(String, int, bool)> commands = <(String, int, bool)>[];

  @override
  Future<Result<void>> setRelay({
    required String espNodeIp,
    required int relayChannel,
    required bool state,
  }) async {
    commands.add((espNodeIp, relayChannel, state));
    if (fail) {
      return const Result<void>.err(TimeoutFailure('node timed out'));
    }
    return const Result<void>.ok(null);
  }

  @override
  Future<Result<NodeRelayStates>> fetchRelayStates({
    required String espNodeIp,
  }) async {
    return Result<NodeRelayStates>.err(
      const UnreachableFailure('not used in this test'),
    );
  }
}

void main() {
  const Device device = Device(
    id: 'dev-1',
    name: 'Lamp',
    roomId: 'room-1',
    type: DeviceType.bulb,
    espNodeIp: '192.168.4.1',
    relayChannel: 5,
    isOn: false,
  );

  test('toggles to the opposite state on success', () async {
    final _FakeRepository repo = _FakeRepository();
    final ToggleDeviceUseCase useCase = ToggleDeviceUseCase(repo);

    final Result<bool> result = await useCase(device);

    expect(result, isA<Ok<bool>>());
    expect(result.valueOrNull, isTrue);
    expect(repo.commands, <(String, int, bool)>[
      ('192.168.4.1', 5, true),
    ]);
  });

  test('returns the failure when the node is unreachable', () async {
    final _FakeRepository repo = _FakeRepository(fail: true);
    final ToggleDeviceUseCase useCase = ToggleDeviceUseCase(repo);

    final Result<bool> result = await useCase(device);

    expect(result, isA<Err<bool>>());
    expect(result.failureOrNull, isA<TimeoutFailure>());
  });
}
