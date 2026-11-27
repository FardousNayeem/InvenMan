import 'package:flutter/foundation.dart';

import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/controllers/inventory_actions.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/services/inventory/inventory_service.dart';

enum InventoryStockFilter { all, low, out }

/// What the list shows for one low-stock threshold.
class InventoryView {
  final List<Item> items;
  final int totalItems;
  final int totalUnits;

  /// Cost price times units in stock; negative stock counts as zero.
  final double stockValue;
  final int lowCount;
  final int outCount;

  const InventoryView({
    required this.items,
    required this.totalItems,
    required this.totalUnits,
    required this.stockValue,
    required this.lowCount,
    required this.outCount,
  });
}

class InventoryController extends ChangeNotifier {
  static const String defaultSort = 'name';

  InventoryController() {
    DataChanges.instance.addListener(_onDataChanged);
    refresh();
  }

  List<Item> _items = const [];
  bool _loading = false;
  bool _loaded = false;
  Object? _error;
  int _loadSeq = 0;
  bool _disposed = false;

  String _sortBy = defaultSort;
  String _query = '';
  bool _searchActive = false;
  InventoryStockFilter _stockFilter = InventoryStockFilter.all;

  List<Item> get allItems => _items;
  bool get isLoading => _loading;

  /// True once any load has finished, successfully or not.
  bool get hasLoaded => _loaded;
  Object? get error => _error;
  String get sortBy => _sortBy;
  String get query => _query;
  bool get isSearchActive => _searchActive;
  InventoryStockFilter get stockFilter => _stockFilter;
  bool get isSortExpanded => !_searchActive && _sortBy != defaultSort;
  bool get isFiltering =>
      _query.isNotEmpty || _stockFilter != InventoryStockFilter.all;

  static bool isLow(int quantity, int threshold) =>
      quantity > 0 && quantity <= threshold;

  static bool isOut(int quantity) => quantity <= 0;

  /// Only the latest request applies, so a slow load cannot overwrite a
  /// newer one started by a sale or edit.
  Future<void> refresh() async {
    final seq = ++_loadSeq;
    _loading = true;
    _notify();
    try {
      final items = await InventoryService.fetchItems(sortBy: _sortBy);
      if (_disposed || seq != _loadSeq) return;
      _items = items;
      _error = null;
    } catch (e) {
      if (_disposed || seq != _loadSeq) return;
      _error = e;
    }
    _loading = false;
    _loaded = true;
    _notify();
  }

  void setSort(String value) {
    if (value == _sortBy) return;
    _sortBy = value;
    refresh();
  }

  void setQuery(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized == _query) return;
    _query = normalized;
    _notify();
  }

  void setStockFilter(InventoryStockFilter filter) {
    if (filter == _stockFilter) return;
    _stockFilter = filter;
    _notify();
  }

  void activateSearch() {
    if (_searchActive) return;
    _searchActive = true;
    _notify();
  }

  /// Also resets sort and stock filter, as the cancel button promises a
  /// clean list.
  void cancelSearch() {
    _searchActive = false;
    _query = '';
    _stockFilter = InventoryStockFilter.all;
    _sortBy = defaultSort;
    refresh();
  }

  InventoryView view(int lowStockThreshold) {
    var lowCount = 0;
    var outCount = 0;
    var totalUnits = 0;
    var stockValue = 0.0;
    for (final item in _items) {
      if (isLow(item.quantity, lowStockThreshold)) lowCount++;
      if (isOut(item.quantity)) outCount++;
      totalUnits += item.quantity;
      if (item.quantity > 0) stockValue += item.costPrice * item.quantity;
    }

    final byStock = switch (_stockFilter) {
      InventoryStockFilter.all => _items,
      InventoryStockFilter.low =>
        _items.where((i) => isLow(i.quantity, lowStockThreshold)).toList(),
      InventoryStockFilter.out =>
        _items.where((i) => isOut(i.quantity)).toList(),
    };

    return InventoryView(
      items: _query.isEmpty ? byStock : byStock.where(_matches).toList(),
      totalItems: _items.length,
      totalUnits: totalUnits,
      stockValue: stockValue,
      lowCount: lowCount,
      outCount: outCount,
    );
  }

  bool _matches(Item item) {
    final q = _query;
    return item.name.toLowerCase().contains(q) ||
        item.description.toLowerCase().contains(q) ||
        item.category.toLowerCase().contains(q) ||
        item.brand.toLowerCase().contains(q) ||
        item.supplier.toLowerCase().contains(q) ||
        item.colors.join(' ').toLowerCase().contains(q);
  }

  Future<void> restock(
    Item item, {
    required int units,
    double? costPrice,
    String? note,
  }) {
    return InventoryActions.restock(
      item,
      units: units,
      costPrice: costPrice,
      note: note,
    );
  }

  Future<void> delete(Item item) => InventoryActions.delete(item);

  void _onDataChanged() {
    if (DataChanges.instance.affects(DataScope.inventory)) refresh();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    DataChanges.instance.removeListener(_onDataChanged);
    super.dispose();
  }
}
