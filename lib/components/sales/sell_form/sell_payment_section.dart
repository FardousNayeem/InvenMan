import 'package:flutter/material.dart';

import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/components/common/app_text_field.dart';
import 'package:invenman/components/common/media/image_gallery.dart';
import 'package:invenman/components/sales/sell_form/sell_form_parts.dart';
import 'package:invenman/controllers/sell_form_controller.dart';
import 'package:invenman/theme/app_ui.dart';

/// Direct or installment, and for installments the months, down payment,
/// breakdown and documents.
class SellPaymentSection extends StatelessWidget {
  final SellFormController controller;
  final VoidCallback onAddDocuments;

  const SellPaymentSection({
    super.key,
    required this.controller,
    required this.onAddDocuments,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = controller;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SellSectionTitle('Payment type'),
        const SizedBox(height: 10),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment<String>(
              value: PaymentTypes.direct,
              label: Text('Direct'),
              icon: Icon(Icons.payments_outlined),
            ),
            ButtonSegment<String>(
              value: PaymentTypes.installment,
              label: Text('Installment'),
              icon: Icon(Icons.calendar_month_outlined),
            ),
          ],
          selected: {c.paymentType},
          onSelectionChanged: (value) => c.setPaymentType(value.first),
        ),
        if (c.isInstallment) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: c.installmentMonths,
                  label: 'Installment months',
                  keyboardType: TextInputType.number,
                  validator: c.validateMonths,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppTextField(
                  controller: c.downPayment,
                  label: 'Down payment',
                  hint: '0 if none',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: c.validateDownPayment,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Breakdown(controller: c),
          const SizedBox(height: 16),
          const SellSectionTitle('Documents'),
          const SizedBox(height: 6),
          Text(
            'Optional. Add photos of the agreement or ID.',
            style: TextStyle(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          AppImageStrip(
            paths: c.documents.paths,
            wrap: true,
            busy: c.picking,
            maxCount: c.documents.maxCount,
            addLabel: 'Add photos',
            viewerTitle: 'Documents',
            onAdd: onAddDocuments,
            onRemove: c.removeDocument,
          ),
        ],
      ],
    );
  }
}

class _Breakdown extends StatelessWidget {
  final SellFormController controller;

  const _Breakdown({required this.controller});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = controller;
    final valid = c.hasValidMonths;

    final lines = [
      SellBreakdownLine(label: 'Total sale', value: c.total.toStringAsFixed(2)),
      SellBreakdownLine(
        label: 'Down payment',
        value: c.effectiveDownPayment.toStringAsFixed(2),
      ),
      SellBreakdownLine(
        label: 'Financed amount',
        value: c.financed.toStringAsFixed(2),
      ),
      SellBreakdownLine(
        label: 'Approx. monthly',
        value: valid ? c.monthly.toStringAsFixed(2) : '-',
      ),
      SellBreakdownLine(
        label: 'First due',
        value: valid ? DateTimeUtils.compactCalendarDate(c.firstDueDate) : '-',
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppUi.innerRadius),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Installment plan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < lines.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            lines[i],
          ],
          const SizedBox(height: 12),
          Text(
            'The balance after the down payment is split evenly across the months.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
