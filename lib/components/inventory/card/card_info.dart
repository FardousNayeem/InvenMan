import 'package:flutter/material.dart';

import 'package:invenman/components/common/meta_inline_chip.dart';
import 'package:invenman/components/common/meta_text.dart';
import 'package:invenman/components/common/responsive_card_utils.dart';
import 'package:invenman/components/common/sensitive_value_text.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/theme/app_ui.dart';

class InventoryCardTitle extends StatelessWidget {
  final Item item;
  final bool compact;

  const InventoryCardTitle({
    super.key,
    required this.item,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final title = item.name.trim().isEmpty ? 'Unnamed item' : item.name.trim();

    return Row(
      children: [
        Flexible(
          child: Text(
            title,
            maxLines: compact ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: ResponsiveCardUtils.titleFontSize(context),
              fontWeight: FontWeight.w700,
              letterSpacing: compact ? -0.28 : -0.35,
              height: 1.1,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(flex: 0, child: _CategoryPill(label: item.category)),
      ],
    );
  }
}

/// Brand, colours, then optional description and supplier lines.
class InventoryCardMeta extends StatelessWidget {
  final Item item;
  final bool compact;

  const InventoryCardMeta({
    super.key,
    required this.item,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final brand = item.brand.trim();
    final description = item.description.trim();
    final supplier = item.supplier.trim();
    final gap = SizedBox(height: compact ? 6 : 8);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ResponsiveChipWrap(
          spacing: compact ? 8 : 10,
          runSpacing: 8,
          children: [
            MetaInlineChip(
              icon: Icons.workspace_premium_outlined,
              text: brand.isEmpty ? 'Unbranded' : brand,
            ),
            if (item.colors.isNotEmpty)
              MetaInlineChip(
                icon: Icons.palette_outlined,
                text: item.colors.join(', '),
              ),
          ],
        ),
        if (description.isNotEmpty) ...[
          gap,
          Text(
            description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 13.5 : 13.8,
              height: compact ? 1.35 : 1.38,
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        if (supplier.isNotEmpty) ...[
          gap,
          Row(
            children: [
              Icon(
                Icons.local_shipping_outlined,
                size: compact ? 15.5 : 16,
                color: cs.onSurfaceVariant,
              ),
              SizedBox(width: compact ? 6 : 7),
              Expanded(
                child: SensitiveValueText(
                  visibleText: supplier,
                  style: TextStyle(
                    fontSize: compact ? 12.8 : 13,
                    fontWeight: FontWeight.w500,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class InventoryCardDates extends StatelessWidget {
  final String createdAt;
  final String updatedAt;

  /// Right-aligned on one line, scaled down if it does not fit.
  final bool singleLineEnd;

  const InventoryCardDates({
    super.key,
    required this.createdAt,
    required this.updatedAt,
    this.singleLineEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    final added = MetaText(label: 'Added', value: createdAt);
    final updated = MetaText(label: 'Updated', value: updatedAt);

    if (singleLineEnd) {
      return Align(
        alignment: Alignment.centerRight,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [added, const SizedBox(width: 10), updated],
          ),
        ),
      );
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 4,
      children: [added, updated],
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final String label;

  const _CategoryPill({required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = label.trim().isEmpty ? 'Uncategorized' : label.trim();

    return Container(
      constraints: const BoxConstraints(maxWidth: 160),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
      decoration: BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(AppUi.pillRadius),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: cs.onSecondaryContainer,
          fontWeight: FontWeight.w700,
          fontSize: 11.8,
          height: 1,
          letterSpacing: 0.15,
        ),
      ),
    );
  }
}
