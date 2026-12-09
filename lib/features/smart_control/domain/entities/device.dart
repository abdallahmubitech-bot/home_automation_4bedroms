/// Device kinds supported by the relay firmware.
enum DeviceType {
  bulb,
  socket;

  static DeviceType fromString(String value) =>
      value == 'socket' ? DeviceType.socket : DeviceType.bulb;

  String get wireName => name;
}

/// A single relay-backed load (bulb or socket) inside a room.
///
/// [espNodeIp] + [relayChannel] uniquely address the physical relay:
/// either every device points at one central ESP32 hub, or at a
/// per-room node — the app is agnostic to the topology.
class Device {
  const Device({
    required this.id,
    required this.name,
    required this.roomId,
    required this.type,
    required this.espNodeIp,
    required this.relayChannel,
    this.isOn = false,
    this.isOnline = true,
    this.wattageRating,
  });

  final String id;
  final String name;
  final String roomId;
  final DeviceType type;

  /// IPv4/hostname of the ESP32 node driving this relay.
  final String espNodeIp;

  /// GPIO/relay channel index on that node (0-based).
  final int relayChannel;

  /// Desired/last-known relay state.
  final bool isOn;

  /// Whether the last communication with [espNodeIp] succeeded.
  final bool isOnline;

  /// Optional load rating in watts — used by Inverter Save Mode and the
  /// "active load" summary.
  final double? wattageRating;

  bool get isBulb => type == DeviceType.bulb;

  bool get isSocket => type == DeviceType.socket;

  Device copyWith({
    String? name,
    String? roomId,
    DeviceType? type,
    String? espNodeIp,
    int? relayChannel,
    bool? isOn,
    bool? isOnline,
    double? wattageRating,
    bool clearWattage = false,
  }) {
    return Device(
      id: id,
      name: name ?? this.name,
      roomId: roomId ?? this.roomId,
      type: type ?? this.type,
      espNodeIp: espNodeIp ?? this.espNodeIp,
      relayChannel: relayChannel ?? this.relayChannel,
      isOn: isOn ?? this.isOn,
      isOnline: isOnline ?? this.isOnline,
      wattageRating:
          clearWattage ? null : (wattageRating ?? this.wattageRating),
    );
  }

  @override
  String toString() =>
      'Device($name, ch$relayChannel@$espNodeIp, on=$isOn)';
}
