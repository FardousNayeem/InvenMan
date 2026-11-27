import 'package:flutter/material.dart';

import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/app/providers/stock_settings_provider.dart';
import 'package:invenman/components/common/media/image_gallery.dart';
import 'package:invenman/components/common/sensitive_value_text.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/theme/app_ui.dart';

class ItemStockStatus {
  final String label;
  final Color color;

  const ItemStockStatus(this.label, this.color);

  factory ItemStockStatus.of(
    BuildContext context,
    StockSettingsProvider stock,
    int quantity,
  ) {
    final cs = Theme.of(context).colorScheme;
    if (stock.isOutOfStock(quantity)) {
      return ItemStockStatus('Out of stock', cs.error);
    }
    if (stock.isLowStock(quantity)) {
      return ItemStockStatus(
        'Low stock, $quantity left',
        Colors.orange.shade800,
      );
    }
    return ItemStockStatus('$quantity in stock', cs.onSurface);
  }
}

/// Photo strip, item pills and the action buttons under the hero.
class ItemSummarySection extends StatelessWidget {
  final Item item;
  final ItemStockStatus stockStatus;
  final int selectedImageIndex;
  final ValueChanged<int> onImageSelected;
  final bool enabled;
  final VoidCallback onSell;
  final VoidCallback onRestock;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ItemSummarySection({
    super.key,
    required this.item,
    required this.stockStatus,
    required this.selectedImageIndex,
    required this.onImageSelected,
    required this.enabled,
    required this.onSell,
    required this.onRestock,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 760;
    final brand = item.brand.trim();
    final supplier = item.supplier.trim();

    final pills = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _InfoPill(icon: Icons.category_outlined, value: item.category),
        _InfoPill(
          icon: Icons.workspace_premium_outlined,
          value: brand.isEmpty ? 'Unbranded' : brand,
        ),
        if (item.colors.isNotEmpty)
          _InfoPill(
            icon: Icons.palette_outlined,
            value: item.colors.join(', '),
          ),
        _InfoPill(
          icon: Icons.inventory_2_outlined,
          value: stockStatus.label,
          valueColor: stockStatus.color,
          figure: true,
        ),
        _InfoPill(
          icon: Icons.sell_outlined,
          label: 'MRP',
          value: MoneyUtils.text(item.sellingPrice),
          sensitive: true,
          figure: true,
        ),
        if (supplier.isNotEmpty)
          _InfoPill(
            icon: Icons.local_shipping_outlined,
            label: 'Supplier',
            value: supplier,
            sensitive: true,
          ),
      ],
    );

    final actions = _ActionGrid(
      canSell: item.quantity > 0,
      enabled: enabled,
      onSell: onSell,
      onRestock: onRestock,
      onEdit: onEdit,
      onDelete: onDelete,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (item.imagePaths.isNotEmpty) ...[
          AppImageStrip(
            paths: item.imagePaths,
            size: 96,
            selectedIndex: selectedImageIndex,
            onTap: onImageSelected,
          ),
          const SizedBox(height: 16),
        ],
        if (compact) ...[
          pills,
          const SizedBox(height: 14),
          actions,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: pills),
              const SizedBox(width: 16),
              Expanded(flex: 4, child: actions),
            ],
          ),
      ],
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String? label;
  final String value;
  final Color? valueColor;
  final bool sensitive;
  final bool figure;

  const _InfoPill({
    required this.icon,
    required this.value,
    this.label,
    this.valueColor,
    this.sensitive = false,
    this.figure = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final base = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: valueColor ?? cs.onSurface,
    );
    final style = figure ? AppUi.figure(base) : base;

    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppUi.pillRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: cs.onSurfaceVariant),
          const SizedBox(width: 6),
          if (label != null) ...[
            Text(
              '${label!}:',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: sensitive
                ? SensitiveValueText(visibleText: value, style: style)
                : Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style,
                  ),
          ),
        ],
      ),
    );
  }
}

class _ActionGrid extends StatelessWidget {
  final bool canSell;
  final bool enabled;
  final VoidCallback onSell;
  final VoidCallback onRestock;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ActionGrid({
    required this.canSell,
    required this.enabled,
    required this.onSell,
    required this.onRestock,
    required this.onEdit,
    required this.onDelete,
  });

  Widget _outlined(IconData icon, String label, VoidCallback onPressed) {
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: enabled ? onPressed : null,
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: enabled && canSell ? onSell : null,
                icon: const Icon(Icons.point_of_sale_rounded),
                label: Text(canSell ? 'Sell' : 'Out of stock'),
              ),
            ),
            const SizedBox(width: AppUi.tileGap),
            _outlined(Icons.add_box_outlined, 'Restock', onRestock),
          ],
        ),
        const SizedBox(height: AppUi.tileGap),
        Row(
          children: [
            _outlined(Icons.edit_rounded, 'Edit', onEdit),
            const SizedBox(width: AppUi.tileGap),
            _outlined(Icons.delete_outline_rounded, 'Delete', onDelete),
          ],
        ),
      ],
    );
  }
}
