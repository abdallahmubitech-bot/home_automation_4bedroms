import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/glow_card.dart';
import '../../../../core/widgets/haptics.dart';
import '../../../smart_control/domain/entities/room_icons.dart';
import '../../../smart_control/domain/entities/scene.dart';
import '../../../smart_control/domain/usecases/activate_scene_usecase.dart';
import '../../../smart_control/presentation/providers/building_provider.dart';
import '../../../smart_control/presentation/providers/device_control_provider.dart';

/// Scene card with activate / edit / delete affordances.
class SceneCard extends ConsumerWidget {
  const SceneCard({
    super.key,
    required this.scene,
    this.onEdit,
    this.onDelete,
  });

  final Scene scene;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TextTheme text = Theme.of(context).textTheme;
    final BuildingState building = ref.watch(buildingProvider);
    final ControlState control = ref.watch(deviceControlProvider);
    final int applicable =
        scene.applicableCount(building.devices.map((d) => d.id));
    final bool busy = building.devices
        .any((d) => scene.deviceActions.containsKey(d.id) && control.isPending(d.id));

    return GlowCard(
      padding: const EdgeInsets.all(18),
      onTap: busy ? null : () => _activate(context, ref),
      glowColor: null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: AppColors.amberSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  RoomIcons.fromKey(scene.iconKey, scene: true),
                  color: AppColors.amber,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            scene.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleMedium,
                          ),
                        ),
                        if (scene.isBuiltIn) ...<Widget>[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.cyanFaint,
                              borderRadius: BorderRadius.circular(8),
                              border:
                                  Border.all(color: AppColors.cyanSoft),
                            ),
                            child: Text(
                              'BUILT-IN',
                              style: text.labelSmall?.copyWith(
                                fontSize: 9,
                                color: AppColors.cyan,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      scene.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              if (onEdit != null || onDelete != null)
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.more_vert, size: 20),
                  onSelected: (String action) {
                    Haptics.selection();
                    if (action == 'edit') onEdit?.call();
                    if (action == 'delete') onDelete?.call();
                  },
                  itemBuilder: (BuildContext context) =>
                      <PopupMenuEntry<String>>[
                    if (onEdit != null)
                      const PopupMenuItem<String>(
                        value: 'edit',
                        child: Row(
                          children: <Widget>[
                            Icon(Icons.edit_outlined, size: 18),
                            SizedBox(width: 10),
                            Text('Edit scene'),
                          ],
                        ),
                      ),
                    if (onDelete != null)
                      const PopupMenuItem<String>(
                        value: 'delete',
                        child: Row(
                          children: <Widget>[
                            Icon(Icons.delete_outline,
                                size: 18, color: AppColors.danger),
                            SizedBox(width: 10),
                            Text('Delete',
                                style: TextStyle(color: AppColors.danger)),
                          ],
                        ),
                      ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: Theme.of(context).colorScheme.outline),
                  ),
                  child: Text(
                    '$applicable of ${scene.actionCount} actions ready',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelSmall,
                  ),
                ),
              ),
              if (busy)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.amberSoft,
                    foregroundColor: AppColors.amber,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  onPressed: () => _activate(context, ref),
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: const Text('Activate'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _activate(BuildContext context, WidgetRef ref) async {
    Haptics.light();
    final ActivateSceneOutcome? outcome =
        await ref.read(deviceControlProvider.notifier).activateScene(scene);
    if (!context.mounted) return;

    if (outcome == null) {
      showAppSnack(context, 'No devices to control yet', error: true);
    } else if (outcome.allSucceeded) {
      showAppSnack(
        context,
        '${scene.name} activated • ${outcome.appliedCount} devices',
      );
    } else {
      showAppSnack(
        context,
        '${outcome.batch.failureCount} device(s) unreachable — '
        'those were rolled back',
        error: true,
      );
    }
  }
}
