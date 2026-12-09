import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/id_generator.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/haptics.dart';
import '../../domain/entities/device.dart';
import '../../domain/entities/room.dart';
import '../providers/building_provider.dart';

/// Opens the add/edit device bottom sheet.
Future<void> showDeviceEditorSheet(
  BuildContext context, {
  Device? device,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext context) =>
        DeviceEditorSheet(device: device),
  );
}

/// Add / rename / reassign relay channel & ESP IP / delete a device.
class DeviceEditorSheet extends ConsumerStatefulWidget {
  const DeviceEditorSheet({super.key, this.device});

  final Device? device;

  @override
  ConsumerState<DeviceEditorSheet> createState() =>
      _DeviceEditorSheetState();
}

class _DeviceEditorSheetState extends ConsumerState<DeviceEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _ipController;
  late final TextEditingController _channelController;
  late final TextEditingController _wattageController;

  late DeviceType _type;
  late String _roomId;
  bool _saving = false;

  bool get _isEditing => widget.device != null;

  @override
  void initState() {
    super.initState();
    final Device? device = widget.device;
    _nameController = TextEditingController(text: device?.name ?? '');
    _ipController =
        TextEditingController(text: device?.espNodeIp ?? '');
    _channelController =
        TextEditingController(text: '${device?.relayChannel ?? 0}');
    _wattageController = TextEditingController(
      text: device?.wattageRating?.round().toString() ?? '',
    );
    _type = device?.type ?? DeviceType.bulb;
    _roomId = device?.roomId ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ipController.dispose();
    _channelController.dispose();
    _wattageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BuildingState building = ref.watch(buildingProvider);
    final TextTheme text = Theme.of(context).textTheme;

    if (building.rooms.isEmpty) {
      // No rooms yet — the user must create one first.
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(
          child: Text('Create a room before adding devices.'),
        ),
      );
    }

    if (_roomId.isEmpty ||
        building.rooms.every((Room room) => room.id != _roomId)) {
      _roomId = building.rooms.first.id;
    }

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
                      _isEditing ? 'Edit Device' : 'Add Device',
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

              // ------------------------------------------------ name ----
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  hintText: 'e.g. Main Chandelier Bulb',
                ),
                validator: (String? value) =>
                    (value == null || value.trim().isEmpty)
                        ? 'Name is required'
                        : null,
              ),
              const SizedBox(height: 14),

              // ------------------------------------------- type/room ----
              Row(
                children: <Widget>[
                  Expanded(
                    child: SegmentedButton<DeviceType>(
                      segments: <ButtonSegment<DeviceType>>[
                        const ButtonSegment<DeviceType>(
                          value: DeviceType.bulb,
                          icon: Icon(Icons.lightbulb_outline, size: 18),
                          label: Text('Bulb'),
                        ),
                        const ButtonSegment<DeviceType>(
                          value: DeviceType.socket,
                          icon: Icon(Icons.power, size: 18),
                          label: Text('Socket'),
                        ),
                      ],
                      selected: <DeviceType>{_type},
                      showSelectedIcon: false,
                      onSelectionChanged: (Set<DeviceType> selection) {
                        Haptics.selection();
                        setState(() => _type = selection.first);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _roomId,
                decoration: const InputDecoration(labelText: 'Room'),
                items: building.rooms
                    .map(
                      (Room room) => DropdownMenuItem<String>(
                        value: room.id,
                        child: Text(room.name),
                      ),
                    )
                    .toList(),
                onChanged: (String? roomId) {
                  if (roomId != null) setState(() => _roomId = roomId);
                },
              ),
              const SizedBox(height: 14),

              // ------------------------------------------ esp + ch -----
              Row(
                children: <Widget>[
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _ipController,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'ESP32 IP / host',
                        hintText: '192.168.4.1',
                      ),
                      validator: (String? value) {
                        final String v = value?.trim() ?? '';
                        if (v.isEmpty) return 'Required';
                        if (v.contains(' ')) return 'Invalid address';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _channelController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Relay ch',
                        hintText: '0–63',
                      ),
                      validator: (String? value) {
                        final int? ch = int.tryParse(value?.trim() ?? '');
                        if (ch == null) return '0–63';
                        if (ch < 0 || ch > 63) return '0–63';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _wattageController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Wattage rating (W, optional)',
                  hintText: 'e.g. 60 — powers Inverter Save Mode',
                ),
                validator: (String? value) {
                  final String v = value?.trim() ?? '';
                  if (v.isEmpty) return null;
                  final double? watts = double.tryParse(v);
                  if (watts == null || watts < 0) return 'Invalid number';
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // --------------------------------------------- actions ----
              Row(
                children: <Widget>[
                  if (_isEditing)
                    IconButton(
                      tooltip: 'Delete device',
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
                    onPressed: _saving ? null : _save,
                    child: Text(_isEditing ? 'Save Changes' : 'Add Device'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Haptics.light();

    setState(() => _saving = true);
    final BuildingNotifier notifier =
        ref.read(buildingProvider.notifier);

    final double? watts =
        double.tryParse(_wattageController.text.trim());

    if (_isEditing) {
      notifier.updateDevice(
        Device(
          id: widget.device!.id,
          name: _nameController.text.trim(),
          roomId: _roomId,
          type: _type,
          espNodeIp: _ipController.text.trim(),
          relayChannel: int.parse(_channelController.text.trim()),
          isOn: widget.device!.isOn,
          isOnline: widget.device!.isOnline,
          wattageRating: watts,
        ),
      );
    } else {
      notifier.addDevice(
        Device(
          id: IdGenerator.deviceId(),
          name: _nameController.text.trim(),
          roomId: _roomId,
          type: _type,
          espNodeIp: _ipController.text.trim(),
          relayChannel: int.parse(_channelController.text.trim()),
          wattageRating: watts,
        ),
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
      showAppSnack(
        context,
        _isEditing ? 'Device updated' : 'Device added',
      );
    }
  }

  Future<void> _delete() async {
    Haptics.medium();
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Delete device?',
      message:
          '"${widget.device!.name}" will be removed from the building '
          'and from every scene that uses it.',
      confirmLabel: 'Delete',
      destructive: true,
      icon: Icons.delete_outline,
    );
    if (!confirmed || !mounted) return;

    ref.read(buildingProvider.notifier).deleteDevice(widget.device!.id);
    Navigator.of(context).pop();
    showAppSnack(context, 'Device deleted');
  }
}
