import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/haptics.dart';
import '../../../smart_control/domain/entities/scene.dart';
import '../../../smart_control/presentation/providers/building_provider.dart';
import '../widgets/scene_card.dart';
import '../widgets/scene_editor_sheet.dart';

/// Scenes tab — activate smart scenes or create new ones.
class ScenesScreen extends ConsumerWidget {
  const ScenesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BuildingState building = ref.watch(buildingProvider);
    final TextTheme text = Theme.of(context).textTheme;

    if (building.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return CustomScrollView(
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Scenes', style: text.headlineSmall),
                      const SizedBox(height: 4),
                      Text(
                        'One tap to reshape the whole building.',
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => showSceneEditorSheet(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('New'),
                ),
              ],
            ),
          ),
        ),
        if (building.scenes.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 32, 16, 24),
              child: EmptyState(
                icon: Icons.auto_awesome,
                accent: AppColors.amber,
                title: 'No scenes yet',
                message:
                    'Create a scene to switch several devices in one tap — '
                    'like a nightly routine or an inverter saver mode.',
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 460,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 1.75,
              ),
              delegate: SliverChildBuilderDelegate(
                (BuildContext context, int index) {
                  final Scene scene = building.scenes[index];
                  return SceneCard(
                    scene: scene,
                    onEdit: () => showSceneEditorSheet(
                      context,
                      scene: scene,
                    ),
                    onDelete: () => _delete(context, ref, scene),
                  );
                },
                childCount: building.scenes.length,
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Scene scene,
  ) async {
    Haptics.medium();
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Delete ${scene.name}?',
      message: 'The scene and its ${scene.actionCount} actions will be '
          'removed. Devices are not affected.',
      confirmLabel: 'Delete',
      destructive: true,
      icon: Icons.delete_outline,
    );
    if (!confirmed || !context.mounted) return;

    ref.read(buildingProvider.notifier).deleteScene(scene.id);
    showAppSnack(context, 'Scene deleted');
  }
}
