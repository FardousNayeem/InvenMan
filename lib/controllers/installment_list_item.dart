import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/models/installment_payment.dart';
import 'package:invenman/models/installment_plan.dart';

/// One plan on the installments list, with values derived from its rows.
class InstallmentListItem {
  final InstallmentPlan plan;

  /// Plan status derived from the rows: a partly paid row past its due day
  /// counts as overdue here, which the stored plan status does not do.
  final String status;
  final String dueLabel;
  final int lateCount;
  final bool hasDueThisMonth;

  const InstallmentListItem({
    required this.plan,
    required this.status,
    required this.dueLabel,
    required this.lateCount,
    required this.hasDueThisMonth,
  });

  bool get isDueNow => lateCount > 0 || hasDueThisMonth;

  factory InstallmentListItem.build(
    InstallmentPlan plan,
    List<InstallmentPayment> payments,
  ) {
    final completed =
        plan.isCompleted || MoneyUtils.isZero(plan.remainingBalance);
    if (completed) {
      return InstallmentListItem(
        plan: plan,
        status: InstallmentPlanStatuses.completed,
        dueLabel: 'Paid in full',
        lateCount: 0,
        hasDueThisMonth: false,
      );
    }

    final today = DateTimeUtils.localTodayAsUtcDate();
    final unpaid = payments.where((p) => !p.isPaid).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    final lateCount = unpaid
        .where(
          (p) => DateTimeUtils.dateOnlyUtc(p.dueDate.toUtc()).isBefore(today),
        )
        .length;

    InstallmentPayment? dueThisMonth;
    for (final p in unpaid) {
      final due = p.dueDate.toUtc();
      if (due.year == today.year && due.month == today.month) {
        dueThisMonth = p;
        break;
      }
    }

    final String label;
    if (lateCount > 0) {
      label = lateCount == 1 ? '1 month overdue' : '$lateCount months overdue';
    } else if (dueThisMonth != null) {
      final date = DateTimeUtils.compactCalendarDate(dueThisMonth.dueDate);
      label = dueThisMonth.isPartial ? 'Partly paid, due $date' : 'Due $date';
    } else if (unpaid.isNotEmpty) {
      label =
          'Next due ${DateTimeUtils.compactCalendarDate(unpaid.first.dueDate)}';
    } else if (plan.nextDueDate != null) {
      label = 'Next due ${DateTimeUtils.compactCalendarDate(plan.nextDueDate)}';
    } else {
      label = 'Nothing due';
    }

    final isOverdue = lateCount > 0 || plan.isOverdue;

    return InstallmentListItem(
      plan: plan,
      status: isOverdue
          ? InstallmentPlanStatuses.overdue
          : InstallmentPlanStatuses.active,
      dueLabel: label,
      lateCount: lateCount,
      hasDueThisMonth: dueThisMonth != null,
    );
  }

  bool matchesSearch(String query) {
    if (query.isEmpty) return true;
    return plan.itemName.toLowerCase().contains(query) ||
        plan.category.toLowerCase().contains(query) ||
        (plan.customerName ?? '').toLowerCase().contains(query) ||
        (plan.customerPhone ?? '').toLowerCase().contains(query) ||
        (plan.customerAddress ?? '').toLowerCase().contains(query) ||
        status.toLowerCase().contains(query) ||
        dueLabel.toLowerCase().contains(query);
  }
}
