import 'package:flutter/foundation.dart';

import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/controllers/installment_list_item.dart';
import 'package:invenman/models/installment_payment.dart';
import 'package:invenman/services/installment/installment_service.dart';

export 'package:invenman/controllers/installment_list_item.dart';

enum InstallmentStatusFilter {
  all('All'),
  overdue('Overdue'),
  dueThisMonth('Due this month'),
  active('Active'),
  completed('Completed');

  const InstallmentStatusFilter(this.label);

  final String label;
}

/// Totals for the insight bar, always over every plan (not the filtered list).
class InstallmentsSummary {
  final int totalPlans;
  final int activeCount;
  final int overdueCount;
  final int dueNowCount;
  final double outstanding;

  const InstallmentsSummary({
    required this.totalPlans,
    required this.activeCount,
    required this.overdueCount,
    required this.dueNowCount,
    required this.outstanding,
  });

  factory InstallmentsSummary.of(List<InstallmentListItem> items) {
    return InstallmentsSummary(
      totalPlans: items.length,
      activeCount: items
          .where((e) => e.status == InstallmentPlanStatuses.active)
          .length,
      overdueCount: items
          .where((e) => e.status == InstallmentPlanStatuses.overdue)
          .length,
      dueNowCount: items.where((e) => e.isDueNow).length,
      outstanding: items
          .where((e) => e.status != InstallmentPlanStatuses.completed)
          .fold<double>(0, (sum, e) => sum + e.plan.remainingBalance),
    );
  }
}

/// State for the installments list page. Reloads itself when installments or
/// sales change anywhere in the app.
class InstallmentsController extends ChangeNotifier {
  static const String defaultSort = 'latest';

  List<InstallmentListItem>? _items;
  Object? _error;
  bool _loading = false;
  int _loadSeq = 0;
  bool _disposed = false;

  String _sortBy = defaultSort;
  InstallmentStatusFilter _statusFilter = InstallmentStatusFilter.all;
  bool _searchActive = false;
  String _searchQuery = '';

  InstallmentsController() {
    DataChanges.instance.addListener(_onDataChanged);
  }

  /// Null until the first load succeeds.
  List<InstallmentListItem>? get items =>
      _items == null ? null : List.unmodifiable(_items!);
  Object? get error => _error;
  bool get loading => _loading;
  String get sortBy => _sortBy;
  InstallmentStatusFilter get statusFilter => _statusFilter;
  bool get searchActive => _searchActive;
  String get searchQuery => _searchQuery;

  bool get sortExpanded => !_searchActive && _sortBy != defaultSort;

  bool get filtering =>
      _searchQuery.isNotEmpty || _statusFilter != InstallmentStatusFilter.all;

  InstallmentsSummary get summary => InstallmentsSummary.of(_items ?? const []);

  List<InstallmentListItem> get visibleItems => (_items ?? const [])
      .where((e) => _matchesStatus(e) && e.matchesSearch(_searchQuery))
      .toList(growable: false);

  /// Keeps the last loaded list while reloading. Only the newest request may
  /// write state, so a slow earlier load cannot overwrite it.
  Future<void> refresh() async {
    final seq = ++_loadSeq;
    _loading = true;
    _notify();

    try {
      final plans = await InstallmentService.fetchInstallmentPlans(
        sortBy: _sortBy,
      );
      final paymentsByPlan =
          await InstallmentService.fetchPaymentsGroupedByPlan();

      final items = plans
          .map(
            (plan) => InstallmentListItem.build(
              plan,
              plan.id == null
                  ? const <InstallmentPayment>[]
                  : paymentsByPlan[plan.id!] ?? const <InstallmentPayment>[],
            ),
          )
          .toList(growable: false);

      if (_disposed || seq != _loadSeq) return;
      _items = items;
      _error = null;
      _loading = false;
    } catch (e) {
      if (_disposed || seq != _loadSeq) return;
      _error = e;
      _loading = false;
    }
    _notify();
  }

  void setSort(String? value) {
    if (value == null || value == _sortBy) return;
    _sortBy = value;
    refresh();
  }

  void setStatusFilter(InstallmentStatusFilter value) {
    _statusFilter = value;
    _notify();
  }

  void setSearchQuery(String raw) {
    _searchQuery = raw.trim().toLowerCase();
    _notify();
  }

  void activateSearch() {
    _searchActive = true;
    _notify();
  }

  /// Also resets the sort, as closing search returns the page to its default.
  void cancelSearch() {
    _searchQuery = '';
    _searchActive = false;
    if (_sortBy != defaultSort) {
      _sortBy = defaultSort;
      refresh();
    } else {
      _notify();
    }
  }

  void clearFilters() {
    _searchQuery = '';
    _searchActive = false;
    _statusFilter = InstallmentStatusFilter.all;
    _notify();
  }

  bool _matchesStatus(InstallmentListItem item) {
    switch (_statusFilter) {
      case InstallmentStatusFilter.all:
        return true;
      case InstallmentStatusFilter.overdue:
        return item.status == InstallmentPlanStatuses.overdue;
      case InstallmentStatusFilter.dueThisMonth:
        return item.hasDueThisMonth;
      case InstallmentStatusFilter.active:
        return item.status == InstallmentPlanStatuses.active;
      case InstallmentStatusFilter.completed:
        return item.status == InstallmentPlanStatuses.completed;
    }
  }

  void _onDataChanged() {
    final changes = DataChanges.instance;
    if (changes.affects(DataScope.installments) ||
        changes.affects(DataScope.sales)) {
      refresh();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    DataChanges.instance.removeListener(_onDataChanged);
    super.dispose();
  }
}
