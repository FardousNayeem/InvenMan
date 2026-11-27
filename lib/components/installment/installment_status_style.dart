import 'package:flutter/material.dart';

import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/models/installment_payment.dart';

Color installmentPlanStatusColor(ColorScheme cs, String status) {
  switch (status) {
    case InstallmentPlanStatuses.completed:
      return cs.onSurfaceVariant;
    case InstallmentPlanStatuses.overdue:
      return cs.error;
    case InstallmentPlanStatuses.active:
    default:
      return cs.primary;
  }
}

String installmentPlanStatusLabel(String status) {
  switch (status) {
    case InstallmentPlanStatuses.completed:
      return 'Completed';
    case InstallmentPlanStatuses.overdue:
      return 'Overdue';
    case InstallmentPlanStatuses.active:
    default:
      return 'Active';
  }
}

/// Unpaid and its due day is before today. Due dates are calendar dates
/// stored as UTC midnight, so they are never converted to local time.
bool installmentRowIsLate(InstallmentPayment payment) {
  return !payment.isPaid &&
      DateTimeUtils.dateOnlyUtc(
        payment.dueDate.toUtc(),
      ).isBefore(DateTimeUtils.localTodayAsUtcDate());
}

String installmentRowStatusLabel(InstallmentPayment payment) {
  if (payment.isPaid) return 'Paid';
  final late = installmentRowIsLate(payment);
  if (payment.isPartial) return late ? 'Partly paid, overdue' : 'Partly paid';
  return late ? 'Overdue' : 'Due';
}

Color installmentRowStatusColor(ColorScheme cs, InstallmentPayment payment) {
  if (payment.isPaid) return cs.onSurfaceVariant;
  if (installmentRowIsLate(payment)) return cs.error;
  return cs.primary;
}
