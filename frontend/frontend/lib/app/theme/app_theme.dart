import 'package:flutter/material.dart';
import 'lg_tokens.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => _buildTheme(Brightness.light, LgColors.light);
  static ThemeData get darkTheme => _buildTheme(Brightness.dark, LgColors.dark);

  static ThemeData _buildTheme(Brightness brightness, LgColors lg) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: lg.accentFill,
      onPrimary: lg.accentInk,
      secondary: lg.accentStrong,
      onSecondary: lg.accentInk,
      error: lg.danger,
      onError: Colors.white,
      surface: lg.surface,
      onSurface: lg.ink,
      outline: lg.hairlineStrong,
      outlineVariant: lg.hairline,
      surfaceContainerHighest: lg.surface3,
      surfaceContainerHigh: lg.surface2,
      surfaceContainerLow: lg.canvasSubtle,
    );

    final baseText = isDark
        ? ThemeData.dark().textTheme
        : ThemeData.light().textTheme;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isDark ? lg.canvas : lg.canvasSubtle,
      extensions: [lg],
      textTheme: baseText.copyWith(
        headlineLarge: LgText.largeTitle(lg),
        headlineMedium: LgText.title1(lg),
        headlineSmall: LgText.title1(lg),
        titleLarge: LgText.title2(lg),
        titleMedium: LgText.title3(lg),
        titleSmall: LgText.headline(lg),
        bodyLarge: LgText.body(lg),
        bodyMedium: LgText.body(lg),
        bodySmall: LgText.callout(lg),
        labelLarge: LgText.headline(lg),
        labelMedium: LgText.subhead(lg),
        labelSmall: LgText.caption(lg),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: lg.surface,
        foregroundColor: lg.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: LgSpacing.toolbarH,
        titleTextStyle: LgText.title2(lg),
        shape: Border(
          bottom: BorderSide(color: lg.hairline, width: 1),
        ),
      ),
      cardTheme: CardThemeData(
        color: lg.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: LgRadius.cardAll,
          side: BorderSide(color: lg.hairline, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: lg.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: LgRadius.windowAll,
          side: BorderSide(color: lg.hairline, width: 1),
        ),
        titleTextStyle: LgText.title2(lg),
        contentTextStyle: LgText.body(lg),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lg.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        hintStyle: LgText.body(lg, color: lg.ink3),
        labelStyle: LgText.callout(lg, color: lg.ink2),
        border: OutlineInputBorder(
          borderRadius: LgRadius.controlAll,
          borderSide: BorderSide(color: lg.hairlineStrong, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: LgRadius.controlAll,
          borderSide: BorderSide(color: lg.hairlineStrong, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: LgRadius.controlAll,
          borderSide: BorderSide(color: lg.accentStrong, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: LgRadius.controlAll,
          borderSide: BorderSide(color: lg.danger, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: LgRadius.controlAll,
          borderSide: BorderSide(color: lg.danger, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: lg.accentFill,
          foregroundColor: lg.accentInk,
          elevation: 0,
          minimumSize: const Size(0, LgSpacing.controlMd),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          shape: const RoundedRectangleBorder(
            borderRadius: LgRadius.controlAll,
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.04,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: lg.ink,
          backgroundColor: lg.surface,
          side: BorderSide(color: lg.hairlineStrong, width: 1),
          minimumSize: const Size(0, LgSpacing.controlMd),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          shape: const RoundedRectangleBorder(
            borderRadius: LgRadius.controlAll,
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: lg.ink2,
          minimumSize: const Size(0, LgSpacing.controlSm),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          shape: const RoundedRectangleBorder(
            borderRadius: LgRadius.controlAll,
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: lg.hairline,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: lg.surface,
        selectedColor: lg.accent.withValues(alpha: 0.12),
        side: BorderSide(color: lg.hairlineStrong, width: 1),
        shape: const RoundedRectangleBorder(borderRadius: LgRadius.controlAll),
        labelStyle: LgText.subhead(lg, color: lg.ink2),
        secondaryLabelStyle: LgText.subhead(lg, color: lg.accentStrong),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: lg.ink,
        contentTextStyle: TextStyle(color: lg.canvas, fontSize: 13, fontWeight: FontWeight.w500),
        shape: const RoundedRectangleBorder(borderRadius: LgRadius.cardAll),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: lg.ink,
          borderRadius: LgRadius.controlAll,
        ),
        textStyle: TextStyle(color: lg.canvas, fontSize: 12, fontWeight: FontWeight.w500),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: lg.surface,
        indicatorColor: lg.accent.withValues(alpha: 0.12),
        elevation: 0,
        height: 60,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: lg.accentStrong,
            );
          }
          return TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: lg.ink2,
          );
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return lg.accentFill;
          return lg.surface;
        }),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return lg.success;
          return lg.ink.withValues(alpha: 0.16);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
    );
  }
}

class ThemeController extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }
}
