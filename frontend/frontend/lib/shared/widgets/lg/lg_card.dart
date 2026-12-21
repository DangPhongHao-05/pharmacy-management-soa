import 'package:flutter/material.dart';
import '../../../app/theme/lg_tokens.dart';

/// Solid content card matching `.lg-ui-card` in `lg-product.css`:
/// white surface (light) / #111113 (dark), r 8, 1px hairline border, no shadow.
class LgCard extends StatelessWidget {
  final Widget child;
  final bool padded;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final Border? border;

  const LgCard({
    super.key,
    required this.child,
    this.padded = true,
    this.padding,
    this.color,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final resolvedPadding = padding ??
        (padded ? EdgeInsets.all(LgSpacing.cardPadding(context)) : EdgeInsets.zero);

    return Container(
      decoration: BoxDecoration(
        color: color ?? lg.surface,
        borderRadius: LgRadius.cardAll,
        border: border ?? Border.all(color: lg.hairline, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: resolvedPadding,
        child: child,
      ),
    );
  }
}

/// Card header row matching `UICardHeader` from `Data.tsx`:
/// title-3 (15/600) + optional callout caption + trailing action.
class LgCardHeader extends StatelessWidget {
  final String title;
  final String? caption;
  final Widget? action;
  final EdgeInsetsGeometry padding;

  const LgCardHeader({
    super.key,
    required this.title,
    this.caption,
    this.action,
    this.padding = const EdgeInsets.only(bottom: 16),
  });

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: LgText.title3(lg)),
                if (caption != null) ...[
                  const SizedBox(height: 2),
                  Text(caption!, style: LgText.callout(lg)),
                ],
              ],
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: 12),
            action!,
          ],
        ],
      ),
    );
  }
}

/// Section heading inside product pages matching `UISectionHeader`.
class LgSectionHeader extends StatelessWidget {
  final String title;
  final String? description;
  final Widget? action;

  const LgSectionHeader({
    super.key,
    required this.title,
    this.description,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: LgText.title3(lg)),
              if (description != null) ...[
                const SizedBox(height: 2),
                Text(description!, style: LgText.callout(lg)),
              ],
            ],
          ),
        ),
        if (action != null) ...[
          const SizedBox(width: 16),
          action!,
        ],
      ],
    );
  }
}
