import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:sqflite/sqflite.dart' as sqflite;

import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/app/core/installment_calculator.dart';
import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/models/installment_payment.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/services/database/app_database.dart';

/// Derived-state bookkeeping for installment plans: row statuses, the
/// redistribution of unpaid balance across future rows, and plan totals.
class InstallmentLedger {
  const InstallmentLedger._();

  /// A row is overdue only once its due calendar day has fully passed in the
  /// user's local time zone. Due dates are stored as UTC midnight of that day.
  static String paymentRowStatus({
    required DateTime dueDate,
    required double amountDue,
    required double amountPaid,
    DateTime? today,
  }) {
    const epsilon = MoneyUtils.epsilon;
    final todayDate = today ?? DateTimeUtils.localTodayAsUtcDate();

    if (amountPaid >= amountDue - epsilon) {
      return InstallmentPaymentStatuses.paid;
    }
    if (amountPaid > epsilon) return InstallmentPaymentStatuses.partial;
    if (DateTimeUtils.dateOnlyUtc(dueDate).isBefore(todayDate)) {
      return InstallmentPaymentStatuses.overdue;
    }
    return InstallmentPaymentStatuses.pending;
  }

  static Future<List<InstallmentPayment>> _paymentsTxn(
    sqflite.DatabaseExecutor txn,
    int planId,
  ) async {
    final maps = await txn.query(
      'installment_payments',
      where: 'installment_plan_id = ?',
      whereArgs: [planId],
      orderBy: 'installment_number ASC',
    );
    return maps.map(InstallmentPayment.fromMap).toList();
  }

  static Future<void> redistributeFuturePaymentsTxn(
    sqflite.DatabaseExecutor txn,
    InstallmentPlan plan,
    int anchorInstallmentNumber,
  ) async {
    final payments = await _paymentsTxn(txn, plan.id!);
    if (payments.isEmpty) return;

    final nowIso = InstallmentCalculator.nowUtc().toIso8601String();

    final totalPaidTowardInstallments = MoneyUtils.round(
      payments.fold<double>(0, (sum, p) => sum + p.amountPaid),
    );

    var financedRemaining = MoneyUtils.round(
      plan.financedAmount - totalPaidTowardInstallments,
    );
    if (financedRemaining < 0) financedRemaining = 0;

    var lockedOutstanding = 0.0;
    final redistributable = <InstallmentPayment>[];

    for (final payment in payments) {
      final normalizedDue = MoneyUtils.whole(payment.amountDue);
      final computedStatus = paymentRowStatus(
        dueDate: payment.dueDate,
        amountDue: normalizedDue,
        amountPaid: payment.amountPaid,
      );

      final isLocked =
          payment.installmentNumber <= anchorInstallmentNumber ||
          computedStatus == InstallmentPaymentStatuses.paid;

      if (!isLocked) {
        redistributable.add(payment);
        continue;
      }

      final outstanding = normalizedDue - payment.amountPaid;
      if (outstanding > 0) lockedOutstanding += outstanding;

      if (!MoneyUtils.same(normalizedDue, payment.amountDue)) {
        await txn.update(
          'installment_payments',
          {'amount_due': normalizedDue, 'updated_at': nowIso},
          where: 'id = ?',
          whereArgs: [payment.id],
        );
      }
    }

    var outstandingToAllocate = MoneyUtils.round(
      financedRemaining - MoneyUtils.round(lockedOutstanding),
    );
    if (outstandingToAllocate < 0) outstandingToAllocate = 0;

    final shares = InstallmentCalculator.buildWholeNumberScheduleAmounts(
      outstandingToAllocate,
      redistributable.length,
    );

    for (var i = 0; i < redistributable.length; i++) {
      final payment = redistributable[i];
      final newAmountDue = MoneyUtils.whole(payment.amountPaid + shares[i]);
      if (MoneyUtils.same(newAmountDue, payment.amountDue)) continue;

      await txn.update(
        'installment_payments',
        {'amount_due': newAmountDue, 'updated_at': nowIso},
        where: 'id = ?',
        whereArgs: [payment.id],
      );
    }
  }

  /// Recomputes row statuses and plan totals. Rows and the plan are written
  /// only when a value actually changes, so `updated_at` keeps meaning
  /// "last edited" instead of "last viewed".
  static Future<void> recalculatePlanTxn(
    sqflite.DatabaseExecutor txn,
    int planId, {
    int? anchorInstallmentNumber,
  }) async {
    final planMaps = await txn.query(
      'installment_plans',
      where: 'id = ?',
      whereArgs: [planId],
      limit: 1,
    );
    if (planMaps.isEmpty) return;

    final plan = InstallmentPlan.fromMap(planMaps.first);

    if (anchorInstallmentNumber != null) {
      await redistributeFuturePaymentsTxn(txn, plan, anchorInstallmentNumber);
    }

    final payments = await _paymentsTxn(txn, planId);
    if (payments.isEmpty) return;

    final nowIso = InstallmentCalculator.nowUtc().toIso8601String();

    final paymentRowsTotalPaid = MoneyUtils.round(
      payments.fold<double>(0, (sum, p) => sum + p.amountPaid),
    );
    final totalPaid = MoneyUtils.round(plan.downPayment + paymentRowsTotalPaid);

    var remainingBalance = MoneyUtils.round(plan.totalAmount - totalPaid);
    if (remainingBalance < 0) remainingBalance = 0;
    final isSettled = remainingBalance <= MoneyUtils.epsilon;

    var paidMonths = 0;
    var remainingMonths = 0;
    DateTime? nextDueDate;
    var hasOverdue = false;
    var nextMonthlyAmount = 0.0;

    for (final payment in payments) {
      final normalizedDue = MoneyUtils.whole(payment.amountDue);
      final status = isSettled
          ? InstallmentPaymentStatuses.paid
          : paymentRowStatus(
              dueDate: payment.dueDate,
              amountDue: normalizedDue,
              amountPaid: payment.amountPaid,
            );

      if (!MoneyUtils.same(normalizedDue, payment.amountDue) ||
          status != payment.status) {
        await txn.update(
          'installment_payments',
          {'amount_due': normalizedDue, 'status': status, 'updated_at': nowIso},
          where: 'id = ?',
          whereArgs: [payment.id],
        );
      }

      if (status == InstallmentPaymentStatuses.paid) {
        paidMonths++;
      } else {
        remainingMonths++;
        if (nextDueDate == null) {
          nextDueDate = payment.dueDate;
          nextMonthlyAmount = normalizedDue;
        }
      }

      // A partly paid month past its due day still makes the plan overdue.
      final isLate =
          status == InstallmentPaymentStatuses.overdue ||
          (status == InstallmentPaymentStatuses.partial &&
              DateTimeUtils.dateOnlyUtc(
                payment.dueDate,
              ).isBefore(DateTimeUtils.localTodayAsUtcDate()));
      if (isLate) hasOverdue = true;
    }

    final String planStatus;
    if (isSettled) {
      planStatus = InstallmentPlanStatuses.completed;
      nextDueDate = null;
      remainingMonths = 0;
      paidMonths = plan.durationMonths;
      nextMonthlyAmount = 0.0;
    } else if (hasOverdue) {
      planStatus = InstallmentPlanStatuses.overdue;
    } else {
      planStatus = InstallmentPlanStatuses.active;
    }

    final monthlyAmount = MoneyUtils.whole(nextMonthlyAmount);

    final unchanged =
        plan.paidMonths == paidMonths &&
        plan.remainingMonths == remainingMonths &&
        MoneyUtils.same(plan.totalPaid, totalPaid) &&
        MoneyUtils.same(plan.remainingBalance, remainingBalance) &&
        plan.nextDueDate?.toIso8601String() == nextDueDate?.toIso8601String() &&
        MoneyUtils.same(plan.monthlyAmount, monthlyAmount) &&
        plan.status == planStatus;

    if (unchanged) return;

    await txn.update(
      'installment_plans',
      {
        'paid_months': paidMonths,
        'remaining_months': remainingMonths,
        'total_paid': totalPaid,
        'remaining_balance': remainingBalance,
        'next_due_date': nextDueDate?.toIso8601String(),
        'monthly_amount': monthlyAmount,
        'status': planStatus,
        'updated_at': nowIso,
      },
      where: 'id = ?',
      whereArgs: [planId],
    );
  }

  /// Only open plans can change status with the passage of time.
  /// Day and table fingerprint at the last full refresh. Statuses only change
  /// when the date changes (a due day passes) or rows change, and every
  /// write already recalculates its own plan, so an unchanged pair means the
  /// stored statuses are current. Skipping saved ~400 ms per list load at
  /// 1,000 plans.
  static String? _lastRefreshKey;

  @visibleForTesting
  static void resetRefreshCache() => _lastRefreshKey = null;

  static Future<String> _refreshKey(sqflite.DatabaseExecutor db) async {
    final today = DateTimeUtils.localTodayAsUtcDate().toIso8601String();
    final rows = await db.rawQuery('''
      SELECT
        (SELECT COUNT(*) FROM installment_plans) AS plans,
        (SELECT MAX(updated_at) FROM installment_plans) AS plans_at,
        (SELECT COUNT(*) FROM installment_payments) AS payments,
        (SELECT MAX(updated_at) FROM installment_payments) AS payments_at
    ''');
    final r = rows.first;
    return '$today|${r['plans']}|${r['plans_at']}|${r['payments']}|${r['payments_at']}';
  }

  static Future<void> refreshOpenPlans() async {
    final dbClient = await AppDatabase.db;
    if (await _refreshKey(dbClient) == _lastRefreshKey) return;

    // Overnight, only one thing changes: an unpaid month passes its due day.
    // Writes recalculate their own plan, so only plans with such a month
    // need work (1.7 s for 1,000 plans when every open plan was recalculated).
    final today = DateTimeUtils.localTodayAsUtcDate().toIso8601String();
    final rows = await dbClient.rawQuery(
      '''
      SELECT DISTINCT p.id AS id
      FROM installment_plans p
      JOIN installment_payments x ON x.installment_plan_id = p.id
      WHERE p.status != ?
        AND x.due_date < ?
        AND (x.status = ? OR (x.status = ? AND p.status != ?))
      ''',
      [
        InstallmentPlanStatuses.completed,
        today,
        InstallmentPaymentStatuses.pending,
        InstallmentPaymentStatuses.partial,
        InstallmentPlanStatuses.overdue,
      ],
    );

    if (rows.isNotEmpty) {
      await dbClient.transaction((txn) async {
        for (final row in rows) {
          final id = row['id'] as int?;
          if (id != null) await recalculatePlanTxn(txn, id);
        }
      });
    }
    // Read after the refresh: recalculation itself bumps updated_at.
    _lastRefreshKey = await _refreshKey(dbClient);
  }

  static Future<void> refreshPlan(int planId) async {
    final dbClient = await AppDatabase.db;
    await dbClient.transaction((txn) => recalculatePlanTxn(txn, planId));
  }

  static Future<void> normalizeExistingInstallmentValues(
    sqflite.DatabaseExecutor db,
  ) async {
    final planMaps = await db.query('installment_plans', columns: ['id']);
    final nowIso = InstallmentCalculator.nowUtc().toIso8601String();

    for (final row in planMaps) {
      final id = row['id'] as int?;
      if (id == null) continue;

      for (final payment in await _paymentsTxn(db, id)) {
        final normalizedDue = MoneyUtils.whole(payment.amountDue);
        final normalizedPaid = MoneyUtils.round(payment.amountPaid);

        if (!MoneyUtils.same(normalizedDue, payment.amountDue) ||
            !MoneyUtils.same(normalizedPaid, payment.amountPaid)) {
          await db.update(
            'installment_payments',
            {
              'amount_due': normalizedDue,
              'amount_paid': normalizedPaid,
              'updated_at': nowIso,
            },
            where: 'id = ?',
            whereArgs: [payment.id],
          );
        }
      }

      await recalculatePlanTxn(db, id);
    }
  }
}
