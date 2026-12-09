import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../domain/entities/device.dart';
import '../../domain/entities/room.dart';
import '../providers/building_provider.dart';
import '../providers/device_control_provider.dart';
import '../providers/selection_provider.dart';
import '../widgets/device_tile.dart';
import '../widgets/greeting_header.dart';
import '../widgets/master_away_button.dart';
import '../widgets/room_filter_pills.dart';
import '../widgets/room_quick_actions.dart';
import 'device_editor_sheet.dart';
import 'room_editor_sheet.dart';

/// The Home tab: greeting header, room filter pills and the responsive
/// device grid. On tablet/desktop it is embedded as the right pane of a
/// split view (see `HomeShellScreen`).
class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({
    super.key,
    this.showRoomPills = true,
    this.splitView = false,
  });

  /// Hide the horizontal pills when the sidebar already lists rooms.
  final bool showRoomPills;

  /// True when rendered as the right pane of the tablet split view.
  final bool splitView;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BuildingState building = ref.watch(buildingProvider);
    final ControlState control = ref.watch(deviceControlProvider);
    final String? selectedRoomId = ref.watch(selectedRoomIdProvider);

    if (building.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (building.loadError != null && building.devices.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: EmptyState(
            icon: Icons.error_outline,
            accent: AppColors.danger,
            title: 'Could not load your home',
            message: building.loadError!,
            action: FilledButton(
              onPressed: () =>
                  ref.read(buildingProvider.notifier).reload(),
              child: const Text('Retry'),
            ),
          ),
        ),
      );
    }

    final Room? selectedRoom =
        selectedRoomId == null ? null : building.roomById(selectedRoomId);
    final List<Device> visible = building.devicesForRoom(selectedRoomId);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // 2 columns on phones, 3 on medium widths, 4 on wide panes.
        final int columns = constraints.maxWidth < 560
            ? 2
            : (constraints.maxWidth < 980 ? 3 : 4);

        return RefreshIndicator(
      onRefresh: () =>
          ref.read(deviceControlProvider.notifier).syncNow(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: <Widget>[
          // -------------------------------------------------- header ----
          SliverToBoxAdapter(
            child: GreetingHeader(
              summary: building.statusSummary,
              lightsOn: building.lightsOn,
              socketsOn: building.socketsOn,
              lastSyncAt: control.lastSyncAt,
              isSyncing: control.isSyncing,
              syncError: control.lastError,
              onRefresh: () =>
                  ref.read(deviceControlProvider.notifier).syncNow(),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  IconButton(
                    tooltip: 'Sync now',
                    onPressed: control.isSyncing
                        ? null
                        : () => ref
                            .read(deviceControlProvider.notifier)
                            .syncNow(),
                    icon: const Icon(Icons.sync),
                  ),
                  if (!splitView)
                    const MasterAwayButton(compact: true),
                ],
              ),
            ),
          ),

          // --------------------------------------------------- pills ----
          if (showRoomPills)
            SliverToBoxAdapter(
              child: RoomFilterPills(
                rooms: building.rooms,
                selectedRoomId: selectedRoomId,
                onSelected: (String? roomId) =>
                    ref.read(selectedRoomIdProvider.notifier).state = roomId,
              ),
            ),

          // ------------------------------------- selected room card ----
          if (selectedRoom != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: _SelectedRoomCard(
                  room: selectedRoom,
                  devices: visible,
                  onEditRoom: () =>
                      _openRoomEditor(context, selectedRoom),
                ),
              ),
            ),

          // ------------------------------------------- device grid -----
          if (visible.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                child: EmptyState(
                  icon: Icons.lightbulb_outline,
                  accent: AppColors.amber,
                  title: 'No devices here yet',
                  message: selectedRoom == null
                      ? 'Add your first bulb or socket from Settings › Building.'
                      : 'Add devices to ${selectedRoom.name} from Settings › Building.',
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.16,
                ),
                delegate: SliverChildBuilderDelegate(
                  (BuildContext context, int index) {
                    final Device device = visible[index];
                    return DeviceTile(
                      device: device,
                      room: building.roomById(device.roomId),
                      pending: control.isPending(device.id),
                      showRoomLabel: selectedRoomId == null,
                      onToggle: () => ref
                          .read(deviceControlProvider.notifier)
                          .toggleDevice(device),
                      onEdit: () => _openDeviceEditor(context, device),
                    );
                  },
                  childCount: visible.length,
                ),
              ),
            ),
        ],
          ),
        );
      },
    );
  }

  void _openDeviceEditor(BuildContext context, Device device) {
    showDeviceEditorSheet(context, device: device);
  }

  void _openRoomEditor(BuildContext context, Room room) {
    showRoomEditorSheet(context, room: room);
  }
}

class _SelectedRoomCard extends StatelessWidget {
  const _SelectedRoomCard({
    required this.room,
    required this.devices,
    required this.onEditRoom,
  });

  final Room room;
  final List<Device> devices;
  final VoidCallback onEditRoom;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final int lights = devices.where((Device d) => d.isBulb).length;
    final int sockets = devices.where((Device d) => d.isSocket).length;
    final int active = devices.where((Device d) => d.isOn).length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(room.name, style: text.titleMedium),
                    const SizedBox(height: 3),
                    Text(
                      '$lights lights • $sockets sockets • $active active',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit room',
                onPressed: onEditRoom,
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 12),
          RoomQuickActions(room: room, devices: devices),
        ],
      ),
    );
  }
}
