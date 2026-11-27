import 'package:flutter/material.dart';

import 'package:invenman/components/installment/details/installment_payment_row.dart';
import 'package:invenman/models/installment_payment.dart';
import 'package:invenman/theme/app_ui.dart';

class InstallmentScheduleCard extends StatelessWidget {
  final List<InstallmentPayment> payments;
  final ValueChanged<InstallmentPayment> onEditPayment;

  const InstallmentScheduleCard({
    super.key,
    required this.payments,
    required this.onEditPayment,
  });

  @override
  Widget build(BuildContext context) {
    if (payments.isEmpty) {
      return const AppSectionCard(
        title: 'Payment schedule',
        child: Text('This plan has no monthly rows. Pull down to refresh.'),
      );
    }

    return AppSectionCard(
      title: 'Payment schedule',
      child: Column(
        children: [
          for (final payment in payments)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InstallmentPaymentRow(
                payment: payment,
                onEdit: () => onEditPayment(payment),
              ),
            ),
        ],
      ),
    );
  }
}
