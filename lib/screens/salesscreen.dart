import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/components/common/async_view.dart';
import 'package:invenman/components/invoice/invoice_sheet.dart';
import 'package:invenman/components/sales/sale_card.dart';
import 'package:invenman/components/sales/sales_insight_bar.dart';
import 'package:invenman/components/sales/sales_top_controls.dart';
import 'package:invenman/controllers/sales_controller.dart';
import 'package:invenman/models/sale_record.dart';
import 'package:invenman/screens/sale_details_screen.dart';
import 'package:invenman/theme/app_ui.dart';

/// Reloads on its own through DataChanges, so it takes no refresh callbacks.
class SalesPage extends StatefulWidget {
  const SalesPage({super.key});

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  final SalesController _controller = SalesController();
  final TextEditingController _searchController = TextEditingController();

  static const _listPadding = EdgeInsets.fromLTRB(
    AppUi.pageHPadding,
    8,
    AppUi.pageHPadding,
    AppUi.pageBottomPadding,
  );

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _cancelSearch() {
    _searchController.clear();
    _controller.cancelSearch();
  }

  String _formatDate(DateTime date) {
    return DateFormat('d MMM yyyy, h:mm a').format(date.toLocal());
  }

  Future<void> _openSaleDetails(SaleRecord sale) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => SaleDetailsScreen(sale: sale)),
    );
    if (!mounted || changed != true) return;
    // The plan screen opened from the details page may have changed stock,
    // payments or history without announcing it.
    DataChanges.instance.notify({
      DataScope.sales,
      DataScope.inventory,
      DataScope.installments,
      DataScope.history,
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final c = _controller;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppUi.pageHPadding,
                AppUi.pageTopPadding,
                AppUi.pageHPadding,
                8,
              ),
              child: SalesTopControls(
                sortBy: c.sortBy,
                period: c.period,
                onPeriodChanged: c.setPeriod,
                isSearchActive: c.searchActive,
                isSortExpanded: c.isSortExpanded,
                searchController: _searchController,
                onSortChanged: (value) {
                  if (value != null) c.setSort(value);
                },
                onActivateSearch: c.activateSearch,
                onSearchChanged: c.setQuery,
                onCancelSearch: _cancelSearch,
              ),
            ),
            Expanded(child: _body(c)),
          ],
        );
      },
    );
  }

  Widget _body(SalesController c) {
    if (!c.loaded) return const AppLoadingView();

    if (c.error != null && c.allSales.isEmpty) {
      return AppErrorView(
        title: 'Sales could not be loaded',
        error: c.error!,
        onRetry: c.refresh,
        onRefresh: c.refresh,
      );
    }

    final sales = c.sales;
    if (sales.isEmpty) {
      return RefreshIndicator(
        onRefresh: c.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: _listPadding,
          children: [_emptyState(c)],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: c.refresh,
      child: CustomScrollView(
        key: const PageStorageKey('sales_list'),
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
              child: Column(
                children: [
                  if (c.error != null) ...[
                    AppErrorBanner(error: c.error!, onRetry: c.refresh),
                    const SizedBox(height: AppUi.tileGap),
                  ],
                  SalesInsightBar(
                    saleCount: sales.length,
                    totalUnitsSold: c.unitsSold,
                    revenue: c.revenue,
                    profit: c.profit,
                    isSearching: c.isSearching,
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppUi.pageHPadding,
              0,
              AppUi.pageHPadding,
              AppUi.pageBottomPadding,
            ),
            sliver: SliverList.separated(
              itemCount: sales.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppUi.listGap),
              itemBuilder: (_, i) {
                final sale = sales[i];
                return SaleCard(
                  sale: sale,
                  formattedDate: _formatDate(sale.soldAt),
                  onTap: () => _openSaleDetails(sale),
                  onInvoice: sale.id == null
                      ? null
                      : () => showInvoiceSheet(context, saleRecordId: sale.id!),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(SalesController c) {
    if (c.isSearching) {
      return AppEmptyState(
        icon: Icons.search_off_rounded,
        title: 'No matching sales',
        message: 'Search by item, category, color, customer, phone or address.',
        action: OutlinedButton.icon(
          onPressed: _cancelSearch,
          icon: const Icon(Icons.close_rounded),
          label: const Text('Clear search'),
        ),
      );
    }
    if (c.isPeriodFiltered) {
      return AppEmptyState(
        icon: Icons.date_range_rounded,
        title: 'No sales in this period',
        message: 'Choose a longer period to see older sales.',
        action: OutlinedButton(
          onPressed: () => c.setPeriod(SalesPeriod.allTime),
          child: const Text('Show all time'),
        ),
      );
    }
    return const AppEmptyState(
      icon: Icons.point_of_sale_outlined,
      title: 'No sales yet',
      message: 'Sell an item from the Inventory tab and it will show here.',
    );
  }
}
