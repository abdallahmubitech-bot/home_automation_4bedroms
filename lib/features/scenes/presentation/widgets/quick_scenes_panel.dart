import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/haptics.dart';
import '../../../smart_control/domain/entities/scene.dart';
import '../../../smart_control/domain/entities/room_icons.dart';
import '../../../smart_control/domain/usecases/activate_scene_usecase.dart';
import '../../../smart_control/presentation/providers/building_provider.dart';
import '../../../smart_control/presentation/providers/device_control_provider.dart';

/// Compact scene launcher for the tablet/desktop sidebar.
class QuickScenesPanel extends ConsumerWidget {
  const QuickScenesPanel({
    super.key,
    this.onOpenAll,
    this.maxScenes = 4,
  });

  final VoidCallback? onOpenAll;
  final int maxScenes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TextTheme text = Theme.of(context).textTheme;
    final BuildingState building = ref.watch(buildingProvider);
    final List<Scene> scenes =
        building.scenes.take(maxScenes).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
          child: Text('QUICK SCENES', style: text.labelSmall),
        ),
        if (scenes.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text('No scenes yet', style: text.bodySmall),
          )
        else
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: <Widget>[
                for (final Scene scene in scenes) ...<Widget>[
                  _SceneButton(
                    scene: scene,
                    onTap: () => _activate(context, ref, scene),
                  ),
                  const SizedBox(height: 6),
                ],
              ],
            ),
          ),
        if (onOpenAll != null)
          TextButton.icon(
            onPressed: onOpenAll,
            icon: const Icon(Icons.auto_awesome, size: 17),
            label: const Text('All scenes'),
          ),
      ],
    );
  }

  Future<void> _activate(
    BuildContext context,
    WidgetRef ref,
    Scene scene,
  ) async {
    Haptics.light();
    final ActivateSceneOutcome? outcome =
        await ref.read(deviceControlProvider.notifier).activateScene(scene);
    if (!context.mounted) return;

    if (outcome == null) {
      showAppSnack(context, 'No devices to control yet', error: true);
      return;
    }
    if (outcome.allSucceeded) {
      showAppSnack(context, '${scene.name} activated');
    } else {
      showAppSnack(
        context,
        '${scene.name}: ${outcome.batch.failureCount} device(s) unreachable',
        error: true,
      );
    }
  }
}

class _SceneButton extends StatelessWidget {
  const _SceneButton({required this.scene, required this.onTap});

  final Scene scene;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Theme.of(context).colorScheme.outline),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: AppColors.amberSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  RoomIcons.fromKey(scene.iconKey, scene: true),
                  size: 18,
                  color: AppColors.amber,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  scene.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelLarge,
                ),
              ),
              Icon(
                Icons.play_arrow_rounded,
                size: 20,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
