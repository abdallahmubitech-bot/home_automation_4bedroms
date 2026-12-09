import 'device.dart';
import 'room.dart';
import 'scene.dart';

/// Complete persisted state of the building profile.
class BuildingSnapshot {
  const BuildingSnapshot({
    required this.rooms,
    required this.devices,
    required this.scenes,
  });

  final List<Room> rooms;
  final List<Device> devices;
  final List<Scene> scenes;

  static const BuildingSnapshot empty = BuildingSnapshot(
    rooms: <Room>[],
    devices: <Device>[],
    scenes: <Scene>[],
  );

  BuildingSnapshot copyWith({
    List<Room>? rooms,
    List<Device>? devices,
    List<Scene>? scenes,
  }) {
    return BuildingSnapshot(
      rooms: rooms ?? this.rooms,
      devices: devices ?? this.devices,
      scenes: scenes ?? this.scenes,
    );
  }

  @override
  String toString() =>
      'BuildingSnapshot(${rooms.length} rooms, ${devices.length} devices, '
      '${scenes.length} scenes)';
}
