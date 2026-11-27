import 'package:flutter/material.dart';

import 'package:invenman/components/common/sensitive_value_text.dart';
import 'package:invenman/components/installment/installment_status_style.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/theme/app_ui.dart';

/// Item name, customer and chips in the collapsing app bar.
class InstallmentDetailsHeader extends StatelessWidget {
  final InstallmentPlan plan;

  const InstallmentDetailsHeader({super.key, required this.plan});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final customerName = (plan.customerName ?? '').trim();
    final docs = plan.installmentImagePaths.length;
    final subtitleStyle = TextStyle(
      fontSize: 16,
      height: 1.2,
      color: cs.onSurfaceVariant,
      fontWeight: FontWeight.w700,
    );

    return Align(
      alignment: Alignment.bottomLeft,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            plan.itemName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 30,
              height: 1.05,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 10),
          if (customerName.isEmpty)
            Text('No customer details', style: subtitleStyle)
          else
            SensitiveValueText(visibleText: customerName, style: subtitleStyle),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _HeaderChip(icon: Icons.category_rounded, label: plan.category),
              _HeaderChip(
                icon: Icons.flag_rounded,
                label: installmentPlanStatusLabel(plan.status),
                iconColor: installmentPlanStatusColor(cs, plan.status),
              ),
              _HeaderChip(
                icon: Icons.calendar_month_rounded,
                label: plan.durationMonths == 1
                    ? '1 month'
                    : '${plan.durationMonths} months',
              ),
              if (docs > 0)
                _HeaderChip(
                  icon: Icons.collections_outlined,
                  label: docs == 1 ? '1 document' : '$docs documents',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  const _HeaderChip({required this.icon, required this.label, this.iconColor});

  final IconData icon;
  final String label;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppUi.pillRadius),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: iconColor ?? cs.onSurfaceVariant),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              height: 1,
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
