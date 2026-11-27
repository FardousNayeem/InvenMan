import 'package:flutter/material.dart';

import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/components/common/card_panel.dart';
import 'package:invenman/components/common/contact_actions.dart';
import 'package:invenman/components/common/detail_line.dart';
import 'package:invenman/components/common/inline_badge.dart';
import 'package:invenman/components/common/interactive_card_shell.dart';
import 'package:invenman/components/common/responsive_card_utils.dart';
import 'package:invenman/components/sales/sale_card_status.dart';
import 'package:invenman/models/sale_record.dart';
import 'package:invenman/theme/app_ui.dart';

class SaleCard extends StatelessWidget {
  final SaleRecord sale;
  final String formattedDate;
  final VoidCallback? onTap;
  final VoidCallback? onInvoice;

  const SaleCard({
    super.key,
    required this.sale,
    required this.formattedDate,
    this.onTap,
    this.onInvoice,
  });

  @override
  Widget build(BuildContext context) {
    final compact = ResponsiveCardUtils.isCompact(context, breakpoint: 820);
    final cs = Theme.of(context).colorScheme;
    final profitColor = MoneyUtils.isNegative(sale.profit)
        ? cs.error
        : cs.onSurface;
    final paymentColor = sale.isInstallment ? cs.primary : cs.onSurfaceVariant;

    final purchase = _PurchasePanel(
      sale: sale,
      profitColor: profitColor,
      compact: compact,
    );
    final customer = _CustomerPanel(
      sale: sale,
      formattedDate: formattedDate,
      paymentColor: paymentColor,
      compact: compact,
    );

    return InteractiveCardShell(
      onTap: onTap,
      borderRadius: AppUi.cardRadius,
      child: Padding(
        padding: EdgeInsets.all(compact ? 14 : 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (compact) ...[
              purchase,
              const SizedBox(height: 12),
              customer,
            ] else
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: purchase),
                    const SizedBox(width: 16),
                    Expanded(child: customer),
                  ],
                ),
              ),
            SaleCardStatus(
              sale: sale,
              paymentColor: paymentColor,
              compact: compact,
              onInvoice: onInvoice,
            ),
          ],
        ),
      ),
    );
  }
}

class _PurchasePanel extends StatelessWidget {
  final SaleRecord sale;
  final Color profitColor;
  final bool compact;

  const _PurchasePanel({
    required this.sale,
    required this.profitColor,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final itemName = sale.itemName.trim().isEmpty
        ? 'Unnamed item'
        : sale.itemName;
    final category = sale.category.trim();

    DetailLine money(String label, num value, {Color? color, double? width}) {
      return DetailLine(
        label: label,
        sensitiveValue: MoneyUtils.text(value),
        isSensitive: true,
        valueColor: color,
        labelMinWidth: width ?? 72,
      );
    }

    final unitLines = [
      money('Unit cost', sale.costPrice),
      money('Unit price', sale.sellPrice),
      DetailLine(
        label: 'Qty',
        value: '${sale.quantitySold}',
        labelMinWidth: 72,
      ),
    ];
    // The wide layout's right column keeps the default label width.
    final totalLines = [
      money(
        'Total',
        sale.sellPrice * sale.quantitySold,
        width: compact ? null : 56,
      ),
      money(
        'Profit',
        sale.profit,
        color: profitColor,
        width: compact ? null : 56,
      ),
    ];

    return CardPanel(
      title: 'Purchase details',
      compact: compact,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(
                itemName,
                style: TextStyle(
                  fontSize: compact ? 18.5 : 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: compact ? -0.35 : -0.4,
                  height: 1.1,
                ),
              ),
              if (category.isNotEmpty)
                InlineBadge(
                  label: category,
                  background: cs.secondaryContainer,
                  foreground: cs.onSecondaryContainer,
                ),
            ],
          ),
          SizedBox(height: compact ? 12 : 14),
          if (compact)
            _Lines([...unitLines, ...totalLines])
          else
            Row(
              children: [
                Expanded(child: _Lines(unitLines)),
                const SizedBox(width: 20),
                Expanded(child: _Lines(totalLines)),
              ],
            ),
          if (category.isEmpty) ...[
            const SizedBox(height: 10),
            InlineBadge(
              label: 'Uncategorized',
              background: cs.secondaryContainer,
              foreground: cs.onSecondaryContainer,
            ),
          ],
        ],
      ),
    );
  }
}

class _CustomerPanel extends StatelessWidget {
  final SaleRecord sale;
  final String formattedDate;
  final Color paymentColor;
  final bool compact;

  const _CustomerPanel({
    required this.sale,
    required this.formattedDate,
    required this.paymentColor,
    required this.compact,
  });

  // A missing value is shown as is: masking "Not provided" hides nothing.
  static DetailLine _customerLine(
    String label,
    String? raw, {
    bool multiline = false,
  }) {
    final trimmed = raw?.trim() ?? '';
    final value = trimmed.isEmpty ? null : trimmed;
    return DetailLine(
      label: label,
      value: value ?? 'Not provided',
      sensitiveValue: value,
      isSensitive: value != null,
      labelMinWidth: 68,
      multiline: multiline,
    );
  }

  @override
  Widget build(BuildContext context) {
    final identity = _Lines([
      _customerLine('Name', sale.customerName),
      _customerLine('Phone', sale.customerPhone),
      if ((sale.customerPhone?.trim() ?? '').isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(left: 62),
          child: ContactActions(phone: sale.customerPhone!, compact: true),
        ),
      _customerLine('Address', sale.customerAddress, multiline: true),
    ]);
    final transaction = _Lines([
      DetailLine(
        label: 'Payment',
        value: sale.isInstallment
            ? 'Installment (${sale.installmentMonths ?? '-'} mo)'
            : 'Direct',
        valueColor: paymentColor,
        labelMinWidth: 78,
      ),
      DetailLine(
        label: 'Documents',
        value: '${sale.installmentImagePaths.length}',
        labelMinWidth: 78,
      ),
      DetailLine(label: 'Date', value: formattedDate, labelMinWidth: 78),
    ]);

    return CardPanel(
      title: 'Customer details',
      compact: compact,
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [identity, const SizedBox(height: 8), transaction],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: identity),
                const SizedBox(width: 18),
                Expanded(child: transaction),
              ],
            ),
    );
  }
}

class _Lines extends StatelessWidget {
  final List<Widget> lines;

  const _Lines(this.lines);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < lines.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          lines[i],
        ],
      ],
    );
  }
}
