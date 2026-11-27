import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:invenman/theme/app_ui.dart';

/// Single-series bar chart. One hue per mode, validated against the chart
/// surface (light #3A64A8, dark #5B88D0); negative values use the error tone.
/// Tap or hover a bar to read it; the readout sits above the plot.
class RevenueBarChart extends StatefulWidget {
  final List<double> values;
  final List<String> labels;
  final String Function(double) formatValue;
  final bool hideScale;
  final String semanticsLabel;
  final double height;

  const RevenueBarChart({
    super.key,
    required this.values,
    required this.labels,
    required this.formatValue,
    required this.semanticsLabel,
    this.hideScale = false,
    this.height = 180,
  });

  static const Color lightBar = Color(0xFF3A64A8);
  static const Color darkBar = Color(0xFF5B88D0);

  @override
  State<RevenueBarChart> createState() => _RevenueBarChartState();
}

class _RevenueBarChartState extends State<RevenueBarChart> {
  int? _selected;

  @override
  void didUpdateWidget(covariant RevenueBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.values.length != widget.values.length) _selected = null;
  }

  int? _indexAt(double dx, double width) {
    if (widget.values.isEmpty || width <= 0) return null;
    final i = (dx / width * widget.values.length).floor();
    return i.clamp(0, widget.values.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final values = widget.values;
    final hasData = values.any((v) => v != 0);

    final selected = _selected;
    final readout = selected == null
        ? (hasData ? 'Tap a bar to see its value' : 'No sales in this period')
        : '${widget.labels[selected]}: ${widget.formatValue(values[selected])}';

    final maxValue = values.fold<double>(0, math.max);
    final minValue = values.fold<double>(0, math.min);

    return Semantics(
      label: widget.semanticsLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            readout,
            style: AppUi.figure(
              TextStyle(
                fontSize: 13,
                fontWeight: selected == null
                    ? FontWeight.w500
                    : FontWeight.w700,
                color: selected == null ? cs.onSurfaceVariant : cs.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: widget.height,
            child: LayoutBuilder(
              builder: (context, constraints) {
                void pick(Offset p) {
                  final i = _indexAt(p.dx, constraints.maxWidth);
                  if (i != _selected) setState(() => _selected = i);
                }

                return MouseRegion(
                  onHover: (e) => pick(e.localPosition),
                  onExit: (_) => setState(() => _selected = null),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) => pick(d.localPosition),
                    onHorizontalDragUpdate: (d) => pick(d.localPosition),
                    child: CustomPaint(
                      size: Size(constraints.maxWidth, widget.height),
                      painter: _BarPainter(
                        values: values,
                        selected: selected,
                        barColor:
                            Theme.of(context).extension<ChartColors>()?.bar ??
                            (isDark
                                ? RevenueBarChart.darkBar
                                : RevenueBarChart.lightBar),
                        negativeColor: cs.error,
                        gridColor: cs.outlineVariant.withValues(alpha: 0.6),
                        surface: cs.surfaceContainerLow,
                        maxValue: maxValue,
                        minValue: minValue,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          if (values.isNotEmpty)
            Row(
              children: [
                Text(widget.labels.first, style: _axisStyle(cs)),
                const Spacer(),
                if (values.length > 2)
                  Text(
                    widget.labels[values.length ~/ 2],
                    style: _axisStyle(cs),
                  ),
                const Spacer(),
                Text(widget.labels.last, style: _axisStyle(cs)),
              ],
            ),
          if (!widget.hideScale && hasData) ...[
            const SizedBox(height: 4),
            Text(
              'Highest: ${widget.formatValue(maxValue)}',
              style: _axisStyle(cs),
            ),
          ],
        ],
      ),
    );
  }

  TextStyle _axisStyle(ColorScheme cs) => TextStyle(
    fontSize: 11.5,
    color: cs.onSurfaceVariant,
    fontWeight: FontWeight.w500,
  );
}

class _BarPainter extends CustomPainter {
  final List<double> values;
  final int? selected;
  final Color barColor;
  final Color negativeColor;
  final Color gridColor;
  final Color surface;
  final double maxValue;
  final double minValue;

  _BarPainter({
    required this.values,
    required this.selected,
    required this.barColor,
    required this.negativeColor,
    required this.gridColor,
    required this.surface,
    required this.maxValue,
    required this.minValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final range = math.max(maxValue - minValue, 1e-9);
    final hasNegative = minValue < 0;
    final zeroY = hasNegative ? size.height * (maxValue / range) : size.height;

    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final f in [0.25, 0.5, 0.75]) {
      final y = size.height * f;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    canvas.drawLine(
      Offset(0, zeroY),
      Offset(size.width, zeroY),
      grid..color = gridColor.withValues(alpha: 1),
    );

    final slot = size.width / values.length;
    const gap = 2.0;
    final barWidth = math.max(1.0, math.min(28.0, slot - gap));

    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      if (v == 0) continue;
      final left = i * slot + (slot - barWidth) / 2;
      final h = (v.abs() / range) * size.height;
      final dim = selected != null && selected != i;
      final color = (v < 0 ? negativeColor : barColor).withValues(
        alpha: dim ? 0.45 : 1,
      );

      // Round only the end away from the baseline (4px).
      final radius = Radius.circular(math.min(4, barWidth / 2));
      final rect = v >= 0
          ? RRect.fromRectAndCorners(
              Rect.fromLTWH(left, zeroY - h, barWidth, h),
              topLeft: radius,
              topRight: radius,
            )
          : RRect.fromRectAndCorners(
              Rect.fromLTWH(left, zeroY, barWidth, h),
              bottomLeft: radius,
              bottomRight: radius,
            );
      canvas.drawRRect(rect, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _BarPainter old) =>
      old.values != values ||
      old.selected != selected ||
      old.barColor != barColor ||
      old.gridColor != gridColor;
}
