import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../models/models.dart';
import '../providers/keykeeper_controller.dart';
import 'common_widgets.dart';

Future<int?> showRoomFormSheet(
  BuildContext context,
  KeyKeeperController controller, {
  RoomModel? existing,
}) async {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _RoomFormSheet(controller: controller, existing: existing),
  );
}

class _RoomFormSheet extends StatefulWidget {
  const _RoomFormSheet({required this.controller, this.existing});

  final KeyKeeperController controller;
  final RoomModel? existing;

  @override
  State<_RoomFormSheet> createState() => _RoomFormSheetState();
}

class _RoomFormSheetState extends State<_RoomFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _notesController;
  late String _iconKey;
  late String _colorHex;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _notesController = TextEditingController(text: widget.existing?.notes ?? '');
    _iconKey = widget.existing?.icon ?? AppConstants.roomIcons.first.key;
    _colorHex = widget.existing?.colorHex ?? AppConstants.roomColorHexes.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final id = await widget.controller.saveRoom(
        id: widget.existing?.id,
        name: _nameController.text,
        icon: _iconKey,
        colorHex: _colorHex,
        notes: _notesController.text,
      );
      if (mounted) {
        Navigator.of(context).pop(id);
        AppSnackBar.show(
          context,
          widget.existing == null ? 'Room created' : 'Room updated',
        );
      }
    } catch (e) {
      if (mounted) AppSnackBar.show(context, 'Failed to save room: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.existing == null ? 'New Room' : 'Edit Room',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Room name',
                  hintText: 'e.g., Living Room, Kitchen, Master Bedroom',
                  prefixIcon: Icon(Icons.meeting_room_rounded),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a room name' : null,
              ),
              const SizedBox(height: 14),
              Text('Icon', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppConstants.roomIcons.map((option) {
                  final selected = _iconKey == option.key;
                  final accent = AppConstants.colorFromHex(_colorHex);
                  return ChoiceChip(
                    selected: selected,
                    showCheckmark: false,
                    avatar: Icon(
                      option.icon,
                      size: 18,
                      color: selected ? Colors.white : colors.onSurfaceVariant,
                    ),
                    label: Text(option.label),
                    selectedColor: accent,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : colors.onSurface,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() => _iconKey = option.key),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text('Accent Color', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                children: AppConstants.roomColorHexes.map((hex) {
                  final selected = _colorHex.toUpperCase() == hex.toUpperCase();
                  final swatch = AppConstants.colorFromHex(hex);
                  return GestureDetector(
                    onTap: () => setState(() => _colorHex = hex),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: swatch,
                        shape: BoxShape.circle,
                        border: selected
                            ? Border.all(color: colors.onSurface, width: 2.5)
                            : Border.all(color: Colors.transparent),
                      ),
                      child: selected ? const Icon(Icons.check, size: 18, color: Colors.white) : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'Any helpful reminder about this room',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(widget.existing == null ? 'Create Room' : 'Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<int?> showCupboardFormSheet(
  BuildContext context,
  KeyKeeperController controller, {
  required int initialRoomId,
  CupboardModel? existing,
}) async {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _CupboardFormSheet(
      controller: controller,
      initialRoomId: initialRoomId,
      existing: existing,
    ),
  );
}

class _CupboardFormSheet extends StatefulWidget {
  const _CupboardFormSheet({
    required this.controller,
    required this.initialRoomId,
    this.existing,
  });

  final KeyKeeperController controller;
  final int initialRoomId;
  final CupboardModel? existing;

  @override
  State<_CupboardFormSheet> createState() => _CupboardFormSheetState();
}

class _CupboardFormSheetState extends State<_CupboardFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _notesController;
  late int _roomId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _roomId = widget.existing?.roomId ?? widget.initialRoomId;
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _notesController = TextEditingController(text: widget.existing?.notes ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final id = await widget.controller.saveCupboard(
        id: widget.existing?.id,
        roomId: _roomId,
        name: _nameController.text,
        notes: _notesController.text,
      );
      if (mounted) {
        Navigator.of(context).pop(id);
        AppSnackBar.show(
          context,
          widget.existing == null ? 'Cupboard added' : 'Cupboard updated',
        );
      }
    } catch (e) {
      if (mounted) AppSnackBar.show(context, 'Failed to save cupboard: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final rooms = widget.controller.rooms;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.existing == null ? 'New Cupboard' : 'Edit Cupboard',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                value: rooms.any((r) => r.id == _roomId) ? _roomId : (rooms.isNotEmpty ? rooms.first.id : null),
                decoration: const InputDecoration(
                  labelText: 'Room',
                  prefixIcon: Icon(Icons.meeting_room_outlined),
                ),
                items: rooms
                    .map((r) => DropdownMenuItem(value: r.id, child: Text(r.name)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _roomId = v);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Cupboard / Cabinet name',
                  hintText: 'e.g., Wardrobe, Upper Shelf, TV Console',
                  prefixIcon: Icon(Icons.door_sliding_rounded),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a cupboard name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(widget.existing == null ? 'Add Cupboard' : 'Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<int?> showDrawerFormSheet(
  BuildContext context,
  KeyKeeperController controller, {
  required int initialCupboardId,
  DrawerModel? existing,
}) async {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _DrawerFormSheet(
      controller: controller,
      initialCupboardId: initialCupboardId,
      existing: existing,
    ),
  );
}

class _DrawerFormSheet extends StatefulWidget {
  const _DrawerFormSheet({
    required this.controller,
    required this.initialCupboardId,
    this.existing,
  });

  final KeyKeeperController controller;
  final int initialCupboardId;
  final DrawerModel? existing;

  @override
  State<_DrawerFormSheet> createState() => _DrawerFormSheetState();
}

class _DrawerFormSheetState extends State<_DrawerFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _notesController;
  late int _cupboardId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _cupboardId = widget.existing?.cupboardId ?? widget.initialCupboardId;
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _notesController = TextEditingController(text: widget.existing?.notes ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final id = await widget.controller.saveDrawer(
        id: widget.existing?.id,
        cupboardId: _cupboardId,
        name: _nameController.text,
        notes: _notesController.text,
      );
      if (mounted) {
        Navigator.of(context).pop(id);
        AppSnackBar.show(
          context,
          widget.existing == null ? 'Drawer added' : 'Drawer updated',
        );
      }
    } catch (e) {
      if (mounted) AppSnackBar.show(context, 'Failed to save drawer: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final cupboards = widget.controller.cupboards;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.existing == null ? 'New Drawer / Shelf' : 'Edit Drawer / Shelf',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                value: cupboards.any((c) => c.id == _cupboardId)
                    ? _cupboardId
                    : (cupboards.isNotEmpty ? cupboards.first.id : null),
                decoration: const InputDecoration(
                  labelText: 'Cupboard',
                  prefixIcon: Icon(Icons.door_sliding_outlined),
                ),
                items: cupboards.map((c) {
                  final room = widget.controller.roomById(c.roomId);
                  return DropdownMenuItem(
                    value: c.id,
                    child: Text('${room?.name ?? 'Room'} › ${c.name}'),
                  );
                }).toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _cupboardId = v);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Drawer / Box / Shelf name',
                  hintText: 'e.g., Top Drawer, Left Bin, Key Tray',
                  prefixIcon: Icon(Icons.inventory_2_rounded),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a drawer name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(widget.existing == null ? 'Add Drawer' : 'Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reusable cascading picker for Room -> optional Cupboard -> optional Drawer.
class StorageLocationPicker extends StatelessWidget {
  const StorageLocationPicker({
    super.key,
    required this.controller,
    required this.selectedRoomId,
    required this.selectedCupboardId,
    required this.selectedDrawerId,
    required this.onChanged,
  });

  final KeyKeeperController controller;
  final int? selectedRoomId;
  final int? selectedCupboardId;
  final int? selectedDrawerId;
  final void Function(int roomId, int? cupboardId, int? drawerId) onChanged;

  @override
  Widget build(BuildContext context) {
    final rooms = controller.rooms;
    final roomId = (selectedRoomId != null && rooms.any((r) => r.id == selectedRoomId))
        ? selectedRoomId!
        : (rooms.isNotEmpty ? rooms.first.id! : -1);

    final cupboards = roomId > 0 ? controller.cupboardsInRoom(roomId) : <CupboardModel>[];
    final validCupboardId = (selectedCupboardId != null && cupboards.any((c) => c.id == selectedCupboardId))
        ? selectedCupboardId
        : null;

    final drawers = validCupboardId != null ? controller.drawersInCupboard(validCupboardId) : <DrawerModel>[];
    final validDrawerId = (selectedDrawerId != null && drawers.any((d) => d.id == selectedDrawerId))
        ? selectedDrawerId
        : null;

    if (rooms.isEmpty) {
      return const Text('Please create a room first.');
    }

    return Column(
      children: [
        DropdownButtonFormField<int>(
          value: roomId,
          decoration: const InputDecoration(
            labelText: 'Room',
            prefixIcon: Icon(Icons.meeting_room_outlined),
          ),
          items: rooms
              .map((r) => DropdownMenuItem(value: r.id!, child: Text(r.name)))
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v, null, null);
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int?>(
          value: validCupboardId,
          decoration: const InputDecoration(
            labelText: 'Cupboard / Cabinet (optional)',
            prefixIcon: Icon(Icons.door_sliding_outlined),
          ),
          items: [
            const DropdownMenuItem<int?>(value: null, child: Text('Directly in room')),
            ...cupboards.map((c) => DropdownMenuItem<int?>(value: c.id!, child: Text(c.name))),
          ],
          onChanged: (v) => onChanged(roomId, v, null),
        ),
        if (validCupboardId != null) ...[
          const SizedBox(height: 12),
          DropdownButtonFormField<int?>(
            value: validDrawerId,
            decoration: const InputDecoration(
              labelText: 'Drawer / Shelf (optional)',
              prefixIcon: Icon(Icons.inventory_2_outlined),
            ),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Directly in cupboard')),
              ...drawers.map((d) => DropdownMenuItem<int?>(value: d.id!, child: Text(d.name))),
            ],
            onChanged: (v) => onChanged(roomId, validCupboardId, v),
          ),
        ],
      ],
    );
  }
}
