import 'package:flutter/material.dart';
import '../../../app/theme/lg_tokens.dart';
import 'lg_badge.dart';
import 'lg_card.dart';

/// KPI tile cloned from `Metric` in `LaboratoryManagement/Frontend/src/components/lg/Data.tsx`.
class LgMetric extends StatelessWidget {
  final String label;
  final String value;
  final String? badgeLabel;
  final LgTone badgeTone;
  final String? hint;
  final IconData? icon;
  final VoidCallback? onTap;

  const LgMetric({
    super.key,
    required this.label,
    required this.value,
    this.badgeLabel,
    this.badgeTone = LgTone.neutral,
    this.hint,
    this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final card = LgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LgText.callout(lg),
                ),
              ),
              if (icon != null) Icon(icon, size: 16, color: lg.ink3),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(value, style: LgText.metric(lg)),
              if (badgeLabel != null)
                LgBadge(
                  label: badgeLabel!,
                  tone: badgeTone,
                  dot: false,
                ),
            ],
          ),
          if (hint != null) ...[
            const SizedBox(height: 6),
            Text(
              hint!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LgText.subhead(lg, color: lg.ink3),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: LgRadius.cardAll,
      child: card,
    );
  }
}
