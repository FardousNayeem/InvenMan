import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/app/providers/privacy_provider.dart';
import 'package:invenman/components/invoice/sale_invoice_notice.dart';
import 'package:invenman/models/invoice.dart';
import 'package:invenman/theme/app_ui.dart';

/// Email deliveries of one invoice, with retry for the ones not sent.
class InvoiceDeliveryList extends StatelessWidget {
  final List<InvoiceDelivery> deliveries;
  final bool canRetry;
  final int? busyDeliveryId;
  final ValueChanged<InvoiceDelivery> onRetry;

  const InvoiceDeliveryList({
    super.key,
    required this.deliveries,
    required this.canRetry,
    required this.busyDeliveryId,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Emails',
            style: TextStyle(
              fontSize: 13,
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 148),
            child: Container(
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppUi.innerRadius),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: deliveries.length,
                separatorBuilder: (_, _) =>
                    Divider(height: 1, color: cs.outlineVariant),
                itemBuilder: (context, i) {
                  final delivery = deliveries[i];
                  return _DeliveryRow(
                    delivery: delivery,
                    busy: busyDeliveryId == delivery.id,
                    onRetry: canRetry && !delivery.isSent
                        ? () => onRetry(delivery)
                        : null,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeliveryRow extends StatelessWidget {
  final InvoiceDelivery delivery;
  final bool busy;
  final VoidCallback? onRetry;

  const _DeliveryRow({
    required this.delivery,
    required this.busy,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hidden = context.watch<PrivacyProvider>().hideSensitiveValues;
    final isShop = delivery.role == DeliveryRoles.shop;

    final (IconData icon, Color color, String status) = switch (delivery) {
      InvoiceDelivery(isSent: true) => (
        Icons.check_circle_outline_rounded,
        cs.primary,
        'Sent on ${DateTimeUtils.compactDateTime(delivery.sentAt)}',
      ),
      InvoiceDelivery(isFailed: true) => (
        Icons.error_outline_rounded,
        cs.error,
        'Failed: ${trimEndStop(delivery.lastError ?? 'not sent')}',
      ),
      _ => (Icons.schedule_rounded, cs.onSurfaceVariant, 'Waiting'),
    };

    final recipient = hidden ? '•••••' : delivery.recipient;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isShop ? '$recipient (shop copy)' : recipient,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  status,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppUi.figure(
                    TextStyle(
                      fontSize: 12.5,
                      color: delivery.isFailed ? cs.error : cs.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!delivery.isSent)
            busy
                ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : TextButton(
                    onPressed: onRetry,
                    child: Text(delivery.isFailed ? 'Try again' : 'Send now'),
                  ),
        ],
      ),
    );
  }
}
