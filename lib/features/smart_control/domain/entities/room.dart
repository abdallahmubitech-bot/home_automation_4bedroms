/// A physical room (or zone) grouping [Device]s.
///
/// [iconKey] is a string so rooms serialize cleanly — see
/// `RoomIcons.fromKey` in the presentation layer for the icon mapping.
class Room {
  const Room({
    required this.id,
    required this.name,
    this.iconKey = 'room',
    this.subtitle,
  });

  final String id;
  final String name;

  /// Key into the presentation-layer icon map.
  final String iconKey;

  /// Optional secondary label shown under the room name.
  final String? subtitle;

  Room copyWith({
    String? name,
    String? iconKey,
    String? subtitle,
    bool clearSubtitle = false,
  }) {
    return Room(
      id: id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      subtitle: clearSubtitle ? null : (subtitle ?? this.subtitle),
    );
  }

  @override
  String toString() => 'Room($name)';
}
