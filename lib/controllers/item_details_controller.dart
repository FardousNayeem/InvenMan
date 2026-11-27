import 'package:flutter/foundation.dart';

import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/controllers/inventory_actions.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/services/inventory/inventory_service.dart';

class ItemDetailsController extends ChangeNotifier {
  ItemDetailsController(Item item) : _item = item {
    DataChanges.instance.addListener(_onDataChanged);
  }

  Item _item;
  int _selectedImageIndex = 0;
  bool _refreshing = false;
  Object? _error;
  bool _missing = false;
  bool _deleted = false;
  bool _deleting = false;
  int _loadSeq = 0;
  bool _disposed = false;

  Item get item => _item;
  bool get isRefreshing => _refreshing;

  /// Error from the last refresh; the item shown is the last good copy.
  Object? get error => _error;

  /// The item was deleted elsewhere. Not set after [delete] on this screen.
  bool get isMissing => _missing;
  bool get isDeleted => _deleted;
  bool get canEdit => _item.id != null && !_deleted;
  bool get canSell => _item.quantity > 0;

  int get selectedImageIndex {
    final count = _item.imagePaths.length;
    if (count == 0 || _selectedImageIndex < 0) return 0;
    return _selectedImageIndex >= count ? count - 1 : _selectedImageIndex;
  }

  String? get selectedImagePath =>
      _item.imagePaths.isEmpty ? null : _item.imagePaths[selectedImageIndex];

  double get marginAmount => _item.sellingPrice - _item.costPrice;

  /// Margin over cost as a percentage, or "-" when cost is zero.
  String get markupText {
    if (_item.costPrice <= 0) return '-';
    final percent = marginAmount / _item.costPrice * 100;
    return '${percent.toStringAsFixed(1)}%';
  }

  bool get isLoss => MoneyUtils.isNegative(marginAmount);

  void selectImage(int index) {
    if (index == _selectedImageIndex) return;
    _selectedImageIndex = index;
    _notify();
  }

  /// Only the latest request may apply, so an older pull to refresh cannot
  /// overwrite the stock written by a sale that finished after it.
  Future<void> refresh() async {
    final id = _item.id;
    if (id == null || _deleted || _deleting || _missing) return;

    final seq = ++_loadSeq;
    _refreshing = true;
    _notify();
    try {
      final fresh = await InventoryService.fetchItemById(id);
      if (_disposed || seq != _loadSeq || _deleted || _deleting) return;
      if (fresh == null) {
        _missing = true;
      } else {
        _item = fresh;
        _error = null;
      }
    } catch (e) {
      if (_disposed || seq != _loadSeq) return;
      _error = e;
    }
    _refreshing = false;
    _notify();
  }

  Future<void> restock({
    required int units,
    double? costPrice,
    String? note,
  }) async {
    await InventoryActions.restock(
      _item,
      units: units,
      costPrice: costPrice,
      note: note,
    );
    await refresh();
  }

  Future<void> delete() async {
    // While deleting, this screen's own DataChanges notice must not be read
    // as the item vanishing elsewhere.
    _deleting = true;
    try {
      await InventoryActions.delete(_item);
      _deleted = true;
    } finally {
      _deleting = false;
    }
    _notify();
  }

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
