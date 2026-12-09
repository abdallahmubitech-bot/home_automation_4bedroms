import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/id_generator.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/glow_switch.dart';
import '../../../../core/widgets/haptics.dart';
import '../../../smart_control/domain/entities/device.dart';
import '../../../smart_control/domain/entities/room.dart';
import '../../../smart_control/domain/entities/scene.dart';
import '../../../smart_control/presentation/providers/building_provider.dart';

/// Opens the create/edit scene bottom sheet.
Future<void> showSceneEditorSheet(
  BuildContext context, {
  Scene? scene,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext context) => SceneEditorSheet(scene: scene),
  );
}

/// Scene builder: pick exactly which devices a scene touches and their
/// target state. Devices left unchecked are *unchanged* on activation.
class SceneEditorSheet extends ConsumerStatefulWidget {
  const SceneEditorSheet({super.key, this.scene});

  final Scene? scene;

  @override
  ConsumerState<SceneEditorSheet> createState() => _SceneEditorSheetState();
}

class _SceneEditorSheetState extends ConsumerState<SceneEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  late final Set<String> _included;
  late final Map<String, bool> _targets;

  bool get _isEditing => widget.scene != null;

  @override
  void initState() {
    super.initState();
    final Scene? scene = widget.scene;
    _nameController = TextEditingController(text: scene?.name ?? '');
    _descriptionController =
        TextEditingController(text: scene?.description ?? '');
    _included = Set<String>.from(scene?.deviceActions.keys ??
        const <String>[]);
    _targets = Map<String, bool>.from(
      scene?.deviceActions ?? const <String, bool>{},
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BuildingState building = ref.watch(buildingProvider);
    final TextTheme text = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outline,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      _isEditing ? 'Edit Scene' : 'New Scene',
                      style: text.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Scene name',
                  hintText: 'e.g. Study Time',
                ),
                validator: (String? value) =>
                    (value == null || value.trim().isEmpty)
                        ? 'Name is required'
                        : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  hintText: 'What does this scene do?',
                ),
              ),
              const SizedBox(height: 20),
              Text('DEVICES', style: text.labelSmall),
              const SizedBox(height: 8),
              if (building.devices.isEmpty)
                Text(
                  'No devices yet — add some first.',
                  style: text.bodySmall,
                )
              else
                for (final Room room in building.rooms) ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 4),
                    child: Text(
                      room.name.toUpperCase(),
                      style: text.labelSmall,
                    ),
                  ),
                  for (final Device device in building.devices
                      .where((Device d) => d.roomId == room.id))
                    _DeviceRow(
                      device: device,
                      included: _included.contains(device.id),
                      target: _targets[device.id] ?? false,
                      onToggleIncluded: (bool include) {
                        Haptics.selection();
                        setState(() {
                          if (include) {
                            _included.add(device.id);
                            _targets.putIfAbsent(device.id, () => true);
                          } else {
                            _included.remove(device.id);
                          }
                        });
                      },
                      onTargetChanged: (bool target) {
                        Haptics.light();
                        setState(() => _targets[device.id] = target);
                      },
                    ),
                ],
              const SizedBox(height: 24),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '${_included.length} device(s) selected',
                      style: text.bodySmall,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _save,
                    child: Text(_isEditing ? 'Save' : 'Create Scene'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Haptics.light();

    final Map<String, bool> actions = <String, bool>{
      for (final String id in _included) id: _targets[id] ?? true,
    };

    if (actions.isEmpty) {
      showAppSnack(
        context,
        'Select at least one device for the scene',
        error: true,
      );
      return;
    }

    final BuildingNotifier notifier = ref.read(buildingProvider.notifier);
    final String name = _nameController.text.trim();
    final String description = _descriptionController.text.trim();

    if (_isEditing) {
      notifier.updateScene(
        widget.scene!.copyWith(
          name: name,
          description: description,
          deviceActions: actions,
        ),
      );
    } else {
      notifier.addScene(
        Scene(
          id: IdGenerator.sceneId(),
          name: name,
          description: description.isEmpty
              ? 'Custom scene • ${actions.length} devices'
              : description,
          deviceActions: actions,
          iconKey: _pickIcon(name),
        ),
      );
    }

    Navigator.of(context).pop();
    showAppSnack(context, _isEditing ? 'Scene updated' : 'Scene created');
  }

  String _pickIcon(String name) {
    final String lower = name.toLowerCase();
    if (lower.contains('night') || lower.contains('sleep')) {
      return 'nightlight_round';
    }
    if (lower.contains('movie') || lower.contains('film')) {
      return 'theaters';
    }
    if (lower.contains('save') || lower.contains('power')) {
      return 'battery_saver';
    }
    if (lower.contains('welcome') || lower.contains('home')) {
      return 'waving_hand';
    }
    return 'auto_awesome';
  }
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({
    required this.device,
    required this.included,
    required this.target,
    required this.onToggleIncluded,
    required this.onTargetChanged,
  });

  final Device device;
  final bool included;
  final bool target;
  final ValueChanged<bool> onToggleIncluded;
  final ValueChanged<bool> onTargetChanged;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Color accent =
        device.isBulb ? AppColors.amber : AppColors.cyan;

    return Opacity(
      opacity: included ? 1 : 0.5,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Theme.of(context).colorScheme.outline),
        ),
        child: Row(
          children: <Widget>[
            Checkbox(
              value: included,
              activeColor: accent,
              onChanged: (bool? value) =>
                  onToggleIncluded(value ?? false),
            ),
            Icon(
              device.isBulb ? Icons.lightbulb_outline : Icons.power,
              size: 17,
              color: included ? accent : null,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    device.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelMedium,
                  ),
                  Text(
                    'Relay ch ${device.relayChannel} • '
                    '${device.isBulb ? 'Bulb' : 'Socket'}',
                    style: text.labelSmall,
                  ),
                ],
              ),
            ),
            GlowSwitch(
              value: target,
              accent: accent,
              trackOnColor: device.isBulb
                  ? AppColors.amberTrack
                  : AppColors.cyanTrack,
              enabled: included,
              onChanged: onTargetChanged,
            ),
          ],
        ),
      ),
    );
  }
}
