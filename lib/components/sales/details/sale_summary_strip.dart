import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/providers/privacy_provider.dart';
import 'package:invenman/components/common/inline_badge.dart';
import 'package:invenman/models/sale_record.dart';
import 'package:invenman/theme/app_ui.dart';

/// Payment, category and date badges plus the buyer's name.
class SaleSummaryStrip extends StatelessWidget {
  final SaleRecord sale;
  final String paymentLabel;
  final String formattedDate;

  const SaleSummaryStrip({
    super.key,
    required this.sale,
    required this.paymentLabel,
    required this.formattedDate,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hide = context.watch<PrivacyProvider>().hideSensitiveValues;
    final customer = (sale.customerName ?? '').trim();

    Widget badge(String label, {bool accent = false}) {
      return InlineBadge(
        label: label,
        background: accent
            ? cs.primary.withValues(alpha: 0.12)
            : cs.onSurface.withValues(alpha: 0.06),
        foreground: accent ? cs.primary : cs.onSurfaceVariant,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            badge(paymentLabel, accent: sale.isInstallment),
            if (sale.category.trim().isNotEmpty) badge(sale.category),
            badge(formattedDate),
          ],
        ),
        if (customer.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            hide ? 'Sold to •••••' : 'Sold to $customer',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// Invoice number with the button that opens the invoice sheet.
class SaleInvoiceBar extends StatelessWidget {
  final String? invoiceNumber;
  final VoidCallback? onOpen;

  const SaleInvoiceBar({
    super.key,
    required this.invoiceNumber,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return AppSurfaceCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      boxShadow: const [],
      child: Row(
        children: [
          Icon(Icons.receipt_long_outlined, color: cs.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  invoiceNumber == null ? 'Invoice' : 'Invoice $invoiceNumber',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppUi.figure(
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'View, print, share or email it.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: onOpen,
            icon: const Icon(Icons.description_outlined, size: 18),
            label: const Text('Invoice'),
          ),
        ],
      ),
    );
  }
}
