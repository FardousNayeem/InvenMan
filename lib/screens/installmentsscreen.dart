import 'package:flutter/material.dart';

import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/components/common/async_view.dart';
import 'package:invenman/components/installment/installment_card.dart';
import 'package:invenman/components/installment/installments_insight_bar.dart';
import 'package:invenman/components/installment/installments_top_controls.dart';
import 'package:invenman/controllers/installments_controller.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/screens/installment_details_screen.dart';
import 'package:invenman/theme/app_ui.dart';

/// Reloads through DataChanges, so it takes no refresh parameters.
class InstallmentsPage extends StatefulWidget {
  const InstallmentsPage({super.key});

  @override
  State<InstallmentsPage> createState() => _InstallmentsPageState();
}

class _InstallmentsPageState extends State<InstallmentsPage> {
  late final InstallmentsController _controller;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = InstallmentsController()..refresh();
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

  void _clearFilters() {
    _searchController.clear();
    _controller.clearFilters();
  }

  Future<void> _openDetails(InstallmentPlan plan) {
    return Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => InstallmentDetailsScreen(plan: plan)),
    );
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
              child: InstallmentsTopControls(
                sortBy: c.sortBy,
                statusFilter: c.statusFilter,
                isSearchActive: c.searchActive,
                isSortExpanded: c.sortExpanded,
                searchController: _searchController,
                onSortChanged: c.setSort,
                onStatusFilterChanged: c.setStatusFilter,
                onActivateSearch: c.activateSearch,
                onSearchChanged: c.setSearchQuery,
                onCancelSearch: _cancelSearch,
              ),
            ),
            if (c.loading && c.items != null)
              const LinearProgressIndicator(minHeight: 2)
            else
              const SizedBox(height: 2),
            Expanded(child: _buildBody()),
          ],
        );
      },
    );
  }

  Widget _buildBody() {
    final c = _controller;
    final allItems = c.items;

    if (allItems == null) {
      if (c.error == null) return const AppLoadingView();
      return AppErrorView(
        title: 'Could not load installment plans',
        error: c.error!,
        onRetry: c.loading ? null : c.refresh,
        onRefresh: c.refresh,
      );
    }

    final items = c.visibleItems;
    const hPad = AppUi.pageHPadding;

    return RefreshIndicator(
      onRefresh: c.refresh,
      child: CustomScrollView(
        key: const PageStorageKey('installments_list'),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (c.error != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(hPad, 6, hPad, 0),
                child: AppErrorBanner(
                  error: c.error!,
                  onRetry: c.loading ? null : c.refresh,
                ),
              ),
            ),
          if (allItems.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(hPad, 6, hPad, 12),
                child: InstallmentsInsightBar(
                  summary: c.summary,
                  isFiltering: c.filtering,
                  resultCount: items.length,
                ),
              ),
            ),
          if (items.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: hPad),
                child: allItems.isEmpty ? _noPlans() : _noMatches(),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                hPad,
                0,
                hPad,
                AppUi.pageBottomPadding,
              ),
              sliver: SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppUi.listGap),
                itemBuilder: (_, i) => _card(items[i]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _card(InstallmentListItem entry) {
    final plan = entry.plan;
    return InstallmentCard(
      plan: plan,
      status: entry.status,
      dueLabel: entry.dueLabel,
      isLate: entry.lateCount > 0,
      isDueNow: entry.isDueNow,
      formattedStartDate: DateTimeUtils.compactDate(plan.startDate),
      formattedNextDueDate: plan.nextDueDate != null
          ? DateTimeUtils.compactCalendarDate(plan.nextDueDate)
          : 'Nothing left',
      onTap: () => _openDetails(plan),
    );
  }

  Widget _noPlans() {
    return const AppEmptyState(
      icon: Icons.calendar_month_outlined,
      title: 'No installment plans yet',
      message:
          'Sell an item and choose installment as the payment type. Its plan will show up here.',
    );
  }

  Widget _noMatches() {
    return AppEmptyState(
      icon: Icons.search_off_rounded,
      title: 'No plans match',
      message: _controller.searchQuery.isNotEmpty
          ? 'Search by item, customer, phone or address, or change the status filter.'
          : 'No plans have this status. Pick another filter.',
      action: OutlinedButton.icon(
        onPressed: _clearFilters,
        icon: const Icon(Icons.close_rounded),
        label: const Text('Clear filters'),
      ),
    );
  }
}
