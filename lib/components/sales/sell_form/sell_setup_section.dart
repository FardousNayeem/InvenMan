import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/app/providers/privacy_provider.dart';
import 'package:invenman/components/common/app_text_field.dart';
import 'package:invenman/components/common/sensitive_value_text.dart';
import 'package:invenman/components/sales/sell_form/sell_form_parts.dart';
import 'package:invenman/controllers/sell_form_controller.dart';
import 'package:invenman/theme/app_ui.dart';

/// Estimated profit, quantity, unit price, total and sold colors.
class SellSetupSection extends StatelessWidget {
  final SellFormController controller;

  const SellSetupSection({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = controller;
    final profit = c.estimatedProfit;
    // A red figure under the mask would still reveal a loss.
    final hidden = context.watch<PrivacyProvider>().hideSensitiveValues;
    final profitColor = MoneyUtils.isNegative(profit) && !hidden
        ? cs.error
        : cs.onSecondaryContainer;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cs.secondaryContainer,
            borderRadius: BorderRadius.circular(AppUi.innerRadius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Estimated profit',
                style: TextStyle(
                  fontSize: 13,
                  color: cs.onSecondaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              SensitiveValueText(
                visibleText: profit.toStringAsFixed(2),
                style: AppUi.figure(
                  TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: profitColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const SellSectionTitle('Sale setup'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                controller: c.quantity,
                label: 'Quantity',
                keyboardType: TextInputType.number,
                validator: c.validateQuantity,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppTextField(
                controller: c.sellPrice,
                label: 'Unit price',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: c.validatePrice,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cs.onSurface.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(AppUi.innerRadius),
          ),
          child: Row(
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 18,
                color: cs.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Text(
                'Total: ',
                style: TextStyle(
                  fontSize: 13.5,
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Expanded(
                child: Text(
                  c.total.toStringAsFixed(2),
                  textAlign: TextAlign.right,
                  style: AppUi.figure(
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (c.item.colors.isNotEmpty) ...[
          const SizedBox(height: 18),
          const SellSectionTitle('Sold colors'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final color in c.item.colors)
                FilterChip(
                  selected: c.isColorSelected(color),
                  label: Text(color),
                  onSelected: (_) => c.toggleColor(color),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
