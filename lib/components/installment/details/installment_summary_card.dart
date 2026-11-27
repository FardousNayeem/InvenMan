import 'package:flutter/material.dart';

import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/components/common/info_row.dart';
import 'package:invenman/components/common/money_text.dart';
import 'package:invenman/components/installment/installment_status_style.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/theme/app_ui.dart';

const double _labelWidth = 108;

class InstallmentSummaryCard extends StatelessWidget {
  final InstallmentPlan plan;
  final double totalCollected;
  final double paidTowardInstallments;

  const InstallmentSummaryCard({
    super.key,
    required this.plan,
    required this.totalCollected,
    required this.paidTowardInstallments,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final settled =
        plan.isCompleted || MoneyUtils.isZero(plan.remainingBalance);
    final months = plan.durationMonths;

    return AppSectionCard(
      title: 'Plan summary',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: AppMetricTile(
                  label: 'Monthly',
                  sensitiveText: MoneyText.format(plan.monthlyAmount),
                  isSensitive: true,
                  icon: Icons.payments_outlined,
                ),
              ),
              const SizedBox(width: AppUi.tileGap),
              Expanded(
                child: AppMetricTile(
                  label: 'Months paid',
                  valueText: settled
                      ? '$months/$months'
                      : '${plan.paidMonths}/$months',
                  icon: Icons.stacked_line_chart_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppUi.tileGap),
          Row(
            children: [
              Expanded(
                child: AppMetricTile(
                  label: 'Remaining',
                  sensitiveText: MoneyText.format(plan.remainingBalance),
                  isSensitive: true,
                  icon: Icons.account_balance_wallet_outlined,
                ),
              ),
              const SizedBox(width: AppUi.tileGap),
              Expanded(
                child: AppMetricTile(
                  label: 'Status',
                  valueText: installmentPlanStatusLabel(plan.status),
                  icon: Icons.flag_rounded,
                  valueColor: installmentPlanStatusColor(cs, plan.status),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InfoRow(
            label: 'Started',
            value: DateTimeUtils.compactDate(plan.startDate),
            labelWidth: _labelWidth,
            figure: true,
          ),
          const SizedBox(height: 8),
          InfoRow(
            label: 'Next due',
            value: plan.nextDueDate == null
                ? 'Nothing left'
                : DateTimeUtils.compactCalendarDate(plan.nextDueDate),
            labelWidth: _labelWidth,
            figure: true,
          ),
          const SizedBox(height: 8),
          InfoRow(
            label: 'Installments paid',
            value: MoneyText.format(paidTowardInstallments),
            labelWidth: _labelWidth,
            sensitive: true,
            figure: true,
          ),
          const SizedBox(height: 8),
          InfoRow(
            label: 'Collected',
            value: MoneyText.format(totalCollected),
            labelWidth: _labelWidth,
            sensitive: true,
            figure: true,
          ),
          const SizedBox(height: 8),
          InfoRow(
            label: 'Documents',
            value: '${plan.installmentImagePaths.length}',
            labelWidth: _labelWidth,
            figure: true,
          ),
        ],
      ),
    );
  }
}
