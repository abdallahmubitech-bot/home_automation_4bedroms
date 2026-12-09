import '../../domain/entities/device.dart';

/// JSON persistence model for [Device].
class DeviceModel extends Device {
  const DeviceModel({
    required super.id,
    required super.name,
    required super.roomId,
    required super.type,
    required super.espNodeIp,
    required super.relayChannel,
    super.isOn,
    super.isOnline,
    super.wattageRating,
  });

  factory DeviceModel.fromJson(Map<String, dynamic> json) {
    return DeviceModel(
      id: json['id'] as String,
      name: json['name'] as String,
      roomId: json['roomId'] as String,
      type: DeviceType.fromString(json['type'] as String? ?? 'bulb'),
      espNodeIp: json['espNodeIp'] as String,
      relayChannel: (json['relayChannel'] as num?)?.toInt() ?? 0,
      isOn: json['isOn'] as bool? ?? false,
      isOnline: json['isOnline'] as bool? ?? true,
      wattageRating: (json['wattageRating'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'roomId': roomId,
        'type': type.wireName,
        'espNodeIp': espNodeIp,
        'relayChannel': relayChannel,
        'isOn': isOn,
        'isOnline': isOnline,
        'wattageRating': wattageRating,
      };

  factory DeviceModel.fromEntity(Device device) {
    if (device is DeviceModel) return device;
    return DeviceModel(
      id: device.id,
      name: device.name,
      roomId: device.roomId,
      type: device.type,
      espNodeIp: device.espNodeIp,
      relayChannel: device.relayChannel,
      isOn: device.isOn,
      isOnline: device.isOnline,
      wattageRating: device.wattageRating,
    );
  }
}
