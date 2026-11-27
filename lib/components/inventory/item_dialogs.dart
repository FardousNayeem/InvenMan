import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/core/item_rules.dart';
import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/app/providers/privacy_provider.dart';
import 'package:invenman/components/common/app_text_field.dart';
import 'package:invenman/components/common/dialogs/app_form_dialog.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/theme/app_ui.dart';

typedef RestockSubmit =
    Future<void> Function({
      required int units,
      double? costPrice,
      String? note,
    });

/// Asks for confirmation, runs [delete] and returns true once it is done.
Future<bool> showDeleteItemDialog(
  BuildContext context,
  Item item, {
  required Future<void> Function() delete,
}) async {
  if (item.id == null) return false;
  final deleted = await showDialog<bool>(
    context: context,
    builder: (_) => AppFormDialog(
      title: 'Delete item',
      primaryLabel: 'Delete item',
      destructive: true,
      onSubmit: () async {
        await delete();
        return true;
      },
      child: Text(
        'Delete "${item.name}" and its photos? Past sales and history are kept.',
      ),
    ),
  );
  return deleted == true;
}

/// Records received stock through [restock] and returns true once saved.
Future<bool> showRestockItemDialog(
  BuildContext context,
  Item item, {
  required RestockSubmit restock,
}) async {
  if (item.id == null) return false;
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => RestockItemDialog(item: item, restock: restock),
  );
  return saved == true;
}

class RestockItemDialog extends StatefulWidget {
  final Item item;
  final RestockSubmit restock;

  const RestockItemDialog({
    super.key,
    required this.item,
    required this.restock,
  });

  @override
  State<RestockItemDialog> createState() => _RestockItemDialogState();
}

class _RestockItemDialogState extends State<RestockItemDialog> {
  final _formKey = GlobalKey<FormState>();
  final _unitsController = TextEditingController();
  final _costController = TextEditingController();
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _unitsController.dispose();
    _costController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String? _validateUnits(String? value) {
    final units = int.tryParse(value?.trim() ?? '');
    if (units == null) return 'Enter a whole number';
    if (units <= 0) return 'Must be more than 0';
    if (widget.item.quantity + units > ItemRules.maxQuantity) {
      return 'Stock cannot go above 1,000,000';
    }
    return null;
  }

  String? _validateCost(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final cost = double.tryParse(text);
    if (cost == null || !cost.isFinite) return 'Enter a number';
    if (cost < 0) return 'Cannot be negative';
    if (cost > widget.item.sellingPrice) return 'Cannot be more than MRP';
    return null;
  }

  Future<bool> _submit() async {
    if (!_formKey.currentState!.validate()) return false;
    final costText = _costController.text.trim();
    final note = _noteController.text.trim();
    await widget.restock(
      units: int.parse(_unitsController.text.trim()),
      costPrice: costText.isEmpty ? null : double.parse(costText),
      note: note.isEmpty ? null : note,
    );
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hideValues = context.watch<PrivacyProvider>().hideSensitiveValues;
    final costHint = hideValues
        ? 'Current cost hidden'
        : 'Current: ${MoneyUtils.text(widget.item.costPrice)}';

    return AppFormDialog(
      title: 'Restock',
      primaryLabel: 'Add stock',
      onSubmit: _submit,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.item.name}, ${widget.item.quantity} in stock',
              style: AppUi.figure(
                TextStyle(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _unitsController,
              label: 'Units received',
              keyboardType: TextInputType.number,
              validator: _validateUnits,
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _costController,
              label: 'New cost price (optional)',
              hint: costHint,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: _validateCost,
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _noteController,
              label: 'Note (optional)',
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }
}
