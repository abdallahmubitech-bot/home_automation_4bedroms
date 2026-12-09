import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/haptics.dart';
import '../../../smart_control/domain/entities/device.dart';
import '../../../smart_control/domain/entities/room.dart';
import '../../../smart_control/domain/entities/room_icons.dart';
import '../../../smart_control/presentation/providers/building_provider.dart';
import '../../../smart_control/presentation/screens/device_editor_sheet.dart';
import '../../../smart_control/presentation/screens/room_editor_sheet.dart';

/// Rooms & devices management entry points (CRUD).
class BuildingManagerCard extends ConsumerWidget {
  const BuildingManagerCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BuildingState building = ref.watch(buildingProvider);
    final TextTheme text = Theme.of(context).textTheme;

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
              const Icon(Icons.home_work_outlined, color: AppColors.amber),
              const SizedBox(width: 10),
              Expanded(child: Text('Building', style: text.titleMedium)),
              _MiniButton(
                icon: Icons.meeting_room_outlined,
                label: 'Room',
                onTap: () {
                  Haptics.light();
                  showRoomEditorSheet(context);
                },
              ),
              const SizedBox(width: 8),
              _MiniButton(
                icon: Icons.add,
                label: 'Device',
                onTap: () {
                  Haptics.light();
                  showDeviceEditorSheet(context);
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${building.rooms.length} rooms • ${building.devices.length} '
            'devices — tap any row to rename, reassign channels/IPs '
            'or delete.',
            style: text.bodySmall,
          ),
          const SizedBox(height: 8),

          // ------------------------------------------------- rooms ----
          Text('ROOMS', style: text.labelSmall),
          const SizedBox(height: 6),
          if (building.rooms.isEmpty)
            Text('No rooms yet.', style: text.bodySmall)
          else
            for (final Room room in building.rooms)
              _RowTile(
                icon: RoomIcons.fromKey(room.iconKey),
                title: room.name,
                subtitle:
                    '${building.devices.where((Device d) => d.roomId == room.id).length} devices',
                onTap: () {
                  Haptics.light();
                  showRoomEditorSheet(context, room: room);
                },
              ),

          const SizedBox(height: 14),

          // ---------------------------------------------- devices ----
          Text('DEVICES', style: text.labelSmall),
          const SizedBox(height: 6),
          if (building.devices.isEmpty)
            Text('No devices yet.', style: text.bodySmall)
          else
            for (final Device device in building.devices)
              _RowTile(
                icon:
                    device.isBulb ? Icons.lightbulb_outline : Icons.power,
                accent: device.isBulb ? AppColors.amber : AppColors.cyan,
                title: device.name,
                subtitle:
                    '${building.roomById(device.roomId)?.name ?? '—'} • '
                    'ch ${device.relayChannel} • ${device.espNodeIp}',
                trailing: Icon(
                  device.isOn ? Icons.toggle_on : Icons.toggle_off,
                  color: device.isOn ? AppColors.amber : null,
                  size: 26,
                ),
                onTap: () {
                  Haptics.light();
                  showDeviceEditorSheet(context, device: device);
                },
              ),
        ],
      ),
    );
  }
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.amberSoft,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.amberFaint),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 15, color: AppColors.amber),
            const SizedBox(width: 5),
            Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: AppColors.amber),
            ),
          ],
        ),
      ),
    );
  }
}

class _RowTile extends StatelessWidget {
  const _RowTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.accent,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? accent;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Theme.of(context).colorScheme.outline),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 19, color: accent),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelSmall,
                  ),
                ],
              ),
            ),
            trailing ?? const Icon(Icons.chevron_right, size: 20),
          ],
        ),
      ),
    );
  }
}
