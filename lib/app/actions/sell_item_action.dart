import 'package:invenman/app/core/app_exception.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

import 'package:invenman/app/core/app_normalizers.dart';
import 'package:invenman/app/core/item_rules.dart';
import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/app/core/email_address.dart';
import 'package:invenman/app/core/money_utils.dart';

import 'package:invenman/models/item.dart';
import 'package:invenman/models/sale_record.dart';

import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/database/db_shared.dart';
import 'package:invenman/services/repositories/history_repository.dart';
import 'package:invenman/services/repositories/installment_repository.dart';
import 'package:invenman/services/repositories/invoice_repository.dart';
import 'package:invenman/services/repositories/item_repository.dart';
import 'package:invenman/services/repositories/sale_repository.dart';

class SellItemAction {
  const SellItemAction._();

  static DateTime _nowUtc() => DbShared.nowUtc();

  static List<String> _normalizeSoldColors(List<String> colors) {
    final seen = <String>{};
    final cleaned = <String>[];

    for (final raw in colors) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;

      final normalized = AppNormalizers.titleCase(trimmed);
      final key = normalized.toLowerCase();

      if (seen.contains(key)) continue;

      seen.add(key);
      cleaned.add(normalized);
    }

    return cleaned;
  }

  static const int maxInstallmentMonths = 120;

  static Future<SaleOutcome> execute({
    required Item item,
    required int quantitySold,
    required double sellPricePerUnit,
    String? customerName,
    String? customerPhone,
    String? customerAddress,
    String? customerEmail,
    required String paymentType,
    int? installmentMonths,
    double? downPayment,
    List<String> soldColors = const [],
    List<String> installmentImagePaths = const [],
  }) async {
    final dbClient = await AppDatabase.db;

    if (item.id == null) {
      throw const AppException.validation(
        code: 'sell_item_missing_id',
        message: 'Cannot sell an item without an id.',
      );
    }

    if (quantitySold <= 0) {
      throw const AppException.validation(
        code: 'sell_item_invalid_quantity',
        message: 'Quantity sold must be greater than zero.',
      );
    }

    if (!sellPricePerUnit.isFinite || sellPricePerUnit <= 0) {
      throw const AppException.validation(
        code: 'sell_item_invalid_price',
        message: 'Sell price must be greater than zero.',
      );
    }

    final normalizedPaymentType = paymentType.trim().toLowerCase();

    if (!PaymentTypes.isValid(normalizedPaymentType)) {
      throw const AppException.validation(
        code: 'sell_item_invalid_payment_type',
        message: 'Payment type must be either direct or installment.',
      );
    }

    final totalSaleAmount = MoneyUtils.round(sellPricePerUnit * quantitySold);

    if (normalizedPaymentType == PaymentTypes.installment &&
        (installmentMonths == null ||
            installmentMonths <= 0 ||
            installmentMonths > maxInstallmentMonths)) {
      throw const AppException.validation(
        code: 'sell_item_invalid_installment_duration',
        message: 'Installment duration must be between 1 and 120 months.',
      );
    }

    final normalizedInstallmentImages =
        normalizedPaymentType == PaymentTypes.installment
        ? InstallmentRepository.normalizeInstallmentImages(
            installmentImagePaths,
          )
        : const <String>[];

    final normalizedSoldColors = _normalizeSoldColors(soldColors);

    if (item.colors.isNotEmpty && normalizedSoldColors.isEmpty) {
      throw const AppException.validation(
        code: 'sell_item_missing_color',
        message: 'Please select at least one sold color.',
      );
    }

    if (normalizedPaymentType == PaymentTypes.installment) {
      if (downPayment == null) {
        throw const AppException.validation(
          code: 'sell_item_missing_down_payment',
          message: 'Down payment is required for installment sales.',
        );
      }

      if (!downPayment.isFinite || downPayment < 0) {
        throw const AppException.validation(
          code: 'sell_item_negative_down_payment',
          message: 'Down payment cannot be negative.',
        );
      }

      if (downPayment >= totalSaleAmount) {
        throw const AppException.validation(
          code: 'sell_item_down_payment_too_high',
          message: 'Down payment must be less than total sale amount.',
        );
      }
    }

    if (normalizedPaymentType == PaymentTypes.direct) {
      installmentMonths = null;
      downPayment = null;
    }

    final normalizedEmail = EmailAddress.normalize(customerEmail);
    if (normalizedEmail != null && !EmailAddress.isValid(normalizedEmail)) {
      throw const AppException.validation(
        code: 'sell_item_invalid_email',
        message: 'Customer email is not a valid address.',
      );
    }

    final now = _nowUtc();

    return dbClient.transaction((txn) async {
      // The caller's Item can be stale (an earlier sale from the same screen),
      // so stock and cost are read again inside the transaction.
      final current = await ItemRepository.fetchItemByIdTxn(txn, item.id!);

      if (current == null) {
        throw const AppException.notFound(
          code: 'sell_item_not_found',
          message: 'This item no longer exists.',
        );
      }

      if (current.quantity < quantitySold) {
        throw AppException.conflict(
          code: 'sell_item_insufficient_stock',
          message: 'Only ${current.quantity} left in stock.',
        );
      }

      final saleId = await _recordSale(
        txn,
        item: current,
        now: now,
        quantitySold: quantitySold,
        sellPricePerUnit: sellPricePerUnit,
        totalSaleAmount: totalSaleAmount,
        customerName: _blankToNull(customerName),
        customerPhone: _blankToNull(customerPhone),
        customerAddress: _blankToNull(customerAddress),
        customerEmail: normalizedEmail,
        normalizedPaymentType: normalizedPaymentType,
        installmentMonths: installmentMonths,
        downPayment: downPayment,
        normalizedSoldColors: normalizedSoldColors,
        normalizedInstallmentImages: normalizedInstallmentImages,
      );

      final invoice = await InvoiceRepository.issueForSaleTxn(txn, saleId);
      return SaleOutcome(
        saleRecordId: saleId,
        invoiceId: invoice.id!,
        invoiceNumber: invoice.invoiceNumber,
      );
    });
  }

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  static Future<int> _recordSale(
    sqflite.Transaction txn, {
    required Item item,
    required DateTime now,
    required int quantitySold,
    required double sellPricePerUnit,
    required double totalSaleAmount,
    required String? customerName,
    required String? customerPhone,
    required String? customerAddress,
    required String? customerEmail,
    required String normalizedPaymentType,
    required int? installmentMonths,
    required double? downPayment,
    required List<String> normalizedSoldColors,
    required List<String> normalizedInstallmentImages,
  }) async {
    final updatedItem = item.copyWith(
      quantity: item.quantity - quantitySold,
      updatedAt: now,
    );

    final profit = MoneyUtils.round(
      (sellPricePerUnit - item.costPrice) * quantitySold,
    );

    final sale = SaleRecord(
      itemId: item.id!,
      itemName: item.name,
      category: item.category,
      quantitySold: quantitySold,
      costPrice: item.costPrice,
      sellPrice: sellPricePerUnit,
      profit: profit,
      customerName: customerName,
      customerPhone: customerPhone,
      customerAddress: customerAddress,
      customerEmail: customerEmail,
      paymentType: normalizedPaymentType,
      installmentMonths: installmentMonths,
      soldColors: normalizedSoldColors,
      installmentImagePaths: normalizedInstallmentImages,
      warranties: item.warranties,
      soldAt: now,
    );

    {
      await txn.update(
        'items',
        {'quantity': updatedItem.quantity, 'updated_at': now.toIso8601String()},
        where: 'id = ?',
        whereArgs: [item.id],
      );

      final saleId = await SaleRepository.insertSaleRecordTxn(txn, sale);

      if (normalizedPaymentType == PaymentTypes.installment &&
          installmentMonths != null) {
        await InstallmentRepository.createInstallmentPlanForSaleTxn(
          txn,
          saleRecordId: saleId,
          sale: sale.copyWith(id: saleId),
          downPayment: downPayment ?? 0,
        );
      }

      final details = StringBuffer()
        ..write('Qty: $quantitySold')
        ..write(', Sell: ${MoneyUtils.text(sellPricePerUnit)}')
        ..write(', Profit: ${MoneyUtils.text(profit)}')
        ..write(', Stock: ${item.quantity} -> ${updatedItem.quantity}');

      if (normalizedSoldColors.isNotEmpty) {
        details.write(', Colors: ${normalizedSoldColors.join(', ')}');
      }

      if ((customerName ?? '').trim().isNotEmpty) {
        details.write(', Customer: $customerName');
      }

      if ((customerPhone ?? '').trim().isNotEmpty) {
        details.write(', Phone: $customerPhone');
      }

      details.write(', Payment: $normalizedPaymentType');

      if (normalizedPaymentType == PaymentTypes.installment &&
          installmentMonths != null) {
        details.write(', Installment: $installmentMonths month(s)');
        details.write(', Down Payment: ${MoneyUtils.text(downPayment ?? 0)}');
        details.write(', Docs: ${normalizedInstallmentImages.length}');
      }

      details.write(
        ', Warranties: ${ItemRules.formatWarranties(item.warranties)}',
      );

      await HistoryRepository.logHistory(
        itemName: item.name,
        action: 'Sold',
        details: details.toString(),
        meta: {
          'eventType': 'sale',
          'itemId': item.id,
          'saleRecordId': saleId,
          'itemName': item.name,
          'category': item.category,
          'quantitySold': quantitySold,
          'stockBefore': item.quantity,
          'stockAfter': updatedItem.quantity,
          'costPricePerUnit': item.costPrice,
          'sellPricePerUnit': sellPricePerUnit,
          'totalSaleAmount': totalSaleAmount,
          'profit': profit,
          'paymentType': normalizedPaymentType,
          'installmentMonths': installmentMonths,
          'downPayment': downPayment,
          'soldColors': normalizedSoldColors,
          'installmentDocumentCount': normalizedInstallmentImages.length,
          'customerName': customerName,
          'customerPhone': customerPhone,
          'customerAddress': customerAddress,
          'warranties': item.warranties,
          'soldAt': now.toIso8601String(),
        },
        executor: txn,
      );
      return saleId;
    }
  }
}

class SaleOutcome {
  final int saleRecordId;
  final int invoiceId;
  final String invoiceNumber;

  const SaleOutcome({
    required this.saleRecordId,
    required this.invoiceId,
    required this.invoiceNumber,
  });
}
