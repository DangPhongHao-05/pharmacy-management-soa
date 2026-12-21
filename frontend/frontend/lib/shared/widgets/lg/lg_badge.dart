import 'package:flutter/material.dart';
import '../../../app/theme/lg_tokens.dart';

enum LgTone { neutral, info, success, warning, danger }

/// Exact clone of `Badge` from `LaboratoryManagement/Frontend/src/components/lg/Data.tsx`
/// and `lg-product.css` (.lg-badge). Always displays a text label; color is never the only signal.
class LgBadge extends StatelessWidget {
  final String label;
  final LgTone tone;
  final bool dot;
  final IconData? icon;
  final bool tabular;

  const LgBadge({
    super.key,
    required this.label,
    this.tone = LgTone.neutral,
    this.dot = true,
    this.icon,
    this.tabular = false,
  });

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final (Color fg, Color bg) = switch (tone) {
      LgTone.success => (lg.successText, lg.success.withValues(alpha: 0.12)),
      LgTone.warning => (lg.warningText, lg.warning.withValues(alpha: 0.14)),
      LgTone.danger => (lg.dangerText, lg.danger.withValues(alpha: 0.12)),
      LgTone.info => (lg.accentStrong, lg.accent.withValues(alpha: 0.12)),
      LgTone.neutral => (lg.ink2, lg.ink.withValues(alpha: 0.055)),
    };

    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: LgRadius.controlAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ] else if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: fg,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              height: 1.0,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.06,
              color: fg,
              fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
            ),
          ),
        ],
      ),
    );
  }
}
