import 'dart:math' as math;

/// Small, dependency-free statistical models used by analytics. Everything
/// here is deterministic and runs on-device.
class HoltForecast {
  final List<double> values;
  final double lower80;
  final double upper80;
  final double alpha;
  final double beta;

  const HoltForecast({
    required this.values,
    required this.lower80,
    required this.upper80,
    required this.alpha,
    required this.beta,
  });

  double get total => values.fold(0.0, (a, b) => a + b);
}

class Forecasting {
  const Forecasting._();

  /// Holt's linear exponential smoothing (level + trend). Alpha and beta are
  /// picked by grid search on one-step-ahead squared error. Forecasts are
  /// floored at zero since sales cannot be negative. Returns null when the
  /// series is too short to fit.
  static HoltForecast? holt(List<double> series, int horizon) {
    if (series.length < 6 || horizon <= 0) return null;

    double bestSse = double.infinity;
    var bestAlpha = 0.3;
    var bestBeta = 0.1;
    List<double> bestResiduals = const [];
    var bestLevel = 0.0;
    var bestTrend = 0.0;

    for (var a = 0.1; a <= 0.91; a += 0.1) {
      for (var b = 0.05; b <= 0.51; b += 0.05) {
        var level = series[0];
        var trend = series[1] - series[0];
        var sse = 0.0;
        final residuals = <double>[];

        for (var t = 1; t < series.length; t++) {
          final predicted = level + trend;
          final error = series[t] - predicted;
          sse += error * error;
          residuals.add(error);

          final newLevel = a * series[t] + (1 - a) * (level + trend);
          trend = b * (newLevel - level) + (1 - b) * trend;
          level = newLevel;
        }

        if (sse < bestSse) {
          bestSse = sse;
          bestAlpha = a;
          bestBeta = b;
          bestResiduals = residuals;
          bestLevel = level;
          bestTrend = trend;
        }
      }
    }

    final values = [
      for (var h = 1; h <= horizon; h++)
        math.max(0.0, bestLevel + h * bestTrend),
    ];

    // 80% band for the horizon total, assuming independent one-step errors.
    final sigma = stdDev(bestResiduals);
    final total = values.fold(0.0, (a, b) => a + b);
    final spread = 1.2816 * sigma * math.sqrt(horizon.toDouble());

    return HoltForecast(
      values: values,
      lower80: math.max(0.0, total - spread),
      upper80: total + spread,
      alpha: double.parse(bestAlpha.toStringAsFixed(2)),
      beta: double.parse(bestBeta.toStringAsFixed(2)),
    );
  }

  static double mean(List<double> v) =>
      v.isEmpty ? 0 : v.fold(0.0, (a, b) => a + b) / v.length;

  static double stdDev(List<double> v) {
    if (v.length < 2) return 0;
    final m = mean(v);
    final variance =
        v.fold(0.0, (a, b) => a + (b - m) * (b - m)) / (v.length - 1);
    return math.sqrt(variance);
  }

  static double median(List<double> v) {
    if (v.isEmpty) return 0;
    final sorted = [...v]..sort();
    final mid = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) / 2;
  }

  /// Indexes whose value is a high outlier against the trailing [window]
  /// values, using median and MAD (robust to the outliers themselves).
  /// [threshold] 3.5 is the usual modified z-score cut-off.
  static List<int> highOutliers(
    List<double> series, {
    int window = 28,
    double threshold = 3.5,
    int minHistory = 14,
  }) {
    final result = <int>[];
    for (var i = minHistory; i < series.length; i++) {
      final from = math.max(0, i - window);
      final history = series.sublist(from, i);
      final med = median(history);
      final mad = median([for (final x in history) (x - med).abs()]);
      // All-equal history (often all zero) has MAD 0; fall back to the mean
      // absolute deviation so one ordinary sale is not flagged.
      final scale = mad > 0
          ? 1.4826 * mad
          : mean([for (final x in history) (x - med).abs()]) * 1.2533;
      if (scale <= 0) {
        // Perfectly steady history: flag only a clear jump over a non-zero
        // usual level, so the first sale after a quiet spell is not flagged.
        if (med > 0 && series[i] >= 3 * med) result.add(i);
        continue;
      }
      final z = (series[i] - med) / scale;
      if (z > threshold) result.add(i);
    }
    return result;
  }

  /// Least-squares slope per step, as a fraction of the series mean. 0.05
  /// means "rising about 5% of an average step, each step".
  static double relativeSlope(List<double> series) {
    final n = series.length;
    if (n < 3) return 0;
    final m = mean(series);
    if (m <= 0) return 0;
    final xMean = (n - 1) / 2;
    var num = 0.0;
    var den = 0.0;
    for (var i = 0; i < n; i++) {
      num += (i - xMean) * (series[i] - m);
      den += (i - xMean) * (i - xMean);
    }
    return den == 0 ? 0 : (num / den) / m;
  }
}
