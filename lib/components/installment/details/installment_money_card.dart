import 'package:flutter/material.dart';

import 'package:invenman/components/common/info_row.dart';
import 'package:invenman/components/common/money_text.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/theme/app_ui.dart';

class InstallmentMoneyCard extends StatelessWidget {
  final InstallmentPlan plan;
  final double totalCollected;
  final double paidTowardInstallments;

  const InstallmentMoneyCard({
    super.key,
    required this.plan,
    required this.totalCollected,
    required this.paidTowardInstallments,
  });

  Widget _tile(String label, double value, IconData icon) {
    return Expanded(
      child: AppMetricTile(
        label: label,
        sensitiveText: MoneyText.format(value),
        isSensitive: true,
        icon: icon,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(width: AppUi.tileGap);

    return AppSectionCard(
      title: 'Money',
      child: Column(
        children: [
          Row(
            children: [
              _tile(
                'Total price',
                plan.totalAmount,
                Icons.receipt_long_outlined,
              ),
              gap,
              _tile('Down payment', plan.downPayment, Icons.savings_outlined),
            ],
          ),
          const SizedBox(height: AppUi.tileGap),
          Row(
            children: [
              _tile(
                'Financed',
                plan.financedAmount,
                Icons.credit_score_outlined,
              ),
              gap,
              _tile('Collected', totalCollected, Icons.payments_outlined),
            ],
          ),
          const SizedBox(height: 16),
          InfoRow(
            label: 'Installments paid',
            value: MoneyText.format(paidTowardInstallments),
            labelWidth: 128,
            sensitive: true,
            figure: true,
          ),
          const SizedBox(height: 8),
          InfoRow(
            label: 'Remaining',
            value: MoneyText.format(plan.remainingBalance),
            labelWidth: 128,
            sensitive: true,
            figure: true,
          ),
        ],
      ),
    );
  }
}
