import 'package:flutter/material.dart';

import 'package:invenman/components/common/sensitive_value_text.dart';
import 'package:invenman/theme/app_ui.dart';

class MetricChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? valueText;
  final String? sensitiveText;
  final bool isSensitive;
  final Color? valueColor;

  const MetricChip({
    super.key,
    required this.icon,
    required this.label,
    this.valueText,
    this.sensitiveText,
    this.isSensitive = false,
    this.valueColor,
  }) : assert(valueText != null || sensitiveText != null);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    // Inline label and value with no box: these sit inside cards.
    return Padding(
      padding: const EdgeInsets.only(right: AppSpace.sm, top: 3, bottom: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: cs.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: cs.onSurfaceVariant,
            ),
          ),
          if (isSensitive)
            SensitiveValueText(
              visibleText: sensitiveText!,
              style: AppUi.figure(
                TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: valueColor ?? cs.onSurface,
                ),
              ),
            )
          else
            Text(
              valueText!,
              style: AppUi.figure(
                TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: valueColor ?? cs.onSurface,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
