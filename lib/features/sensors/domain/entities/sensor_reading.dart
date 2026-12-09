/// Kinds of environmental readings HomeCore will ingest from ESP32
/// sensor nodes (DHT22, voltage/current clamps, etc.).
enum SensorKind {
  temperature,
  humidity,
  voltage,
  current,
  power;

  String get unit => switch (this) {
        SensorKind.temperature => '°C',
        SensorKind.humidity => '%',
        SensorKind.voltage => 'V',
        SensorKind.current => 'A',
        SensorKind.power => 'W',
      };

  String get label => switch (this) {
        SensorKind.temperature => 'Temperature',
        SensorKind.humidity => 'Humidity',
        SensorKind.voltage => 'Voltage',
        SensorKind.current => 'Current',
        SensorKind.power => 'Power',
      };

  static SensorKind fromString(String value) => SensorKind.values.firstWhere(
        (SensorKind kind) => kind.name == value,
        orElse: () => SensorKind.temperature,
      );
}

/// One timestamped reading from a sensor node.
class SensorReading {
  const SensorReading({
    required this.id,
    required this.kind,
    required this.value,
    required this.nodeIp,
    required this.recordedAt,
    this.roomId,
    this.isOnline = true,
  });

  final String id;
  final SensorKind kind;
  final double value;
  final String nodeIp;
  final String? roomId;
  final DateTime recordedAt;
  final bool isOnline;

  String get displayValue => switch (kind) {
        SensorKind.humidity => '${value.toStringAsFixed(0)} ${kind.unit}',
        _ => '${value.toStringAsFixed(1)} ${kind.unit}',
      };
}
