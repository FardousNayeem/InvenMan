import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/actions/sell_item_action.dart';
import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/app/providers/stock_settings_provider.dart';
import 'package:invenman/components/common/async_view.dart';
import 'package:invenman/components/inventory/inventory_card.dart';
import 'package:invenman/components/inventory/inventory_list_header.dart';
import 'package:invenman/components/inventory/item_dialogs.dart';
import 'package:invenman/components/inventory/item_form.dart';
import 'package:invenman/components/inventory/top_controls.dart';
import 'package:invenman/components/invoice/sale_invoice_notice.dart';
import 'package:invenman/components/sales/sell_form.dart';
import 'package:invenman/controllers/inventory_controller.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/screens/item_details_screen.dart';
import 'package:invenman/theme/app_ui.dart';

/// Reloads itself through DataChanges, so it takes no refresh parameters.
class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  final _controller = InventoryController();
  final _searchController = TextEditingController();

  static const _listPadding = EdgeInsets.fromLTRB(
    AppUi.pageHPadding,
    8,
    AppUi.pageHPadding,
    AppUi.pageBottomPadding,
  );

  @override
  void dispose() {
    _controller.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  void _cancelSearch() {
    _searchController.clear();
    _controller.cancelSearch();
  }

  Future<void> _showItemForm([Item? item]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => ItemFormDialog(existingItem: item),
    );
    if (saved == true && mounted) {
      _showMessage(item == null ? 'Item added.' : 'Item saved.');
    }
  }

  Future<void> _sell(Item item) async {
    if (item.quantity <= 0) {
      _showMessage('This item is out of stock.', error: true);
      return;
    }
    final outcome = await showDialog<SaleOutcome>(
      context: context,
      builder: (_) => SellItemDialog(item: item),
    );
    if (outcome != null && mounted) announceSaleInvoice(context, outcome);
  }

  Future<void> _restock(Item item) async {
    final saved = await showRestockItemDialog(
      context,
      item,
      restock: ({required units, costPrice, note}) => _controller.restock(
        item,
        units: units,
        costPrice: costPrice,
        note: note,
      ),
    );
    if (saved && mounted) _showMessage('Stock added.');
  }

  Future<void> _delete(Item item) async {
    final deleted = await showDeleteItemDialog(
      context,
      item,
      delete: () => _controller.delete(item),
    );
    if (deleted && mounted) _showMessage('Item deleted.');
  }

  void _openDetails(Item item) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ItemDetailsScreen(item: item)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final threshold = context.watch<StockSettingsProvider>().lowStockThreshold;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppUi.pageHPadding,
              AppUi.pageTopPadding,
              AppUi.pageHPadding,
              8,
            ),
            child: InventoryTopControls(
              sortBy: _controller.sortBy,
              isSearchActive: _controller.isSearchActive,
              isSortExpanded: _controller.isSortExpanded,
              searchController: _searchController,
              onSortChanged: (value) {
                if (value != null) _controller.setSort(value);
              },
              onActivateSearch: _controller.activateSearch,
              onSearchChanged: _controller.setQuery,
              onCancelSearch: _cancelSearch,
              onAddItem: _showItemForm,
            ),
          ),
          Expanded(child: _body(threshold)),
        ],
      ),
    );
  }

  Widget _body(int threshold) {
    final c = _controller;
    if (!c.hasLoaded) return const AppLoadingView();
    if (c.error != null && c.allItems.isEmpty) {
      return AppErrorView(
        title: 'Could not load inventory',
        error: c.error!,
        onRetry: c.refresh,
        onRefresh: c.refresh,
      );
    }

    final view = c.view(threshold);
    final header = InventoryListHeader(
      view: view,
      filter: c.stockFilter,
      isFiltering: c.isFiltering,
      error: c.error,
      onRetry: c.refresh,
      onFilterChanged: c.setStockFilter,
    );

    if (view.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: c.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: _listPadding,
          children: [
            if (view.totalItems > 0) ...[header, const SizedBox(height: 12)],
            InventoryEmptyState(
              query: c.query,
              filter: c.stockFilter,
              lowStockThreshold: threshold,
              onClearSearch: _cancelSearch,
              onShowAll: () => c.setStockFilter(InventoryStockFilter.all),
              onAddItem: _showItemForm,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: c.refresh,
      child: CustomScrollView(
        key: const PageStorageKey('inventory_list'),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppUi.pageHPadding,
                2,
                AppUi.pageHPadding,
                12,
              ),
              child: header,
            ),
          ),
          SliverPadding(
            padding: _listPadding.copyWith(top: 0),
            sliver: SliverList.separated(
              itemCount: view.items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppUi.listGap),
              itemBuilder: (_, i) {
                final item = view.items[i];
                return InventoryCard(
                  item: item,
                  formattedCreatedAt: DateTimeUtils.compactDateTime(
                    item.createdAt,
                  ),
                  formattedUpdatedAt: DateTimeUtils.compactDateTime(
                    item.updatedAt,
                  ),
                  onSell: () => _sell(item),
                  onEdit: () => _showItemForm(item),
                  onDelete: () => _delete(item),
                  onRestock: () => _restock(item),
                  onTap: () => _openDetails(item),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
