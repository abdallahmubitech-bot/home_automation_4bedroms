import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/haptics.dart';
import '../../../scenes/presentation/screens/scenes_screen.dart';
import '../../../scenes/presentation/widgets/quick_scenes_panel.dart';
import '../../../sensors/presentation/screens/sensors_screen.dart';
import '../../../settings/presentation/screens/settings_screen.dart';
import '../providers/building_provider.dart';
import '../providers/device_control_provider.dart';
import '../providers/selection_provider.dart';
import '../widgets/master_away_button.dart';
import '../widgets/room_selector.dart';
import 'home_dashboard_screen.dart';

/// Future-ready navigation shell:
///
/// * **Mobile portrait** → bottom [NavigationBar]
/// * **Tablet / landscape (≥840px)** → [NavigationRail] + split view
///   (rooms & quick scenes sidebar | device grid)
class HomeShellScreen extends ConsumerStatefulWidget {
  const HomeShellScreen({super.key});

  @override
  ConsumerState<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends ConsumerState<HomeShellScreen> {
  int _index = 0;
  bool _loadStarted = false;
  bool _initialSyncDone = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_loadStarted || !mounted) return;
      _loadStarted = true;
      ref.read(buildingProvider.notifier).load();
    });
  }

  void _goToTab(int index) {
    Haptics.selection();
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    // Kick off the first hardware sync right after the profile loads.
    ref.listen<BuildingState>(buildingProvider, (BuildingState? previous,
        BuildingState next) {
      if (previous?.isLoading == true &&
          !next.isLoading &&
          next.loadError == null &&
          !_initialSyncDone) {
        _initialSyncDone = true;
        Future.microtask(
          () => ref.read(deviceControlProvider.notifier).syncNow(),
        );
      }
    });

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >= 840;
        return Scaffold(
          body: SafeArea(
            child: wide
                ? _buildWide(constraints)
                : _buildCompactBody(),
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: _index,
                  onDestinationSelected: _goToTab,
                  destinations: _destinations(),
                ),
        );
      },
    );
  }

  List<NavigationDestination> _destinations() => const <NavigationDestination>[
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.auto_awesome_outlined),
          selectedIcon: Icon(Icons.auto_awesome),
          label: 'Scenes',
        ),
        NavigationDestination(
          icon: Icon(Icons.sensors_outlined),
          selectedIcon: Icon(Icons.sensors),
          label: 'Security',
        ),
        NavigationDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings),
          label: 'Settings',
        ),
      ];

  List<NavigationRailDestination> _railDestinations() =>
      const <NavigationRailDestination>[
        NavigationRailDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: Text('Home'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.auto_awesome_outlined),
          selectedIcon: Icon(Icons.auto_awesome),
          label: Text('Scenes'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.sensors_outlined),
          selectedIcon: Icon(Icons.sensors),
          label: Text('Security'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings),
          label: Text('Settings'),
        ),
      ];

  /// Mobile / narrow layout — bottom navigation.
  Widget _buildCompactBody() => IndexedStack(
        index: _index,
        children: <Widget>[
          const HomeDashboardScreen(),
          const ScenesScreen(),
          const SecuritySensorsScreen(),
          const SettingsScreen(),
        ],
      );

  /// Tablet / desktop layout — rail + split view.
  Widget _buildWide(BoxConstraints constraints) {
    final bool extended = constraints.maxWidth >= 1120;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        NavigationRail(
          selectedIndex: _index,
          onDestinationSelected: _goToTab,
          extended: extended,
          leading: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Center(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: AppColors.amber, width: 1.2),
                ),
                child: const Icon(Icons.lightbulb, color: AppColors.amber),
              ),
            ),
          ),
          destinations: _railDestinations(),
        ),
        const VerticalDivider(width: 1, thickness: 1),
        Expanded(
          child: IndexedStack(
            index: _index,
            children: <Widget>[
              _buildHomeSplitView(),
              const ScenesScreen(),
              const SecuritySensorsScreen(),
              const SettingsScreen(),
            ],
          ),
        ),
      ],
    );
  }

  /// Home tab in wide mode: sidebar (away + rooms + quick scenes) and the
  /// multi-column device grid on the right.
  Widget _buildHomeSplitView() {
    final BuildingState building = ref.watch(buildingProvider);
    final String? selectedRoomId = ref.watch(selectedRoomIdProvider);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // ------------------------------------------------- sidebar ----
        Container(
          width: 300,
          color: Theme.of(context).colorScheme.surface,
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(
                    'HomeCore',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(color: AppColors.amber),
                  ),
                  const Spacer(),
                  const Icon(Icons.wifi, size: 16, color: AppColors.cyan),
                ],
              ),
              const SizedBox(height: 14),
              const MasterAwayButton(expanded: true),
              const SizedBox(height: 14),
              SizedBox(
                height: 302,
                child: RoomSelector(
                  rooms: building.rooms,
                  selectedRoomId: selectedRoomId,
                  deviceCountFor: (String? roomId) =>
                      building.devicesForRoom(roomId).length,
                  activeCountFor: (String? roomId) => building
                      .devicesForRoom(roomId)
                      .where((device) => device.isOn)
                      .length,
                  onSelected: (String? roomId) => ref
                      .read(selectedRoomIdProvider.notifier)
                      .state = roomId,
                ),
              ),
              const SizedBox(height: 8),
              const Divider(height: 1),
              Expanded(
                child: QuickScenesPanel(
                  onOpenAll: () => _goToTab(1),
                ),
              ),
            ],
          ),
        ),
        const VerticalDivider(width: 1, thickness: 1),

        // ------------------------------------------------ content ----
        Expanded(
          child: HomeDashboardScreen(
            showRoomPills: false,
            splitView: true,
          ),
        ),
      ],
    );
  }
}
