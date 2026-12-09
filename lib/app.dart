import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'features/settings/presentation/providers/settings_provider.dart';
import 'features/smart_control/presentation/screens/home_shell_screen.dart';

/// Root widget: theming + navigation shell.
class HomeCoreApp extends ConsumerWidget {
  const HomeCoreApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeMode themeMode = ref.watch(settingsProvider);

    return MaterialApp(
      title: 'HomeCore',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      home: const HomeShellScreen(),
    );
  }
}
