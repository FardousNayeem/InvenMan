import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StockSettingsProvider with ChangeNotifier {
  static const String _thresholdKey = 'lowStockThreshold';
  static const int defaultThreshold = 3;
  static const int maxThreshold = 999;

  int _lowStockThreshold = defaultThreshold;

  int get lowStockThreshold => _lowStockThreshold;

  StockSettingsProvider() {
    _load();
  }

  bool isOutOfStock(int quantity) => quantity <= 0;

  bool isLowStock(int quantity) =>
      quantity > 0 && quantity <= _lowStockThreshold;

  Future<void> setLowStockThreshold(int value) async {
    final clamped = value.clamp(0, maxThreshold);
    if (clamped == _lowStockThreshold) return;

    _lowStockThreshold = clamped;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_thresholdKey, clamped);
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getInt(_thresholdKey);
    if (stored == null || stored == _lowStockThreshold) return;

    _lowStockThreshold = stored.clamp(0, maxThreshold);
    notifyListeners();
  }
}
