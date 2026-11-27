import 'package:flutter/material.dart';

import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/app/providers/shop_profile_provider.dart';
import 'package:invenman/components/common/card_panel.dart';
import 'package:invenman/components/common/contact_actions.dart';
import 'package:invenman/components/common/detail_line.dart';
import 'package:invenman/components/common/inline_badge.dart';
import 'package:invenman/components/common/money_text.dart';
import 'package:invenman/models/installment_plan.dart';

/// Display strings for one card, shared by the wide and compact layouts.
class InstallmentCardDetails {
  final String monthlyAmount;
  final String remainingBalance;
  final String progressText;
  final String formattedStartDate;
  final String formattedNextDueDate;
  final String docsCount;
  final String customerName;
  final String customerPhone;
  final String customerAddress;

  /// The phone as entered, empty when none was given.
  final String contactPhone;

  /// WhatsApp reminder text, set only while an installment is due.
  final String? reminderMessage;

  const InstallmentCardDetails({
    required this.monthlyAmount,
    required this.remainingBalance,
    required this.progressText,
    required this.formattedStartDate,
    required this.formattedNextDueDate,
    required this.docsCount,
    required this.customerName,
    required this.customerPhone,
    required this.customerAddress,
    this.contactPhone = '',
    this.reminderMessage,
  });

  factory InstallmentCardDetails.fromPlan({
    required InstallmentPlan plan,
    required String formattedStartDate,
    required String formattedNextDueDate,
    required String Function(num) money,
  }) {
    final completed =
        plan.isCompleted || MoneyUtils.isZero(plan.remainingBalance);

    return InstallmentCardDetails(
      monthlyAmount: money(plan.monthlyAmount),
      remainingBalance: money(plan.remainingBalance),
      progressText: completed
          ? '${plan.durationMonths}/${plan.durationMonths} paid'
          : '${plan.paidMonths}/${plan.durationMonths} paid',
      formattedStartDate: formattedStartDate,
      formattedNextDueDate: formattedNextDueDate,
      docsCount: '${plan.installmentImagePaths.length}',
      customerName: _fallbackText(plan.customerName),
      customerPhone: _fallbackText(plan.customerPhone),
      customerAddress: _fallbackText(plan.customerAddress),
      contactPhone: plan.customerPhone?.trim() ?? '',
      reminderMessage: completed ? null : _reminderMessage(plan),
    );
  }

  static String? _reminderMessage(InstallmentPlan plan) {
    final due = plan.nextDueDate;
    final amount = plan.monthlyAmount < plan.remainingBalance
        ? plan.monthlyAmount
        : plan.remainingBalance;
    if (due == null || amount <= 0 || MoneyUtils.isZero(amount)) return null;

    final profile = ShopProfileProvider.instance.profile;
    final shop = profile.shopName.trim().isEmpty
        ? 'our shop'
        : profile.shopName.trim();
    final name = plan.customerName?.trim() ?? '';
    final greeting = name.isEmpty ? 'Hello' : 'Hello $name';
    final item = plan.itemName.trim().isEmpty
        ? 'your item'
        : plan.itemName.trim();
    final money = MoneyText.format(amount, currency: profile.currencyLabel);
    final date = DateTimeUtils.compactCalendarDate(due);
    return '$greeting, this is a reminder from $shop that your installment '
        'of $money for $item is due on $date.';
  }

  static String _fallbackText(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? 'Not provided' : trimmed;
  }
}

class InstallmentCardDetailsPanel extends StatelessWidget {
  final InstallmentPlan plan;
  final InstallmentCardDetails details;
  final bool compact;

  const InstallmentCardDetailsPanel({
    super.key,
    required this.plan,
    required this.details,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return CardPanel(
      title: 'Installment details',
      compact: compact,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _InstallmentTitleRow(plan: plan, compact: compact),
          SizedBox(height: compact ? 12 : 16),
          compact
              ? _InstallmentDetailsCompact(details: details)
              : _InstallmentDetailsWide(details: details),
        ],
      ),
    );
  }
}

class _InstallmentTitleRow extends StatelessWidget {
  final InstallmentPlan plan;
  final bool compact;

  const _InstallmentTitleRow({required this.plan, required this.compact});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final itemName = plan.itemName.trim().isEmpty
        ? 'Unnamed item'
        : plan.itemName;
    final category = plan.category.trim();

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 8,
      children: [
        Text(
          itemName,
          style: TextStyle(
            fontSize: compact ? 18.5 : 20,
            fontWeight: FontWeight.w700,
            letterSpacing: compact ? -0.35 : -0.4,
            height: 1.15,
          ),
        ),
        InlineBadge(
          label: category.isEmpty ? 'Uncategorized' : category,
          background: cs.secondaryContainer,
          foreground: cs.onSecondaryContainer,
        ),
      ],
    );
  }
}

class _InstallmentDetailsWide extends StatelessWidget {
  final InstallmentCardDetails details;

  const _InstallmentDetailsWide({required this.details});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            children: [
              DetailLine(
                label: 'Monthly',
                sensitiveValue: details.monthlyAmount,
                isSensitive: true,
                labelMinWidth: 72,
              ),
              const SizedBox(height: 10),
              DetailLine(
                label: 'Balance',
                sensitiveValue: details.remainingBalance,
                isSensitive: true,
                labelMinWidth: 72,
              ),
            ],
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            children: [
              DetailLine(
                label: 'Progress',
                value: details.progressText,
                labelMinWidth: 72,
              ),
              const SizedBox(height: 10),
              DetailLine(
                label: 'Started',
                value: details.formattedStartDate,
                labelMinWidth: 72,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InstallmentDetailsCompact extends StatelessWidget {
  final InstallmentCardDetails details;

  const _InstallmentDetailsCompact({required this.details});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DetailLine(
          label: 'Monthly',
          sensitiveValue: details.monthlyAmount,
          isSensitive: true,
          labelMinWidth: 72,
        ),
        const SizedBox(height: 8),
        DetailLine(
          label: 'Balance',
          sensitiveValue: details.remainingBalance,
          isSensitive: true,
          labelMinWidth: 72,
        ),
        const SizedBox(height: 8),
        DetailLine(
          label: 'Progress',
          value: details.progressText,
          labelMinWidth: 72,
        ),
        const SizedBox(height: 8),
        DetailLine(
          label: 'Started',
          value: details.formattedStartDate,
          labelMinWidth: 72,
        ),
        const SizedBox(height: 8),
        DetailLine(
          label: 'Next due',
          value: details.formattedNextDueDate,
          labelMinWidth: 72,
        ),
        const SizedBox(height: 8),
        DetailLine(
          label: 'Documents',
          value: details.docsCount,
          labelMinWidth: 72,
        ),
      ],
    );
  }
}

class InstallmentCardCustomerPanel extends StatelessWidget {
  final InstallmentCardDetails details;
  final bool compact;

  const InstallmentCardCustomerPanel({
    super.key,
    required this.details,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return CardPanel(
      title: 'Customer details',
      compact: compact,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DetailLine(
            label: 'Name',
            sensitiveValue: details.customerName,
            isSensitive: true,
            labelMinWidth: 72,
          ),
          SizedBox(height: compact ? 8 : 10),
          DetailLine(
            label: 'Phone',
            sensitiveValue: details.customerPhone,
            isSensitive: true,
            labelMinWidth: 72,
          ),
          if (details.contactPhone.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 66, top: 4),
              child: ContactActions(
                phone: details.contactPhone,
                whatsAppMessage: details.reminderMessage,
                compact: true,
              ),
            ),
          SizedBox(height: compact ? 8 : 10),
          DetailLine(
            label: 'Address',
            sensitiveValue: details.customerAddress,
            isSensitive: true,
            multiline: true,
            labelMinWidth: 72,
          ),
          if (!compact) ...[
            const SizedBox(height: 10),
            DetailLine(
              label: 'Next due',
              value: details.formattedNextDueDate,
              labelMinWidth: 72,
            ),
          ],
        ],
      ),
    );
  }
}
