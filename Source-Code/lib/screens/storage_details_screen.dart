import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../models/models.dart';
import '../providers/keykeeper_controller.dart';
import '../widgets/borrow_sheets.dart';
import '../widgets/common_widgets.dart';
import '../widgets/item_sheets.dart';
import '../widgets/location_sheets.dart';
import '../widgets/photo_picker_sheet.dart';
import 'item_details_screen.dart';
import 'photo_marker_screen.dart';

class StorageDetailsScreen extends StatelessWidget {
  const StorageDetailsScreen({
    super.key,
    required this.controller,
    required this.storageRef,
  });

  final KeyKeeperController controller;
  final StorageRef storageRef;

  Future<void> _addPhoto(BuildContext context) async {
    final saved = await showPrivatePhotoPickerSheet(
      context,
      controller,
      title: 'Add storage photo',
      subtitle: 'Capture or choose a photo of ${controller.storageTitle(storageRef)}.',
    );
    if (saved == null || !context.mounted) return;
    final captionCtrl = TextEditingController();
    final caption = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Photo caption (optional)'),
        content: TextField(
          controller: captionCtrl,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'e.g., Top shelf left side',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(''),
            child: const Text('Skip'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(captionCtrl.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    captionCtrl.dispose();
    await controller.addStoragePhoto(
      ref: storageRef,
      fileName: saved,
      caption: caption ?? '',
    );
    if (context.mounted) {
      AppSnackBar.show(context, 'Photo saved securely in app storage');
    }
  }

  Future<void> _deletePhoto(BuildContext context, StoragePhotoModel photo) async {
    final markerCount = controller.markersForPhoto(photo.id!).length;
    final ok = await showConfirmDialog(
      context,
      title: 'Delete storage photo?',
      message: markerCount > 0
          ? 'This will remove the photo and its $markerCount manual item marker${markerCount == 1 ? '' : 's'}.'
          : 'This photo will be permanently deleted from private storage.',
    );
    if (!ok || !context.mounted) return;
    await controller.deleteStoragePhoto(photo.id!);
    if (context.mounted) AppSnackBar.show(context, 'Storage photo deleted');
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final colors = Theme.of(context).colorScheme;
        final room = controller.roomById(storageRef.roomId);
        if (room == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Storage Details')),
            body: const Center(child: Text('This location was removed.')),
          );
        }

        final title = controller.storageTitle(storageRef);
        final breadcrumb = controller.formatLocation(
          roomId: storageRef.roomId,
          cupboardId: storageRef.cupboardId,
          drawerId: storageRef.drawerId,
        );
        final accent = AppConstants.colorFromHex(room.colorHex);
        final photos = controller.photosForStorage(storageRef);
        final directItems = controller.itemsDirectlyInStorage(storageRef);
        final allItems = controller.allItemsUnderStorage(storageRef);
        final childCupboards = storageRef.kind == StorageKind.room
            ? controller.cupboardsInRoom(storageRef.roomId)
            : <CupboardModel>[];
        final childDrawers = storageRef.kind == StorageKind.cupboard && storageRef.cupboardId != null
            ? controller.drawersInCupboard(storageRef.cupboardId!)
            : <DrawerModel>[];

        return Scaffold(
          appBar: AppBar(
            title: Text(title),
            actions: [
              IconButton(
                tooltip: 'Add Photo',
                onPressed: () => _addPhoto(context),
                icon: const Icon(Icons.add_a_photo_outlined),
              ),
              IconButton(
                tooltip: 'Edit Location',
                onPressed: () {
                  if (storageRef.kind == StorageKind.room) {
                    showRoomFormSheet(context, controller, existing: room);
                  } else if (storageRef.kind == StorageKind.cupboard) {
                    final c = controller.cupboardById(storageRef.cupboardId);
                    if (c != null) {
                      showCupboardFormSheet(
                        context,
                        controller,
                        initialRoomId: room.id!,
                        existing: c,
                      );
                    }
                  } else {
                    final d = controller.drawerById(storageRef.drawerId);
                    if (d != null) {
                      showDrawerFormSheet(
                        context,
                        controller,
                        initialCupboardId: d.cupboardId,
                        existing: d,
                      );
                    }
                  }
                },
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'storage-add-item-fab',
            onPressed: () => showItemFormSheet(
              context,
              controller,
              defaultLocation: storageRef,
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Item'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              // Location header banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: accent.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        storageRef.kind == StorageKind.room
                            ? AppConstants.roomIconFor(room.icon)
                            : storageRef.kind == StorageKind.cupboard
                                ? Icons.door_sliding_rounded
                                : Icons.inventory_2_rounded,
                        color: accent,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            breadcrumb,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${photos.length} photo${photos.length == 1 ? '' : 's'} • ${allItems.length} item${allItems.length == 1 ? '' : 's'} stored',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Storage Photos
              SectionHeader(
                title: 'Storage Photos',
                actionLabel: 'Add photo',
                onAction: () => _addPhoto(context),
              ),
              const SizedBox(height: 8),
              if (photos.isEmpty)
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _addPhoto(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colors.primaryContainer,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(Icons.add_a_photo_rounded, color: colors.primary),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Add a photo & mark items manually',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Take a picture from camera or gallery. Saved privately offline.',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SizedBox(
                  height: 190,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: photos.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final photo = photos[index];
                      final markers = controller.markersForPhoto(photo.id!);
                      return GestureDetector(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PhotoMarkerScreen(
                              controller: controller,
                              photoId: photo.id!,
                            ),
                          ),
                        ),
                        child: Container(
                          width: 220,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            color: colors.surface,
                            border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.45)),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Hero(
                                tag: 'storage-photo-${photo.id}',
                                child: KeyKeeperPhoto(
                                  file: controller.resolvePhotoFileSync(photo.fileName),
                                  borderRadius: 0,
                                  fallbackIcon: Icons.photo_outlined,
                                ),
                              ),
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Material(
                                  color: Colors.black54,
                                  shape: const CircleBorder(),
                                  child: IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: 'Delete photo',
                                    icon: const Icon(Icons.delete_outline, color: Colors.white, size: 18),
                                    onPressed: () => _deletePhoto(context, photo),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 8,
                                left: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.62),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.push_pin_rounded, size: 12, color: Colors.amber),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${markers.length} pin${markers.length == 1 ? '' : 's'}',
                                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  padding: const EdgeInsets.fromLTRB(10, 18, 10, 8),
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                      colors: [Colors.black87, Colors.transparent],
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          photo.caption.isNotEmpty ? photo.caption : 'Tap to mark items',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      const Icon(Icons.touch_app_rounded, size: 14, color: Colors.white70),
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
                ),

              // Nested Cupboards (when viewing a Room)
              if (storageRef.kind == StorageKind.room) ...[
                const SizedBox(height: 22),
                SectionHeader(
                  title: 'Cupboards & Cabinets',
                  actionLabel: 'Add cupboard',
                  onAction: () => showCupboardFormSheet(
                    context,
                    controller,
                    initialRoomId: storageRef.roomId,
                  ),
                ),
                const SizedBox(height: 8),
                if (childCupboards.isEmpty)
                  Text(
                    'No cupboards added inside this room yet.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  )
                else
                  ...childCupboards.map((cupboard) {
                    final dCount = controller.drawersInCupboard(cupboard.id!).length;
                    final iCount = controller.itemCountInCupboard(cupboard.id!);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: Icon(Icons.door_sliding_rounded, color: accent),
                          title: Text(cupboard.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('$dCount drawer${dCount == 1 ? '' : 's'} • $iCount item${iCount == 1 ? '' : 's'}'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => StorageDetailsScreen(
                                controller: controller,
                                storageRef: StorageRef(
                                  roomId: storageRef.roomId,
                                  cupboardId: cupboard.id!,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
              ],

              // Nested Drawers (when viewing a Cupboard)
              if (storageRef.kind == StorageKind.cupboard && storageRef.cupboardId != null) ...[
                const SizedBox(height: 22),
                SectionHeader(
                  title: 'Drawers & Shelves',
                  actionLabel: 'Add drawer',
                  onAction: () => showDrawerFormSheet(
                    context,
                    controller,
                    initialCupboardId: storageRef.cupboardId!,
                  ),
                ),
                const SizedBox(height: 8),
                if (childDrawers.isEmpty)
                  Text(
                    'No drawers added inside this cupboard yet.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  )
                else
                  ...childDrawers.map((drawer) {
                    final iCount = controller.itemCountInDrawer(drawer.id!);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: Icon(Icons.inventory_2_rounded, color: accent),
                          title: Text(drawer.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('$iCount item${iCount == 1 ? '' : 's'}'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => StorageDetailsScreen(
                                controller: controller,
                                storageRef: StorageRef(
                                  roomId: storageRef.roomId,
                                  cupboardId: storageRef.cupboardId,
                                  drawerId: drawer.id!,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
              ],

              // Stored Items
              const SizedBox(height: 22),
              SectionHeader(
                title: directItems.length == allItems.length
                    ? 'Stored Items (${directItems.length})'
                    : 'Items Directly Here (${directItems.length})',
                actionLabel: 'Add item',
                onAction: () => showItemFormSheet(
                  context,
                  controller,
                  defaultLocation: storageRef,
                ),
              ),
              const SizedBox(height: 8),
              if (directItems.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      allItems.isNotEmpty
                          ? 'No items placed directly here — ${allItems.length} item${allItems.length == 1 ? ' is' : 's are'} stored inside nested cupboards/drawers.'
                          : 'No items stored here yet. Tap "Add Item" to record what you keep in this spot.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ),
                )
              else
                ...directItems.map((item) => _StorageItemCard(controller: controller, item: item)),

              // Also show nested items when viewing Room/Cupboard
              if (allItems.length > directItems.length) ...[
                const SizedBox(height: 20),
                SectionHeader(title: 'Inside Sub-Storages (${allItems.length - directItems.length})'),
                const SizedBox(height: 8),
                ...allItems
                    .where((i) => !directItems.any((d) => d.id == i.id))
                    .map((item) => _StorageItemCard(controller: controller, item: item, showLocation: true)),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _StorageItemCard extends StatelessWidget {
  const _StorageItemCard({
    required this.controller,
    required this.item,
    this.showLocation = false,
  });

  final KeyKeeperController controller;
  final ItemModel item;
  final bool showLocation;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final catOpt = AppConstants.categoryOptionFor(item.category);
    final avail = controller.availableQtyForItem(item);
    final overdue = item.id != null && controller.isItemOverdue(item.id!);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ItemDetailsScreen(
                controller: controller,
                itemId: item.id!,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
            child: Row(
              children: [
                KeyKeeperPhoto(
                  file: controller.resolvePhotoFileSync(item.photoFileName),
                  width: 54,
                  height: 54,
                  borderRadius: 12,
                  fallbackIcon: catOpt.icon,
                  fallbackColor: catOpt.color,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      const SizedBox(height: 3),
                      if (showLocation) ...[
                        Text(
                          controller.formatLocation(
                            roomId: item.roomId,
                            cupboardId: item.cupboardId,
                            drawerId: item.drawerId,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        const SizedBox(height: 3),
                      ],
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          CategoryPill(category: item.category),
                          AvailabilityBadge(
                            availableQty: avail,
                            totalQty: item.quantity,
                            isOverdue: overdue,
                            compact: true,
                          ),
                          Text(
                            'Qty: ${item.quantity}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) async {
                    switch (value) {
                      case 'edit':
                        await showItemFormSheet(context, controller, existing: item);
                        break;
                      case 'move':
                        await showMoveItemSheet(context, controller, item);
                        break;
                      case 'lend':
                        await showLendItemSheet(context, controller, preselectedItem: item);
                        break;
                      case 'delete':
                        final ok = await showConfirmDialog(
                          context,
                          title: 'Delete "${item.name}"?',
                          message: 'This item and its borrowing history will be removed.',
                        );
                        if (ok && context.mounted) {
                          await controller.deleteItem(item.id!);
                          if (context.mounted) AppSnackBar.show(context, 'Deleted "${item.name}"');
                        }
                        break;
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'move', child: ListTile(dense: true, leading: Icon(Icons.drive_file_move_outlined), title: Text('Move Location'))),
                    PopupMenuItem(value: 'lend', child: ListTile(dense: true, leading: Icon(Icons.handshake_outlined), title: Text('Lend Item'))),
                    PopupMenuItem(value: 'edit', child: ListTile(dense: true, leading: Icon(Icons.edit_outlined), title: Text('Edit Item'))),
                    PopupMenuItem(value: 'delete', child: ListTile(dense: true, leading: Icon(Icons.delete_outline, color: Colors.red), title: Text('Delete', style: TextStyle(color: Colors.red)))),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
