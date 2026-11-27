import 'package:flutter/material.dart';

import 'package:invenman/components/common/async_view.dart';
import 'package:invenman/components/common/money_text.dart';
import 'package:invenman/components/inventory/top_controls.dart';
import 'package:invenman/controllers/inventory_controller.dart';
import 'package:invenman/theme/app_ui.dart';

/// Totals, a refresh error if the last reload failed, and the stock filter.
class InventoryListHeader extends StatelessWidget {
  final InventoryView view;
  final InventoryStockFilter filter;
  final bool isFiltering;
  final Object? error;
  final VoidCallback onRetry;
  final ValueChanged<InventoryStockFilter> onFilterChanged;

  const InventoryListHeader({
    super.key,
    required this.view,
    required this.filter,
    required this.isFiltering,
    required this.error,
    required this.onRetry,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 760;
    const gap = SizedBox(width: AppUi.tileGap, height: AppUi.tileGap);

    final itemsTile = AppInsightTile(
      label: 'Items',
      value: '${view.totalItems}',
      icon: Icons.widgets_outlined,
    );
    final unitsTile = AppInsightTile(
      label: 'Units',
      value: '${view.totalUnits}',
      icon: Icons.inventory_2_outlined,
    );
    final valueTile = AppInsightTile(
      label: 'Stock value at cost',
      value: MoneyText.format(view.stockValue),
      isSensitive: true,
      icon: Icons.account_balance_wallet_outlined,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (error != null) ...[
          AppErrorBanner(error: error!, onRetry: onRetry),
          gap,
        ],
        if (isFiltering) AppSearchNotice(resultCount: view.items.length),
        if (compact) ...[
          Row(
            children: [
              Expanded(child: itemsTile),
              gap,
              Expanded(child: unitsTile),
            ],
          ),
          gap,
          valueTile,
        ] else
          Row(
            children: [
              Expanded(child: itemsTile),
              gap,
              Expanded(child: unitsTile),
              gap,
              Expanded(flex: 2, child: valueTile),
            ],
          ),
        gap,
        InventoryStockFilterBar(
          value: filter,
          lowCount: view.lowCount,
          outCount: view.outCount,
          onChanged: onFilterChanged,
        ),
      ],
    );
  }
}

/// Explains why the list is empty: no match, nothing in the stock filter, or
/// no items at all.
class InventoryEmptyState extends StatelessWidget {
  final String query;
  final InventoryStockFilter filter;
  final int lowStockThreshold;
  final VoidCallback onClearSearch;
  final VoidCallback onShowAll;
  final VoidCallback onAddItem;

  const InventoryEmptyState({
    super.key,
    required this.query,
    required this.filter,
    required this.lowStockThreshold,
    required this.onClearSearch,
    required this.onShowAll,
    required this.onAddItem,
  });

  @override
  Widget build(BuildContext context) {
    if (query.isNotEmpty) {
      return AppEmptyState(
        icon: Icons.search_off_rounded,
        title: 'No matching items',
        message: 'Try another name, category, brand or color.',
        action: OutlinedButton.icon(
          onPressed: onClearSearch,
          icon: const Icon(Icons.close_rounded),
          label: const Text('Clear search'),
        ),
      );
    }

    if (filter != InventoryStockFilter.all) {
      final low = filter == InventoryStockFilter.low;
      return AppEmptyState(
        icon: Icons.inventory_2_outlined,
        title: low ? 'No items are low on stock' : 'No items are out of stock',
        message: low
            ? 'Low stock means $lowStockThreshold units or fewer. Change it in Settings.'
            : 'Every item has at least one unit.',
        action: OutlinedButton.icon(
          onPressed: onShowAll,
          icon: const Icon(Icons.list_rounded),
          label: const Text('Show all items'),
        ),
      );
    }

    return AppEmptyState(
      icon: Icons.inventory_2_outlined,
      title: 'No items yet',
      message: 'Add an item to start tracking stock and sales.',
      action: FilledButton.icon(
        onPressed: onAddItem,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add item'),
      ),
    );
  }
}
