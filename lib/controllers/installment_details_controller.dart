import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/models/installment_payment.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/services/installment/installment_service.dart';

/// State and actions for one installment plan's details screen.
class InstallmentDetailsController extends ChangeNotifier {
  final InstallmentPlan _initialPlan;

  InstallmentPlan? _plan;
  List<InstallmentPayment> _payments = const [];
  Object? _error;
  bool _loading = false;
  int _loadSeq = 0;
  bool _didChange = false;
  bool _disposed = false;

  InstallmentDetailsController(InstallmentPlan plan) : _initialPlan = plan;

  /// False until the first load succeeds.
  bool get hasData => _plan != null;

  /// The loaded plan, or the one passed in before the first load.
  InstallmentPlan get plan => _plan ?? _initialPlan;
  List<InstallmentPayment> get payments => List.unmodifiable(_payments);
  Object? get error => _error;
  bool get loading => _loading;

  /// True once anything was saved, so the screen can pop with it.
  bool get didChange => _didChange;

  double get paidTowardInstallments =>
      _payments.fold<double>(0, (sum, p) => sum + p.amountPaid);

  double get totalCollected => plan.downPayment + paidTowardInstallments;

  /// Keeps the last loaded data while reloading.
  Future<void> refresh() async {
    final seq = ++_loadSeq;
    _loading = true;
    _notify();

    try {
      final id = _initialPlan.id;
      final fresh = id != null
          ? await InstallmentService.fetchInstallmentPlanById(id)
          : null;
      final plan = fresh ?? _initialPlan;
      final payments = plan.id == null
          ? <InstallmentPayment>[]
          : await InstallmentService.fetchInstallmentPayments(plan.id!);

      if (_disposed || seq != _loadSeq) return;
      _plan = plan;
      _payments = payments;
      _error = null;
      _loading = false;
    } catch (e) {
      if (_disposed || seq != _loadSeq) return;
      _error = e;
      _loading = false;
    }
    _notify();
  }

  /// Mirrors the save action: what is left on this row and every later row.
  /// Earlier unpaid rows are not included.
  double paymentCeiling(InstallmentPayment payment) {
    return MoneyUtils.round(
      _payments
          .where((p) => p.installmentNumber >= payment.installmentNumber)
          .fold<double>(0, (sum, p) {
            final left =
                MoneyUtils.whole(p.amountDue) - MoneyUtils.round(p.amountPaid);
            return sum + (left > 0 ? left : 0);
          }),
    );
  }

  /// Saves money and note for one row. [amount] null means the input was not
  /// a number; 0 saves only the note and keeps the paid date. Returns the
  /// confirmation to show.
  Future<String> recordPayment({
    required InstallmentPayment payment,
    required double? amount,
    required DateTime paidDate,
    required String note,
  }) async {
    final id = payment.id;
    if (id == null) {
      throw const AppException.notFound(
        code: 'installment_payment_missing',
        message: 'This month could not be found. Pull down to refresh.',
      );
    }
    if (amount == null || !amount.isFinite) {
      throw const AppException.validation(
        code: 'installment_payment_not_a_number',
        message: 'Enter the amount as a number, for example 1500.',
      );
    }
    if (amount < 0) {
      throw const AppException.validation(
        code: 'installment_payment_negative_amount',
        message: 'Amount cannot be negative.',
      );
    }
    if (amount > paymentCeiling(payment) + MoneyUtils.epsilon) {
      throw const AppException.validation(
        code: 'installment_payment_over_ceiling',
        message: 'Amount is more than what is left. Lower it and save again.',
      );
    }

    await InstallmentService.saveInstallmentPayment(
      installmentPaymentId: id,
      amountPaid: amount,
      paidDate: amount > 0 ? paidDate : null,
      note: note.trim(),
    );
    _markChanged();
    return amount > 0 ? 'Payment saved.' : 'Note saved.';
  }

  /// Also updates the linked sale's photos.
  Future<void> saveDocuments(List<String> paths) async {
    final id = plan.id;
    if (id == null) {
      throw const AppException.notFound(
        code: 'installment_plan_missing',
        message: 'This plan could not be found. Pull down to refresh.',
      );
    }
    await InstallmentService.updateInstallmentDocumentsByInstallmentPlanId(
      installmentPlanId: id,
      imagePaths: paths,
    );
    _markChanged(sale: true);
  }

  /// [sale]: the write also changed the linked sale record.
  void _markChanged({bool sale = false}) {
    _didChange = true;
    DataChanges.instance.notify({
      DataScope.installments,
      DataScope.history,
      if (sale) DataScope.sales,
    });
    unawaited(refresh());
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
