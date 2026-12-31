import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../models/models.dart';
import '../providers/keykeeper_controller.dart';
import '../widgets/common_widgets.dart';
import '../widgets/item_sheets.dart';
import 'item_details_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.controller});

  final KeyKeeperController controller;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _queryController;

  @override
  void initState() {
    super.initState();
    _queryController = TextEditingController(text: widget.controller.searchFilter.query);
  }

  @override
  void didUpdateWidget(covariant SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final filterQuery = widget.controller.searchFilter.query;
    if (_queryController.text != filterQuery) {
      _queryController.text = filterQuery;
    }
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _openFilterSheet() {
    final controller = widget.controller;
    var temp = controller.searchFilter;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final categories = <String>{
            ...AppConstants.itemCategories.map((c) => c.key),
            ...controller.usedCategories,
          }.toList();

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Filter Items',
                          style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () {
                            setSheetState(() {
                              temp = SearchFilter(query: temp.query);
                            });
                          },
                          child: const Text('Reset'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('Availability', style: Theme.of(ctx).textTheme.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: AvailabilityFilter.values.map((avail) {
                        final label = switch (avail) {
                          AvailabilityFilter.all => 'All',
                          AvailabilityFilter.available => 'Available',
                          AvailabilityFilter.borrowed => 'Borrowed',
                          AvailabilityFilter.overdue => 'Overdue',
                        };
                        return ChoiceChip(
                          label: Text(label),
                          selected: temp.availability == avail,
                          onSelected: (_) => setSheetState(
                            () => temp = temp.copyWith(availability: avail),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Text('Room', style: Theme.of(ctx).textTheme.labelLarge),
                    const SizedBox(height: 8),
                    if (controller.rooms.isEmpty)
                      Text(
                        'No rooms created yet.',
                        style: Theme.of(ctx).textTheme.bodySmall,
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('All rooms'),
                            selected: temp.roomId == null,
                            onSelected: (_) => setSheetState(
                              () => temp = temp.copyWith(clearRoom: true),
                            ),
                          ),
                          ...controller.rooms.map((room) {
                            return ChoiceChip(
                              avatar: Icon(AppConstants.roomIconFor(room.icon), size: 16),
                              label: Text(room.name),
                              selected: temp.roomId == room.id,
                              onSelected: (_) => setSheetState(
                                () => temp = temp.copyWith(roomId: room.id),
                              ),
                            );
                          }),
                        ],
                      ),
                    const SizedBox(height: 16),
                    Text('Category', style: Theme.of(ctx).textTheme.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('All categories'),
                          selected: temp.category == null,
                          onSelected: (_) => setSheetState(
                            () => temp = temp.copyWith(clearCategory: true),
                          ),
                        ),
                        ...categories.map((cat) {
                          return ChoiceChip(
                            label: Text(cat),
                            selected: temp.category?.toLowerCase() == cat.toLowerCase(),
                            onSelected: (_) => setSheetState(
                              () => temp = temp.copyWith(category: cat),
                            ),
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          controller.updateSearchFilter(temp);
                          Navigator.of(ctx).pop();
                        },
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Apply Filters'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final colors = Theme.of(context).colorScheme;
    final filter = controller.searchFilter;
    final results = controller.filteredItems(filter);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search Items'),
        actions: [
          IconButton(
            tooltip: 'Filter items',
            onPressed: _openFilterSheet,
            icon: Badge(
              isLabelVisible: filter.activeFilterCount > 0,
              label: Text('${filter.activeFilterCount}'),
              child: const Icon(Icons.tune_rounded),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'search-add-item-fab',
        onPressed: () => showItemFormSheet(context, controller),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Item'),
      ),
      body: Column(
        children: [
          // Search input
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _queryController,
              onChanged: (value) => controller.updateSearchFilter(filter.copyWith(query: value)),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search by name, category, tag, or location...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _queryController.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _queryController.clear();
                          controller.updateSearchFilter(filter.copyWith(query: ''));
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
          ),

          // Quick availability & active filter chips
          SizedBox(
            height: 40,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                FilterChip(
                  avatar: const Icon(Icons.tune_rounded, size: 16),
                  label: Text(
                    filter.activeFilterCount > 0 ? 'Filters (${filter.activeFilterCount})' : 'Filters',
                  ),
                  selected: filter.activeFilterCount > 0,
                  onSelected: (_) => _openFilterSheet(),
                ),
                const SizedBox(width: 8),
                ...AvailabilityFilter.values.where((a) => a != AvailabilityFilter.all).map((avail) {
                  final label = switch (avail) {
                    AvailabilityFilter.available => 'Available',
                    AvailabilityFilter.borrowed => 'Borrowed',
                    AvailabilityFilter.overdue => 'Overdue',
                    AvailabilityFilter.all => 'All',
                  };
                  final selected = filter.availability == avail;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: selected,
                      onSelected: (_) => controller.updateSearchFilter(
                        filter.copyWith(
                          availability: selected ? AvailabilityFilter.all : avail,
                        ),
                      ),
                    ),
                  );
                }),
                if (filter.roomId != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InputChip(
                      label: Text(controller.roomById(filter.roomId)?.name ?? 'Room'),
                      onDeleted: () => controller.updateSearchFilter(filter.copyWith(clearRoom: true)),
                    ),
                  ),
                if (filter.category != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InputChip(
                      label: Text(filter.category!),
                      onDeleted: () => controller.updateSearchFilter(filter.copyWith(clearCategory: true)),
                    ),
                  ),
                if (filter.hasAny)
                  TextButton(
                    onPressed: () {
                      _queryController.clear();
                      controller.clearSearchFilter();
                    },
                    child: const Text('Clear all'),
                  ),
              ],
            ),
          ),

          // Count strip
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
            child: Row(
              children: [
                Text(
                  '${results.length} item${results.length == 1 ? '' : 's'} found',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),

          // Results list showing photo + storage location
          Expanded(
            child: results.isEmpty
                ? EmptyStateView(
                    icon: filter.hasAny ? Icons.search_off_rounded : Icons.inventory_2_outlined,
                    title: filter.hasAny ? 'No matching items' : 'No items added yet',
                    message: filter.hasAny
                        ? 'Try another name, tag, or clear your active filters.'
                        : 'Add household items with photos, tags, and storage locations to find them fast.',
                    actionLabel: filter.hasAny ? 'Clear Filters' : 'Add First Item',
                    onAction: filter.hasAny
                        ? () {
                            _queryController.clear();
                            controller.clearSearchFilter();
                          }
                        : () => showItemFormSheet(context, controller),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      final item = results[index];
                      final catOpt = AppConstants.categoryOptionFor(item.category);
                      final avail = controller.availableQtyForItem(item);
                      final overdue = item.id != null && controller.isItemOverdue(item.id!);
                      final loc = controller.formatLocation(
                        roomId: item.roomId,
                        cupboardId: item.cupboardId,
                        drawerId: item.drawerId,
                      );
                      final tags = item.tagList;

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
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Hero(
                                    tag: 'item-photo-${item.id}',
                                    child: KeyKeeperPhoto(
                                      file: controller.resolvePhotoFileSync(item.photoFileName),
                                      width: 72,
                                      height: 72,
                                      borderRadius: 14,
                                      fallbackIcon: catOpt.icon,
                                      fallbackColor: catOpt.color,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 15.5,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            AvailabilityBadge(
                                              availableQty: avail,
                                              totalQty: item.quantity,
                                              isOverdue: overdue,
                                              compact: true,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 5),
                                        Row(
                                          children: [
                                            Icon(Icons.place_rounded, size: 14, color: colors.primary),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                loc,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                      fontWeight: FontWeight.w600,
                                                      color: colors.onSurface,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: [
                                            CategoryPill(category: item.category),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: colors.surfaceContainer,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                'Qty ${item.quantity}',
                                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                              ),
                                            ),
                                            ...tags.take(3).map(
                                                  (tag) => Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                                    decoration: BoxDecoration(
                                                      color: colors.secondaryContainer.withValues(alpha: 0.6),
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                    child: Text(
                                                      '#$tag',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight: FontWeight.w600,
                                                        color: colors.onSecondaryContainer,
                                                      ),
                                                    ),
                                                  ),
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
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
