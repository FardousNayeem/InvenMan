import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/core/app_normalizers.dart';
import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/models/item.dart';

/// Validation and history text shared by the item create, update, restock,
/// delete and sell workflows.
class ItemRules {
  const ItemRules._();

  static const int maxQuantity = 1000000;

  static Item normalize(Item item) {
    return item.copyWith(
      name: AppNormalizers.compactWhitespace(item.name),
      category: AppNormalizers.category(item.category),
      brand: AppNormalizers.brand(item.brand),
      colors: AppNormalizers.colors(item.colors),
      supplier: item.supplier.trim(),
      description: item.description.trim(),
    );
  }

  static void validate(Item item) {
    if (item.name.trim().isEmpty) {
      throw const AppException.validation(
        code: 'item_missing_name',
        message: 'Item name is required.',
      );
    }

    if (item.category.trim().isEmpty) {
      throw const AppException.validation(
        code: 'item_missing_category',
        message: 'Category is required.',
      );
    }

    if (item.quantity < 0 || item.quantity > maxQuantity) {
      throw const AppException.validation(
        code: 'item_invalid_quantity',
        message: 'Quantity must be between 0 and 1,000,000.',
      );
    }

    validateFinancials(
      costPrice: item.costPrice,
      sellingPrice: item.sellingPrice,
    );

    for (final months in item.warranties.values) {
      if (months <= 0) {
        throw const AppException.validation(
          code: 'item_invalid_warranty',
          message: 'Warranty length must be at least 1 month.',
        );
      }
    }
  }

  static void validateFinancials({
    required double costPrice,
    required double sellingPrice,
  }) {
    if (!costPrice.isFinite || !sellingPrice.isFinite) {
      throw const AppException.validation(
        code: 'item_invalid_price',
        message: 'Enter valid prices.',
      );
    }

    if (costPrice < 0 || sellingPrice < 0) {
      throw const AppException.validation(
        code: 'item_negative_price',
        message: 'Cost price and MRP cannot be negative.',
      );
    }

    if (costPrice > sellingPrice) {
      throw const AppException.validation(
        code: 'item_cost_exceeds_mrp',
        message: 'Cost price cannot be greater than MRP.',
      );
    }
  }

  static String formatWarranties(Map<String, int> warranties) {
    if (warranties.isEmpty) return 'No warranty';

    return warranties.entries
        .map((entry) {
          final suffix = entry.value == 1 ? '' : 's';
          return '${entry.key}: ${entry.value} month$suffix';
        })
        .join(', ');
  }

  static String formatBrand(String brand) {
    final normalized = AppNormalizers.brand(brand);
    return normalized.isEmpty ? 'Not provided' : normalized;
  }

  static String formatSupplier(String supplier) {
    final trimmed = supplier.trim();
    return trimmed.isEmpty ? 'Not provided' : trimmed;
  }

  static String formatColors(List<String> colors) {
    final cleaned = AppNormalizers.colors(colors);
    return cleaned.isEmpty ? 'Not provided' : cleaned.join(', ');
  }

  static String snapshot(Item item) {
    return [
      'Brand: ${formatBrand(item.brand)}',
      'Colors: ${formatColors(item.colors)}',
      'Qty: ${item.quantity}',
      'Cost: ${MoneyUtils.text(item.costPrice)}',
      'Sell: ${MoneyUtils.text(item.sellingPrice)}',
      'Supplier: ${formatSupplier(item.supplier)}',
      'Warranties: ${formatWarranties(item.warranties)}',
      'Images: ${item.imagePaths.length}',
    ].join(', ');
  }

  static Map<String, dynamic> snapshotMeta(Item item) {
    return {
      'category': item.category,
      'brand': item.brand,
      'colors': item.colors,
      'quantity': item.quantity,
      'costPrice': item.costPrice,
      'sellingPrice': item.sellingPrice,
      'supplier': item.supplier,
      'warranties': item.warranties,
      'imageCount': item.imagePaths.length,
    };
  }
}
