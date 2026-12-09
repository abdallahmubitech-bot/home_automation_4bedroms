import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homecore/app.dart';
import 'package:homecore/core/errors/result.dart';
import 'package:homecore/features/smart_control/domain/repositories/device_control_repository.dart';
import 'package:homecore/features/smart_control/presentation/providers/di_providers.dart';
import 'package:homecore/features/smart_control/presentation/screens/home_shell_screen.dart';
import 'package:homecore/core/widgets/glow_switch.dart';
import 'package:homecore/features/smart_control/presentation/widgets/device_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepository implements DeviceControlRepository {
  @override
  Future<Result<void>> setRelay({
    required String espNodeIp,
    required int relayChannel,
    required bool state,
  }) async {
    return const Result<void>.ok(null);
  }

  @override
  Future<Result<NodeRelayStates>> fetchRelayStates({
    required String espNodeIp,
  }) async {
    return Result<NodeRelayStates>.ok(
      NodeRelayStates(
        espNodeIp: espNodeIp,
        channelStates: const <int, bool>{},
        fetchedAt: DateTime.now(),
      ),
    );
  }
}

Future<void> _pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final SharedPreferences prefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        sharedPreferencesProvider.overrideWithValue(prefs),
        autoSyncIntervalProvider.overrideWithValue(Duration.zero),
        deviceControlRepositoryProvider.overrideWithValue(_FakeRepository()),
      ],
      child: const HomeCoreApp(),
    ),
  );

  // Frame 1: shell schedules the profile load.
  await tester.pump();
  // Frame 2: load + initial sync microtasks settle.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('renders the shell and default building profile',
      (WidgetTester tester) async {
    await _pumpApp(tester);

    expect(find.byType(HomeShellScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('HomeCore'), findsWidgets);
    // All tabs stay mounted inside the IndexedStack, so match loosely.
    expect(find.text('Main Chandelier Bulb'), findsWidgets);
    expect(find.text('Parlour'), findsWidgets);
    expect(find.text('All'), findsOneWidget);
  });

  testWidgets('tapping a device tile toggles it optimistically',
      (WidgetTester tester) async {
    await _pumpApp(tester);

    // Scope to the dashboard tile (the Settings tab lists the same name).
    final Finder tile = find.ancestor(
      of: find.text('Main Chandelier Bulb'),
      matching: find.byType(DeviceTile),
    );
    expect(tile, findsOneWidget);
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pump();

    final Finder switches = find.byType(GlowSwitch);
    expect(switches, findsWidgets);

    // The first switch belongs to the chandelier tile and must now read
    // ON after the optimistic update.
    final GlowSwitch chandelierSwitch =
        tester.widget<GlowSwitch>(switches.first);
    expect(chandelierSwitch.value, isTrue);
  });

  testWidgets('bottom navigation switches tabs', (WidgetTester tester) async {
    await _pumpApp(tester);

    final Finder navBar = find.byType(NavigationBar);
    await tester.tap(
      find.descendant(of: navBar, matching: find.text('Scenes')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('One tap to reshape the whole building.'),
        findsOneWidget);
  });
}
