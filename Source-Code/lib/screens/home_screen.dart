import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../models/models.dart';
import '../providers/keykeeper_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/borrow_sheets.dart';
import '../widgets/common_widgets.dart';
import '../widgets/item_sheets.dart';
import '../widgets/location_sheets.dart';
import 'item_details_screen.dart';
import 'settings_backup_screen.dart';
import 'storage_details_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller});

  final KeyKeeperController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final stats = controller.stats;
    final recentItems = controller.items.take(6).toList();
    final overdueLoans = controller.overdueLoans;
    final topRooms = controller.rooms.take(4).toList();

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.reloadAll,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [colors.primary, AppTheme.brassAccent],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.vpn_key_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'KeyKeeper',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                        ),
                        Row(
                          children: [
                            Icon(Icons.lock_rounded, size: 12, color: colors.primary),
                            const SizedBox(width: 4),
                            Text(
                              'Private offline home inventory',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Settings & Backup',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => SettingsBackupScreen(controller: controller),
                      ),
                    ),
                    icon: const Icon(Icons.settings_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Hero card
              AnimatedEntrance(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        colors.primary,
                        Color.lerp(colors.primary, const Color(0xFF0A323B), 0.55)!,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: colors.primary.withValues(alpha: 0.24),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${stats.rooms} Rooms • ${stats.cupboards + stats.drawers} Storages',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Spacer(),
                          const Icon(Icons.offline_pin_rounded, color: Colors.white70, size: 18),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        stats.items == 0
                            ? 'Organize your entire home in minutes'
                            : '${stats.items} items tracked across your home',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        stats.items == 0
                            ? 'Create rooms, photograph cupboards & drawers, pin items manually, and track borrowed things offline.'
                            : '${stats.totalQuantity} total units • ${stats.photos} storage photos • ${stats.borrowedItems} currently borrowed',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: () => showItemFormSheet(context, controller),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: colors.primary,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            ),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Add Item'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => controller.setTab(2),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            ),
                            icon: const Icon(Icons.search_rounded, size: 18),
                            label: const Text('Find Item'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Quick stats grid
              AnimatedEntrance(
                delayMs: 60,
                child: Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.meeting_room_rounded,
                        label: 'Rooms',
                        value: '${stats.rooms}',
                        tint: colors.primary,
                        onTap: () => controller.setTab(1),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.inventory_2_rounded,
                        label: 'Items',
                        value: '${stats.items}',
                        tint: AppTheme.availableColor,
                        onTap: () => controller.openSearchWithFilter(const SearchFilter()),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.handshake_rounded,
                        label: 'Borrowed',
                        value: '${stats.borrowedItems}',
                        tint: stats.overdueLoans > 0 ? AppTheme.overdueColor : AppTheme.borrowedColor,
                        onTap: () => controller.setTab(3),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Overdue alert banner
              if (overdueLoans.isNotEmpty) ...[
                AnimatedEntrance(
                  delayMs: 90,
                  child: Material(
                    color: AppTheme.overdueColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => controller.setTab(3),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.overdueColor.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.warning_amber_rounded, color: AppTheme.overdueColor),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${overdueLoans.length} overdue item${overdueLoans.length == 1 ? '' : 's'}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.overdueColor,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Tap to review borrowers and mark items returned.',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: colors.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: AppTheme.overdueColor),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Quick Actions
              const SectionHeader(title: 'Quick Actions'),
              const SizedBox(height: 10),
              SizedBox(
                height: 86,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _QuickActionChip(
                      icon: Icons.add_home_work_rounded,
                      label: 'New Room',
                      color: const Color(0xFF0F5C6E),
                      onTap: () => showRoomFormSheet(context, controller),
                    ),
                    const SizedBox(width: 10),
                    _QuickActionChip(
                      icon: Icons.add_box_rounded,
                      label: 'Add Item',
                      color: const Color(0xFF2B7A5B),
                      onTap: () => showItemFormSheet(context, controller),
                    ),
                    const SizedBox(width: 10),
                    _QuickActionChip(
                      icon: Icons.handshake_rounded,
                      label: 'Lend Item',
                      color: const Color(0xFFC98A2B),
                      onTap: () => showLendItemSheet(context, controller),
                    ),
                    const SizedBox(width: 10),
                    _QuickActionChip(
                      icon: Icons.backup_rounded,
                      label: 'Backup',
                      color: const Color(0xFF5B5EA6),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => SettingsBackupScreen(controller: controller),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Rooms section
              SectionHeader(
                title: 'Your Rooms',
                actionLabel: controller.rooms.isEmpty ? null : 'View all',
                onAction: () => controller.setTab(1),
              ),
              const SizedBox(height: 10),
              if (topRooms.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Icon(Icons.meeting_room_outlined, color: colors.primary, size: 32),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'No rooms yet',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Start by adding your first room like Bedroom or Kitchen.',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonal(
                          onPressed: () => showRoomFormSheet(context, controller),
                          child: const Text('Add'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.48,
                  ),
                  itemCount: topRooms.length,
                  itemBuilder: (context, index) {
                    final room = topRooms[index];
                    final accent = AppConstants.colorFromHex(room.colorHex);
                    final itemCount = controller.itemCountInRoom(room.id!);
                    final cupboardCount = controller.cupboardsInRoom(room.id!).length;
                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => StorageDetailsScreen(
                              controller: controller,
                              storageRef: StorageRef(roomId: room.id!),
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: Icon(
                                      AppConstants.roomIconFor(room.icon),
                                      color: accent,
                                      size: 20,
                                    ),
                                  ),
                                  const Spacer(),
                                  Icon(Icons.arrow_forward_ios_rounded, size: 13, color: colors.onSurfaceVariant),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    room.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$cupboardCount cupboard${cupboardCount == 1 ? '' : 's'} • $itemCount item${itemCount == 1 ? '' : 's'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: colors.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),

              const SizedBox(height: 22),

              // Recently added items
              SectionHeader(
                title: 'Recently Updated Items',
                actionLabel: controller.items.isEmpty ? null : 'Search all',
                onAction: () => controller.setTab(2),
              ),
              const SizedBox(height: 10),
              if (recentItems.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        Icon(Icons.search_rounded, size: 32, color: colors.onSurfaceVariant),
                        const SizedBox(height: 8),
                        const Text('Your saved items will appear here', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(
                          'Track spare keys, tools, documents, electronics, and more.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...recentItems.map((item) {
                  final catOpt = AppConstants.categoryOptionFor(item.category);
                  final avail = controller.availableQtyForItem(item);
                  final overdue = item.id != null && controller.isItemOverdue(item.id!);
                  final loc = controller.formatLocation(
                    roomId: item.roomId,
                    cupboardId: item.cupboardId,
                    drawerId: item.drawerId,
                  );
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
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Hero(
                                tag: 'item-photo-${item.id}',
                                child: KeyKeeperPhoto(
                                  file: controller.resolvePhotoFileSync(item.photoFileName),
                                  width: 56,
                                  height: 56,
                                  borderRadius: 12,
                                  fallbackIcon: catOpt.icon,
                                  fallbackColor: catOpt.color,
                                ),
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
                                    Row(
                                      children: [
                                        Icon(Icons.place_outlined, size: 13, color: colors.onSurfaceVariant),
                                        const SizedBox(width: 3),
                                        Expanded(
                                          child: Text(
                                            loc,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                  color: colors.onSurfaceVariant,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Row(
                                      children: [
                                        CategoryPill(category: item.category),
                                        const SizedBox(width: 6),
                                        AvailabilityBadge(
                                          availableQty: avail,
                                          totalQty: item.quantity,
                                          isOverdue: overdue,
                                          compact: true,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),

              const SizedBox(height: 12),
              if (controller.lastBackupAt != null)
                Center(
                  child: Text(
                    'Last offline backup: ${AppFormatters.dateTime(controller.lastBackupAt!)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.tint,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: tint),
              const SizedBox(height: 8),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1,
                    ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          width: 92,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.45)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
