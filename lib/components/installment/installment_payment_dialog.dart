import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/app/providers/privacy_provider.dart';
import 'package:invenman/components/common/dialogs/app_form_dialog.dart';
import 'package:invenman/components/common/info_row.dart';
import 'package:invenman/components/common/money_text.dart';
import 'package:invenman/models/installment_payment.dart';
import 'package:invenman/theme/app_ui.dart';

/// Saves the row and returns the confirmation to show. Throws to keep the
/// dialog open with the error inline.
typedef InstallmentPaymentSubmit =
    Future<String> Function({
      required double? amount,
      required DateTime paidDate,
      required String note,
    });

/// Resolves to the confirmation message, or null when cancelled.
Future<String?> showInstallmentPaymentDialog(
  BuildContext context, {
  required InstallmentPayment payment,
  required DateTime planStartDate,
  required double planRemaining,
  required double ceiling,
  required InstallmentPaymentSubmit onSubmit,
}) async {
  String? message;
  final saved = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => InstallmentPaymentDialog(
      payment: payment,
      planStartDate: planStartDate,
      planRemaining: planRemaining,
      ceiling: ceiling,
      onSubmit: ({required amount, required paidDate, required note}) async {
        message = await onSubmit(
          amount: amount,
          paidDate: paidDate,
          note: note,
        );
        return message!;
      },
    ),
  );
  return saved == true ? message : null;
}

class InstallmentPaymentDialog extends StatefulWidget {
  final InstallmentPayment payment;
  final DateTime planStartDate;
  final double planRemaining;

  /// Most money this row can take now; see the details controller.
  final double ceiling;
  final InstallmentPaymentSubmit onSubmit;

  const InstallmentPaymentDialog({
    super.key,
    required this.payment,
    required this.planStartDate,
    required this.planRemaining,
    required this.ceiling,
    required this.onSubmit,
  });

  @override
  State<InstallmentPaymentDialog> createState() =>
      _InstallmentPaymentDialogState();
}

class _InstallmentPaymentDialogState extends State<InstallmentPaymentDialog> {
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late final DateTime _firstDate;
  late final DateTime _lastDate;
  late DateTime _paidDate;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController()
      ..addListener(() => setState(() {}));
    _noteController = TextEditingController(text: widget.payment.note ?? '');

    // The paid date may fall between the plan start and today.
    final now = DateTime.now();
    _lastDate = DateTime(now.year, now.month, now.day);
    final start = widget.planStartDate.toLocal();
    final startDay = DateTime(start.year, start.month, start.day);
    _firstDate = startDay.isAfter(_lastDate) ? _lastDate : startDay;
    _paidDate = _lastDate;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  /// Empty counts as 0; null means the text is not a number.
  double? get _parsedAmount {
    final raw = _amountController.text.trim().replaceAll(',', '');
    if (raw.isEmpty) return 0;
    return double.tryParse(raw);
  }

  bool get _isNoteOnly {
    final amount = _parsedAmount;
    return amount != null && amount <= 0;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _paidDate,
      firstDate: _firstDate,
      lastDate: _lastDate,
    );
    if (picked == null || !mounted) return;
    setState(() => _paidDate = picked);
  }

  Future<bool> _submit() async {
    await widget.onSubmit(
      amount: _parsedAmount,
      paidDate: _paidDate,
      note: _noteController.text,
    );
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hide = context.watch<PrivacyProvider>().hideSensitiveValues;
    final payment = widget.payment;
    final leftThisMonth =
        MoneyUtils.whole(payment.amountDue) -
        MoneyUtils.round(payment.amountPaid);
    final canAddMoney = widget.ceiling > MoneyUtils.epsilon;

    final helper = !canAddMoney
        ? 'Nothing is left to pay. You can still change the note.'
        : hide
        ? 'Enter 0 to change only the note.'
        : 'Up to ${MoneyText.format(widget.ceiling)}. Enter 0 to change only the note.';

    Widget line(String label, double value) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InfoRow(
        label: label,
        value: MoneyText.format(value),
        labelWidth: 120,
        sensitive: true,
        figure: true,
      ),
    );

    return AppFormDialog(
      title: payment.amountPaid > 0 ? 'Add payment' : 'Record payment',
      primaryLabel: _isNoteOnly ? 'Save note' : 'Save payment',
      onSubmit: _submit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Month ${payment.installmentNumber}, due ${DateTimeUtils.compactCalendarDate(payment.dueDate)}',
            style: TextStyle(
              fontSize: 13,
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          line('Amount due', payment.amountDue),
          line('Already paid', payment.amountPaid),
          line('Left this month', leftThisMonth > 0 ? leftThisMonth : 0),
          line('Left on plan', widget.planRemaining),
          const SizedBox(height: 8),
          if (canAddMoney) ...[
            TextField(
              controller: _amountController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: AppUi.figure(),
              decoration: InputDecoration(
                labelText: 'Amount received now',
                hintText: '0',
                helperText: helper,
                helperMaxLines: 2,
              ),
            ),
            const SizedBox(height: 14),
            _PaidDateField(
              label: _isNoteOnly
                  ? 'Paid date stays as it was'
                  : 'Paid on ${DateTimeUtils.compactDate(_paidDate)}',
              muted: _isNoteOnly,
              onTap: _isNoteOnly ? null : _pickDate,
            ),
          ] else
            Text(
              helper,
              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
            ),
          const SizedBox(height: 14),
          TextField(
            controller: _noteController,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Note',
              hintText: 'Optional',
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Paying more or less than the amount due changes the later months.',
            style: TextStyle(
              fontSize: 12.5,
              color: cs.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _PaidDateField extends StatelessWidget {
  final String label;
  final bool muted;
  final VoidCallback? onTap;

  const _PaidDateField({
    required this.label,
    required this.muted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(AppUi.innerRadius),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppUi.innerRadius),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_rounded,
              size: 18,
              color: cs.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: muted ? cs.onSurfaceVariant : cs.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
