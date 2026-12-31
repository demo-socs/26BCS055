import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../models/models.dart';
import '../providers/keykeeper_controller.dart';
import '../widgets/common_widgets.dart';
import '../widgets/location_sheets.dart';
import '../widgets/photo_picker_sheet.dart';
import 'storage_details_screen.dart';

class LocationsScreen extends StatefulWidget {
  const LocationsScreen({super.key, required this.controller});

  final KeyKeeperController controller;

  @override
  State<LocationsScreen> createState() => _LocationsScreenState();
}

class _LocationsScreenState extends State<LocationsScreen> {
  final Set<int> _expandedRooms = {};
  final Set<int> _expandedCupboards = {};

  Future<void> _addQuickPhoto(StorageRef ref) async {
    final saved = await showPrivatePhotoPickerSheet(
      context,
      widget.controller,
      title: 'Add storage photo',
      subtitle: 'Take or pick a photo of ${widget.controller.storageTitle(ref)}.',
    );
    if (saved == null || !mounted) return;
    await widget.controller.addStoragePhoto(ref: ref, fileName: saved);
    if (mounted) AppSnackBar.show(context, 'Storage photo saved privately');
  }

  Future<void> _deleteRoom(RoomModel room) async {
    final cupboards = widget.controller.cupboardsInRoom(room.id!).length;
    final items = widget.controller.itemCountInRoom(room.id!);
    final ok = await showConfirmDialog(
      context,
      title: 'Delete "${room.name}"?',
      message:
          'This will permanently remove $cupboards cupboard${cupboards == 1 ? '' : 's'}, their drawers, storage photos, and $items item${items == 1 ? '' : 's'}.',
    );
    if (!ok || !mounted) return;
    await widget.controller.deleteRoom(room.id!);
    if (mounted) AppSnackBar.show(context, 'Deleted room "${room.name}"');
  }

  Future<void> _deleteCupboard(CupboardModel cupboard) async {
    final drawers = widget.controller.drawersInCupboard(cupboard.id!).length;
    final items = widget.controller.itemCountInCupboard(cupboard.id!);
    final ok = await showConfirmDialog(
      context,
      title: 'Delete "${cupboard.name}"?',
      message:
          'This will permanently remove $drawers drawer${drawers == 1 ? '' : 's'}, photos, and $items item${items == 1 ? '' : 's'} inside.',
    );
    if (!ok || !mounted) return;
    await widget.controller.deleteCupboard(cupboard.id!);
    if (mounted) AppSnackBar.show(context, 'Deleted cupboard "${cupboard.name}"');
  }

  Future<void> _deleteDrawer(DrawerModel drawer) async {
    final items = widget.controller.itemCountInDrawer(drawer.id!);
    final ok = await showConfirmDialog(
      context,
      title: 'Delete "${drawer.name}"?',
      message:
          'This will permanently remove this drawer, its photos, and $items item${items == 1 ? '' : 's'} inside.',
    );
    if (!ok || !mounted) return;
    await widget.controller.deleteDrawer(drawer.id!);
    if (mounted) AppSnackBar.show(context, 'Deleted drawer "${drawer.name}"');
  }

  void _openStorage(StorageRef ref) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StorageDetailsScreen(
          controller: widget.controller,
          storageRef: ref,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final colors = Theme.of(context).colorScheme;
    final rooms = controller.rooms;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Locations'),
        actions: [
          IconButton(
            tooltip: 'Add Room',
            onPressed: () => showRoomFormSheet(context, controller),
            icon: const Icon(Icons.add_home_work_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'locations-fab',
        onPressed: () => showRoomFormSheet(context, controller),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Room'),
      ),
      body: rooms.isEmpty
          ? EmptyStateView(
              icon: Icons.meeting_room_outlined,
              title: 'No rooms created yet',
              message:
                  'Organize your home into Rooms → Cupboards → Drawers, then save photos and track every item.',
              actionLabel: 'Create First Room',
              onAction: () => showRoomFormSheet(context, controller),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: rooms.length,
              itemBuilder: (context, index) {
                final room = rooms[index];
                final roomId = room.id!;
                final accent = AppConstants.colorFromHex(room.colorHex);
                final cupboards = controller.cupboardsInRoom(roomId);
                final totalItems = controller.itemCountInRoom(roomId);
                final totalPhotos = controller.photoCountUnderRoom(roomId);
                final isExpanded = _expandedRooms.contains(roomId);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        InkWell(
                          onTap: () => _openStorage(StorageRef(roomId: roomId)),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(AppConstants.roomIconFor(room.icon), color: accent, size: 24),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        room.name,
                                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${cupboards.length} cupboard${cupboards.length == 1 ? '' : 's'} • $totalItems item${totalItems == 1 ? '' : 's'} • $totalPhotos photo${totalPhotos == 1 ? '' : 's'}',
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: colors.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: isExpanded ? 'Collapse' : 'Show cupboards',
                                  onPressed: () {
                                    setState(() {
                                      if (isExpanded) {
                                        _expandedRooms.remove(roomId);
                                      } else {
                                        _expandedRooms.add(roomId);
                                      }
                                    });
                                  },
                                  icon: Icon(
                                    isExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (value) async {
                                    switch (value) {
                                      case 'open':
                                        _openStorage(StorageRef(roomId: roomId));
                                        break;
                                      case 'cupboard':
                                        final cid = await showCupboardFormSheet(
                                          context,
                                          controller,
                                          initialRoomId: roomId,
                                        );
                                        if (cid != null) {
                                          setState(() => _expandedRooms.add(roomId));
                                        }
                                        break;
                                      case 'photo':
                                        await _addQuickPhoto(StorageRef(roomId: roomId));
                                        break;
                                      case 'edit':
                                        await showRoomFormSheet(context, controller, existing: room);
                                        break;
                                      case 'delete':
                                        await _deleteRoom(room);
                                        break;
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(value: 'open', child: ListTile(dense: true, leading: Icon(Icons.open_in_new), title: Text('Open Details'))),
                                    PopupMenuItem(value: 'cupboard', child: ListTile(dense: true, leading: Icon(Icons.add_box_outlined), title: Text('Add Cupboard'))),
                                    PopupMenuItem(value: 'photo', child: ListTile(dense: true, leading: Icon(Icons.add_a_photo_outlined), title: Text('Add Photo'))),
                                    PopupMenuItem(value: 'edit', child: ListTile(dense: true, leading: Icon(Icons.edit_outlined), title: Text('Edit Room'))),
                                    PopupMenuItem(value: 'delete', child: ListTile(dense: true, leading: Icon(Icons.delete_outline, color: Colors.red), title: Text('Delete Room', style: TextStyle(color: Colors.red)))),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        AnimatedCrossFade(
                          duration: const Duration(milliseconds: 220),
                          crossFadeState: isExpanded
                              ? CrossFadeState.showSecond
                              : CrossFadeState.showFirst,
                          firstChild: const SizedBox(width: double.infinity),
                          secondChild: Container(
                            width: double.infinity,
                            color: colors.surfaceContainerLow,
                            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                            child: Column(
                              children: [
                                if (cupboards.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 6),
                                    child: Text(
                                      'No cupboards in ${room.name} yet.',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                ...cupboards.map((cupboard) {
                                  final cId = cupboard.id!;
                                  final drawers = controller.drawersInCupboard(cId);
                                  final cItems = controller.itemCountInCupboard(cId);
                                  final cExpanded = _expandedCupboards.contains(cId);
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    decoration: BoxDecoration(
                                      color: colors.surface,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: colors.outlineVariant.withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        InkWell(
                                          borderRadius: BorderRadius.circular(14),
                                          onTap: () => _openStorage(
                                            StorageRef(roomId: roomId, cupboardId: cId),
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                                            child: Row(
                                              children: [
                                                Icon(Icons.door_sliding_rounded, size: 20, color: accent),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        cupboard.name,
                                                        style: const TextStyle(fontWeight: FontWeight.w700),
                                                      ),
                                                      Text(
                                                        '${drawers.length} drawer${drawers.length == 1 ? '' : 's'} • $cItems item${cItems == 1 ? '' : 's'}',
                                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                              color: colors.onSurfaceVariant,
                                                            ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                IconButton(
                                                  visualDensity: VisualDensity.compact,
                                                  tooltip: 'Toggle drawers',
                                                  onPressed: () {
                                                    setState(() {
                                                      if (cExpanded) {
                                                        _expandedCupboards.remove(cId);
                                                      } else {
                                                        _expandedCupboards.add(cId);
                                                      }
                                                    });
                                                  },
                                                  icon: Icon(
                                                    cExpanded ? Icons.expand_less : Icons.expand_more,
                                                    size: 20,
                                                  ),
                                                ),
                                                PopupMenuButton<String>(
                                                  onSelected: (value) async {
                                                    switch (value) {
                                                      case 'drawer':
                                                        final dId = await showDrawerFormSheet(
                                                          context,
                                                          controller,
                                                          initialCupboardId: cId,
                                                        );
                                                        if (dId != null) {
                                                          setState(() => _expandedCupboards.add(cId));
                                                        }
                                                        break;
                                                      case 'photo':
                                                        await _addQuickPhoto(
                                                          StorageRef(roomId: roomId, cupboardId: cId),
                                                        );
                                                        break;
                                                      case 'edit':
                                                        await showCupboardFormSheet(
                                                          context,
                                                          controller,
                                                          initialRoomId: roomId,
                                                          existing: cupboard,
                                                        );
                                                        break;
                                                      case 'delete':
                                                        await _deleteCupboard(cupboard);
                                                        break;
                                                    }
                                                  },
                                                  itemBuilder: (_) => const [
                                                    PopupMenuItem(value: 'drawer', child: ListTile(dense: true, leading: Icon(Icons.add), title: Text('Add Drawer'))),
                                                    PopupMenuItem(value: 'photo', child: ListTile(dense: true, leading: Icon(Icons.add_a_photo_outlined), title: Text('Add Photo'))),
                                                    PopupMenuItem(value: 'edit', child: ListTile(dense: true, leading: Icon(Icons.edit_outlined), title: Text('Edit Cupboard'))),
                                                    PopupMenuItem(value: 'delete', child: ListTile(dense: true, leading: Icon(Icons.delete_outline, color: Colors.red), title: Text('Delete', style: TextStyle(color: Colors.red)))),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        if (cExpanded)
                                          Padding(
                                            padding: const EdgeInsets.fromLTRB(16, 0, 10, 10),
                                            child: Column(
                                              children: [
                                                ...drawers.map((drawer) {
                                                  final dId = drawer.id!;
                                                  final dItems = controller.itemCountInDrawer(dId);
                                                  return ListTile(
                                                    dense: true,
                                                    contentPadding: const EdgeInsets.only(left: 4, right: 0),
                                                    leading: const Icon(Icons.inventory_2_outlined, size: 18),
                                                    title: Text(drawer.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                                    subtitle: Text('$dItems item${dItems == 1 ? '' : 's'}'),
                                                    onTap: () => _openStorage(
                                                      StorageRef(
                                                        roomId: roomId,
                                                        cupboardId: cId,
                                                        drawerId: dId,
                                                      ),
                                                    ),
                                                    trailing: PopupMenuButton<String>(
                                                      onSelected: (value) async {
                                                        if (value == 'photo') {
                                                          await _addQuickPhoto(
                                                            StorageRef(
                                                              roomId: roomId,
                                                              cupboardId: cId,
                                                              drawerId: dId,
                                                            ),
                                                          );
                                                        } else if (value == 'edit') {
                                                          await showDrawerFormSheet(
                                                            context,
                                                            controller,
                                                            initialCupboardId: cId,
                                                            existing: drawer,
                                                          );
                                                        } else if (value == 'delete') {
                                                          await _deleteDrawer(drawer);
                                                        }
                                                      },
                                                      itemBuilder: (_) => const [
                                                        PopupMenuItem(value: 'photo', child: ListTile(dense: true, leading: Icon(Icons.add_a_photo_outlined), title: Text('Add Photo'))),
                                                        PopupMenuItem(value: 'edit', child: ListTile(dense: true, leading: Icon(Icons.edit_outlined), title: Text('Edit Drawer'))),
                                                        PopupMenuItem(value: 'delete', child: ListTile(dense: true, leading: Icon(Icons.delete_outline, color: Colors.red), title: Text('Delete', style: TextStyle(color: Colors.red)))),
                                                      ],
                                                    ),
                                                  );
                                                }),
                                                Align(
                                                  alignment: Alignment.centerLeft,
                                                  child: TextButton.icon(
                                                    onPressed: () => showDrawerFormSheet(
                                                      context,
                                                      controller,
                                                      initialCupboardId: cId,
                                                    ),
                                                    icon: const Icon(Icons.add, size: 16),
                                                    label: const Text('Add Drawer / Shelf'),
                                                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  );
                                }),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton.icon(
                                    onPressed: () => showCupboardFormSheet(
                                      context,
                                      controller,
                                      initialRoomId: roomId,
                                    ),
                                    icon: const Icon(Icons.add_box_outlined, size: 18),
                                    label: const Text('Add Cupboard'),
                                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
