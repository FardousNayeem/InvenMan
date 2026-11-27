import 'package:flutter/foundation.dart';

import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/models/sale_record.dart';
import 'package:invenman/services/sales/sales_service.dart';

enum SalesPeriod { allTime, today, last7Days, thisMonth }

extension SalesPeriodX on SalesPeriod {
  String get label {
    switch (this) {
      case SalesPeriod.allTime:
        return 'All time';
      case SalesPeriod.today:
        return 'Today';
      case SalesPeriod.last7Days:
        return 'Last 7 days';
      case SalesPeriod.thisMonth:
        return 'This month';
    }
  }

  /// Local-calendar start of the period, or null for all time. Last 7 days
  /// includes today.
  DateTime? startLocal(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    switch (this) {
      case SalesPeriod.allTime:
        return null;
      case SalesPeriod.today:
        return today;
      case SalesPeriod.last7Days:
        return DateTime(today.year, today.month, today.day - 6);
      case SalesPeriod.thisMonth:
        return DateTime(now.year, now.month);
    }
  }
}

class SalesSort {
  const SalesSort._();

  static const newest = 'sold_at_desc';
  static const oldest = 'sold_at_asc';
  static const name = 'name';
  static const priceAsc = 'sell_price_asc';
  static const priceDesc = 'sell_price_desc';
  static const profitAsc = 'profit_asc';
  static const profitDesc = 'profit_desc';
  static const category = 'category';
}

/// Sales tab state: the loaded list, search, period and sort, and the totals
/// of what is shown. Reloads itself when [DataChanges] touches sales.
class SalesController extends ChangeNotifier {
  final DataChanges _changes;
  final DateTime Function() _now;

  SalesController({DataChanges? changes, DateTime Function()? now})
    : _changes = changes ?? DataChanges.instance,
      _now = now ?? DateTime.now {
    _changes.addListener(_onDataChanged);
  }

  List<SaleRecord> _all = const [];
  bool _loading = false;
  bool _loaded = false;
  Object? _error;
  bool _disposed = false;
  int _loadToken = 0;

  String _query = '';
  String _sortBy = SalesSort.newest;
  SalesPeriod _period = SalesPeriod.allTime;
  bool _searchActive = false;

  List<SaleRecord> _visible = const [];

  List<SaleRecord> get allSales => _all;
  List<SaleRecord> get sales => _visible;
  bool get loading => _loading;

  /// True once the first load finished, even if it failed.
  bool get loaded => _loaded;
  Object? get error => _error;
  String get query => _query;
  String get sortBy => _sortBy;
  SalesPeriod get period => _period;
  bool get searchActive => _searchActive;
  bool get isSearching => _query.isNotEmpty;
  bool get isSortExpanded => !_searchActive && _sortBy != SalesSort.newest;

  /// The period hides sales that exist outside it.
  bool get isPeriodFiltered =>
      _period != SalesPeriod.allTime && _all.isNotEmpty;

  int get unitsSold => _visible.fold(0, (sum, s) => sum + s.quantitySold);
  double get revenue =>
      _visible.fold(0.0, (sum, s) => sum + s.sellPrice * s.quantitySold);
  double get profit => _visible.fold(0.0, (sum, s) => sum + s.profit);

  void _onDataChanged() {
    if (_changes.affects(DataScope.sales)) load();
  }

  /// Keeps the current list on screen while reloading. A failed reload keeps
  /// it too and sets [error].
  Future<void> load() async {
    final token = ++_loadToken;
    _loading = true;
    _notify();
    try {
      final rows = await SalesService.fetchSaleRecords();
      if (_disposed || token != _loadToken) return;
      _all = rows;
      _error = null;
      _recompute();
    } catch (e) {
      if (_disposed || token != _loadToken) return;
      _error = e;
    } finally {
      if (!_disposed && token == _loadToken) {
        _loading = false;
        _loaded = true;
        _notify();
      }
    }
  }

  Future<void> refresh() => load();

  void activateSearch() {
    _searchActive = true;
    _notify();
  }

  void setQuery(String value) {
    _query = value.trim().toLowerCase();
    _recompute();
    _notify();
  }

  /// Also resets the sort, as the search bar's cancel always did.
  void cancelSearch() {
    _query = '';
    _searchActive = false;
    _sortBy = SalesSort.newest;
    _recompute();
    _notify();
  }

  void setSort(String value) {
    _sortBy = value;
    _recompute();
    _notify();
  }

  void setPeriod(SalesPeriod value) {
    _period = value;
    _recompute();
    _notify();
  }

  void _recompute() {
    _visible = _sorted(_searched(_inPeriod(_all)));
  }

  List<SaleRecord> _inPeriod(List<SaleRecord> rows) {
    final start = _period.startLocal(_now());
    if (start == null) return rows;
    return rows.where((s) => !s.soldAt.toLocal().isBefore(start)).toList();
  }

  List<SaleRecord> _searched(List<SaleRecord> rows) {
    final q = _query;
    if (q.isEmpty) return rows;

    bool has(String? value) => (value ?? '').toLowerCase().contains(q);

    return rows.where((s) {
      return has(s.itemName) ||
          has(s.category) ||
          has(s.paymentType) ||
          has(s.soldColors.join(' ')) ||
          has(s.customerName) ||
          has(s.customerPhone) ||
          has(s.customerAddress) ||
          has('docs ${s.installmentImagePaths.length}');
    }).toList();
  }

  List<SaleRecord> _sorted(List<SaleRecord> rows) {
    final sorted = [...rows];
    int byText(String a, String b) =>
        a.toLowerCase().compareTo(b.toLowerCase());

    switch (_sortBy) {
      case SalesSort.oldest:
        sorted.sort((a, b) => a.soldAt.compareTo(b.soldAt));
      case SalesSort.name:
        sorted.sort((a, b) => byText(a.itemName, b.itemName));
      case SalesSort.priceAsc:
        sorted.sort((a, b) => a.sellPrice.compareTo(b.sellPrice));
      case SalesSort.priceDesc:
        sorted.sort((a, b) => b.sellPrice.compareTo(a.sellPrice));
      case SalesSort.profitAsc:
        sorted.sort((a, b) => a.profit.compareTo(b.profit));
      case SalesSort.profitDesc:
        sorted.sort((a, b) => b.profit.compareTo(a.profit));
      case SalesSort.category:
        sorted.sort((a, b) => byText(a.category, b.category));
      default:
        sorted.sort((a, b) => b.soldAt.compareTo(a.soldAt));
    }
    return sorted;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _changes.removeListener(_onDataChanged);
    super.dispose();
  }
}
