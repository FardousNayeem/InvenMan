/// Warranty section for item and sale details. Without a start date it lists
/// the terms ("Service: 12 months"); with one it also shows the time left.
library;

import 'package:flutter/material.dart';

import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/theme/app_ui.dart';

const warrantyExpiredLabel = 'Expired';

/// Time left on a [months]-long warranty that started on [start], counted in
/// local calendar days. Returns [warrantyExpiredLabel] once it has run out.
String warrantyRemainingLabel(DateTime start, int months) {
  final local = start.toLocal();
  final expiry = DateTimeUtils.addMonths(
    DateTime.utc(local.year, local.month, local.day),
    months,
  );
  final today = DateTimeUtils.localTodayAsUtcDate();

  if (!expiry.isAfter(today)) return warrantyExpiredLabel;

  var wholeMonths =
      (expiry.year - today.year) * 12 + (expiry.month - today.month);
  var candidate = DateTimeUtils.addMonths(today, wholeMonths);
  if (candidate.isAfter(expiry)) {
    wholeMonths--;
    candidate = DateTimeUtils.addMonths(today, wholeMonths);
  }
  final days = expiry.difference(candidate).inDays;

  final parts = [
    if (wholeMonths > 0) '$wholeMonths mo',
    if (days > 0) '$days ${days == 1 ? 'day' : 'days'}',
  ];
  return '${parts.join(' ')} left';
}

String warrantyTermLabel(int months) =>
    months == 1 ? '1 month' : '$months months';

class WarrantyCard extends StatelessWidget {
  final Map<String, int> warranties;

  /// Sale date. When set, each row shows the time left.
  final DateTime? startDate;

  /// Defaults to "Warranty", or "Warranty left" when [startDate] is set.
  final String? title;
  final String emptyText;

  /// For side-by-side cards that must line up.
  final double? minHeight;

  const WarrantyCard({
    super.key,
    required this.warranties,
    this.startDate,
    this.title,
    this.emptyText = 'No warranty.',
    this.minHeight,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final Widget body = warranties.isEmpty
        ? Text(
            emptyText,
            style: TextStyle(
              fontSize: 14.25,
              fontWeight: FontWeight.w600,
              color: cs.onSurfaceVariant,
            ),
          )
        : Column(
            children: [
              for (final entry in warranties.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppUi.tileGap),
                  child: _WarrantyRow(
                    service: entry.key,
                    months: entry.value,
                    startDate: startDate,
                  ),
                ),
            ],
          );

    return AppSectionCard(
      title: title ?? (startDate == null ? 'Warranty' : 'Warranty left'),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight ?? 0),
        child: Align(alignment: Alignment.topLeft, child: body),
      ),
    );
  }
}

class _WarrantyRow extends StatelessWidget {
  final String service;
  final int months;
  final DateTime? startDate;

  const _WarrantyRow({
    required this.service,
    required this.months,
    required this.startDate,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final remaining = startDate == null
        ? null
        : warrantyRemainingLabel(startDate!, months);
    final expired = remaining == warrantyExpiredLabel;
    final accent = expired ? cs.error : cs.onSurfaceVariant;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppUi.innerRadius),
      ),
      child: Row(
        children: [
          Icon(
            expired ? Icons.gpp_bad_outlined : Icons.verified_outlined,
            size: 18,
            color: accent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$service: ${warrantyTermLabel(months)}',
              style: AppUi.figure(
                TextStyle(
                  fontSize: 13.4,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
            ),
          ),
          if (remaining != null) ...[
            const SizedBox(width: 10),
            Text(
              remaining,
              style: AppUi.figure(
                TextStyle(fontWeight: FontWeight.w800, color: accent),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
