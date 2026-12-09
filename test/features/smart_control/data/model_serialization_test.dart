import 'package:flutter_test/flutter_test.dart';
import 'package:homecore/features/smart_control/data/models/device_model.dart';
import 'package:homecore/features/smart_control/data/models/room_model.dart';
import 'package:homecore/features/smart_control/data/models/scene_model.dart';
import 'package:homecore/features/smart_control/domain/entities/device.dart';

void main() {
  group('DeviceModel', () {
    test('round-trips through JSON', () {
      const Device device = Device(
        id: 'dev-test',
        name: 'Chandelier',
        roomId: 'room-parlour',
        type: DeviceType.bulb,
        espNodeIp: '192.168.4.1',
        relayChannel: 3,
        isOn: true,
        isOnline: false,
        wattageRating: 60,
      );

      final DeviceModel restored =
          DeviceModel.fromJson(DeviceModel.fromEntity(device).toJson());

      expect(restored.id, device.id);
      expect(restored.name, device.name);
      expect(restored.roomId, device.roomId);
      expect(restored.type, DeviceType.bulb);
      expect(restored.espNodeIp, device.espNodeIp);
      expect(restored.relayChannel, 3);
      expect(restored.isOn, isTrue);
      expect(restored.isOnline, isFalse);
      expect(restored.wattageRating, 60);
    });

    test('tolerates missing optional fields', () {
      final DeviceModel device = DeviceModel.fromJson(<String, dynamic>{
        'id': 'dev-x',
        'name': 'Bare',
        'roomId': 'room-1',
        'type': 'socket',
        'espNodeIp': '10.0.0.2',
      });

      expect(device.relayChannel, 0);
      expect(device.isOn, isFalse);
      expect(device.isOnline, isTrue);
      expect(device.wattageRating, isNull);
      expect(device.type, DeviceType.socket);
    });
  });

  group('RoomModel', () {
    test('round-trips through JSON', () {
      const RoomModel room = RoomModel(
        id: 'room-1',
        name: 'Parlour',
        iconKey: 'weekend',
        subtitle: 'Living room',
      );
      final RoomModel restored = RoomModel.fromJson(room.toJson());
      expect(restored.id, 'room-1');
      expect(restored.name, 'Parlour');
      expect(restored.iconKey, 'weekend');
      expect(restored.subtitle, 'Living room');
    });
  });

  group('SceneModel', () {
    test('round-trips actions map', () {
      const SceneModel scene = SceneModel(
        id: 'scene-1',
        name: 'Night Mode',
        description: 'Lights off',
        deviceActions: <String, bool>{'a': true, 'b': false},
        iconKey: 'nightlight_round',
        isBuiltIn: true,
      );
      final SceneModel restored = SceneModel.fromJson(scene.toJson());
      expect(restored.deviceActions, <String, bool>{'a': true, 'b': false});
      expect(restored.isBuiltIn, isTrue);
      expect(restored.iconKey, 'nightlight_round');
    });

    test('coerces numeric action values from hand-edited JSON', () {
      final SceneModel scene = SceneModel.fromJson(<String, dynamic>{
        'id': 'scene-2',
        'name': 'Legacy',
        'deviceActions': <String, dynamic>{'a': 1, 'b': 0},
      });
      expect(scene.deviceActions, <String, bool>{'a': true, 'b': false});
    });
  });
}
