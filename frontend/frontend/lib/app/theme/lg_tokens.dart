import 'package:flutter/material.dart';

/// Exact design tokens cloned from `LaboratoryManagement/Frontend/src/styles/lg-tokens.css`
/// and `DESIGN.md` (UI Design Minimal — product density).
@immutable
class LgColors extends ThemeExtension<LgColors> {
  final Color canvas;
  final Color canvasSubtle;
  final Color surface;
  final Color surface2;
  final Color surface3;
  final Color ink;
  final Color ink2;
  final Color ink3;
  final Color ink4;
  final Color accent;
  final Color accentStrong;
  final Color accentFill;
  final Color accentInk;
  final Color success;
  final Color successText;
  final Color warning;
  final Color warningText;
  final Color danger;
  final Color dangerText;
  final Color hairline;
  final Color hairlineStrong;
  final Color scrim;
  final List<Color> chart;

  const LgColors({
    required this.canvas,
    required this.canvasSubtle,
    required this.surface,
    required this.surface2,
    required this.surface3,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.ink4,
    required this.accent,
    required this.accentStrong,
    required this.accentFill,
    required this.accentInk,
    required this.success,
    required this.successText,
    required this.warning,
    required this.warningText,
    required this.danger,
    required this.dangerText,
    required this.hairline,
    required this.hairlineStrong,
    required this.scrim,
    required this.chart,
  });

  static const light = LgColors(
    canvas: Color(0xFFFAFAFA),
    canvasSubtle: Color(0xFFF4F4F5),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFF8F8FA),
    surface3: Color(0xFFECECF0),
    ink: Color(0xFF18181B),
    ink2: Color(0xFF52525B),
    ink3: Color(0xFF71717A),
    ink4: Color(0xFFA1A1AA),
    accent: Color(0xFF2563EB),
    accentStrong: Color(0xFF1D4ED8),
    accentFill: Color(0xFF2563EB),
    accentInk: Color(0xFFFFFFFF),
    success: Color(0xFF16A34A),
    successText: Color(0xFF15803D),
    warning: Color(0xFFD97706),
    warningText: Color(0xFFB45309),
    danger: Color(0xFFDC2626),
    dangerText: Color(0xFFB91C1C),
    hairline: Color(0x1418181B), // rgba(24,24,27,0.08)
    hairlineStrong: Color(0x2618181B), // rgba(24,24,27,0.15)
    scrim: Color(0x6B09090B), // rgba(9,9,11,0.42)
    chart: [
      Color(0xFF2563EB),
      Color(0xFFD97706),
      Color(0xFF0D9488),
      Color(0xFF9333EA),
      Color(0xFF16A34A),
      Color(0xFF71717A),
    ],
  );

  static const dark = LgColors(
    canvas: Color(0xFF09090B),
    canvasSubtle: Color(0xFF0F0F12),
    surface: Color(0xFF111113),
    surface2: Color(0xFF18181B),
    surface3: Color(0xFF27272A),
    ink: Color(0xFFF4F4F5),
    ink2: Color(0xFFA1A1AA),
    ink3: Color(0xFF71717A),
    ink4: Color(0xFF52525B),
    accent: Color(0xFF60A5FA),
    accentStrong: Color(0xFF60A5FA),
    accentFill: Color(0xFF2563EB),
    accentInk: Color(0xFFFFFFFF),
    success: Color(0xFF4ADE80),
    successText: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    warningText: Color(0xFFFBBF24),
    danger: Color(0xFFF87171),
    dangerText: Color(0xFFF87171),
    hairline: Color(0x17FFFFFF), // rgba(255,255,255,0.09)
    hairlineStrong: Color(0x29FFFFFF), // rgba(255,255,255,0.16)
    scrim: Color(0xA6000000), // rgba(0,0,0,0.65)
    chart: [
      Color(0xFF60A5FA),
      Color(0xFFFBBF24),
      Color(0xFF2DD4BF),
      Color(0xFFC084FC),
      Color(0xFF4ADE80),
      Color(0xFF71717A),
    ],
  );

  static LgColors of(BuildContext context) {
    final ext = Theme.of(context).extension<LgColors>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  /// App background behind cards (canvas-subtle in light, canvas in dark).
  Color get appBg => canvasSubtle.toARGB32() == dark.canvasSubtle.toARGB32()
      ? canvas
      : canvasSubtle;

  @override
  LgColors copyWith({
    Color? canvas,
    Color? canvasSubtle,
    Color? surface,
    Color? surface2,
    Color? surface3,
    Color? ink,
    Color? ink2,
    Color? ink3,
    Color? ink4,
    Color? accent,
    Color? accentStrong,
    Color? accentFill,
    Color? accentInk,
    Color? success,
    Color? successText,
    Color? warning,
    Color? warningText,
    Color? danger,
    Color? dangerText,
    Color? hairline,
    Color? hairlineStrong,
    Color? scrim,
    List<Color>? chart,
  }) {
    return LgColors(
      canvas: canvas ?? this.canvas,
      canvasSubtle: canvasSubtle ?? this.canvasSubtle,
      surface: surface ?? this.surface,
      surface2: surface2 ?? this.surface2,
      surface3: surface3 ?? this.surface3,
      ink: ink ?? this.ink,
      ink2: ink2 ?? this.ink2,
      ink3: ink3 ?? this.ink3,
      ink4: ink4 ?? this.ink4,
      accent: accent ?? this.accent,
      accentStrong: accentStrong ?? this.accentStrong,
      accentFill: accentFill ?? this.accentFill,
      accentInk: accentInk ?? this.accentInk,
      success: success ?? this.success,
      successText: successText ?? this.successText,
      warning: warning ?? this.warning,
      warningText: warningText ?? this.warningText,
      danger: danger ?? this.danger,
      dangerText: dangerText ?? this.dangerText,
      hairline: hairline ?? this.hairline,
      hairlineStrong: hairlineStrong ?? this.hairlineStrong,
      scrim: scrim ?? this.scrim,
      chart: chart ?? this.chart,
    );
  }

  @override
  LgColors lerp(ThemeExtension<LgColors>? other, double t) {
    if (other is! LgColors) return this;
    return LgColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      canvasSubtle: Color.lerp(canvasSubtle, other.canvasSubtle, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surface2: Color.lerp(surface2, other.surface2, t)!,
      surface3: Color.lerp(surface3, other.surface3, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      ink2: Color.lerp(ink2, other.ink2, t)!,
      ink3: Color.lerp(ink3, other.ink3, t)!,
      ink4: Color.lerp(ink4, other.ink4, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentStrong: Color.lerp(accentStrong, other.accentStrong, t)!,
      accentFill: Color.lerp(accentFill, other.accentFill, t)!,
      accentInk: Color.lerp(accentInk, other.accentInk, t)!,
      success: Color.lerp(success, other.success, t)!,
      successText: Color.lerp(successText, other.successText, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerText: Color.lerp(dangerText, other.dangerText, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      hairlineStrong: Color.lerp(hairlineStrong, other.hairlineStrong, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      chart: List.generate(
        chart.length,
        (i) => Color.lerp(chart[i], other.chart[i], t)!,
      ),
    );
  }
}

/// Product radii (precision workspace geometry from lg-tokens.css).
class LgRadius {
  LgRadius._();

  static const double control = 6.0;
  static const double card = 8.0;
  static const double panel = 10.0;
  static const double window = 12.0;
  static const double pill = 9999.0;

  static const BorderRadius controlAll = BorderRadius.all(Radius.circular(control));
  static const BorderRadius cardAll = BorderRadius.all(Radius.circular(card));
  static const BorderRadius panelAll = BorderRadius.all(Radius.circular(panel));
  static const BorderRadius windowAll = BorderRadius.all(Radius.circular(window));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));
}

/// Product spacing & layout metrics from lg-tokens.css.
class LgSpacing {
  LgSpacing._();

  static const double sidebarW = 248.0;
  static const double sidebarCollapsedW = 64.0;
  static const double toolbarH = 52.0;
  static const double appInset = 8.0;
  static const double appPad = 24.0;
  static const double appPadMobile = 16.0;
  static const double appGap = 16.0;
  static const double appGapMobile = 12.0;
  static const double cardPad = 20.0;
  static const double cardPadMobile = 16.0;
  static const double rowCompact = 36.0;
  static const double rowHeight = 44.0;
  static const double rowComfy = 52.0;
  static const double controlXs = 28.0;
  static const double controlSm = 32.0;
  static const double controlMd = 36.0;
  static const double controlLg = 44.0;
  static const double maxContentWidth = 1440.0;
  static const double maxSettingsWidth = 720.0;

  static const double desktopBreakpoint = 1024.0;
  static const double tabletBreakpoint = 768.0;

  static double pagePad(BuildContext context) {
    return MediaQuery.sizeOf(context).width < tabletBreakpoint
        ? appPadMobile
        : appPad;
  }

  static double cardPadding(BuildContext context) {
    return MediaQuery.sizeOf(context).width < tabletBreakpoint
        ? cardPadMobile
        : cardPad;
  }
}

/// Exact product type scale from lg-tokens.css.
/// Headings use w600 (never bold 700+); body uses w400; tabular figures for metrics/tables.
class LgText {
  LgText._();

  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle largeTitle(LgColors c) => TextStyle(
        fontSize: 26,
        height: 32 / 26,
        letterSpacing: -0.022 * 26,
        fontWeight: FontWeight.w600,
        color: c.ink,
      );

  static TextStyle title1(LgColors c) => TextStyle(
        fontSize: 22,
        height: 28 / 22,
        letterSpacing: -0.02 * 22,
        fontWeight: FontWeight.w600,
        color: c.ink,
      );

  static TextStyle title2(LgColors c) => TextStyle(
        fontSize: 17,
        height: 24 / 17,
        letterSpacing: -0.015 * 17,
        fontWeight: FontWeight.w600,
        color: c.ink,
      );

  static TextStyle title3(LgColors c) => TextStyle(
        fontSize: 15,
        height: 20 / 15,
        letterSpacing: -0.01 * 15,
        fontWeight: FontWeight.w600,
        color: c.ink,
      );

  static TextStyle headline(LgColors c) => TextStyle(
        fontSize: 14,
        height: 20 / 14,
        letterSpacing: -0.006 * 14,
        fontWeight: FontWeight.w600,
        color: c.ink,
      );

  static TextStyle body(LgColors c, {Color? color, FontWeight? weight}) =>
      TextStyle(
        fontSize: 14,
        height: 20 / 14,
        letterSpacing: -0.006 * 14,
        fontWeight: weight ?? FontWeight.w400,
        color: color ?? c.ink,
      );

  static TextStyle callout(LgColors c, {Color? color, FontWeight? weight}) =>
      TextStyle(
        fontSize: 13,
        height: 18 / 13,
        letterSpacing: -0.003 * 13,
        fontWeight: weight ?? FontWeight.w400,
        color: color ?? c.ink2,
      );

  static TextStyle subhead(LgColors c, {Color? color, FontWeight? weight}) =>
      TextStyle(
        fontSize: 12,
        height: 16 / 12,
        letterSpacing: 0,
        fontWeight: weight ?? FontWeight.w500,
        color: color ?? c.ink2,
      );

  static TextStyle caption(LgColors c, {Color? color, FontWeight? weight}) =>
      TextStyle(
        fontSize: 11,
        height: 14 / 11,
        letterSpacing: 0.006 * 11,
        fontWeight: weight ?? FontWeight.w500,
        color: color ?? c.ink3,
      );

  static TextStyle metric(LgColors c, {Color? color}) => TextStyle(
        fontSize: 28,
        height: 32 / 28,
        letterSpacing: -0.025 * 28,
        fontWeight: FontWeight.w500,
        color: color ?? c.ink,
        fontFeatures: _tabular,
      );

  static TextStyle metricLg(LgColors c, {Color? color}) => TextStyle(
        fontSize: 40,
        height: 44 / 40,
        letterSpacing: -0.03 * 40,
        fontWeight: FontWeight.w500,
        color: color ?? c.ink,
        fontFeatures: _tabular,
      );

  static TextStyle tabular(LgColors c,
          {double fontSize = 14,
          FontWeight weight = FontWeight.w400,
          Color? color}) =>
      TextStyle(
        fontSize: fontSize,
        height: 20 / fontSize,
        fontWeight: weight,
        color: color ?? c.ink,
        fontFeatures: _tabular,
      );
}
