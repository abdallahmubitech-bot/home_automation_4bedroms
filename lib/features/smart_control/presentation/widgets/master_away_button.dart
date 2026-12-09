import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/haptics.dart';
import '../../domain/usecases/set_devices_state_usecase.dart';
import '../providers/building_provider.dart';
import '../providers/device_control_provider.dart';

/// Whole-building **Master Away Mode** with confirmation dialog —
/// switches every bulb and socket off across all ESP nodes.
class MasterAwayButton extends ConsumerWidget {
  const MasterAwayButton({
    super.key,
    this.expanded = false,
    this.compact = false,
  });

  /// Full-width variant for the tablet sidebar.
  final bool expanded;

  /// Icon-only variant for the mobile header.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (compact) {
      return Tooltip(
        message: 'Master Away Mode',
        child: IconButton.filled(
          style: IconButton.styleFrom(
            backgroundColor: AppColors.dangerSoft,
            foregroundColor: AppColors.danger,
          ),
          onPressed: () => _activate(context, ref),
          icon: const Icon(Icons.shield_outlined),
        ),
      );
    }

    final ButtonStyle style = FilledButton.styleFrom(
      backgroundColor: AppColors.dangerSoft,
      foregroundColor: AppColors.danger,
      side: const BorderSide(color: AppColors.danger, width: 1.2),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    );

    final Widget button = FilledButton.icon(
      style: style,
      onPressed: () => _activate(context, ref),
      icon: const Icon(Icons.shield_outlined, size: 20),
      label: Text(expanded ? 'Master Away Mode' : 'Away Mode'),
    );

    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }

  Future<void> _activate(BuildContext context, WidgetRef ref) async {
    Haptics.medium();

    final BuildingState building = ref.read(buildingProvider);
    if (building.devices.isEmpty) return;

    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Master Away Mode',
      message:
          'Turn off all ${building.lightsTotal} lights and '
          '${building.socketsTotal} sockets across the whole building?',
      confirmLabel: 'Switch Everything Off',
      icon: Icons.shield_outlined,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final BatchOutcome outcome =
        await ref.read(deviceControlProvider.notifier).setDevicesState(
              building.devices,
              false,
            );
    if (!context.mounted) return;

    if (outcome.allSucceeded) {
      showAppSnack(
        context,
        'Away mode armed — ${outcome.successCount} devices switched off',
      );
    } else {
      showAppSnack(
        context,
        '${outcome.failureCount} device(s) unreachable — those were rolled back',
        error: true,
      );
    }
  }
}
