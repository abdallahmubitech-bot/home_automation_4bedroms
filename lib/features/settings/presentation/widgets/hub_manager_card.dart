import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/haptics.dart';
import '../../../smart_control/presentation/providers/building_provider.dart';
import '../../../smart_control/presentation/providers/di_providers.dart';

/// **ESP32 Hub Manager** — lists every hub IP referenced by devices with
/// live connectivity tests and bulk IP reassignment.
class HubManagerCard extends ConsumerWidget {
  const HubManagerCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BuildingState building = ref.watch(buildingProvider);
    final TextTheme text = Theme.of(context).textTheme;

    final Map<String, int> hubs = <String, int>{};
    for (final device in building.devices) {
      hubs.update(
        device.espNodeIp,
        (int count) => count + 1,
        ifAbsent: () => 1,
      );
    }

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
              const Icon(Icons.router, color: AppColors.cyan),
              const SizedBox(width: 10),
              Expanded(child: Text('ESP32 Hub Manager', style: text.titleMedium)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.cyanFaint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${hubs.length} hub${hubs.length == 1 ? '' : 's'}',
                  style: text.labelSmall?.copyWith(color: AppColors.cyan),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Every bulb/socket is addressed as http://<hub>/relay?ch=N'
            '&state=0|1 — point devices at one central hub or one node '
            'per room.',
            style: text.bodySmall,
          ),
          const SizedBox(height: 12),
          if (hubs.isEmpty)
            Text('No devices yet.', style: text.bodySmall)
          else
            for (final MapEntry<String, int> hub in hubs.entries)
              _HubTile(
                ip: hub.key,
                deviceCount: hub.value,
                onReassigned: (String newIp) async {
                  await ref
                      .read(buildingProvider.notifier)
                      .replaceNodeIp(oldIp: hub.key, newIp: newIp);
                },
              ),
        ],
      ),
    );
  }
}

class _HubTile extends ConsumerStatefulWidget {
  const _HubTile({
    required this.ip,
    required this.deviceCount,
    required this.onReassigned,
  });

  final String ip;
  final int deviceCount;
  final Future<void> Function(String newIp) onReassigned;

  @override
  ConsumerState<_HubTile> createState() => _HubTileState();
}

class _HubTileState extends ConsumerState<_HubTile> {
  bool _testing = false;
  String? _status; // e.g. '23 ms' or 'unreachable'
  bool _statusIsError = false;

  Future<void> _test() async {
    Haptics.light();
    setState(() {
      _testing = true;
      _status = null;
    });

    final stopwatch = Stopwatch()..start();
    final result = await ref
        .read(deviceControlRepositoryProvider)
        .fetchRelayStates(espNodeIp: widget.ip);
    stopwatch.stop();

    if (!mounted) return;
    setState(() {
      _testing = false;
      switch (result) {
        case Ok():
          _status = '${stopwatch.elapsedMilliseconds} ms • online';
          _statusIsError = false;
        case Err():
          _status = 'unreachable';
          _statusIsError = true;
      }
    });
  }

  Future<void> _editIp() async {
    Haptics.light();
    final TextEditingController controller =
        TextEditingController(text: widget.ip);

    final String? newIp = await showDialog<String>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Change hub address'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'All ${widget.deviceCount} device(s) on this hub will be '
              'reassigned.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType: TextInputType.url,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'New IP / host',
                hintText: '192.168.1.50',
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Reassign'),
          ),
        ],
      ),
    );

    if (newIp == null || newIp.isEmpty || newIp == widget.ip) return;
    if (!mounted) return;
    if (newIp.contains(' ')) {
      showAppSnack(context, 'Invalid address', error: true);
      return;
    }

    await widget.onReassigned(newIp);
    if (mounted) {
      showAppSnack(context, 'Hub reassigned to $newIp');
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.lan, size: 20, color: AppColors.cyan),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(widget.ip, style: text.labelLarge),
                const SizedBox(height: 2),
                Text(
                  _testing
                      ? 'Testing…'
                      : (_status ??
                          '${widget.deviceCount} device(s) • '
                              'ready to test'),
                  style: text.labelSmall?.copyWith(
                    color: _statusIsError ? AppColors.danger : null,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Test connection',
            onPressed: _testing ? null : _test,
            icon: _testing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.network_check, size: 20),
          ),
          IconButton(
            tooltip: 'Reassign IP',
            onPressed: _editIp,
            icon: const Icon(Icons.edit_outlined, size: 20),
          ),
        ],
      ),
    );
  }
}
