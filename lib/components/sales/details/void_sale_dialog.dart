import 'package:flutter/material.dart';

import 'package:invenman/app/core/error_text.dart';
import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/components/common/dialogs/app_form_dialog.dart';
import 'package:invenman/components/common/money_text.dart';
import 'package:invenman/controllers/sale_details_controller.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/theme/app_ui.dart';

/// True once the sale was voided.
Future<bool> showVoidSaleDialog(
  BuildContext context,
  SaleDetailsController controller,
) async {
  final voided = await showDialog<bool>(
    context: context,
    builder: (_) => _VoidSaleDialog(controller: controller),
  );
  return voided == true;
}

class _VoidSaleDialog extends StatefulWidget {
  final SaleDetailsController controller;

  const _VoidSaleDialog({required this.controller});

  @override
  State<_VoidSaleDialog> createState() => _VoidSaleDialogState();
}

class _VoidSaleDialogState extends State<_VoidSaleDialog> {
  final TextEditingController _reason = TextEditingController();
  late final Future<InstallmentPlan?> _plan = widget.controller.fetchPlan();
  bool _restock = true;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<bool> _submit() async {
    // A failed plan lookup only hides the collected amount; voiding still
    // works.
    try {
      await _plan;
    } catch (_) {}
    await widget.controller.voidSale(restock: _restock, reason: _reason.text);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sale = widget.controller.sale;
    final units = sale.quantitySold;

    return AppFormDialog(
      title: 'Void this sale?',
      primaryLabel: 'Void sale',
      cancelLabel: 'Keep sale',
      destructive: true,
      onSubmit: _submit,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            sale.isInstallment
                ? 'The sale, its installment plan and all its payments are deleted. A note is kept in history.'
                : 'The sale is deleted. A note is kept in history.',
          ),
          const SizedBox(height: 12),
          if (sale.itemId != null)
            CheckboxListTile(
              value: _restock,
              onChanged: (value) => setState(() => _restock = value ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                'Return $units ${units == 1 ? 'unit' : 'units'} to stock',
              ),
            )
          else
            Text(
              'The item was deleted, so no stock can be returned.',
              style: TextStyle(color: cs.onSurfaceVariant),
            ),
          if (sale.isInstallment) ...[
            const SizedBox(height: 8),
            FutureBuilder<InstallmentPlan?>(
              future: _plan,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator();
                }
                if (snapshot.hasError) {
                  return Text(
                    errorText(snapshot.error!),
                    style: TextStyle(color: cs.error),
                  );
                }
                final plan = snapshot.data;
                if (plan == null || !MoneyUtils.isPositive(plan.totalPaid)) {
                  return const SizedBox.shrink();
                }
                return _CollectedWarning(totalPaid: plan.totalPaid);
              },
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _reason,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Reason',
              hintText: 'Optional',
            ),
          ),
        ],
      ),
    );
  }
}

class _CollectedWarning extends StatelessWidget {
  final double totalPaid;

  const _CollectedWarning({required this.totalPaid});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final style = TextStyle(color: cs.onErrorContainer);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.errorContainer,
        borderRadius: BorderRadius.circular(AppUi.innerRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Already collected: ',
                style: style.copyWith(fontWeight: FontWeight.w700),
              ),
              Flexible(child: MoneyText(totalPaid, style: style)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Settle any refund with the customer yourself. The app stops tracking it.',
            style: style,
          ),
        ],
      ),
    );
  }
}
