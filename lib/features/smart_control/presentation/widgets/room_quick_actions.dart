import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/haptics.dart';
import '../../domain/entities/device.dart';
import '../../domain/entities/room.dart';
import '../../domain/usecases/set_devices_state_usecase.dart';
import '../providers/device_control_provider.dart';

/// Per-room quick actions: `All Lights Off` / `All Sockets Off`.
class RoomQuickActions extends ConsumerWidget {
  const RoomQuickActions({
    super.key,
    required this.room,
    required this.devices,
  });

  final Room room;
  final List<Device> devices;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Device> lights =
        devices.where((Device d) => d.isBulb).toList();
    final List<Device> sockets =
        devices.where((Device d) => d.isSocket).toList();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        _ActionChip(
          icon: Icons.lightbulb_outline,
          label: 'All Lights Off (${lights.length})',
          enabled: lights.isNotEmpty,
          onPressed: () => _run(
            context,
            ref,
            devices: lights,
            successMessage: 'All lights off in ${room.name}',
          ),
        ),
        _ActionChip(
          icon: Icons.power_settings_new,
          label: 'All Sockets Off (${sockets.length})',
          enabled: sockets.isNotEmpty,
          onPressed: () => _run(
            context,
            ref,
            devices: sockets,
            successMessage: 'All sockets off in ${room.name}',
          ),
        ),
      ],
    );
  }

  Future<void> _run(
    BuildContext context,
    WidgetRef ref, {
    required List<Device> devices,
    required String successMessage,
  }) async {
    Haptics.light();
    final BatchOutcome outcome =
        await ref.read(deviceControlProvider.notifier).setDevicesState(
              devices,
              false,
            );
    if (!context.mounted) return;
    if (outcome.allSucceeded) {
      showAppSnack(context, successMessage);
    } else {
      showAppSnack(
        context,
        '${outcome.failureCount} device(s) unreachable — changes rolled back',
        error: true,
      );
    }
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Theme.of(context).colorScheme.outline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 16, color: AppColors.amber),
              const SizedBox(width: 6),
              Text(label, style: text.labelSmall),
            ],
          ),
        ),
      ),
    );
  }
}
