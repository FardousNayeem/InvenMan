import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/providers/privacy_provider.dart';

class CopyableText extends StatelessWidget {
  final String label;
  final String value;
  final double labelWidth;
  final bool isSensitive;

  const CopyableText({
    super.key,
    required this.label,
    required this.value,
    this.labelWidth = 90,
    this.isSensitive = false,
  });

  @override
  Widget build(BuildContext context) {
    final hidden =
        isSensitive && context.watch<PrivacyProvider>().hideSensitiveValues;
    final canCopy = value.trim().isNotEmpty && !hidden;
    final displayValue = value.trim().isEmpty
        ? '-'
        : hidden
        ? '•••••'
        : value;

    return GestureDetector(
      onTap: !canCopy
          ? null
          : () async {
              await Clipboard.setData(ClipboardData(text: value));

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Copied'),
                    duration: Duration(milliseconds: 800),
                  ),
                );
              }
            },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: labelWidth,
            child: Text(
              '$label:',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    displayValue,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (canCopy)
                  Icon(
                    Icons.copy,
                    size: 16,
                    color: Theme.of(
                      context,
                    ).iconTheme.color?.withValues(alpha: 0.5),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
