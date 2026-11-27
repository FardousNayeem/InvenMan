import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/models/history.dart';
import 'package:invenman/services/history/history_service.dart';

/// One line of the grouped history list: a group header or an entry.
class HistoryRow {
  final String? header;
  final HistoryEntry? entry;
  final bool lastInGroup;

  const HistoryRow.header(String this.header)
    : entry = null,
      lastInGroup = false;

  const HistoryRow.entry(HistoryEntry this.entry, {required this.lastInGroup})
    : header = null;
}

/// Loads the history log and applies filter, search, sort and grouping.
/// Reloads whenever DataChanges fires, whatever the scope.
class HistoryController extends ChangeNotifier {
  static const defaultSort = 'latest';
  static const defaultFilter = 'all';

  final DataChanges _changes;
  final Future<List<HistoryEntry>> Function() _fetch;

  HistoryController({
    DataChanges? changes,
    Future<List<HistoryEntry>> Function()? fetch,
  }) : _changes = changes ?? DataChanges.instance,
       _fetch = fetch ?? HistoryService.fetchEntries {
    _changes.addListener(_onDataChanged);
  }

  List<HistoryEntry>? _entries;
  Object? _error;
  bool _loading = false;
  int _requestId = 0;
  bool _disposed = false;

  String _sortBy = defaultSort;
  String _filterBy = defaultFilter;
  bool _isSearchActive = false;
  String _query = '';

  List<HistoryEntry>? get entries => _entries;
  Object? get error => _error;
  bool get loading => _loading;
  String get sortBy => _sortBy;
  String get filterBy => _filterBy;
  bool get isSearchActive => _isSearchActive;

  bool get isSortExpanded =>
      !_isSearchActive &&
      (_sortBy != defaultSort || _filterBy != defaultFilter);

  /// True when a search word or event filter narrows the list.
  bool get isSearching => _query.isNotEmpty || _filterBy != defaultFilter;

  void _onDataChanged() => load();

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// The latest request wins; older results are dropped.
  Future<void> load() async {
    final request = ++_requestId;
    _loading = true;
    _error = null;
    _notify();
    try {
      final entries = await _fetch();
      if (_disposed || request != _requestId) return;
      _entries = entries;
    } catch (e) {
      if (_disposed || request != _requestId) return;
      _error = e;
    }
    _loading = false;
    _notify();
  }

  void setSort(String value) {
    _sortBy = value;
    _notify();
  }

  void setFilter(String value) {
    _filterBy = value;
    _notify();
  }

  void activateSearch() {
    _isSearchActive = true;
    _notify();
  }

  void setQuery(String text) {
    _query = text.trim().toLowerCase();
    _notify();
  }

  /// Clears the search, sort and filter, then reloads.
  void cancelSearch() {
    _query = '';
    _isSearchActive = false;
    _sortBy = defaultSort;
    _filterBy = defaultFilter;
    load();
  }

  /// Event type bucket used by the filter chips and the card colour.
  static String filterValueFor(String action) {
    switch (action.toLowerCase()) {
      case 'added':
        return 'added';
      case 'edited':
      case 'restocked':
        return 'edited';
      case 'sold':
      case 'invoice issued':
      case 'invoice emailed':
        return 'sold';
      case 'installment':
      case 'installment note':
      case 'installment documents updated':
        return 'installment';
      case 'installment payment':
        return 'payment';
      case 'deleted':
      case 'sale voided':
        return 'deleted';
      default:
        return 'other';
    }
  }

  /// Entries after filter, search and sort.
  List<HistoryEntry> get visible {
    var list = _entries ?? const <HistoryEntry>[];
    if (_filterBy != defaultFilter) {
      list = list.where((e) => filterValueFor(e.action) == _filterBy).toList();
    }
    if (_query.isNotEmpty) {
      list = list.where((e) {
        return e.itemName.toLowerCase().contains(_query) ||
            e.action.toLowerCase().contains(_query) ||
            e.details.toLowerCase().contains(_query);
      }).toList();
    }
    return _sorted(list);
  }

  List<HistoryEntry> _sorted(List<HistoryEntry> entries) {
    final sorted = [...entries];
    int newestFirst(HistoryEntry a, HistoryEntry b) =>
        b.createdAt.compareTo(a.createdAt);

    switch (_sortBy) {
      case 'oldest':
        sorted.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      case 'action':
        sorted.sort((a, b) {
          final c = a.action.toLowerCase().compareTo(b.action.toLowerCase());
          return c != 0 ? c : newestFirst(a, b);
        });
      case 'item':
        sorted.sort((a, b) {
          final c = a.itemName.toLowerCase().compareTo(
            b.itemName.toLowerCase(),
          );
          return c != 0 ? c : newestFirst(a, b);
        });
      default:
        sorted.sort(newestFirst);
    }
    return sorted;
  }

  /// Groups follow the sort: by day for date sorts, otherwise by the sorted
  /// field, so "Item name" reads as one A to Z list.
  List<HistoryRow> rowsFor(List<HistoryEntry> entries, {DateTime? now}) {
    final grouped = <String, List<HistoryEntry>>{};
    for (final entry in entries) {
      final key = switch (_sortBy) {
        'item' => entry.itemName.trim().isEmpty ? 'No item' : entry.itemName,
        'action' => entry.action,
        _ => dayLabel(entry.createdAt, now: now),
      };
      grouped.putIfAbsent(key, () => []).add(entry);
    }
    return [
      for (final group in grouped.entries) ...[
        HistoryRow.header(group.key),
        for (var i = 0; i < group.value.length; i++)
          HistoryRow.entry(
            group.value[i],
            lastInGroup: i == group.value.length - 1,
          ),
      ],
    ];
  }

  /// Stored times are UTC; days are compared in local time.
  static String dayLabel(DateTime date, {DateTime? now}) {
    final local = date.toLocal();
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final entryDay = DateTime(local.year, local.month, local.day);
    final diff = today.difference(entryDay).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat('EEEE, d MMM yyyy').format(local);
  }

  int countAction(String action) => (_entries ?? const [])
      .where((e) => e.action.toLowerCase() == action)
      .length;

  int countToday() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return (_entries ?? const []).where((e) {
      final local = e.createdAt.toLocal();
      return DateTime(local.year, local.month, local.day) == today;
    }).length;
  }

  @override
  void dispose() {
    _disposed = true;
    _changes.removeListener(_onDataChanged);
    super.dispose();
  }
}
