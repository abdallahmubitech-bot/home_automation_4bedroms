import 'dart:convert';

import '../../../../core/constants/default_building.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../domain/entities/building_snapshot.dart';
import '../../domain/repositories/building_repository.dart';
import '../datasources/local_storage_datasource.dart';
import '../models/device_model.dart';
import '../models/room_model.dart';
import '../models/scene_model.dart';

/// [BuildingRepository] persisting the whole profile as one JSON document.
///
/// First run (or corrupt payload) seeds [DefaultBuilding.profile] — the
/// editable 5-room / 14-device layout described in the README.
class BuildingRepositoryImpl implements BuildingRepository {
  BuildingRepositoryImpl(this._storage);

  final LocalStorageDataSource _storage;

  @override
  Future<Result<BuildingSnapshot>> load() async {
    try {
      final String? raw = _storage.readString(LocalStorageDataSource.profileKey);
      if (raw == null || raw.isEmpty) {
        final BuildingSnapshot seeded = DefaultBuilding.profile();
        await save(seeded);
        return Result<BuildingSnapshot>.ok(seeded);
      }
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Profile payload is not an object');
      }
      return Result<BuildingSnapshot>.ok(_fromJson(decoded));
    } on FormatException {
      // Corrupt data — fall back to the seeded profile rather than
      // bricking the app.
      final BuildingSnapshot seeded = DefaultBuilding.profile();
      await save(seeded);
      return Result<BuildingSnapshot>.ok(seeded);
    } catch (e) {
      return Result<BuildingSnapshot>.err(
        StorageFailure('Could not load building profile: $e'),
      );
    }
  }

  @override
  Future<Result<void>> save(BuildingSnapshot snapshot) async {
    try {
      final String payload = jsonEncode(<String, dynamic>{
        'rooms': snapshot.rooms
            .map((room) => RoomModel.fromEntity(room).toJson())
            .toList(),
        'devices': snapshot.devices
            .map((device) => DeviceModel.fromEntity(device).toJson())
            .toList(),
        'scenes': snapshot.scenes
            .map((scene) => SceneModel.fromEntity(scene).toJson())
            .toList(),
      });
      final bool ok = await _storage.writeString(
        LocalStorageDataSource.profileKey,
        payload,
      );
      if (!ok) {
        return const Result<void>.err(
          StorageFailure('SharedPreferences rejected the write'),
        );
      }
      return const Result<void>.ok(null);
    } catch (e) {
      return Result<void>.err(StorageFailure('Could not save profile: $e'));
    }
  }

  BuildingSnapshot _fromJson(Map<String, dynamic> json) {
    final List<RoomModel> rooms = ((json['rooms'] as List?) ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(RoomModel.fromJson)
        .toList();
    final List<DeviceModel> devices =
        ((json['devices'] as List?) ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(DeviceModel.fromJson)
            .toList();
    final List<SceneModel> scenes =
        ((json['scenes'] as List?) ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(SceneModel.fromJson)
            .toList();
    return BuildingSnapshot(rooms: rooms, devices: devices, scenes: scenes);
  }
}
