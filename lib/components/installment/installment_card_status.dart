import 'package:flutter/material.dart';

import 'package:invenman/components/common/card_panel.dart';
import 'package:invenman/components/common/responsive_card_utils.dart';
import 'package:invenman/components/common/status_pill.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/theme/app_ui.dart';

class InstallmentCardStatusFooter extends StatelessWidget {
  final InstallmentPlan plan;
  final String thisMonthStatus;
  final String planStatusLabel;
  final Color planStatusColor;
  final Color currentMonthColor;
  final double progressValue;
  final bool compact;

  const InstallmentCardStatusFooter({
    super.key,
    required this.plan,
    required this.thisMonthStatus,
    required this.planStatusLabel,
    required this.planStatusColor,
    required this.currentMonthColor,
    required this.progressValue,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final statusChips = [
      StatusPill(label: thisMonthStatus, color: currentMonthColor),
      StatusPill(label: 'Plan: $planStatusLabel', color: planStatusColor),
      if (plan.installmentImagePaths.isNotEmpty)
        StatusPill(
          label: plan.installmentImagePaths.length == 1
              ? '1 document'
              : '${plan.installmentImagePaths.length} documents',
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
    ];

    if (compact) {
      return CardPanel(
        title: 'Status',
        compact: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ResponsiveChipWrap(
              spacing: 8,
              runSpacing: 8,
              children: statusChips,
            ),
            const SizedBox(height: 14),
            _ProgressStrip(
              value: progressValue,
              color: planStatusColor,
              label: 'Completion',
            ),
          ],
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 7,
          child: ResponsiveChipWrap(
            spacing: 10,
            runSpacing: 10,
            children: statusChips,
          ),
        ),
        const SizedBox(width: 22),
        Expanded(
          flex: 5,
          child: _ProgressPanel(
            child: _ProgressStrip(
              value: progressValue,
              color: planStatusColor,
              label: 'Completion',
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressPanel extends StatelessWidget {
  final Widget child;

  const _ProgressPanel({required this.child});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.40),
        borderRadius: BorderRadius.circular(AppUi.innerRadius),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: child,
    );
  }
}

class _ProgressStrip extends StatelessWidget {
  final double value;
  final Color color;
  final String label;

  const _ProgressStrip({
    required this.value,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final percent = (value * 100).round();

    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14.6,
            fontWeight: FontWeight.w800,
            color: cs.onSurfaceVariant,
            letterSpacing: 0.1,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppUi.pillRadius),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value),
              duration: const Duration(milliseconds: 550),
              curve: Curves.easeOutCubic,
              builder: (context, animatedValue, _) {
                return LinearProgressIndicator(
                  value: animatedValue,
                  minHeight: 11,
                  backgroundColor: cs.surfaceContainer,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                );
              },
            ),
          ),
        ),
        const SizedBox(width: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(
            '$percent%',
            key: ValueKey(percent),
            style: AppUi.figure(TextStyle(fontSize: 13.6, color: cs.onSurface)),
          ),
        ),
      ],
    );
  }
}
