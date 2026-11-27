import 'package:flutter/material.dart';

import 'package:invenman/theme/app_ui.dart';

/// Sell button plus a menu with restock, edit and delete.
class InventoryCardActions extends StatelessWidget {
  final bool inStock;
  final VoidCallback onSell;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onRestock;
  final bool compact;

  const InventoryCardActions({
    super.key,
    required this.inStock,
    required this.onSell,
    required this.onEdit,
    required this.onDelete,
    required this.onRestock,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: inStock ? 'Sell item' : 'Out of stock',
          child: SizedBox(
            width: compact ? 64 : 92,
            height: compact ? 52 : 64,
            child: FilledButton(
              onPressed: inStock ? onSell : null,
              style: FilledButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppUi.innerRadius),
                ),
              ),
              child: Icon(Icons.point_of_sale_rounded, size: compact ? 24 : 32),
            ),
          ),
        ),
        SizedBox(width: compact ? 8 : 10),
        _OverflowMenu(
          size: compact ? 42 : 48,
          onEdit: onEdit,
          onDelete: onDelete,
          onRestock: onRestock,
        ),
      ],
    );
  }
}

enum _CardAction { restock, edit, delete }

class _OverflowMenu extends StatelessWidget {
  final double size;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onRestock;

  const _OverflowMenu({
    required this.size,
    required this.onEdit,
    required this.onDelete,
    this.onRestock,
  });

  PopupMenuItem<_CardAction> _entry(
    _CardAction value,
    IconData icon,
    String label,
  ) {
    return PopupMenuItem(
      value: value,
      child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        contentPadding: EdgeInsets.zero,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return PopupMenuButton<_CardAction>(
      tooltip: 'More actions',
      onSelected: (value) => switch (value) {
        _CardAction.restock => onRestock?.call(),
        _CardAction.edit => onEdit(),
        _CardAction.delete => onDelete(),
      },
      itemBuilder: (_) => [
        if (onRestock != null)
          _entry(_CardAction.restock, Icons.add_box_outlined, 'Restock'),
        _entry(_CardAction.edit, Icons.edit_rounded, 'Edit'),
        _entry(_CardAction.delete, Icons.delete_outline_rounded, 'Delete'),
      ],
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppUi.innerRadius),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: const Icon(Icons.more_vert_rounded),
      ),
    );
  }
}
