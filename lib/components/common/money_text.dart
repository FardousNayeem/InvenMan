/// A money amount: MoneyUtils formatting, tabular figures, masked by
/// PrivacyProvider unless [MoneyText.sensitive] is false.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/components/common/sensitive_value_text.dart';
import 'package:invenman/theme/app_ui.dart';

class MoneyText extends StatelessWidget {
  final num value;
  final TextStyle? style;
  final bool sensitive;

  /// Prefix such as the shop's currency label ("Tk"). Omitted when null.
  final String? currency;
  final TextAlign? textAlign;
  final int maxLines;

  const MoneyText(
    this.value, {
    super.key,
    this.style,
    this.sensitive = true,
    this.currency,
    this.textAlign,
    this.maxLines = 1,
  });

  /// The formatted string, for places that need text rather than a widget.
  static final NumberFormat _grouped = NumberFormat('#,##0', 'en_US');

  /// Whole units with thousands separators, matching the invoice PDF.
  static String format(num value, {String? currency}) {
    final amount = _grouped.format(MoneyUtils.round(value.toDouble()).round());
    final label = currency?.trim() ?? '';
    return label.isEmpty ? amount : '$label $amount';
  }

  @override
  Widget build(BuildContext context) {
    final text = format(value, currency: currency);
    final figureStyle = AppUi.figure(style);

    if (sensitive) {
      return SensitiveValueText(
        visibleText: text,
        style: figureStyle,
        textAlign: textAlign,
        maxLines: maxLines,
      );
    }
    return Text(
      text,
      style: figureStyle,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}
