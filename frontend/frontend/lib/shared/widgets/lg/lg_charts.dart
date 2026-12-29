import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/lg_tokens.dart';

String formatShortVnd(num value) {
  if (value.abs() >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(1)}tr';
  }
  if (value.abs() >= 1000) {
    return '${(value / 1000).round()}k';
  }
  return '${value.round()}';
}

class LgBarListItem {
  final String label;
  final double value;
  final String? subtitle;

  const LgBarListItem({
    required this.label,
    required this.value,
    this.subtitle,
  });
}

class LgBarChart extends StatelessWidget {
  final List<double> data;
  final List<String> labels;
  final String Function(double)? valueFormatter;
  final double height;
  final Color? barColor;

  const LgBarChart({
    super.key,
    required this.data,
    required this.labels,
    this.valueFormatter,
    this.height = 220,
    this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final color = barColor ?? lg.chart[0];

    if (data.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text('Chưa có dữ liệu', style: LgText.callout(lg)),
        ),
      );
    }

    final maxVal = data.fold<double>(1, (m, v) => math.max(m, v));
    final step = data.length > 20
        ? 4
        : data.length > 12
            ? 2
            : 1;
    final barAreaH = math.max(40.0, height - 30.0);

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (int i = 0; i < data.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Tooltip(
                          message:
                              '${i < labels.length ? labels[i] : ''}: ${valueFormatter != null ? valueFormatter!(data[i]) : data[i].round().toString()}',
                          child: Container(
                            width: double.infinity,
                            constraints: const BoxConstraints(maxWidth: 28),
                            height: math.max(
                              data[i] > 0 ? 4 : 2,
                              (data[i].clamp(0, maxVal) / maxVal) * barAreaH,
                            ),
                            decoration: BoxDecoration(
                              color: data[i] > 0
                                  ? color
                                  : lg.ink.withValues(alpha: 0.08),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 16,
                      child: Text(
                        (i < labels.length && (step == 1 || i % step == 0))
                            ? labels[i]
                            : '',
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        textAlign: TextAlign.center,
                        style: LgText.caption(lg),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class LgBarList extends StatelessWidget {
  final List<LgBarListItem> items;
  final String Function(double) valueFormatter;
  final Color? barColor;

  const LgBarList({
    super.key,
    required this.items,
    required this.valueFormatter,
    this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final color = barColor ?? lg.chart[0];

    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          'Chưa có dữ liệu.',
          textAlign: TextAlign.center,
          style: LgText.callout(lg),
        ),
      );
    }

    final maxVal = items.fold<double>(
      1,
      (m, it) => math.max(m, it.value.abs()),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < items.length; i++) ...[
          Padding(
            padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        items[i].label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LgText.callout(lg, color: lg.ink),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      valueFormatter(items[i].value),
                      style: LgText.tabular(
                        lg,
                        fontSize: 13,
                        weight: FontWeight.w500,
                        color: lg.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: LgRadius.pillAll,
                  child: LinearProgressIndicator(
                    value: (items[i].value.abs() / maxVal).clamp(0.0, 1.0),
                    minHeight: 7,
                    backgroundColor: lg.ink.withValues(alpha: 0.08),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
                if (items[i].subtitle != null &&
                    items[i].subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(items[i].subtitle!, style: LgText.caption(lg)),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
