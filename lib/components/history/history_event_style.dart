import 'package:flutter/material.dart';

import 'package:invenman/controllers/history_controller.dart';

/// One accent for money events, the error tone for removals, neutral for
/// everything else. The icon carries the event type.
Color historyEventColor(String action, ColorScheme cs) {
  switch (HistoryController.filterValueFor(action)) {
    case 'sold':
    case 'payment':
    case 'installment':
      return cs.primary;
    case 'deleted':
      return cs.error;
    default:
      return cs.onSurfaceVariant;
  }
}

IconData historyEventIcon(String action) {
  switch (action.toLowerCase()) {
    case 'added':
      return Icons.add_box_rounded;
    case 'edited':
      return Icons.edit_rounded;
    case 'restocked':
      return Icons.move_to_inbox_rounded;
    case 'sold':
      return Icons.point_of_sale_rounded;
    case 'sale voided':
      return Icons.remove_shopping_cart_rounded;
    case 'installment':
      return Icons.calendar_month_rounded;
    case 'installment payment':
      return Icons.payments_rounded;
    case 'installment note':
      return Icons.sticky_note_2_rounded;
    case 'installment documents updated':
      return Icons.description_rounded;
    case 'invoice issued':
      return Icons.receipt_rounded;
    case 'invoice emailed':
      return Icons.forward_to_inbox_rounded;
    case 'deleted':
      return Icons.delete_rounded;
    default:
      return Icons.history_rounded;
  }
}
