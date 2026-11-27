import 'package:flutter/material.dart';

import 'package:invenman/controllers/sales_controller.dart';
import 'package:invenman/theme/app_sort_button.dart';
import 'package:invenman/theme/app_top_bar_buttons.dart';
import 'package:invenman/theme/app_ui.dart';

class SalesTopControls extends StatelessWidget {
  final String sortBy;
  final SalesPeriod period;
  final bool isSearchActive;
  final bool isSortExpanded;
  final TextEditingController searchController;
  final ValueChanged<String?> onSortChanged;
  final ValueChanged<SalesPeriod> onPeriodChanged;
  final VoidCallback onActivateSearch;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onCancelSearch;

  const SalesTopControls({
    super.key,
    required this.sortBy,
    required this.period,
    required this.isSearchActive,
    required this.isSortExpanded,
    required this.searchController,
    required this.onSortChanged,
    required this.onPeriodChanged,
    required this.onActivateSearch,
    required this.onSearchChanged,
    required this.onCancelSearch,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.of(context).size.width < 760;
    final rowHeight = compact ? 46.0 : 52.0;
    final gap = compact ? 8.0 : 10.0;

    final sortControl = SizedBox(
      height: rowHeight,
      child: _SalesSortControl(value: sortBy, onChanged: onSortChanged),
    );
    final periodControl = SizedBox(
      height: rowHeight,
      child: _SalesPeriodControl(value: period, onChanged: onPeriodChanged),
    );
    final searchButton = AppTopBarIconButton(
      onPressed: onActivateSearch,
      icon: Icons.search_rounded,
      tooltip: 'Search sales',
    );
    final searchBar = _SalesSearchBarControl(
      controller: searchController,
      onChanged: onSearchChanged,
      onClear: onCancelSearch,
    );

    if (compact) {
      return Column(
        children: [
          if (isSearchActive) ...[
            SizedBox(height: rowHeight, child: searchBar),
            SizedBox(height: gap),
          ],
          Row(
            children: [
              Expanded(child: sortControl),
              SizedBox(width: gap),
              Expanded(child: periodControl),
              if (!isSearchActive) ...[
                SizedBox(width: gap),
                SizedBox(
                  height: rowHeight,
                  width: rowHeight,
                  child: searchButton,
                ),
              ],
            ],
          ),
        ],
      );
    }

    final sortFlex = isSearchActive ? 3 : (isSortExpanded ? 8 : 5);
    final periodFlex = isSearchActive ? 3 : 4;
    final middleFlex = isSearchActive ? 6 : 1;

    return Row(
      children: [
        Expanded(flex: sortFlex, child: sortControl),
        SizedBox(width: gap),
        Expanded(flex: periodFlex, child: periodControl),
        SizedBox(width: gap),
        Expanded(
          flex: middleFlex,
          child: SizedBox(
            height: rowHeight,
            child: isSearchActive ? searchBar : searchButton,
          ),
        ),
      ],
    );
  }
}

class _SalesSortControl extends StatelessWidget {
  final String value;
  final ValueChanged<String?> onChanged;

  const _SalesSortControl({required this.value, required this.onChanged});

  String _label(String value) {
    switch (value) {
      case SalesSort.oldest:
        return 'Oldest first';
      case SalesSort.name:
        return 'Item name';
      case SalesSort.priceAsc:
        return 'Price: low to high';
      case SalesSort.priceDesc:
        return 'Price: high to low';
      case SalesSort.profitAsc:
        return 'Profit: low to high';
      case SalesSort.profitDesc:
        return 'Profit: high to low';
      case SalesSort.category:
        return 'Category';
      default:
        return 'Newest first';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppSortButton<String>(
      value: value,
      tooltip: 'Sort sales',
      labelBuilder: _label,
      onSelected: (selected) => onChanged(selected),
      items: const [
        PopupMenuItem(value: SalesSort.newest, child: Text('Newest first')),
        PopupMenuItem(value: SalesSort.oldest, child: Text('Oldest first')),
        PopupMenuItem(value: SalesSort.name, child: Text('Item name')),
        PopupMenuItem(
          value: SalesSort.priceAsc,
          child: Text('Unit price: low to high'),
        ),
        PopupMenuItem(
          value: SalesSort.priceDesc,
          child: Text('Unit price: high to low'),
        ),
        PopupMenuItem(
          value: SalesSort.profitAsc,
          child: Text('Profit: low to high'),
        ),
        PopupMenuItem(
          value: SalesSort.profitDesc,
          child: Text('Profit: high to low'),
        ),
        PopupMenuItem(value: SalesSort.category, child: Text('Category')),
      ],
    );
  }
}

class _SalesPeriodControl extends StatelessWidget {
  final SalesPeriod value;
  final ValueChanged<SalesPeriod> onChanged;

  const _SalesPeriodControl({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return AppSortButton<SalesPeriod>(
      value: value,
      tooltip: 'Filter by date',
      icon: Icons.date_range_rounded,
      labelBuilder: (period) => period.label,
      onSelected: onChanged,
      items: [
        for (final period in SalesPeriod.values)
          PopupMenuItem(value: period, child: Text(period.label)),
      ],
    );
  }
}

class _SalesSearchBarControl extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _SalesSearchBarControl({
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
                hintText: 'Search sales',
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
