import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glow_card.dart';
import '../../../../core/widgets/glow_switch.dart';
import '../../domain/entities/device.dart';
import '../../domain/entities/room.dart';

/// Interactive device tile: amber glow for bulbs, cyan glow for sockets.
class DeviceTile extends StatelessWidget {
  const DeviceTile({
    super.key,
    required this.device,
    required this.room,
    required this.pending,
    required this.onToggle,
    this.onEdit,
    this.showRoomLabel = false,
  });

  final Device device;
  final Room? room;
  final bool pending;
  final VoidCallback onToggle;
  final VoidCallback? onEdit;
  final bool showRoomLabel;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool isBulb = device.isBulb;
    final Color accent = isBulb ? AppColors.amber : AppColors.cyan;
    final Color glow = isBulb ? AppColors.amberGlow : AppColors.cyanGlow;
    final Color soft = isBulb ? AppColors.amberSoft : AppColors.cyanSoft;

    final bool active = device.isOn && device.isOnline;

    final String meta = <String>[
      if (showRoomLabel && room != null) room!.name,
      'Ch ${device.relayChannel}',
      if (device.wattageRating != null)
        '${device.wattageRating!.round()} W',
    ].join(' • ');

    return Opacity(
      opacity: device.isOnline ? 1 : 0.55,
      child: GlowCard(
        onTap: pending ? null : onToggle,
        onLongPress: onEdit,
        padding: const EdgeInsets.all(14),
        glowColor: active ? glow : null,
        borderColor: active ? accent : null,
        backgroundColor: Theme.of(context).colorScheme.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                // Icon badge.
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: active ? soft : AppColors.softFor(DeviceAccent.neutral),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    isBulb ? Icons.lightbulb : Icons.power,
                    color: active ? accent : AppColors.textOnDarkSecondary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        device.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                // Status chip.
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: device.isOnline
                        ? (active ? soft : AppColors.softFor(DeviceAccent.neutral))
                        : AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: device.isOnline
                              ? (active ? accent : AppColors.textOnDarkSecondary)
                              : AppColors.danger,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        !device.isOnline
                            ? 'Offline'
                            : (device.isOn ? 'On' : 'Off'),
                        style: text.labelSmall?.copyWith(
                          color: device.isOnline
                              ? (active ? accent : null)
                              : AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ),
                if (pending)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  GlowSwitch(
                    value: device.isOn,
                    accent: accent,
                    trackOnColor:
                        isBulb ? AppColors.amberTrack : AppColors.cyanTrack,
                    onChanged: (_) => onToggle(),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
