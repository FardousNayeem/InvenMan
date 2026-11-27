import 'package:flutter/material.dart';

import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/components/common/media/image_gallery.dart';
import 'package:invenman/models/sale_record.dart';
import 'package:invenman/theme/app_ui.dart';

/// Prices, quantity, profit, date, category and colors of a sale.
class SaleOverviewCard extends StatelessWidget {
  final SaleRecord sale;
  final String formattedDate;

  const SaleOverviewCard({
    super.key,
    required this.sale,
    required this.formattedDate,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final profitColor = MoneyUtils.isNegative(sale.profit)
        ? cs.error
        : cs.onSurface;

    Widget pair(Widget a, Widget b) => Row(
      children: [
        Expanded(child: a),
        const SizedBox(width: AppUi.tileGap),
        Expanded(child: b),
      ],
    );

    return AppSectionCard(
      title: 'Sale',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          pair(
            AppMetricTile(
              label: 'Unit cost',
              sensitiveText: MoneyUtils.text(sale.costPrice),
              isSensitive: true,
              icon: Icons.shopping_bag_outlined,
            ),
            AppMetricTile(
              label: 'Unit price',
              sensitiveText: MoneyUtils.text(sale.sellPrice),
              isSensitive: true,
              icon: Icons.sell_outlined,
            ),
          ),
          const SizedBox(height: AppUi.tileGap),
          pair(
            AppMetricTile(
              label: 'Qty',
              valueText: '${sale.quantitySold}',
              icon: Icons.inventory_2_outlined,
            ),
            AppMetricTile(
              label: 'Total',
              sensitiveText: MoneyUtils.text(
                sale.sellPrice * sale.quantitySold,
              ),
              isSensitive: true,
              icon: Icons.receipt_long_outlined,
            ),
          ),
          const SizedBox(height: AppUi.tileGap),
          AppMetricTile(
            label: 'Profit',
            sensitiveText: MoneyUtils.text(sale.profit),
            isSensitive: true,
            icon: Icons.trending_up_rounded,
            valueColor: profitColor,
          ),
          const SizedBox(height: 16),
          AppLineItem(label: 'Date', value: formattedDate),
          const SizedBox(height: 8),
          AppLineItem(
            label: 'Category',
            value: sale.category.trim().isEmpty
                ? 'Uncategorized'
                : sale.category,
          ),
          if (sale.soldColors.isNotEmpty) ...[
            const SizedBox(height: 8),
            AppLineItem(label: 'Colors', value: sale.soldColors.join(', ')),
          ],
        ],
      ),
    );
  }
}

class SalePaymentCard extends StatelessWidget {
  final SaleRecord sale;
  final bool isOpeningPlan;
  final VoidCallback onOpenPlan;

  const SalePaymentCard({
    super.key,
    required this.sale,
    required this.isOpeningPlan,
    required this.onOpenPlan,
  });

  @override
  Widget build(BuildContext context) {
    return AppSectionCard(
      title: 'Payment',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppLineItem(
            label: 'Type',
            value: sale.isInstallment ? 'Installment' : 'Direct',
          ),
          if (sale.isInstallment) ...[
            const SizedBox(height: 8),
            AppLineItem(
              label: 'Duration',
              value: '${sale.installmentMonths ?? '-'} months',
            ),
            const SizedBox(height: 8),
            AppLineItem(
              label: 'Documents',
              value: '${sale.installmentImagePaths.length}',
            ),
            const SizedBox(height: 14),
            FilledButton.tonalIcon(
              onPressed: isOpeningPlan ? null : onOpenPlan,
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text('Open installment plan'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Installment document photos; tapping one opens the fullscreen viewer.
class SaleDocumentsCard extends StatelessWidget {
  final List<String> paths;
  final VoidCallback onEdit;

  const SaleDocumentsCard({
    super.key,
    required this.paths,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: AppSectionCard(
        title: 'Documents',
        trailing: FilledButton.tonalIcon(
          onPressed: onEdit,
          icon: const Icon(Icons.edit_rounded),
          label: const Text('Edit documents'),
        ),
        child: SizedBox(
          width: double.infinity,
          child: AppImageStrip(
            paths: paths,
            size: 104,
            wrap: true,
            viewerTitle: 'Documents',
            emptyText: 'No documents yet. Tap Edit documents to add photos.',
          ),
        ),
      ),
    );
  }
}
