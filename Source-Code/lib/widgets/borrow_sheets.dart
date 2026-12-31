import 'package:flutter/material.dart';

import '../models/models.dart';
import '../providers/keykeeper_controller.dart';
import '../utils/formatters.dart';
import 'common_widgets.dart';

Future<int?> showBorrowerFormSheet(
  BuildContext context,
  KeyKeeperController controller, {
  BorrowerModel? existing,
}) async {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _BorrowerFormSheet(controller: controller, existing: existing),
  );
}

class _BorrowerFormSheet extends StatefulWidget {
  const _BorrowerFormSheet({required this.controller, this.existing});

  final KeyKeeperController controller;
  final BorrowerModel? existing;

  @override
  State<_BorrowerFormSheet> createState() => _BorrowerFormSheetState();
}

class _BorrowerFormSheetState extends State<_BorrowerFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _relationController;
  late final TextEditingController _notesController;
  bool _saving = false;

  static const _relationships = ['Family', 'Neighbor', 'Friend', 'Colleague', 'Guest'];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _phoneController = TextEditingController(text: widget.existing?.phone ?? '');
    _relationController = TextEditingController(text: widget.existing?.relationship ?? '');
    _notesController = TextEditingController(text: widget.existing?.notes ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _relationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final id = await widget.controller.saveBorrower(
        id: widget.existing?.id,
        name: _nameController.text,
        phone: _phoneController.text,
        relationship: _relationController.text,
        notes: _notesController.text,
      );
      if (mounted) {
        Navigator.of(context).pop(id);
        AppSnackBar.show(
          context,
          widget.existing == null ? 'Borrower added' : 'Borrower updated',
        );
      }
    } catch (e) {
      if (mounted) AppSnackBar.show(context, 'Failed to save borrower: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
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
                widget.existing == null ? 'Add Borrower' : 'Edit Borrower',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Borrower name',
                  hintText: 'e.g., Arjun Kumar, Neighbor Priya',
                  prefixIcon: Icon(Icons.person_rounded),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter borrower name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone / Contact (optional)',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _relationController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Relationship (optional)',
                  hintText: 'Family, Neighbor, Friend...',
                  prefixIcon: Icon(Icons.group_outlined),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _relationships.map((rel) {
                  return ActionChip(
                    label: Text(rel, style: const TextStyle(fontSize: 12)),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _relationController.text = rel),
                  );
                }).toList(),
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
                  label: Text(widget.existing == null ? 'Save Borrower' : 'Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<int?> showLendItemSheet(
  BuildContext context,
  KeyKeeperController controller, {
  ItemModel? preselectedItem,
  BorrowerModel? preselectedBorrower,
}) async {
  final availableItems = controller.items
      .where((item) => controller.availableQtyForItem(item) > 0)
      .toList();
  if (availableItems.isEmpty && preselectedItem == null) {
    AppSnackBar.show(context, 'No available items to lend right now.', isError: true);
    return null;
  }
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _LendItemSheet(
      controller: controller,
      preselectedItem: preselectedItem,
      preselectedBorrower: preselectedBorrower,
    ),
  );
}

class _LendItemSheet extends StatefulWidget {
  const _LendItemSheet({
    required this.controller,
    this.preselectedItem,
    this.preselectedBorrower,
  });

  final KeyKeeperController controller;
  final ItemModel? preselectedItem;
  final BorrowerModel? preselectedBorrower;

  @override
  State<_LendItemSheet> createState() => _LendItemSheetState();
}

class _LendItemSheetState extends State<_LendItemSheet> {
  final _notesController = TextEditingController();
  final _newBorrowerNameController = TextEditingController();
  int? _selectedItemId;
  int? _selectedBorrowerId;
  bool _createInlineBorrower = false;
  int _quantity = 1;
  DateTime _borrowDate = DateTime.now();
  DateTime? _dueDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedItemId = widget.preselectedItem?.id;
    if (_selectedItemId == null) {
      final avail = widget.controller.items
          .where((i) => widget.controller.availableQtyForItem(i) > 0)
          .toList();
      if (avail.isNotEmpty) _selectedItemId = avail.first.id;
    }
    _selectedBorrowerId = widget.preselectedBorrower?.id ??
        (widget.controller.borrowers.isNotEmpty ? widget.controller.borrowers.first.id : null);
    _createInlineBorrower = widget.controller.borrowers.isEmpty;
    _dueDate = AppFormatters.dateOnly(
      DateTime.now().add(Duration(days: widget.controller.defaultLoanDays)),
    );
  }

  @override
  void dispose() {
    _notesController.dispose();
    _newBorrowerNameController.dispose();
    super.dispose();
  }

  ItemModel? get _selectedItem => widget.controller.itemById(_selectedItemId);

  int get _maxQty {
    final item = _selectedItem;
    if (item == null) return 1;
    final avail = widget.controller.availableQtyForItem(item);
    return avail < 1 ? 1 : avail;
  }

  Future<void> _pickBorrowDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _borrowDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() {
        _borrowDate = picked;
        if (_dueDate != null && _dueDate!.isBefore(picked)) {
          _dueDate = picked.add(Duration(days: widget.controller.defaultLoanDays));
        }
      });
    }
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? _borrowDate.add(Duration(days: widget.controller.defaultLoanDays)),
      firstDate: AppFormatters.dateOnly(_borrowDate),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null && mounted) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _submit() async {
    final item = _selectedItem;
    if (item == null || item.id == null) {
      AppSnackBar.show(context, 'Select an item to lend.', isError: true);
      return;
    }
    if (widget.controller.availableQtyForItem(item) < _quantity) {
      AppSnackBar.show(context, 'Not enough quantity available.', isError: true);
      return;
    }

    int? borrowerId = _selectedBorrowerId;
    setState(() => _saving = true);
    try {
      if (_createInlineBorrower || borrowerId == null) {
        final name = _newBorrowerNameController.text.trim();
        if (name.isEmpty) {
          AppSnackBar.show(context, 'Enter borrower name.', isError: true);
          setState(() => _saving = false);
          return;
        }
        borrowerId = await widget.controller.saveBorrower(name: name);
      }
      final loanId = await widget.controller.lendItem(
        itemId: item.id!,
        borrowerId: borrowerId,
        quantity: _quantity,
        borrowDate: _borrowDate,
        dueDate: _dueDate,
        notes: _notesController.text,
      );
      if (mounted) {
        Navigator.of(context).pop(loanId);
        AppSnackBar.show(context, 'Recorded loan for ${item.name}');
      }
    } catch (e) {
      if (mounted) AppSnackBar.show(context, 'Could not record loan: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final colors = Theme.of(context).colorScheme;
    final availableItems = widget.controller.items
        .where((i) => widget.controller.availableQtyForItem(i) > 0 || i.id == _selectedItemId)
        .toList();
    final borrowers = widget.controller.borrowers;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Lend Item',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),

            DropdownButtonFormField<int>(
              value: availableItems.any((i) => i.id == _selectedItemId)
                  ? _selectedItemId
                  : (availableItems.isNotEmpty ? availableItems.first.id : null),
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Item',
                prefixIcon: Icon(Icons.inventory_2_outlined),
              ),
              items: availableItems.map((i) {
                final avail = widget.controller.availableQtyForItem(i);
                return DropdownMenuItem(
                  value: i.id,
                  child: Text('${i.name} ($avail available)', overflow: TextOverflow.ellipsis),
                );
              }).toList(),
              onChanged: (v) {
                setState(() {
                  _selectedItemId = v;
                  _quantity = 1;
                });
              },
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Text('Borrower', style: Theme.of(context).textTheme.labelLarge),
                const Spacer(),
                if (borrowers.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => setState(() => _createInlineBorrower = !_createInlineBorrower),
                    icon: Icon(_createInlineBorrower ? Icons.list_rounded : Icons.person_add_alt_1_rounded, size: 16),
                    label: Text(_createInlineBorrower ? 'Pick saved' : 'New borrower'),
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            if (_createInlineBorrower || borrowers.isEmpty)
              TextField(
                controller: _newBorrowerNameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Borrower name',
                  hintText: 'Who is borrowing this item?',
                  prefixIcon: Icon(Icons.person_rounded),
                ),
              )
            else
              DropdownButtonFormField<int>(
                value: borrowers.any((b) => b.id == _selectedBorrowerId)
                    ? _selectedBorrowerId
                    : borrowers.first.id,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Select borrower',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                items: borrowers.map((b) {
                  final subtitle = b.relationship.isNotEmpty ? ' (${b.relationship})' : '';
                  return DropdownMenuItem(value: b.id, child: Text('${b.name}$subtitle'));
                }).toList(),
                onChanged: (v) => setState(() => _selectedBorrowerId = v),
              ),
            const SizedBox(height: 14),

            // Quantity
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Text('Quantity lent', style: TextStyle(fontWeight: FontWeight.w600)),
                  const Spacer(),
                  IconButton.filledTonal(
                    onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text(
                      '$_quantity',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: _quantity < _maxQty ? () => setState(() => _quantity++) : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _pickBorrowDate,
                    borderRadius: BorderRadius.circular(14),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Borrowed date',
                        prefixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                      ),
                      child: Text(AppFormatters.date(_borrowDate)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: _pickDueDate,
                    borderRadius: BorderRadius.circular(14),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Return due',
                        prefixIcon: const Icon(Icons.event_available_rounded, size: 18),
                        suffixIcon: _dueDate != null
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 16),
                                onPressed: () => setState(() => _dueDate = null),
                              )
                            : null,
                      ),
                      child: Text(_dueDate != null ? AppFormatters.date(_dueDate!) : 'No due date'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _notesController,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'Condition before lending or reminder',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saving ? null : _submit,
                icon: const Icon(Icons.handshake_rounded),
                label: Text(_saving ? 'Saving...' : 'Confirm Lending'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
