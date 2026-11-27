import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/actions/sell_item_action.dart';
import 'package:invenman/app/core/error_text.dart';
import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/app/providers/privacy_provider.dart';
import 'package:invenman/components/common/dialogs/confirm_dialog.dart';
import 'package:invenman/components/sales/sell_form/sell_customer_section.dart';
import 'package:invenman/components/sales/sell_form/sell_form_parts.dart';
import 'package:invenman/components/sales/sell_form/sell_payment_section.dart';
import 'package:invenman/components/sales/sell_form/sell_setup_section.dart';
import 'package:invenman/controllers/sell_form_controller.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/services/media/image_service.dart';
import 'package:invenman/theme/app_ui.dart';

/// Resolves to the outcome once the sale is recorded, or null if cancelled.
/// The dialog announces the change through DataChanges itself.
Future<SaleOutcome?> showSellItemDialog(BuildContext context, Item item) {
  return showDialog<SaleOutcome>(
    context: context,
    builder: (_) => SellItemDialog(item: item),
  );
}

/// Pops with a SaleOutcome when the sale is recorded.
class SellItemDialog extends StatefulWidget {
  final Item item;

  const SellItemDialog({super.key, required this.item});

  @override
  State<SellItemDialog> createState() => _SellItemDialogState();
}

class _SellItemDialogState extends State<SellItemDialog> {
  final _formKey = GlobalKey<FormState>();
  late final SellFormController _controller = SellFormController(widget.item);

  @override
  void initState() {
    super.initState();
    _controller.loadEmailHint();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(errorText(error)),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  Future<void> _addDocuments() async {
    try {
      await _controller.pickDocuments(
        (current) => ImageService.pickAndProcessInstallmentImages(
          existingPaths: current,
          context: context,
        ),
      );
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  Future<bool> _confirmLoss() {
    final c = _controller;
    final hidden = context.read<PrivacyProvider>().hideSensitiveValues;
    final total = MoneyUtils.text(c.lossTotal);
    final perUnit = MoneyUtils.text(c.lossPerUnit);

    return showConfirmDialog(
      context,
      title: 'Sell below cost?',
      message: hidden
          ? 'This price is below the cost price, so the sale records a loss.'
          : 'This sale loses $total ($perUnit per unit) against the cost price.',
      confirmLabel: 'Record at a loss',
      cancelLabel: 'Change price',
    );
  }

  Future<void> _submit() async {
    if (_controller.busy) return;
    if (!_formKey.currentState!.validate()) return;

    try {
      final outcome = await _controller.submit(confirmLoss: _confirmLoss);
      if (outcome == null || !mounted) return;
      Navigator.pop(context, outcome);
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final item = widget.item;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppUi.cardRadius),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Form(
            key: _formKey,
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) {
                final c = _controller;
                return AbsorbPointer(
                  absorbing: c.submitting,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sell ${item.name}',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Available stock: ${item.quantity}',
                          style: AppUi.figure(
                            TextStyle(
                              fontSize: 14,
                              color: cs.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        SellSetupSection(controller: c),
                        const SizedBox(height: 18),
                        SellCustomerSection(controller: c),
                        const SizedBox(height: 18),
                        SellPaymentSection(
                          controller: c,
                          onAddDocuments: _addDocuments,
                        ),
                        if (item.warranties.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          const SellSectionTitle('Warranties included'),
                          const SizedBox(height: 10),
                          SellWarrantyChips(warranties: item.warranties),
                        ],
                        const SizedBox(height: 22),
                        _Actions(
                          submitting: c.submitting,
                          busy: c.busy,
                          onSubmit: _submit,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  final bool submitting;
  final bool busy;
  final VoidCallback onSubmit;

  const _Actions({
    required this.submitting,
    required this.busy,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: submitting ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton(
            onPressed: busy ? null : onSubmit,
            child: submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  )
                : const Text('Record sale'),
          ),
        ),
      ],
    );
  }
}
