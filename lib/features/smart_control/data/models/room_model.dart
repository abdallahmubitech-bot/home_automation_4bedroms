import '../../domain/entities/room.dart';

/// JSON persistence model for [Room].
class RoomModel extends Room {
  const RoomModel({
    required super.id,
    required super.name,
    super.iconKey,
    super.subtitle,
  });

  factory RoomModel.fromJson(Map<String, dynamic> json) {
    return RoomModel(
      id: json['id'] as String,
      name: json['name'] as String,
      iconKey: json['iconKey'] as String? ?? 'room',
      subtitle: json['subtitle'] as String?,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'iconKey': iconKey,
        'subtitle': subtitle,
      };

  factory RoomModel.fromEntity(Room room) {
    if (room is RoomModel) return room;
    return RoomModel(
      id: room.id,
      name: room.name,
      iconKey: room.iconKey,
      subtitle: room.subtitle,
    );
  }
}
