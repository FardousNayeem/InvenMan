import 'package:flutter/material.dart';

import 'package:invenman/controllers/inventory_controller.dart';
import 'package:invenman/theme/app_sort_button.dart';
import 'package:invenman/theme/app_ui.dart';
import 'package:invenman/theme/app_top_bar_buttons.dart';

class InventoryTopControls extends StatelessWidget {
  final String sortBy;
  final bool isSearchActive;
  final bool isSortExpanded;
  final TextEditingController searchController;
  final ValueChanged<String?> onSortChanged;
  final VoidCallback onActivateSearch;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onCancelSearch;
  final VoidCallback onAddItem;

  const InventoryTopControls({
    super.key,
    required this.sortBy,
    required this.isSearchActive,
    required this.isSortExpanded,
    required this.searchController,
    required this.onSortChanged,
    required this.onActivateSearch,
    required this.onSearchChanged,
    required this.onCancelSearch,
    required this.onAddItem,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.of(context).size.width < 760;
    final rowHeight = compact ? 46.0 : 52.0;
    final gap = compact ? 8.0 : 10.0;

    if (compact) {
      return Column(
        children: [
          if (!isSearchActive)
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: rowHeight,
                    child: _InventorySortControl(
                      value: sortBy,
                      onChanged: onSortChanged,
                    ),
                  ),
                ),
                SizedBox(width: gap),
                SizedBox(
                  height: rowHeight,
                  width: rowHeight,
                  child: AppTopBarIconButton(
                    onPressed: onActivateSearch,
                    icon: Icons.search_rounded,
                    tooltip: 'Search inventory',
                  ),
                ),
                SizedBox(width: gap),
                SizedBox(
                  height: rowHeight,
                  child: AppTopBarAddButton(onPressed: onAddItem, label: 'Add'),
                ),
              ],
            )
          else ...[
            SizedBox(
              height: rowHeight,
              child: _InventorySearchBar(
                controller: searchController,
                onChanged: onSearchChanged,
                onClear: onCancelSearch,
              ),
            ),
            SizedBox(height: gap),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: rowHeight,
                    child: _InventorySortControl(
                      value: sortBy,
                      onChanged: onSortChanged,
                    ),
                  ),
                ),
                SizedBox(width: gap),
                SizedBox(
                  height: rowHeight,
                  child: AppTopBarAddButton(onPressed: onAddItem, label: 'Add'),
                ),
              ],
            ),
          ],
        ],
      );
    }

    final sortFlex = isSearchActive ? 2 : (isSortExpanded ? 8 : 4);
    final middleFlex = isSearchActive ? 7 : 1;
    final addFlex = isSearchActive ? 2 : (isSortExpanded ? 2 : 3);

    return Row(
      children: [
        Expanded(
          flex: sortFlex,
          child: SizedBox(
            height: rowHeight,
            child: _InventorySortControl(
              value: sortBy,
              onChanged: onSortChanged,
            ),
          ),
        ),
        SizedBox(width: gap),
        Expanded(
          flex: middleFlex,
          child: SizedBox(
            height: rowHeight,
            child: isSearchActive
                ? _InventorySearchBar(
                    controller: searchController,
                    onChanged: onSearchChanged,
                    onClear: onCancelSearch,
                  )
                : AppTopBarIconButton(
                    onPressed: onActivateSearch,
                    icon: Icons.search_rounded,
                    tooltip: 'Search inventory',
                  ),
          ),
        ),
        SizedBox(width: gap),
        Expanded(
          flex: addFlex,
          child: SizedBox(
            height: rowHeight,
            child: AppTopBarAddButton(
              onPressed: onAddItem,
              label: isSearchActive ? 'Add' : 'Add item',
            ),
          ),
        ),
      ],
    );
  }
}

class _InventorySortControl extends StatelessWidget {
  final String value;
  final ValueChanged<String?> onChanged;

  const _InventorySortControl({required this.value, required this.onChanged});

  String _label(String value) {
    switch (value) {
      case 'cost_price_asc':
        return 'Cost: low to high';
      case 'cost_price_desc':
        return 'Cost: high to low';
      case 'selling_price_asc':
        return 'MRP: low to high';
      case 'selling_price_desc':
        return 'MRP: high to low';
      case 'quantity_desc':
        return 'Stock: high to low';
      case 'quantity_asc':
        return 'Stock: low to high';
      case 'category':
        return 'Category';
      case 'updated_at_desc':
        return 'Recently updated';
      case 'created_at_desc':
        return 'Recently added';
      case 'name':
      default:
        return 'Name';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppSortButton<String>(
      value: value,
      tooltip: 'Sort inventory',
      labelBuilder: _label,
      onSelected: (selected) => onChanged(selected),
      items: const [
        PopupMenuItem(value: 'name', child: Text('Name')),
        PopupMenuItem(
          value: 'cost_price_asc',
          child: Text('Cost: low to high'),
        ),
        PopupMenuItem(
          value: 'cost_price_desc',
          child: Text('Cost: high to low'),
        ),
        PopupMenuItem(
          value: 'selling_price_asc',
          child: Text('MRP: low to high'),
        ),
        PopupMenuItem(
          value: 'selling_price_desc',
          child: Text('MRP: high to low'),
        ),
        PopupMenuItem(
          value: 'quantity_desc',
          child: Text('Stock: high to low'),
        ),
        PopupMenuItem(value: 'quantity_asc', child: Text('Stock: low to high')),
        PopupMenuItem(value: 'category', child: Text('Category')),
        PopupMenuItem(
          value: 'updated_at_desc',
          child: Text('Recently updated'),
        ),
        PopupMenuItem(value: 'created_at_desc', child: Text('Recently added')),
      ],
    );
  }
}

class _InventorySearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _InventorySearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppUi.controlRadius),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 20, color: cs.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              autofocus: true,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                hintText: 'Search inventory',
                hintStyle: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: cs.onSurfaceVariant,
                ),
                isDense: true,
                isCollapsed: true,
                filled: false,
                fillColor: Colors.transparent,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
              ),
            ),
          ),
          IconButton(
            onPressed: onClear,
            tooltip: 'Cancel search',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.close_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}

class InventoryStockFilterBar extends StatelessWidget {
  final InventoryStockFilter value;
  final int lowCount;
  final int outCount;
  final ValueChanged<InventoryStockFilter> onChanged;

  const InventoryStockFilterBar({
    super.key,
    required this.value,
    required this.lowCount,
    required this.outCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _chip(context, InventoryStockFilter.all, 'All', null),
        _chip(context, InventoryStockFilter.low, 'Low stock', lowCount),
        _chip(context, InventoryStockFilter.out, 'Out of stock', outCount),
      ],
    );
  }

  Widget _chip(
    BuildContext context,
    InventoryStockFilter filter,
    String label,
    int? count,
  ) {
    final cs = Theme.of(context).colorScheme;
    final selected = value == filter;

    return ChoiceChip(
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onChanged(filter),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppUi.pillRadius),
      ),
      side: BorderSide(color: selected ? cs.primary : cs.outlineVariant),
      selectedColor: cs.primaryContainer,
      backgroundColor: cs.surfaceContainerLow,
      label: Text(
        count == null ? label : '$label  $count',
        style: AppUi.figure(
          TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? cs.onPrimaryContainer : cs.onSurface,
          ),
        ),
      ),
    );
  }
}
