import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../models/models.dart';
import '../providers/keykeeper_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/borrow_sheets.dart';
import '../widgets/common_widgets.dart';
import 'item_details_screen.dart';

class BorrowedScreen extends StatefulWidget {
  const BorrowedScreen({super.key, required this.controller});

  final KeyKeeperController controller;

  @override
  State<BorrowedScreen> createState() => _BorrowedScreenState();
}

class _BorrowedScreenState extends State<BorrowedScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _markReturned(LoanModel loan) async {
    final item = widget.controller.itemById(loan.itemId);
    final ok = await showConfirmDialog(
      context,
      title: 'Mark as returned?',
      message: 'Confirm that "${item?.name ?? 'this item'}" (qty ${loan.quantity}) has been returned.',
      confirmLabel: 'Mark Returned',
      destructive: false,
    );
    if (!ok || !mounted) return;
    await widget.controller.markLoanReturned(loan.id!);
    if (mounted) AppSnackBar.show(context, 'Marked as returned');
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final activeLoans = controller.activeLoans;
    final overdueLoans = controller.overdueLoans;
    final returnedLoans = controller.returnedLoans;
    final borrowers = controller.borrowers;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Borrowed'),
        actions: [
          IconButton(
            tooltip: 'Add Borrower',
            onPressed: () => showBorrowerFormSheet(context, controller),
            icon: const Icon(Icons.person_add_alt_1_rounded),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            Tab(text: 'Borrowed (${activeLoans.length})'),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Overdue'),
                  if (overdueLoans.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppTheme.overdueColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${overdueLoans.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Tab(text: 'Returned (${returnedLoans.length})'),
            Tab(text: 'Borrowers (${borrowers.length})'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'borrowed-fab',
        onPressed: () {
          if (_tabController.index == 3) {
            showBorrowerFormSheet(context, controller);
          } else {
            showLendItemSheet(context, controller);
          }
        },
        icon: const Icon(Icons.handshake_rounded),
        label: const Text('Lend Item'),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildLoansTab(
            loans: activeLoans,
            emptyIcon: Icons.handshake_outlined,
            emptyTitle: 'Nothing currently borrowed',
            emptyMessage: 'Keep track of who borrowed your tools, keys, or books and when they are due back.',
            showAction: true,
          ),
          _buildLoansTab(
            loans: overdueLoans,
            emptyIcon: Icons.verified_rounded,
            emptyTitle: 'No overdue items',
            emptyMessage: 'Great! Every borrowed item is still within its return date.',
            showAction: false,
          ),
          _buildLoansTab(
            loans: returnedLoans,
            emptyIcon: Icons.history_rounded,
            emptyTitle: 'No returned history yet',
            emptyMessage: 'Returned loans will appear here for future reference.',
            showAction: false,
          ),
          _buildBorrowersTab(borrowers),
        ],
      ),
    );
  }

  Widget _buildLoansTab({
    required List<LoanModel> loans,
    required IconData emptyIcon,
    required String emptyTitle,
    required String emptyMessage,
    required bool showAction,
  }) {
    final controller = widget.controller;
    final colors = Theme.of(context).colorScheme;

    if (loans.isEmpty) {
      return EmptyStateView(
        icon: emptyIcon,
        title: emptyTitle,
        message: emptyMessage,
        actionLabel: showAction ? 'Lend an Item' : null,
        onAction: showAction ? () => showLendItemSheet(context, controller) : null,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: loans.length,
      itemBuilder: (context, index) {
        final loan = loans[index];
        final item = controller.itemById(loan.itemId);
        final borrower = controller.borrowerById(loan.borrowerId);
        final isOverdue = loan.isOverdue();
        final catOpt = AppConstants.categoryOptionFor(item?.category ?? 'Other');

        final statusColor = loan.isReturned
            ? AppTheme.availableColor
            : isOverdue
                ? AppTheme.overdueColor
                : AppTheme.borrowedColor;

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: item == null
                  ? null
                  : () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ItemDetailsScreen(
                            controller: controller,
                            itemId: item.id!,
                          ),
                        ),
                      ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        KeyKeeperPhoto(
                          file: controller.resolvePhotoFileSync(item?.photoFileName),
                          width: 52,
                          height: 52,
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
                                item?.name ?? 'Removed Item',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Icon(Icons.person_rounded, size: 14, color: colors.primary),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      '${borrower?.name ?? 'Unknown'} • Qty ${loan.quantity}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            loan.isReturned
                                ? 'Returned'
                                : isOverdue
                                    ? 'Overdue'
                                    : 'Borrowed',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Lent: ${AppFormatters.date(loan.borrowDate)}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        if (loan.isReturned && loan.returnedDate != null)
                          Text(
                            'Returned: ${AppFormatters.date(loan.returnedDate!)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.availableColor,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        else if (loan.dueDate != null)
                          Text(
                            '${AppFormatters.date(loan.dueDate!)} (${AppFormatters.relativeDue(loan.dueDate!)})',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isOverdue ? AppTheme.overdueColor : colors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                    if (loan.notes.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        loan.notes,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontStyle: FontStyle.italic,
                            ),
                      ),
                    ],
                    if (loan.isActive) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () => _markReturned(loan),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              visualDensity: VisualDensity.compact,
                            ),
                            icon: const Icon(Icons.assignment_turned_in_rounded, size: 17),
                            label: const Text('Mark Returned'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBorrowersTab(List<BorrowerModel> borrowers) {
    final controller = widget.controller;
    final colors = Theme.of(context).colorScheme;

    if (borrowers.isEmpty) {
      return EmptyStateView(
        icon: Icons.people_outline_rounded,
        title: 'No borrowers saved',
        message: 'Save friends, neighbors, or family members to record who borrowed your household items.',
        actionLabel: 'Add Borrower',
        onAction: () => showBorrowerFormSheet(context, controller),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: borrowers.length,
      itemBuilder: (context, index) {
        final borrower = borrowers[index];
        final loans = controller.loansForBorrower(borrower.id!);
        final activeCount = loans.where((l) => l.isActive).length;
        final overdueCount = loans.where((l) => l.isOverdue()).length;

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card(
            child: ListTile(
              contentPadding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
              leading: CircleAvatar(
                backgroundColor: overdueCount > 0
                    ? AppTheme.overdueColor.withValues(alpha: 0.16)
                    : colors.primaryContainer,
                child: Text(
                  borrower.name.isNotEmpty ? borrower.name[0].toUpperCase() : '?',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: overdueCount > 0 ? AppTheme.overdueColor : colors.primary,
                  ),
                ),
              ),
              title: Text(borrower.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                [
                  if (borrower.relationship.isNotEmpty) borrower.relationship,
                  if (borrower.phone.isNotEmpty) borrower.phone,
                  '$activeCount active • ${loans.length} total',
                ].join(' • '),
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'lend') {
                    await showLendItemSheet(context, controller, preselectedBorrower: borrower);
                  } else if (value == 'edit') {
                    await showBorrowerFormSheet(context, controller, existing: borrower);
                  } else if (value == 'delete') {
                    final ok = await showConfirmDialog(
                      context,
                      title: 'Delete "${borrower.name}"?',
                      message: 'This will also remove ${loans.length} loan record${loans.length == 1 ? '' : 's'} linked to this borrower.',
                    );
                    if (ok && context.mounted) {
                      await controller.deleteBorrower(borrower.id!);
                      if (context.mounted) AppSnackBar.show(context, 'Deleted borrower "${borrower.name}"');
                    }
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'lend', child: ListTile(dense: true, leading: Icon(Icons.handshake_outlined), title: Text('Lend Item'))),
                  PopupMenuItem(value: 'edit', child: ListTile(dense: true, leading: Icon(Icons.edit_outlined), title: Text('Edit'))),
                  PopupMenuItem(value: 'delete', child: ListTile(dense: true, leading: Icon(Icons.delete_outline, color: Colors.red), title: Text('Delete', style: TextStyle(color: Colors.red)))),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
