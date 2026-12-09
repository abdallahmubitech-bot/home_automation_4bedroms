import 'package:flutter/material.dart';

/// Maps persisted `Room.iconKey` / `Scene.iconKey` strings to [IconData].
///
/// Unknown keys fall back to safe defaults so hand-edited profiles or
/// future icon additions never crash the UI.
class RoomIcons {
  RoomIcons._();

  static const Map<String, IconData> _roomIcons = <String, IconData>{
    'room': Icons.room_outlined,
    'weekend': Icons.weekend,
    'king_bed': Icons.king_bed,
    'bed': Icons.bed,
    'kitchen': Icons.kitchen,
    'home': Icons.home_outlined,
    'door_front': Icons.meeting_room,
    'garage': Icons.garage,
    'washer': Icons.local_laundry_service,
    'stairs': Icons.stairs,
    'office': Icons.desk,
    'child_care': Icons.child_care,
  };

  static const Map<String, IconData> _sceneIcons = <String, IconData>{
    'auto_awesome': Icons.auto_awesome,
    'nightlight_round': Icons.nightlight_round,
    'battery_saver': Icons.battery_saver,
    'waving_hand': Icons.waving_hand,
    'theaters': Icons.theaters,
    'power': Icons.power_settings_new,
    'shield': Icons.shield_outlined,
    'movie': Icons.movie_filter,
    'sun': Icons.wb_sunny_outlined,
    'work': Icons.work_outline,
  };

  static IconData fromKey(String key, {bool scene = false}) {
    final Map<String, IconData> source = scene ? _sceneIcons : _roomIcons;
    return source[key] ?? (scene ? Icons.auto_awesome : Icons.room_outlined);
  }

  /// Icon key options offered in the room editor.
  static List<String> get roomKeys => _roomIcons.keys.toList();

  /// Icon key options offered in the scene editor.
  static List<String> get sceneKeys => _sceneIcons.keys.toList();
}
