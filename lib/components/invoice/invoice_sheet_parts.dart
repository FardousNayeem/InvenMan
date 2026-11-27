import 'package:flutter/material.dart';

import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/components/common/inline_badge.dart';
import 'package:invenman/models/invoice.dart';
import 'package:invenman/theme/app_ui.dart';

class InvoiceSheetHeader extends StatelessWidget {
  final Invoice? invoice;

  const InvoiceSheetHeader({super.key, required this.invoice});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final invoice = this.invoice;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Invoice',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      invoice?.invoiceNumber ?? 'Opening',
                      style: AppUi.figure(
                        const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    if (invoice != null && invoice.isVoid)
                      InlineBadge(
                        label: 'Voided',
                        background: cs.errorContainer,
                        foreground: cs.onErrorContainer,
                      ),
                  ],
                ),
                if (invoice != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Issued ${DateTimeUtils.compactDateTime(invoice.issuedAt)}',
                    style: AppUi.figure(
                      TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}

class InvoiceProblem extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const InvoiceProblem({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, color: cs.error, size: 32),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: cs.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ],
        ),
      ),
    );
  }
}

class InvoiceActionGrid extends StatelessWidget {
  final int columns;
  final List<Widget> children;

  const InvoiceActionGrid({
    super.key,
    required this.columns,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    const gap = 8.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final perRow = children.length < columns ? children.length : columns;
        final width = (constraints.maxWidth - gap * (perRow - 1)) / perRow;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

class InvoiceActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool busy;
  final bool primary;
  final VoidCallback? onPressed;

  const InvoiceActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.busy,
    required this.onPressed,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    final leading = busy
        ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(icon, size: 18);
    final text = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
    final style = ButtonStyle(
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 10),
      ),
    );

    return primary
        ? FilledButton.icon(
            onPressed: onPressed,
            icon: leading,
            label: text,
            style: style,
          )
        : OutlinedButton.icon(
            onPressed: onPressed,
            icon: leading,
            label: text,
            style: style,
          );
  }
}
