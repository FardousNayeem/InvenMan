import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/providers/privacy_provider.dart';
import 'package:invenman/components/common/sensitive_value_text.dart';

class DetailLine extends StatelessWidget {
  final String label;
  final String? value;
  final String? sensitiveValue;
  final bool isSensitive;
  final Color? valueColor;
  final bool multiline;
  final double labelMinWidth;

  const DetailLine({
    super.key,
    required this.label,
    this.value,
    this.sensitiveValue,
    this.isSensitive = false,
    this.valueColor,
    this.multiline = false,
    this.labelMinWidth = 56,
  }) : assert(value != null || sensitiveValue != null);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hideSensitive = context.watch<PrivacyProvider>().hideSensitiveValues;

    // Hidden values keep their label but lose their colour, so red or green
    // cannot reveal a loss or profit.
    final effectiveColor = isSensitive && hideSensitive
        ? cs.onSurfaceVariant
        : valueColor;

    final textWidget = isSensitive
        ? SensitiveValueText(
            visibleText: sensitiveValue!,
            style: TextStyle(
              fontSize: 13.4,
              height: 1.4,
              color: effectiveColor ?? cs.onSurface,
              fontWeight: FontWeight.w700,
            ),
          )
        : Text(
            value!,
            style: TextStyle(
              fontSize: 13.4,
              height: 1.4,
              color: effectiveColor ?? cs.onSurface,
              fontWeight: FontWeight.w700,
            ),
          );

    return Row(
      crossAxisAlignment: multiline
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(minWidth: labelMinWidth),
          child: Text(
            '$label:',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: cs.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 4),
        if (multiline)
          Expanded(child: textWidget)
        else
          Flexible(child: textWidget),
      ],
    );
  }
}
