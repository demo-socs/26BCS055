import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../models/models.dart';
import '../providers/keykeeper_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/borrow_sheets.dart';
import '../widgets/common_widgets.dart';
import '../widgets/item_sheets.dart';
import 'photo_marker_screen.dart';
import 'storage_details_screen.dart';

class ItemDetailsScreen extends StatelessWidget {
  const ItemDetailsScreen({
    super.key,
    required this.controller,
    required this.itemId,
  });

  final KeyKeeperController controller;
  final int itemId;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final item = controller.itemById(itemId);
        if (item == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Item Details')),
            body: const Center(child: Text('This item was deleted.')),
          );
        }

        final colors = Theme.of(context).colorScheme;
        final catOpt = AppConstants.categoryOptionFor(item.category);
        final borrowedQty = controller.borrowedQtyForItem(itemId);
        final availQty = controller.availableQtyForItem(item);
        final isOverdue = controller.isItemOverdue(itemId);
        final location = controller.formatLocation(
          roomId: item.roomId,
          cupboardId: item.cupboardId,
          drawerId: item.drawerId,
        );
        final loans = controller.loansForItem(itemId);
        final moves = controller.moveHistoryForItem(itemId);
        final markers = controller.markersForItem(itemId);
        final tags = item.tagList;

        return Scaffold(
          appBar: AppBar(
            title: Text(item.name),
            actions: [
              IconButton(
                tooltip: 'Edit item',
                onPressed: () => showItemFormSheet(context, controller, existing: item),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete item',
                onPressed: () async {
                  final ok = await showConfirmDialog(
                    context,
                    title: 'Delete "${item.name}"?',
                    message: 'This will remove the item, its private photo, and borrowing history.',
                  );
                  if (!ok || !context.mounted) return;
                  await controller.deleteItem(itemId);
                  if (context.mounted) {
                    Navigator.of(context).pop();
                    AppSnackBar.show(context, 'Deleted "${item.name}"');
                  }
                },
                icon: Icon(Icons.delete_outline_rounded, color: colors.error),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              // Item hero photo
              Hero(
                tag: 'item-photo-$itemId',
                child: KeyKeeperPhoto(
                  file: controller.resolvePhotoFileSync(item.photoFileName),
                  width: double.infinity,
                  height: 220,
                  borderRadius: 22,
                  fallbackIcon: catOpt.icon,
                  fallbackColor: catOpt.color,
                ),
              ),
              const SizedBox(height: 16),

              // Name & status header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            CategoryPill(category: item.category),
                            AvailabilityBadge(
                              availableQty: availQty,
                              totalQty: item.quantity,
                              isOverdue: isOverdue,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Quantity cards
              Row(
                children: [
                  Expanded(
                    child: _QtyTile(label: 'Total', value: '${item.quantity}', color: colors.primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QtyTile(label: 'Available', value: '$availQty', color: AppTheme.availableColor),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QtyTile(
                      label: 'Borrowed',
                      value: '$borrowedQty',
                      color: isOverdue ? AppTheme.overdueColor : AppTheme.borrowedColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Primary actions
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => showMoveItemSheet(context, controller, item),
                      icon: const Icon(Icons.drive_file_move_rounded, size: 18),
                      label: const Text('Move'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: availQty > 0
                          ? () => showLendItemSheet(context, controller, preselectedItem: item)
                          : null,
                      icon: const Icon(Icons.handshake_rounded, size: 18),
                      label: Text(availQty > 0 ? 'Lend Item' : 'All Lent'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Storage location card
              Card(
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.place_rounded, color: colors.primary),
                  ),
                  title: const Text('Storage Location', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    location,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => StorageDetailsScreen(
                        controller: controller,
                        storageRef: StorageRef(
                          roomId: item.roomId,
                          cupboardId: item.cupboardId,
                          drawerId: item.drawerId,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Pinned storage photos
              if (markers.isNotEmpty) ...[
                const SizedBox(height: 12),
                ...markers.map((marker) {
                  final photo = controller.storagePhotoById(marker.photoId);
                  if (photo == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        leading: KeyKeeperPhoto(
                          file: controller.resolvePhotoFileSync(photo.fileName),
                          width: 48,
                          height: 48,
                          borderRadius: 10,
                          fallbackIcon: Icons.photo_outlined,
                        ),
                        title: const Text('Marked in Storage Photo', style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('Pin: "${marker.label}"'),
                        trailing: const Icon(Icons.push_pin_rounded, color: AppTheme.brassAccent),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PhotoMarkerScreen(
                              controller: controller,
                              photoId: photo.id!,
                              highlightItemId: itemId,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],

              // Tags & description
              if (tags.isNotEmpty || item.description.isNotEmpty) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.description.isNotEmpty) ...[
                          Text(
                            'Description',
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.description,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.4),
                          ),
                          if (tags.isNotEmpty) const SizedBox(height: 14),
                        ],
                        if (tags.isNotEmpty) ...[
                          Text(
                            'Tags',
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: tags
                                .map(
                                  (tag) => Chip(
                                    label: Text('#$tag', style: const TextStyle(fontSize: 12)),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],

              // Borrowing history
              const SizedBox(height: 22),
              SectionHeader(title: 'Borrowing History (${loans.length})'),
              const SizedBox(height: 8),
              if (loans.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'This item has never been lent out.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ),
                )
              else
                ...loans.map((loan) {
                  final borrower = controller.borrowerById(loan.borrowerId);
                  final overdue = loan.isOverdue();
                  final statusColor = loan.isReturned
                      ? AppTheme.availableColor
                      : overdue
                          ? AppTheme.overdueColor
                          : AppTheme.borrowedColor;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${borrower?.name ?? 'Unknown'} (qty ${loan.quantity})',
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    loan.isReturned && loan.returnedDate != null
                                        ? 'Borrowed ${AppFormatters.date(loan.borrowDate)} • Returned ${AppFormatters.date(loan.returnedDate!)}'
                                        : 'Borrowed ${AppFormatters.date(loan.borrowDate)}${loan.dueDate != null ? ' • ${AppFormatters.relativeDue(loan.dueDate!)}' : ''}',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: overdue ? AppTheme.overdueColor : colors.onSurfaceVariant,
                                          fontWeight: overdue ? FontWeight.w700 : FontWeight.w400,
                                        ),
                                  ),
                                  if (loan.notes.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      loan.notes,
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            fontStyle: FontStyle.italic,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (loan.isActive)
                              TextButton(
                                onPressed: () async {
                                  await controller.markLoanReturned(loan.id!);
                                  if (context.mounted) AppSnackBar.show(context, 'Marked returned');
                                },
                                child: const Text('Return'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

              // Move history
              if (moves.isNotEmpty) ...[
                const SizedBox(height: 22),
                SectionHeader(title: 'Move History (${moves.length})'),
                const SizedBox(height: 8),
                ...moves.map((move) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        leading: Icon(Icons.drive_file_move_outlined, color: colors.primary),
                        title: Text(
                          '${move.fromLocation} → ${move.toLocation}',
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${AppFormatters.dateTime(move.movedAt)}${move.note.isNotEmpty ? ' • ${move.note}' : ''}',
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _QtyTile extends StatelessWidget {
  const _QtyTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
