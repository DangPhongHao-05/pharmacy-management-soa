import 'package:flutter/material.dart';
import '../../app/theme/lg_tokens.dart';
import 'lg/lg_badge.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final bool dot;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.dot = true,
  });

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final tone = _mapTone(color, lg);
    return LgBadge(label: label, tone: tone, dot: dot);
  }

  LgTone _mapTone(Color c, LgColors lg) {
    final v = c.toARGB32();
    if (v == lg.success.toARGB32() ||
        v == lg.successText.toARGB32() ||
        v == const Color(0xFF16A34A).toARGB32()) {
      return LgTone.success;
    }
    if (v == lg.warning.toARGB32() ||
        v == lg.warningText.toARGB32() ||
        v == const Color(0xFFD97706).toARGB32()) {
      return LgTone.warning;
    }
    if (v == lg.danger.toARGB32() ||
        v == lg.dangerText.toARGB32() ||
        v == const Color(0xFFDC2626).toARGB32()) {
      return LgTone.danger;
    }
    if (v == lg.accent.toARGB32() ||
        v == lg.accentStrong.toARGB32() ||
        v == const Color(0xFF2563EB).toARGB32() ||
        v == const Color(0xFF0284C7).toARGB32() ||
        v == const Color(0xFF0D9488).toARGB32()) {
      return LgTone.info;
    }
    return LgTone.neutral;
  }
}
