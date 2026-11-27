/// Labelled value row for details cards and dialogs ("Supplier: Rahim"),
/// with optional privacy masking. Use [AppLineItem] only where the value is
/// never sensitive and may wrap without limit.
library;

import 'package:flutter/material.dart';

import 'package:invenman/components/common/sensitive_value_text.dart';
import 'package:invenman/theme/app_ui.dart';

class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final double labelWidth;

  /// Masks the value when PrivacyProvider hides sensitive values.
  final bool sensitive;

  /// Tabular figures, for money and counts.
  final bool figure;
  final int maxLines;
  final Color? valueColor;

  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.labelWidth = 92,
    this.sensitive = false,
    this.figure = false,
    this.maxLines = 1,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final base = TextStyle(
      fontSize: 13.4,
      fontWeight: FontWeight.w600,
      color: valueColor ?? cs.onSurface,
      height: 1.45,
    );
    final style = figure ? AppUi.figure(base) : base;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: labelWidth,
          child: Text(
            '$label:',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: cs.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ),
        Expanded(
          child: sensitive
              ? SensitiveValueText(
                  visibleText: value,
                  style: style,
                  maxLines: maxLines,
                )
              : Text(
                  value,
                  style: style,
                  maxLines: maxLines,
                  overflow: TextOverflow.ellipsis,
                ),
        ),
      ],
    );
  }
}
