import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../smart_control/data/datasources/local_storage_datasource.dart';
import '../../../smart_control/presentation/providers/di_providers.dart';

/// App-wide preferences (theme mode today — ready for more flags).
class SettingsNotifier extends StateNotifier<ThemeMode> {
  SettingsNotifier(this._storage) : super(ThemeMode.system) {
    _load();
  }

  final LocalStorageDataSource _storage;

  Future<void> _load() async {
    final String? raw = _storage.readThemeMode();
    state = switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    await _storage.writeThemeMode(mode.name);
  }
}

final StateNotifierProvider<SettingsNotifier, ThemeMode> settingsProvider =
    StateNotifierProvider<SettingsNotifier, ThemeMode>(
  (ref) => SettingsNotifier(ref.watch(localStorageDataSourceProvider)),
);

/// Accent color helper for a device type in the current theme.
Color accentForDevice(bool isBulb) =>
    isBulb ? AppColors.amber : AppColors.cyan;
