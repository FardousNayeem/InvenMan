import 'package:flutter/widgets.dart';

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/core/app_normalizers.dart';
import 'package:invenman/app/core/item_rules.dart';
import 'package:invenman/components/common/media/staged_images.dart';
import 'package:invenman/controllers/inventory_actions.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/services/inventory/inventory_service.dart';
import 'package:invenman/services/media/image_service.dart';

/// One warranty row in the form. Owned and disposed by [ItemFormController].
class WarrantyDraft {
  final TextEditingController name;
  final TextEditingController months;

  WarrantyDraft({String name = '', String months = ''})
    : name = TextEditingController(text: name),
      months = TextEditingController(text: months);

  void dispose() {
    name.dispose();
    months.dispose();
  }
}

/// Text from the form's plain text fields at the moment Save is pressed.
class ItemFormValues {
  final String name;
  final String description;
  final String category;
  final String brand;
  final String supplier;
  final String costPrice;
  final String sellingPrice;
  final String quantity;

  const ItemFormValues({
    required this.name,
    required this.description,
    required this.category,
    required this.brand,
    required this.supplier,
    required this.costPrice,
    required this.sellingPrice,
    required this.quantity,
  });
}

class ItemFormController extends ChangeNotifier {
  static const int maxWarranties = 5;
  static const int maxSuggestions = 8;

  final Item? existingItem;
  final StagedImages images;
  final List<WarrantyDraft> _warranties = [];
  List<String> _colors;
  List<String> _categorySuggestions = const [];
  List<String> _brandSuggestions = const [];
  bool _saving = false;
  bool _saved = false;
  bool _disposed = false;

  ItemFormController({this.existingItem})
    : images = StagedImages(initialPaths: existingItem?.imagePaths ?? const []),
      _colors = AppNormalizers.colors(existingItem?.colors ?? const []) {
    for (final entry in (existingItem?.warranties ?? const {}).entries) {
      _warranties.add(
        WarrantyDraft(name: entry.key, months: entry.value.toString()),
      );
    }
    images.addListener(_notify);
  }

  bool get isEditing => existingItem != null;
  bool get isSaving => _saving;
  bool get isPickingImages => images.picking;
  bool get canSubmit => !_saving && !_saved && !images.picking;
  List<String> get colors => List.unmodifiable(_colors);
  List<WarrantyDraft> get warranties => List.unmodifiable(_warranties);
  bool get canAddWarranty => _warranties.length < maxWarranties;
  List<String> get categorySuggestions => _categorySuggestions;
  List<String> get brandSuggestions => _brandSuggestions;

  /// Failures leave the lists empty; suggestions are a convenience.
  Future<void> loadSuggestions() async {
    try {
      final results = await Future.wait([
        InventoryService.fetchDistinctCategories(),
        InventoryService.fetchDistinctBrands(),
      ]);
      if (_disposed) return;
      _categorySuggestions = AppNormalizers.categories(results[0]);
      _brandSuggestions = AppNormalizers.brands(results[1]);
      _notify();
    } catch (_) {}
  }

  /// Saved values starting with [input] first, then ones containing it.
  /// Case-insensitive; an exact match is left out.
  static List<String> filterSuggestions(List<String> saved, String input) {
    if (saved.isEmpty) return const [];
    final needle = input.toLowerCase();
    if (needle.isEmpty) return saved.take(maxSuggestions).toList();

    final startsWith = <String>[];
    final contains = <String>[];
    for (final value in saved) {
      final lower = value.toLowerCase();
      if (lower == needle) continue;
      if (lower.startsWith(needle)) {
        startsWith.add(value);
      } else if (lower.contains(needle)) {
        contains.add(value);
      }
    }
    return [...startsWith, ...contains].take(maxSuggestions).toList();
  }

  static bool hasExactMatch(List<String> saved, String input) {
    final needle = input.toLowerCase();
    if (needle.isEmpty) return false;
    return saved.any((v) => v.toLowerCase() == needle);
  }

  /// Returns false when [raw] is blank. A duplicate is ignored but counts as
  /// handled, so the input can be cleared.
  bool addColor(String raw) {
    final normalized = AppNormalizers.colors([raw.trim()]);
    if (normalized.isEmpty) return false;
    final color = normalized.first;
    if (_colors.any((c) => c.toLowerCase() == color.toLowerCase())) return true;
    _colors = [..._colors, color];
    _notify();
    return true;
  }

  void removeColor(String color) {
    _colors = _colors
        .where((c) => c.toLowerCase() != color.toLowerCase())
        .toList();
    _notify();
  }

  void addWarranty() {
    if (!canAddWarranty) return;
    _warranties.add(WarrantyDraft());
    _notify();
  }

  void removeWarranty(WarrantyDraft draft) {
    if (!_warranties.remove(draft)) return;
    _notify();
    // The row's fields are still mounted for this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => draft.dispose());
  }

  /// Picker errors are rethrown for the dialog to show.
  Future<void> pickImages() {
    return images.pick(
      (current) => ImageService.pickAndProcessImages(existingPaths: current),
    );
  }

  Future<void> removeImage(String path) => images.remove(path);

  static String? validateName(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;

  static String? validateCategory(String? value) => validateName(value);

  static String? validateCost(String? value, String mrpText) {
    final cost = double.tryParse(value?.trim() ?? '');
    if (cost == null || !cost.isFinite) return 'Enter a number';
    if (cost < 0) return 'Cannot be negative';
    final mrp = double.tryParse(mrpText.trim());
    if (mrp != null && cost > mrp) return 'Cannot be more than MRP';
    return null;
  }

  static String? validateMrp(String? value) {
    final mrp = double.tryParse(value?.trim() ?? '');
    if (mrp == null || !mrp.isFinite) return 'Enter a number';
    if (mrp <= 0) return 'Must be more than 0';
    return null;
  }

  static String? validateQuantity(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null) return 'Enter a whole number';
    if (parsed < 0 || parsed > ItemRules.maxQuantity) {
      return 'Use 0 to 1,000,000';
    }
    return null;
  }

  /// Throws [AppException] for an incomplete, invalid or repeated row.
  Map<String, int> buildWarranties() {
    final map = <String, int>{};
    for (final draft in _warranties) {
      final key = draft.name.text.trim();
      final valueText = draft.months.text.trim();
      if (key.isEmpty && valueText.isEmpty) continue;

      if (key.isEmpty || valueText.isEmpty) {
        throw const AppException.validation(
          code: 'warranty_incomplete',
          message: 'Each warranty needs a name and months.',
        );
      }
      final months = int.tryParse(valueText);
      if (months == null || months < 1) {
        throw const AppException.validation(
          code: 'warranty_invalid_months',
          message: 'Warranty months must be 1 or more.',
        );
      }
      if (map.keys.any((k) => k.toLowerCase() == key.toLowerCase())) {
        throw const AppException.validation(
          code: 'warranty_duplicate',
          message: 'Each warranty name can be used once.',
        );
      }
      map[key] = months;
    }
    return map;
  }

  Item buildItem(ItemFormValues v) {
    final now = DateTime.now().toUtc();
    final name = v.name.trim();
    final description = v.description.trim();
    final category = AppNormalizers.category(v.category);
    final brand = AppNormalizers.brand(v.brand);
    final colors = AppNormalizers.colors(_colors);
    final supplier = v.supplier.trim();
    final cost = double.parse(v.costPrice.trim());
    final mrp = double.parse(v.sellingPrice.trim());
    final quantity = int.parse(v.quantity.trim());
    final warranties = buildWarranties();
    final paths = images.paths;

    final existing = existingItem;
    if (existing != null) {
      return existing.copyWith(
        name: name,
        description: description,
        category: category,
        brand: brand,
        colors: colors,
        supplier: supplier,
        costPrice: cost,
        sellingPrice: mrp,
        quantity: quantity,
        warranties: warranties,
        imagePaths: paths,
        updatedAt: now,
      );
    }
    return Item(
      name: name,
      description: description,
      category: category,
      brand: brand,
      colors: colors,
      costPrice: cost,
      sellingPrice: mrp,
      quantity: quantity,
      supplier: supplier,
      warranties: warranties,
      imagePaths: paths,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Returns false when a save is already running or done. Throws
  /// [AppException] on failure, leaving the form editable.
  Future<bool> save(ItemFormValues values) async {
    if (!canSubmit) return false;
    _saving = true;
    _notify();

    try {
      final item = buildItem(values);
      if (isEditing) {
        await InventoryService.updateItem(item);
      } else {
        await InventoryService.insertItem(item);
      }
      // The row now references the new files: nothing may delete them, and
      // Save must not run a second time.
      images.markCommitted();
      _saved = true;
    } catch (_) {
      _saving = false;
      _notify();
      rethrow;
    }

    await images.purgeRemoved();
    InventoryActions.notifyChanged();
    return true;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    images.removeListener(_notify);
    images.dispose();
    for (final draft in _warranties) {
      draft.dispose();
    }
    super.dispose();
  }
}
