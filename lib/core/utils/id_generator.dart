import 'dart:math';

/// Generates stable, human-friendly identifiers for rooms, devices and
/// scenes (e.g. `dev_8f3ka2m1`).
///
/// Kept dependency-free on purpose — the seed profile uses readable
/// slug ids (`room-parlour`) while user-created entities get random ones.
class IdGenerator {
  IdGenerator._();

  static const String _alphabet =
      'abcdefghijklmnopqrstuvwxyz0123456789';
  static final Random _random = Random();

  static String newId(String prefix) {
    final StringBuffer buffer = StringBuffer(prefix)..write('_');
    for (int i = 0; i < 8; i++) {
      buffer.write(_alphabet[_random.nextInt(_alphabet.length)]);
    }
    return buffer.toString();
  }

  static String roomId() => newId('room');

  static String deviceId() => newId('dev');

  static String sceneId() => newId('scene');
}
