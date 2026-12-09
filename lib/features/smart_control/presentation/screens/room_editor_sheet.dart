import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/id_generator.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/haptics.dart';
import '../../domain/entities/room.dart';
import '../../domain/entities/room_icons.dart';
import '../providers/building_provider.dart';

/// Opens the add/edit room bottom sheet.
Future<void> showRoomEditorSheet(
  BuildContext context, {
  Room? room,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext context) => RoomEditorSheet(room: room),
  );
}

/// Add / rename / re-icon / delete a room (with device cascade confirm).
class RoomEditorSheet extends ConsumerStatefulWidget {
  const RoomEditorSheet({super.key, this.room});

  final Room? room;

  @override
  ConsumerState<RoomEditorSheet> createState() => _RoomEditorSheetState();
}

class _RoomEditorSheetState extends ConsumerState<RoomEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late String _iconKey;

  bool get _isEditing => widget.room != null;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.room?.name ?? '');
    _iconKey = widget.room?.iconKey ?? 'room';
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BuildingState building = ref.watch(buildingProvider);
    final TextTheme text = Theme.of(context).textTheme;
    final int deviceCount = _isEditing
        ? building.devices
            .where((device) => device.roomId == widget.room!.id)
            .length
        : 0;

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
                      _isEditing ? 'Edit Room' : 'Add Room',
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
                  labelText: 'Room name',
                  hintText: 'e.g. Study',
                ),
                validator: (String? value) =>
                    (value == null || value.trim().isEmpty)
                        ? 'Name is required'
                        : null,
              ),
              const SizedBox(height: 18),
              Text('ICON', style: text.labelSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  for (final String key in RoomIcons.roomKeys)
                    _IconChoice(
                      icon: RoomIcons.fromKey(key),
                      selected: _iconKey == key,
                      onTap: () {
                        Haptics.selection();
                        setState(() => _iconKey = key);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 26),
              Row(
                children: <Widget>[
                  if (_isEditing)
                    IconButton(
                      tooltip: 'Delete room',
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.dangerSoft,
                        foregroundColor: AppColors.danger,
                      ),
                      onPressed: _delete,
                      icon: const Icon(Icons.delete_outline),
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _save,
                    child: Text(_isEditing ? 'Save Changes' : 'Add Room'),
                  ),
                ],
              ),
              if (deviceCount > 0) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  'Deleting this room also removes its $deviceCount '
                  'device(s) and their scene actions.',
                  style: text.bodySmall?.copyWith(color: AppColors.danger),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Haptics.light();

    final BuildingNotifier notifier = ref.read(buildingProvider.notifier);
    final String name = _nameController.text.trim();

    if (_isEditing) {
      notifier.updateRoom(
        widget.room!.copyWith(name: name, iconKey: _iconKey),
      );
    } else {
      notifier.addRoom(Room(
        id: IdGenerator.roomId(),
        name: name,
        iconKey: _iconKey,
      ));
    }

    Navigator.of(context).pop();
    showAppSnack(context, _isEditing ? 'Room updated' : 'Room added');
  }

  Future<void> _delete() async {
    Haptics.medium();
    final int deviceCount = ref
        .read(buildingProvider)
        .devices
        .where((device) => device.roomId == widget.room!.id)
        .length;

    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Delete ${widget.room!.name}?',
      message: deviceCount > 0
          ? 'This room and its $deviceCount device(s) will be permanently '
              'removed, along with any scene actions that use them.'
          : 'This room will be permanently removed.',
      confirmLabel: 'Delete Room',
      destructive: true,
      icon: Icons.delete_outline,
    );
    if (!confirmed || !mounted) return;

    ref.read(buildingProvider.notifier).deleteRoom(widget.room!.id);
    Navigator.of(context).pop();
    showAppSnack(context, 'Room deleted');
  }
}

class _IconChoice extends StatelessWidget {
  const _IconChoice({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: selected
              ? AppColors.amberSoft
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? AppColors.amber
                : Theme.of(context).colorScheme.outline,
            width: 1.2,
          ),
        ),
        child: Icon(
          icon,
          size: 22,
          color: selected ? AppColors.amber : null,
        ),
      ),
    );
  }
}
