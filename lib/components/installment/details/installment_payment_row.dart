import 'package:flutter/material.dart';

import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/components/common/info_row.dart';
import 'package:invenman/components/common/money_text.dart';
import 'package:invenman/components/installment/installment_status_style.dart';
import 'package:invenman/models/installment_payment.dart';
import 'package:invenman/theme/app_ui.dart';

/// One month of the payment schedule.
class InstallmentPaymentRow extends StatelessWidget {
  final InstallmentPayment payment;
  final VoidCallback onEdit;

  const InstallmentPaymentRow({
    super.key,
    required this.payment,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final statusColor = installmentRowStatusColor(cs, payment);
    final note = (payment.note ?? '').trim();

    // A row of the schedule list: a hairline on top separates it from the
    // row above, the section card is the only box.
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: cs.outlineVariant)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Month ${payment.installmentNumber}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppUi.pillRadius),
                ),
                child: Text(
                  installmentRowStatusLabel(payment),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MiniInfo(
                  label: 'Due date',
                  value: Text(
                    DateTimeUtils.compactCalendarDate(payment.dueDate),
                    style: _MiniInfo.valueStyle,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MiniInfo(
                  label: 'Amount due',
                  value: MoneyText(
                    payment.amountDue,
                    style: _MiniInfo.valueStyle,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MiniInfo(
                  label: 'Amount paid',
                  value: MoneyText(
                    payment.amountPaid,
                    style: _MiniInfo.valueStyle,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MiniInfo(
                  label: 'Paid date',
                  value: Text(
                    payment.paidDate == null
                        ? 'Not paid'
                        : DateTimeUtils.compactCalendarDate(payment.paidDate),
                    style: _MiniInfo.valueStyle,
                  ),
                ),
              ),
            ],
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 10),
            InfoRow(label: 'Note', value: note, labelWidth: 70, maxLines: 6),
          ],
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonalIcon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_calendar_rounded),
              label: Text(
                payment.isPaid
                    ? 'Edit note'
                    : payment.amountPaid > 0
                    ? 'Add payment'
                    : 'Record payment',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniInfo extends StatelessWidget {
  static final TextStyle valueStyle = AppUi.figure(
    const TextStyle(fontSize: 13.5),
  );

  final String label;
  final Widget value;

  const _MiniInfo({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        value,
      ],
    );
  }
}
