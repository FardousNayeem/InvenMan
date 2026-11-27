import 'package:flutter/material.dart';

import 'package:invenman/components/common/responsive_card_utils.dart';
import 'package:invenman/components/common/status_pill.dart';
import 'package:invenman/components/common/warranty_card.dart';
import 'package:invenman/models/sale_record.dart';
import 'package:invenman/theme/app_ui.dart';

/// Payment, color and document pills, the invoice button and the warranty
/// time left, under a sale card.
class SaleCardStatus extends StatelessWidget {
  final SaleRecord sale;
  final Color paymentColor;
  final bool compact;
  final VoidCallback? onInvoice;

  const SaleCardStatus({
    super.key,
    required this.sale,
    required this.paymentColor,
    required this.compact,
    this.onInvoice,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final labelStyle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: cs.onSurfaceVariant,
    );
    final warranties = ResponsiveChipWrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final entry in sale.warranties.entries)
          _WarrantyChip(service: entry.key, months: entry.value, sale: sale),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: compact ? 12 : 16),
        Row(
          children: [
            Expanded(
              child: ResponsiveChipWrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusPill(
                    label: sale.isInstallment ? 'Installment' : 'Direct',
                    color: paymentColor,
                  ),
                  if (sale.soldColors.isNotEmpty)
                    StatusPill(
                      label: 'Colors: ${sale.soldColors.join(', ')}',
                      color: cs.onSurfaceVariant,
                    ),
                  if (sale.isInstallment &&
                      sale.installmentImagePaths.isNotEmpty)
                    StatusPill(
                      label: 'Documents: ${sale.installmentImagePaths.length}',
                      color: cs.onSurfaceVariant,
                    ),
                ],
              ),
            ),
            if (onInvoice != null) ...[
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Invoice',
                onPressed: onInvoice,
                icon: const Icon(Icons.receipt_long_outlined, size: 20),
                style: IconButton.styleFrom(
                  side: BorderSide(color: cs.outlineVariant),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppUi.controlRadius),
                  ),
                ),
              ),
            ],
          ],
        ),
        if (sale.warranties.isNotEmpty) ...[
          SizedBox(height: compact ? 12 : 16),
          if (compact) ...[
            Text('Warranty left', style: labelStyle),
            const SizedBox(height: 8),
            warranties,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Warranty left:', style: labelStyle),
                const SizedBox(width: 10),
                Expanded(child: warranties),
              ],
            ),
        ],
      ],
    );
  }
}

class _WarrantyChip extends StatelessWidget {
  final String service;
  final int months;
  final SaleRecord sale;

  const _WarrantyChip({
    required this.service,
    required this.months,
    required this.sale,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final remaining = warrantyRemainingLabel(sale.soldAt, months);
    final color = remaining == warrantyExpiredLabel ? cs.error : cs.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppUi.controlRadius),
      ),
      child: Text(
        '$service: $remaining',
        style: AppUi.figure(
          TextStyle(fontSize: 12.3, fontWeight: FontWeight.w700, color: color),
        ),
      ),
    );
  }
}
