import 'package:flutter/material.dart';

import 'package:invenman/controllers/installments_controller.dart';
import 'package:invenman/theme/app_sort_button.dart';
import 'package:invenman/theme/app_top_bar_buttons.dart';
import 'package:invenman/theme/app_ui.dart';

class InstallmentsTopControls extends StatelessWidget {
  final String sortBy;
  final InstallmentStatusFilter statusFilter;
  final ValueChanged<InstallmentStatusFilter> onStatusFilterChanged;
  final bool isSearchActive;
  final bool isSortExpanded;
  final TextEditingController searchController;
  final ValueChanged<String?> onSortChanged;
  final VoidCallback onActivateSearch;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onCancelSearch;

  const InstallmentsTopControls({
    super.key,
    required this.sortBy,
    required this.statusFilter,
    required this.onStatusFilterChanged,
    required this.isSearchActive,
    required this.isSortExpanded,
    required this.searchController,
    required this.onSortChanged,
    required this.onActivateSearch,
    required this.onSearchChanged,
    required this.onCancelSearch,
  });

  @override
  Widget build(BuildContext context) {
    final gap = MediaQuery.of(context).size.width < 760 ? 8.0 : 10.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSearchAndSort(context),
        SizedBox(height: gap),
        _InstallmentStatusFilterBar(
          selected: statusFilter,
          onChanged: onStatusFilterChanged,
        ),
      ],
    );
  }

  Widget _buildSearchAndSort(BuildContext context) {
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
                    child: _InstallmentsSortControl(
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
                    tooltip: 'Search installments',
                  ),
                ),
              ],
            )
          else ...[
            SizedBox(
              height: rowHeight,
              child: _InstallmentsSearchBarControl(
                controller: searchController,
                onChanged: onSearchChanged,
                onClear: onCancelSearch,
              ),
            ),
            SizedBox(height: gap),
            SizedBox(
              height: rowHeight,
              child: _InstallmentsSortControl(
                value: sortBy,
                onChanged: onSortChanged,
              ),
            ),
          ],
        ],
      );
    }

    final sortFlex = isSearchActive ? 2 : (isSortExpanded ? 8 : 5);
    final middleFlex = isSearchActive ? 7 : 1;

    return Row(
      children: [
        Expanded(
          flex: sortFlex,
          child: SizedBox(
            height: rowHeight,
            child: _InstallmentsSortControl(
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
                ? _InstallmentsSearchBarControl(
                    controller: searchController,
                    onChanged: onSearchChanged,
                    onClear: onCancelSearch,
                  )
                : AppTopBarIconButton(
                    onPressed: onActivateSearch,
                    icon: Icons.search_rounded,
                    tooltip: 'Search installments',
                  ),
          ),
        ),
      ],
    );
  }
}

class _InstallmentsSortControl extends StatelessWidget {
  final String value;
  final ValueChanged<String?> onChanged;

  const _InstallmentsSortControl({
    required this.value,
    required this.onChanged,
  });

  String _label(String value) {
    switch (value) {
      case 'next_due_desc':
        return 'Next due farthest';
      case 'customer':
        return 'Customer name';
      case 'item':
        return 'Item name';
      case 'status':
        return 'Plan status';
      case 'latest':
        return 'Newest first';
      case 'next_due_asc':
      default:
        return 'Next due soonest';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppSortButton<String>(
      value: value,
      tooltip: 'Sort installment plans',
      labelBuilder: _label,
      onSelected: (selected) => onChanged(selected),
      items: const [
        PopupMenuItem(value: 'next_due_asc', child: Text('Next due soonest')),
        PopupMenuItem(value: 'next_due_desc', child: Text('Next due farthest')),
        PopupMenuItem(value: 'customer', child: Text('Customer name')),
        PopupMenuItem(value: 'item', child: Text('Item name')),
        PopupMenuItem(value: 'status', child: Text('Plan status')),
        PopupMenuItem(value: 'latest', child: Text('Newest first')),
      ],
    );
  }
}

class _InstallmentsSearchBarControl extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _InstallmentsSearchBarControl({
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
                hintText: 'Search installments',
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

class _InstallmentStatusFilterBar extends StatelessWidget {
  final InstallmentStatusFilter selected;
  final ValueChanged<InstallmentStatusFilter> onChanged;

  const _InstallmentStatusFilterBar({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const filters = InstallmentStatusFilter.values;

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final filter = filters[index];
          final isSelected = filter == selected;

          return ChoiceChip(
            selected: isSelected,
            label: Text(filter.label),
            showCheckmark: false,
            onSelected: (_) => onChanged(filter),
            labelStyle: TextStyle(
              fontWeight: FontWeight.w700,
              color: isSelected ? cs.onSecondaryContainer : cs.onSurface,
            ),
            backgroundColor: cs.surfaceContainerLow,
            selectedColor: cs.secondaryContainer,
            side: BorderSide(
              color: isSelected ? cs.secondaryContainer : cs.outlineVariant,
            ),
            visualDensity: VisualDensity.compact,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppUi.controlRadius),
            ),
          );
        },
      ),
    );
  }
}
