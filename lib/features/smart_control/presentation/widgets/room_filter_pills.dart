import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/haptics.dart';
import '../../domain/entities/room.dart';

/// Horizontally scrollable room filter pills for the mobile dashboard
/// (`All`, `Parlour`, `Master Bed`, `Bed 2`, …).
class RoomFilterPills extends StatelessWidget {
  const RoomFilterPills({
    super.key,
    required this.rooms,
    required this.selectedRoomId,
    required this.onSelected,
  });

  final List<Room> rooms;

  /// `null` == All rooms.
  final String? selectedRoomId;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: <Widget>[
          _Pill(
            label: 'All',
            selected: selectedRoomId == null,
            onTap: () {
              Haptics.selection();
              onSelected(null);
            },
          ),
          const SizedBox(width: 8),
          for (final Room room in rooms) ...<Widget>[
            _Pill(
              label: _shortName(room.name),
              selected: selectedRoomId == room.id,
              onTap: () {
                Haptics.selection();
                onSelected(room.id);
              },
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  /// `Master Bedroom` → `Master Bed` (keeps pills compact).
  static String _shortName(String name) {
    if (name == 'Master Bedroom') return 'Master Bed';
    if (name.startsWith('Bedroom ')) return 'Bed ${name.substring(8)}';
    return name;
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? AppColors.amberSoft : Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: selected
                    ? AppColors.amber
                    : Theme.of(context).colorScheme.outline,
                width: 1.2,
              ),
              boxShadow: selected
                  ? const <BoxShadow>[
                      BoxShadow(
                        color: AppColors.amberFaint,
                        blurRadius: 14,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: Text(
              label,
              style: text.labelMedium?.copyWith(
                color: selected ? AppColors.amber : null,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
