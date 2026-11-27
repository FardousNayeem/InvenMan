import 'package:flutter/material.dart';

import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/components/common/interactive_card_shell.dart';
import 'package:invenman/components/common/responsive_card_utils.dart';
import 'package:invenman/components/installment/installment_card_panels.dart';
import 'package:invenman/components/installment/installment_card_status.dart';
import 'package:invenman/components/installment/installment_status_style.dart';
import 'package:invenman/models/installment_plan.dart';

class InstallmentCard extends StatelessWidget {
  final InstallmentPlan plan;

  /// One of [InstallmentPlanStatuses], derived from the payment rows.
  final String status;
  final String dueLabel;
  final bool isLate;
  final bool isDueNow;
  final String formattedStartDate;
  final String formattedNextDueDate;
  final VoidCallback? onTap;

  const InstallmentCard({
    super.key,
    required this.plan,
    required this.status,
    required this.dueLabel,
    required this.isLate,
    required this.isDueNow,
    required this.formattedStartDate,
    required this.formattedNextDueDate,
    this.onTap,
  });

  Color _dueColor(ColorScheme cs) {
    if (isLate) return cs.error;
    if (isDueNow) return cs.primary;
    return cs.onSurfaceVariant;
  }

  double _progressValue() {
    if (plan.durationMonths <= 0) return 0;

    if (status == InstallmentPlanStatuses.completed ||
        MoneyUtils.isZero(plan.remainingBalance)) {
      return 1.0;
    }

    final value = plan.paidMonths / plan.durationMonths;
    return value.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final compact = ResponsiveCardUtils.isCompact(context, breakpoint: 820);

    return InteractiveCardShell(
      onTap: onTap,
      borderRadius: compact ? 24 : 28,
      child: Padding(
        padding: EdgeInsets.all(compact ? 14 : 18),
        child: compact
            ? _InstallmentCardCompact(
                plan: plan,
                thisMonthStatus: dueLabel,
                formattedStartDate: formattedStartDate,
                formattedNextDueDate: formattedNextDueDate,
                planStatusColor: installmentPlanStatusColor(cs, status),
                planStatusLabel: installmentPlanStatusLabel(status),
                currentMonthColor: _dueColor(cs),
                progressValue: _progressValue(),
                money: MoneyUtils.text,
              )
            : _InstallmentCardWide(
                plan: plan,
                thisMonthStatus: dueLabel,
                formattedStartDate: formattedStartDate,
                formattedNextDueDate: formattedNextDueDate,
                planStatusColor: installmentPlanStatusColor(cs, status),
                planStatusLabel: installmentPlanStatusLabel(status),
                currentMonthColor: _dueColor(cs),
                progressValue: _progressValue(),
                money: MoneyUtils.text,
              ),
      ),
    );
  }
}

class _InstallmentCardWide extends StatelessWidget {
  final InstallmentPlan plan;
  final String thisMonthStatus;
  final String formattedStartDate;
  final String formattedNextDueDate;
  final Color planStatusColor;
  final String planStatusLabel;
  final Color currentMonthColor;
  final double progressValue;
  final String Function(num) money;

  const _InstallmentCardWide({
    required this.plan,
    required this.thisMonthStatus,
    required this.formattedStartDate,
    required this.formattedNextDueDate,
    required this.planStatusColor,
    required this.planStatusLabel,
    required this.currentMonthColor,
    required this.progressValue,
    required this.money,
  });

  @override
  Widget build(BuildContext context) {
    final details = InstallmentCardDetails.fromPlan(
      plan: plan,
      formattedStartDate: formattedStartDate,
      formattedNextDueDate: formattedNextDueDate,
      money: money,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: InstallmentCardDetailsPanel(
                  plan: plan,
                  details: details,
                  compact: false,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: InstallmentCardCustomerPanel(
                  details: details,
                  compact: false,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        InstallmentCardStatusFooter(
          plan: plan,
          thisMonthStatus: thisMonthStatus,
          planStatusLabel: planStatusLabel,
          planStatusColor: planStatusColor,
          currentMonthColor: currentMonthColor,
          progressValue: progressValue,
          compact: false,
        ),
      ],
    );
  }
}

class _InstallmentCardCompact extends StatelessWidget {
  final InstallmentPlan plan;
  final String thisMonthStatus;
  final String formattedStartDate;
  final String formattedNextDueDate;
  final Color planStatusColor;
  final String planStatusLabel;
  final Color currentMonthColor;
  final double progressValue;
  final String Function(num) money;

  const _InstallmentCardCompact({
    required this.plan,
    required this.thisMonthStatus,
    required this.formattedStartDate,
    required this.formattedNextDueDate,
    required this.planStatusColor,
    required this.planStatusLabel,
    required this.currentMonthColor,
    required this.progressValue,
    required this.money,
  });

  @override
  Widget build(BuildContext context) {
    final details = InstallmentCardDetails.fromPlan(
      plan: plan,
      formattedStartDate: formattedStartDate,
      formattedNextDueDate: formattedNextDueDate,
      money: money,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InstallmentCardDetailsPanel(
          plan: plan,
          details: details,
          compact: true,
        ),
        const SizedBox(height: 12),
        InstallmentCardCustomerPanel(details: details, compact: true),
        const SizedBox(height: 12),
        InstallmentCardStatusFooter(
          plan: plan,
          thisMonthStatus: thisMonthStatus,
          planStatusLabel: planStatusLabel,
          planStatusColor: planStatusColor,
          currentMonthColor: currentMonthColor,
          progressValue: progressValue,
          compact: true,
        ),
      ],
    );
  }
}
