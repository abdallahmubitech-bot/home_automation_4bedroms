/// Small time helpers for the greeting header and sync labels.
class TimeFormat {
  TimeFormat._();

  /// Localised-ish greeting based on the hour of day.
  static String greeting([DateTime? now]) {
    final DateTime time = now ?? DateTime.now();
    if (time.hour < 12) return 'Good morning';
    if (time.hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  /// `14:05` style clock string (device locale independent).
  static String clock(DateTime time) {
    final String hour = time.hour.toString().padLeft(2, '0');
    final String minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  /// Short relative label for the last-sync chip, e.g. `just now`,
  /// `2m ago`, `1h ago`.
  static String since(DateTime? time, {DateTime? now}) {
    if (time == null) return 'never';
    final DateTime reference = now ?? DateTime.now();
    final Duration diff = reference.difference(time);
    if (diff.inSeconds < 15) return 'just now';
    if (diff.inMinutes < 1) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}
