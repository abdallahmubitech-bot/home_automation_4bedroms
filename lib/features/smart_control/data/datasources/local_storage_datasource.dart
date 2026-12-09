import 'package:shared_preferences/shared_preferences.dart';

/// Raw key-value persistence on top of `shared_preferences`.
///
/// Everything is stored as JSON strings under versioned keys so future
/// migrations can read old payloads.
class LocalStorageDataSource {
  LocalStorageDataSource(this._prefs);

  static const String profileKey = 'homecore.profile.v1';
  static const String themeModeKey = 'homecore.themeMode.v1';

  final SharedPreferences _prefs;

  String? readString(String key) => _prefs.getString(key);

  Future<bool> writeString(String key, String value) =>
      _prefs.setString(key, value);

  Future<bool> remove(String key) => _prefs.remove(key);

  /// Stored `ThemeMode` name (`system` / `light` / `dark`), if any.
  String? readThemeMode() => _prefs.getString(themeModeKey);

  Future<bool> writeThemeMode(String mode) =>
      _prefs.setString(themeModeKey, mode);
}
