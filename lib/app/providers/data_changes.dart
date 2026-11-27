import 'package:flutter/foundation.dart';

enum DataScope { inventory, sales, installments, history, profile }

/// App-wide signal that stored records changed. Any screen or dialog that
/// writes data calls [notify]; list pages listen and reload. Replaces passing
/// `onDataChanged` callbacks down through every widget.
class DataChanges extends ChangeNotifier {
  DataChanges._();

  static final DataChanges instance = DataChanges._();

  int _revision = 0;
  Set<DataScope> _lastScopes = DataScope.values.toSet();

  /// Increases on every change; pages compare it to decide whether to reload.
  int get revision => _revision;

  /// Scopes touched by the most recent change.
  Set<DataScope> get lastScopes => _lastScopes;

  bool affects(DataScope scope) => _lastScopes.contains(scope);

  /// Without [scopes], every page reloads (imports, delete all, etc.).
  void notify([Set<DataScope>? scopes]) {
    _revision++;
    _lastScopes = scopes ?? DataScope.values.toSet();
    notifyListeners();
  }
}
