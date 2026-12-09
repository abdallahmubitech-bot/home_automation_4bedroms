import '../../features/smart_control/domain/entities/building_snapshot.dart';
import '../../features/smart_control/domain/entities/device.dart';
import '../../features/smart_control/domain/entities/room.dart';
import '../../features/smart_control/domain/entities/scene.dart';

/// Pre-configured building profile: 5 rooms / 14 devices driven by a
/// single central ESP32 hub on `192.168.4.1` (16 relay channels).
///
/// Relay map (two stacked 8-channel boards on one ESP32):
///
/// | ch | room           | device              | kind   | watts |
/// |----|----------------|---------------------|--------|-------|
/// | 0  | Parlour        | Main Chandelier     | bulb   | 60    |
/// | 1  | Parlour        | POP Ambient Lights  | bulb   | 40    |
/// | 2  | Parlour        | TV & Decoder Socket | socket | 300   |
/// | 3  | Parlour        | AC/Fan Socket       | socket | 1500  |
/// | 4  | Master Bedroom | Ceiling Light       | bulb   | 36    |
/// | 5  | Master Bedroom | Bedside Lamp        | bulb   | 12    |
/// | 6  | Master Bedroom | Wall Socket         | socket | 1000  |
/// | 7  | Master Bedroom | AC/Water Heater     | socket | 2000  |
/// | 8  | Bedroom 2      | Main Light          | bulb   | 24    |
/// | 9  | Bedroom 2      | Study Socket        | socket | 500   |
/// | 10 | Bedroom 3      | Main Light          | bulb   | 24    |
/// | 11 | Bedroom 3      | Wall Socket         | socket | 1000  |
/// | 12 | Bedroom 4      | Main Light          | bulb   | 24    |
/// | 13 | Bedroom 4      | Wall Socket         | socket | 1000  |
///
/// Every field stays fully user-editable from the app (rename, reassign
/// channel/IP, delete, add).
class DefaultBuilding {
  DefaultBuilding._();

  /// Central hub address used out of the box (ESP32 AP fallback IP).
  static const String hubIp = '192.168.4.1';

  // ------------------------------------------------------------- rooms -----
  static const String parlourId = 'room-parlour';
  static const String masterBedroomId = 'room-master';
  static const String bedroom2Id = 'room-bed2';
  static const String bedroom3Id = 'room-bed3';
  static const String bedroom4Id = 'room-bed4';

  // ----------------------------------------------------------- devices -----
  static const String chandelierId = 'dev-parlour-chandelier';
  static const String popLightsId = 'dev-parlour-pop';
  static const String tvSocketId = 'dev-parlour-tv-socket';
  static const String acFanSocketId = 'dev-parlour-ac-fan-socket';
  static const String masterCeilingId = 'dev-master-ceiling';
  static const String bedsideLampId = 'dev-master-bedside-lamp';
  static const String masterWallSocketId = 'dev-master-wall-socket';
  static const String masterAcHeaterId = 'dev-master-ac-heater';
  static const String bed2LightId = 'dev-bed2-light';
  static const String bed2StudySocketId = 'dev-bed2-study-socket';
  static const String bed3LightId = 'dev-bed3-light';
  static const String bed3WallSocketId = 'dev-bed3-wall-socket';
  static const String bed4LightId = 'dev-bed4-light';
  static const String bed4WallSocketId = 'dev-bed4-wall-socket';

  static List<Room> rooms() => const <Room>[
        Room(
          id: parlourId,
          name: 'Parlour',
          iconKey: 'weekend',
          subtitle: 'Living room',
        ),
        Room(
          id: masterBedroomId,
          name: 'Master Bedroom',
          iconKey: 'king_bed',
          subtitle: 'Bedroom 1',
        ),
        Room(
          id: bedroom2Id,
          name: 'Bedroom 2',
          iconKey: 'bed',
        ),
        Room(
          id: bedroom3Id,
          name: 'Bedroom 3',
          iconKey: 'bed',
        ),
        Room(
          id: bedroom4Id,
          name: 'Bedroom 4',
          iconKey: 'bed',
        ),
      ];

  static List<Device> devices() => <Device>[
        const Device(
          id: chandelierId,
          name: 'Main Chandelier Bulb',
          roomId: parlourId,
          type: DeviceType.bulb,
          espNodeIp: hubIp,
          relayChannel: 0,
          wattageRating: 60,
        ),
        const Device(
          id: popLightsId,
          name: 'POP Ambient Lights',
          roomId: parlourId,
          type: DeviceType.bulb,
          espNodeIp: hubIp,
          relayChannel: 1,
          wattageRating: 40,
        ),
        const Device(
          id: tvSocketId,
          name: 'TV & Decoder Socket',
          roomId: parlourId,
          type: DeviceType.socket,
          espNodeIp: hubIp,
          relayChannel: 2,
          wattageRating: 300,
        ),
        const Device(
          id: acFanSocketId,
          name: 'AC/Fan Socket',
          roomId: parlourId,
          type: DeviceType.socket,
          espNodeIp: hubIp,
          relayChannel: 3,
          wattageRating: 1500,
        ),
        const Device(
          id: masterCeilingId,
          name: 'Ceiling Light',
          roomId: masterBedroomId,
          type: DeviceType.bulb,
          espNodeIp: hubIp,
          relayChannel: 4,
          wattageRating: 36,
        ),
        const Device(
          id: bedsideLampId,
          name: 'Bedside Lamp',
          roomId: masterBedroomId,
          type: DeviceType.bulb,
          espNodeIp: hubIp,
          relayChannel: 5,
          wattageRating: 12,
        ),
        const Device(
          id: masterWallSocketId,
          name: 'Wall Socket',
          roomId: masterBedroomId,
          type: DeviceType.socket,
          espNodeIp: hubIp,
          relayChannel: 6,
          wattageRating: 1000,
        ),
        const Device(
          id: masterAcHeaterId,
          name: 'AC/Water Heater Switch',
          roomId: masterBedroomId,
          type: DeviceType.socket,
          espNodeIp: hubIp,
          relayChannel: 7,
          wattageRating: 2000,
        ),
        const Device(
          id: bed2LightId,
          name: 'Main Light',
          roomId: bedroom2Id,
          type: DeviceType.bulb,
          espNodeIp: hubIp,
          relayChannel: 8,
          wattageRating: 24,
        ),
        const Device(
          id: bed2StudySocketId,
          name: 'Study Socket',
          roomId: bedroom2Id,
          type: DeviceType.socket,
          espNodeIp: hubIp,
          relayChannel: 9,
          wattageRating: 500,
        ),
        const Device(
          id: bed3LightId,
          name: 'Main Light',
          roomId: bedroom3Id,
          type: DeviceType.bulb,
          espNodeIp: hubIp,
          relayChannel: 10,
          wattageRating: 24,
        ),
        const Device(
          id: bed3WallSocketId,
          name: 'Wall Socket',
          roomId: bedroom3Id,
          type: DeviceType.socket,
          espNodeIp: hubIp,
          relayChannel: 11,
          wattageRating: 1000,
        ),
        const Device(
          id: bed4LightId,
          name: 'Main Light',
          roomId: bedroom4Id,
          type: DeviceType.bulb,
          espNodeIp: hubIp,
          relayChannel: 12,
          wattageRating: 24,
        ),
        const Device(
          id: bed4WallSocketId,
          name: 'Wall Socket',
          roomId: bedroom4Id,
          type: DeviceType.socket,
          espNodeIp: hubIp,
          relayChannel: 13,
          wattageRating: 1000,
        ),
      ];

  // ------------------------------------------------------------ scenes -----
  /// "Night Mode" — parlour lights off, bedroom charging sockets on.
  static Scene nightMode() => const Scene(
        id: 'scene-night-mode',
        name: 'Night Mode',
        description:
            'Parlour lights off, bedroom sockets on for overnight charging.',
        iconKey: 'nightlight_round',
        isBuiltIn: true,
        deviceActions: <String, bool>{
          chandelierId: false,
          popLightsId: false,
          masterWallSocketId: true,
          bed2StudySocketId: true,
          bed3WallSocketId: true,
          bed4WallSocketId: true,
        },
      );

  /// "Power Outage / Inverter Save Mode" — every bulb on (essential
  /// lighting), every socket off to protect the inverter battery.
  static Scene inverterSaveMode() => const Scene(
        id: 'scene-inverter-save',
        name: 'Power Outage / Inverter Save',
        description:
            'Heavy sockets off, essential bulbs on — minimum inverter load.',
        iconKey: 'battery_saver',
        isBuiltIn: true,
        deviceActions: <String, bool>{
          chandelierId: true,
          popLightsId: true,
          masterCeilingId: true,
          bedsideLampId: true,
          bed2LightId: true,
          bed3LightId: true,
          bed4LightId: true,
          tvSocketId: false,
          acFanSocketId: false,
          masterWallSocketId: false,
          masterAcHeaterId: false,
          bed2StudySocketId: false,
          bed3WallSocketId: false,
          bed4WallSocketId: false,
        },
      );

  /// "Welcome Home" — soft lighting across the main zones.
  static Scene welcomeHome() => const Scene(
        id: 'scene-welcome-home',
        name: 'Welcome Home',
        description: 'Chandelier, POP ambient and the master ceiling on.',
        iconKey: 'waving_hand',
        isBuiltIn: true,
        deviceActions: <String, bool>{
          chandelierId: true,
          popLightsId: true,
          masterCeilingId: true,
        },
      );

  /// "Movie Time" — dim the chandelier, keep POP ambience and power the TV.
  static Scene movieTime() => const Scene(
        id: 'scene-movie-time',
        name: 'Movie Time',
        description: 'POP ambient + TV socket on, chandelier off.',
        iconKey: 'theaters',
        isBuiltIn: true,
        deviceActions: <String, bool>{
          chandelierId: false,
          popLightsId: true,
          tvSocketId: true,
        },
      );

  static List<Scene> scenes() => <Scene>[
        nightMode(),
        inverterSaveMode(),
        welcomeHome(),
        movieTime(),
      ];

  /// The complete first-run profile.
  static BuildingSnapshot profile() => BuildingSnapshot(
        rooms: rooms(),
        devices: devices(),
        scenes: scenes(),
      );
}
