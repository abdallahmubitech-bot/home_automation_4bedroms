import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/time_format.dart';

/// Dashboard header: time-based greeting, live active-device summary and
/// a last-synced chip.
class GreetingHeader extends StatelessWidget {
  const GreetingHeader({
    super.key,
    required this.summary,
    required this.lightsOn,
    required this.socketsOn,
    this.lastSyncAt,
    this.isSyncing = false,
    this.syncError,
    this.onRefresh,
    this.trailing,
  });

  final String summary;
  final int lightsOn;
  final int socketsOn;
  final DateTime? lastSyncAt;
  final bool isSyncing;
  final String? syncError;
  final VoidCallback? onRefresh;

  /// Trailing controls (refresh / away mode on compact layouts).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String greeting = TimeFormat.greeting();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(greeting, style: text.bodySmall),
                const SizedBox(height: 4),
                Text(
                  'HomeCore',
                  style: text.headlineMedium?.copyWith(
                    color: AppColors.amber,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    // Live summary chip.
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.bolt,
                            size: 14,
                            color: AppColors.amber,
                          ),
                          const SizedBox(width: 6),
                          Text(summary, style: text.labelSmall),
                        ],
                      ),
                    ),
                    // Sync chip.
                    _SyncChip(
                      lastSyncAt: lastSyncAt,
                      isSyncing: isSyncing,
                      error: syncError,
                      onRefresh: onRefresh,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (trailing != null) ...<Widget>[const SizedBox(width: 12), trailing!],
        ],
      ),
    );
  }
}

class _SyncChip extends StatelessWidget {
  const _SyncChip({
    required this.lastSyncAt,
    required this.isSyncing,
    required this.error,
    required this.onRefresh,
  });

  final DateTime? lastSyncAt;
  final bool isSyncing;
  final String? error;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool hasError = error != null;

    return InkWell(
      onTap: onRefresh,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: hasError
              ? AppColors.dangerSoft
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: hasError
                ? AppColors.danger
                : Theme.of(context).colorScheme.outline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (isSyncing)
              const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(strokeWidth: 1.6),
              )
            else
              Icon(
                hasError ? Icons.cloud_off : Icons.sync,
                size: 13,
                color: hasError ? AppColors.danger : AppColors.cyan,
              ),
            const SizedBox(width: 6),
            Text(
              isSyncing
                  ? 'Syncing…'
                  : (hasError
                      ? 'Sync issue'
                      : 'Synced ${TimeFormat.since(lastSyncAt)}'),
              style: text.labelSmall?.copyWith(
                color: hasError ? AppColors.danger : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
