import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/haptics.dart';
import '../../domain/entities/room.dart';
import '../../domain/entities/room_icons.dart';

/// Vertical room list used in the tablet/desktop sidebar.
class RoomSelector extends StatelessWidget {
  const RoomSelector({
    super.key,
    required this.rooms,
    required this.selectedRoomId,
    required this.deviceCountFor,
    required this.activeCountFor,
    required this.onSelected,
  });

  final List<Room> rooms;
  final String? selectedRoomId;
  final int Function(String? roomId) deviceCountFor;
  final int Function(String? roomId) activeCountFor;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
          child: Text('ROOMS', style: text.labelSmall),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            children: <Widget>[
              _RoomTile(
                icon: Icons.home_outlined,
                title: 'All Rooms',
                subtitle:
                    '${deviceCountFor(null)} devices • ${activeCountFor(null)} active',
                selected: selectedRoomId == null,
                activeCount: activeCountFor(null),
                onTap: () {
                  Haptics.selection();
                  onSelected(null);
                },
              ),
              const SizedBox(height: 6),
              for (final Room room in rooms) ...<Widget>[
                _RoomTile(
                  icon: RoomIcons.fromKey(room.iconKey),
                  title: room.name,
                  subtitle:
                      '${deviceCountFor(room.id)} devices • ${activeCountFor(room.id)} active',
                  selected: selectedRoomId == room.id,
                  activeCount: activeCountFor(room.id),
                  onTap: () {
                    Haptics.selection();
                    onSelected(room.id);
                  },
                ),
                const SizedBox(height: 6),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _RoomTile extends StatelessWidget {
  const _RoomTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.activeCount,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final int activeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: selected ? AppColors.amberSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? AppColors.amber : Colors.transparent,
          width: 1.1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: <Widget>[
                Icon(
                  icon,
                  size: 21,
                  color: selected ? AppColors.amber : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelLarge?.copyWith(
                          color: selected ? AppColors.amber : null,
                        ),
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
                if (activeCount > 0)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.amber,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
