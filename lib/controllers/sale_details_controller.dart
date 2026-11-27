import 'package:flutter/foundation.dart';

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/models/sale_record.dart';
import 'package:invenman/services/installment/installment_service.dart';
import 'package:invenman/services/invoice/invoice_service.dart';
import 'package:invenman/services/sales/sales_service.dart';

/// State of one sale on its details screen. [changed] tells the screen to pop
/// with true so the list behind it reloads.
class SaleDetailsController extends ChangeNotifier {
  SaleRecord _sale;
  String? _invoiceNumber;
  bool _refreshing = false;
  bool _openingPlan = false;
  bool _changed = false;
  bool _disposed = false;

  SaleDetailsController(SaleRecord sale) : _sale = sale;

  SaleRecord get sale => _sale;
  String? get invoiceNumber => _invoiceNumber;
  bool get refreshing => _refreshing;
  bool get openingPlan => _openingPlan;
  bool get changed => _changed;

  String get paymentLabel => _sale.isInstallment
      ? 'Installment, ${_sale.installmentMonths ?? '-'} months'
      : 'Direct';

  void markChanged() => _changed = true;

  /// Returns false when the sale no longer exists. Ignored while a reload is
  /// already running. Load errors are rethrown.
  Future<bool> reload() async {
    final id = _sale.id;
    if (_refreshing || id == null) return true;
    _refreshing = true;
    try {
      final fresh = await SalesService.fetchSaleRecordById(id);
      if (fresh == null) return false;
      _sale = fresh;
      _notify();
      return true;
    } finally {
      _refreshing = false;
    }
  }

  /// Shows an existing invoice number only; never issues a new one.
  Future<void> loadInvoiceNumber() async {
    final id = _sale.id;
    if (id == null) return;
    try {
      final invoice = await InvoiceService.findForSale(id);
      if (invoice != null) setInvoiceNumber(invoice.invoiceNumber);
    } catch (_) {}
  }

  void setInvoiceNumber(String number) {
    _invoiceNumber = number;
    _notify();
  }

  /// Throws when the plan is missing. Returns null without a lookup while
  /// another one is running.
  Future<InstallmentPlan?> fetchPlanForOpening() async {
    final id = _sale.id;
    if (!_sale.isInstallment || id == null || _openingPlan) return null;
    _openingPlan = true;
    _notify();
    try {
      final plan = await InstallmentService.fetchInstallmentPlanBySaleRecordId(
        id,
      );
      if (plan == null) {
        throw const AppException.notFound(
          code: 'sale_plan_missing',
          message: 'No installment plan found for this sale.',
        );
      }
      return plan;
    } finally {
      _openingPlan = false;
      _notify();
    }
  }

  Future<InstallmentPlan?> fetchPlan() async {
    final id = _sale.id;
    if (!_sale.isInstallment || id == null) return null;
    return InstallmentService.fetchInstallmentPlanBySaleRecordId(id);
  }

  Future<void> saveDocuments(List<String> paths) async {
    final id = _requireId();
    await InstallmentService.updateInstallmentDocumentsBySaleRecordId(
      saleRecordId: id,
      imagePaths: paths,
    );
    _changed = true;
    DataChanges.instance.notify({DataScope.sales, DataScope.installments});
  }

  Future<void> voidSale({required bool restock, String? reason}) async {
    final id = _requireId();
    final trimmed = reason?.trim() ?? '';
    await SalesService.voidSale(
      saleRecordId: id,
      restock: restock && _sale.itemId != null,
      reason: trimmed.isEmpty ? null : trimmed,
    );
    _changed = true;
    DataChanges.instance.notify({
      DataScope.sales,
      DataScope.inventory,
      DataScope.installments,
      DataScope.history,
    });
  }

  int _requireId() {
    final id = _sale.id;
    if (id == null) {
      throw const AppException.validation(
        code: 'sale_missing_id',
        message: 'This sale has not been saved.',
      );
    }
    return id;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
