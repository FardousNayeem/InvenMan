import 'dart:convert';
import 'dart:typed_data';

import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/models/sale_record.dart';
import 'package:invenman/services/repositories/installment_repository.dart';
import 'package:invenman/services/repositories/item_repository.dart';
import 'package:invenman/services/repositories/sale_repository.dart';

enum CsvExportKind { inventory, sales, installments }

class CsvExportService {
  const CsvExportService._();

  static Future<Uint8List> build(CsvExportKind kind) async {
    switch (kind) {
      case CsvExportKind.inventory:
        return encode(inventoryRows(await ItemRepository.fetchItems()));
      case CsvExportKind.sales:
        return encode(salesRows(await SaleRepository.fetchSaleRecords()));
      case CsvExportKind.installments:
        return encode(
          installmentRows(await InstallmentRepository.fetchInstallmentPlans()),
        );
    }
  }

  static String fileName(CsvExportKind kind, DateTime now) {
    final local = now.toLocal();
    final stamp =
        '${local.year}${_two(local.month)}${_two(local.day)}_${_two(local.hour)}${_two(local.minute)}';
    return 'invenman_${kind.name}_$stamp.csv';
  }

  static String _two(int v) => v.toString().padLeft(2, '0');

  static List<List<Object?>> inventoryRows(List<Item> items) {
    return [
      [
        'Name',
        'Category',
        'Brand',
        'Colors',
        'Quantity',
        'Cost price',
        'MRP',
        'Stock value at cost',
        'Supplier',
        'Warranties',
        'Description',
        'Added',
        'Last updated',
      ],
      for (final item in items)
        [
          item.name,
          item.category,
          item.brand,
          item.colors.join('; '),
          item.quantity,
          MoneyUtils.round(item.costPrice),
          MoneyUtils.round(item.sellingPrice),
          MoneyUtils.round(item.costPrice * item.quantity),
          item.supplier,
          item.warranties.entries.map((e) => '${e.key} ${e.value}m').join('; '),
          item.description,
          DateTimeUtils.compactDateTime(item.createdAt),
          DateTimeUtils.compactDateTime(item.updatedAt),
        ],
    ];
  }

  static List<List<Object?>> salesRows(List<SaleRecord> sales) {
    return [
      [
        'Sold at',
        'Item',
        'Category',
        'Quantity',
        'Unit cost',
        'Unit price',
        'Total',
        'Profit',
        'Payment',
        'Months',
        'Colors',
        'Customer',
        'Phone',
        'Address',
      ],
      for (final sale in sales)
        [
          DateTimeUtils.compactDateTime(sale.soldAt),
          sale.itemName,
          sale.category,
          sale.quantitySold,
          MoneyUtils.round(sale.costPrice),
          MoneyUtils.round(sale.sellPrice),
          MoneyUtils.round(sale.sellPrice * sale.quantitySold),
          MoneyUtils.round(sale.profit),
          sale.paymentType,
          sale.installmentMonths,
          sale.soldColors.join('; '),
          sale.customerName,
          sale.customerPhone,
          sale.customerAddress,
        ],
    ];
  }

  static List<List<Object?>> installmentRows(List<InstallmentPlan> plans) {
    return [
      [
        'Item',
        'Customer',
        'Phone',
        'Status',
        'Total',
        'Down payment',
        'Collected',
        'Remaining',
        'Months',
        'Months paid',
        'Next due',
        'Started',
      ],
      for (final plan in plans)
        [
          plan.itemName,
          plan.customerName,
          plan.customerPhone,
          plan.status,
          MoneyUtils.round(plan.totalAmount),
          MoneyUtils.round(plan.downPayment),
          MoneyUtils.round(plan.totalPaid),
          MoneyUtils.round(plan.remainingBalance),
          plan.durationMonths,
          plan.paidMonths,
          plan.nextDueDate == null
              ? ''
              : DateTimeUtils.compactCalendarDate(plan.nextDueDate),
          DateTimeUtils.compactDate(plan.startDate),
        ],
    ];
  }

  /// UTF-8 with a BOM so Excel reads accented characters correctly.
  static Uint8List encode(List<List<Object?>> rows) {
    final buffer = StringBuffer();
    for (final row in rows) {
      buffer.write(row.map(cell).join(','));
      buffer.write('\r\n');
    }
    return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode('$buffer')]);
  }

  /// Quotes per RFC 4180. Text starting with a formula trigger is prefixed
  /// with an apostrophe so a spreadsheet cannot run it (CSV injection).
  static String cell(Object? value) {
    if (value == null) return '';
    if (value is num) {
      if (value is double && value == value.roundToDouble()) {
        return value.toInt().toString();
      }
      return value.toString();
    }

    var text = value.toString();
    if (text.isNotEmpty && '=+-@\t\r'.contains(text[0])) {
      text = "'$text";
    }

    final needsQuotes =
        text.contains(RegExp(r'[",\r\n]')) ||
        text.startsWith(' ') ||
        text.endsWith(' ');
    if (!needsQuotes) return text;
    return '"${text.replaceAll('"', '""')}"';
  }
}
