import 'package:flutter/material.dart';
import '../../../app/theme/lg_tokens.dart';

enum LgButtonVariant {
  accent,
  primary,
  secondary,
  ghost,
  destructive,
  dangerGhost,
}

enum LgButtonSize { xs, ui, md, lg }

/// Product button cloned from `LaboratoryManagement/Frontend/src/components/ui/Button.tsx`
/// and `lg/Button.tsx`. Uses r 6 precision control geometry and restrained monochrome/cobalt chrome.
class LgButton extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final IconData? trailingIcon;
  final VoidCallback? onPressed;
  final LgButtonVariant variant;
  final LgButtonSize size;
  final bool loading;
  final bool fullWidth;

  const LgButton({
    super.key,
    this.label,
    this.icon,
    this.trailingIcon,
    required this.onPressed,
    this.variant = LgButtonVariant.accent,
    this.size = LgButtonSize.ui,
    this.loading = false,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final disabled = onPressed == null || loading;

    final double height = switch (size) {
      LgButtonSize.xs => LgSpacing.controlXs,
      LgButtonSize.ui => LgSpacing.controlSm,
      LgButtonSize.md => LgSpacing.controlMd,
      LgButtonSize.lg => LgSpacing.controlLg,
    };

    final double hPad = switch (size) {
      LgButtonSize.xs => 10,
      LgButtonSize.ui => 12,
      LgButtonSize.md => 14,
      LgButtonSize.lg => 18,
    };

    final double fontSize = switch (size) {
      LgButtonSize.xs => 12,
      LgButtonSize.ui => 13,
      LgButtonSize.md => 13.5,
      LgButtonSize.lg => 14,
    };

    final double iconSize = size == LgButtonSize.xs ? 14 : 16;

    final (Color bg, Color fg, Color? borderColor) = switch (variant) {
      LgButtonVariant.accent => (lg.accentFill, lg.accentInk, null),
      LgButtonVariant.primary => (lg.ink, lg.canvas, null),
      LgButtonVariant.secondary => (lg.surface, lg.ink, lg.hairlineStrong),
      LgButtonVariant.ghost => (Colors.transparent, lg.ink2, null),
      LgButtonVariant.destructive => (lg.dangerText, Colors.white, null),
      LgButtonVariant.dangerGhost => (Colors.transparent, lg.dangerText, null),
    };

    final hoverBg = switch (variant) {
      LgButtonVariant.accent => lg.accentStrong,
      LgButtonVariant.primary => lg.ink.withValues(alpha: 0.88),
      LgButtonVariant.secondary => lg.surface2,
      LgButtonVariant.ghost => lg.ink.withValues(alpha: 0.06),
      LgButtonVariant.destructive => lg.danger,
      LgButtonVariant.dangerGhost => lg.danger.withValues(alpha: 0.1),
    };

    final style = ButtonStyle(
      elevation: WidgetStateProperty.all(0),
      shadowColor: WidgetStateProperty.all(Colors.transparent),
      surfaceTintColor: WidgetStateProperty.all(Colors.transparent),
      minimumSize: WidgetStateProperty.all(
        Size(fullWidth ? double.infinity : 0, height),
      ),
      maximumSize: WidgetStateProperty.all(
        Size(fullWidth ? double.infinity : double.infinity, height),
      ),
      padding: WidgetStateProperty.all(
        EdgeInsets.symmetric(horizontal: label == null ? 8 : hPad),
      ),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return bg == Colors.transparent ? Colors.transparent : bg.withValues(alpha: 0.48);
        }
        if (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)) {
          return hoverBg;
        }
        return bg;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return fg.withValues(alpha: 0.55);
        }
        return fg;
      }),
      side: borderColor != null
          ? WidgetStateProperty.all(BorderSide(color: borderColor, width: 1))
          : WidgetStateProperty.all(BorderSide.none),
      shape: WidgetStateProperty.all(
        const RoundedRectangleBorder(borderRadius: LgRadius.controlAll),
      ),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    final content = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox(
            width: iconSize,
            height: iconSize,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(fg),
            ),
          )
        else if (icon != null)
          Icon(icon, size: iconSize),
        if ((loading || icon != null) && label != null)
          const SizedBox(width: 6),
        if (label != null)
          Flexible(
            child: Text(
              label!,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: fontSize,
                height: 1.0,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        if (!loading && trailingIcon != null) ...[
          const SizedBox(width: 6),
          Icon(trailingIcon, size: iconSize),
        ],
      ],
    );

    return TextButton(
      onPressed: disabled ? null : onPressed,
      style: style,
      child: content,
    );
  }
}
