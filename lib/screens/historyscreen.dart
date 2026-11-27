import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:invenman/components/common/async_view.dart';
import 'package:invenman/components/history/history_detail_presenter.dart';
import 'package:invenman/components/history/history_event_card.dart';
import 'package:invenman/components/history/history_event_style.dart';
import 'package:invenman/components/history/history_group_header.dart';
import 'package:invenman/components/history/history_insight_bar.dart';
import 'package:invenman/components/history/history_top_controls.dart';
import 'package:invenman/controllers/history_controller.dart';
import 'package:invenman/theme/app_ui.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  static final DateFormat _dateFormat = DateFormat('d MMM yyyy');
  static final DateFormat _timeFormat = DateFormat('h:mm a');

  final _controller = HistoryController();
  final _searchController = TextEditingController();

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
              child: HistoryTopControls(
                sortBy: c.sortBy,
                filterBy: c.filterBy,
                isSearchActive: c.isSearchActive,
                isSortExpanded: c.isSortExpanded,
                searchController: _searchController,
                onSortChanged: (value) {
                  if (value != null) c.setSort(value);
                },
                onFilterChanged: c.setFilter,
                onActivateSearch: c.activateSearch,
                onSearchChanged: c.setQuery,
                onCancelSearch: _cancelSearch,
              ),
            ),
            Expanded(child: _buildBody(c)),
          ],
        );
      },
    );
  }

  Widget _buildBody(HistoryController c) {
    final all = c.entries;
    if (all == null) {
      if (c.error != null) {
        return AppErrorView(
          title: 'History could not be loaded',
          error: c.error!,
          onRetry: c.load,
          onRefresh: c.load,
        );
      }
      return const AppLoadingView();
    }

    final history = c.visible;
    final isSearching = c.isSearching;

    if (history.isEmpty) {
      return RefreshIndicator(
        onRefresh: c.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppUi.pageHPadding,
            8,
            AppUi.pageHPadding,
            AppUi.pageBottomPadding,
          ),
          children: [
            if (c.error != null) ...[
              AppErrorBanner(error: c.error!, onRetry: c.load),
              const SizedBox(height: 12),
            ],
            AppEmptyState(
              icon: isSearching
                  ? Icons.search_off_rounded
                  : Icons.history_toggle_off_rounded,
              title: isSearching ? 'Nothing matches' : 'No history yet',
              message: isSearching
                  ? 'Try another event type or search word.'
                  : 'Adding an item, selling, or recording a payment adds an entry here.',
              action: isSearching
                  ? OutlinedButton.icon(
                      onPressed: _cancelSearch,
                      icon: const Icon(Icons.close_rounded),
                      label: const Text('Clear filters'),
                    )
                  : null,
            ),
          ],
        ),
      );
    }

    final cs = Theme.of(context).colorScheme;
    final rows = c.rowsFor(history);

    return RefreshIndicator(
      onRefresh: c.load,
      child: CustomScrollView(
        key: const PageStorageKey('history_list'),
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
                    AppErrorBanner(error: c.error!, onRetry: c.load),
                    const SizedBox(height: 12),
                  ],
                  HistoryInsightBar(
                    totalEvents: all.length,
                    todayCount: c.countToday(),
                    soldCount: c.countAction('sold'),
                    editedCount: c.countAction('edited'),
                    deletedCount: c.countAction('deleted'),
                    isSearching: isSearching,
                    resultCount: history.length,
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
            sliver: SliverList.builder(
              itemCount: rows.length,
              itemBuilder: (context, index) {
                final row = rows[index];
                final header = row.header;
                if (header != null) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: HistoryGroupHeader(title: header),
                  );
                }

                final entry = row.entry!;
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: row.lastInGroup ? 18 : AppUi.listGap,
                  ),
                  child: HistoryEventCard(
                    entry: entry,
                    icon: historyEventIcon(entry.action),
                    color: historyEventColor(entry.action, cs),
                    dateFormat: _dateFormat,
                    timeFormat: _timeFormat,
                    details: HistoryDetailPresenter(entry: entry),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
