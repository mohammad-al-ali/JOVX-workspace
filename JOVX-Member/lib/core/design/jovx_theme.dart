import 'package:flutter/material.dart';
import 'jovx_colors.dart';
import 'jovx_radius.dart';
import 'jovx_typography.dart';

abstract final class JovxPremiumTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData lightFor({required bool latin}) => _build(Brightness.light);
  static ThemeData darkFor({required bool latin}) => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final background = isDark ? JovxColors.darkCanvas : JovxColors.softWhite;
    final surface = isDark ? JovxColors.darkSurface : JovxColors.white;
    final text = isDark ? JovxColors.white : JovxColors.ink;
    final muted = isDark ? const Color(0xFFB7C5C0) : JovxColors.gray;
    final line = isDark ? const Color(0xFF345B51) : JovxColors.lightGray;

    final generated = ColorScheme.fromSeed(
      seedColor: JovxColors.emerald,
      brightness: brightness,
    );
    final scheme = generated.copyWith(
      primary: JovxColors.evergreen,
      onPrimary: JovxColors.white,
      primaryContainer: isDark ? JovxColors.darkSurface : JovxColors.mintSoft,
      onPrimaryContainer: isDark ? JovxColors.white : JovxColors.evergreen,
      secondary: JovxColors.emerald,
      onSecondary: JovxColors.ink,
      secondaryContainer: isDark ? const Color(0xFF174E40) : JovxColors.mint,
      onSecondaryContainer: isDark ? JovxColors.white : JovxColors.evergreen,
      tertiary: JovxColors.warmAccent,
      onTertiary: JovxColors.ink,
      tertiaryContainer: isDark ? const Color(0xFF4C3A16) : JovxColors.warmSoft,
      onTertiaryContainer: isDark ? JovxColors.white : JovxColors.ink,
      surface: surface,
      onSurface: text,
      surfaceContainerHighest: isDark ? const Color(0xFF214A40) : const Color(0xFFF0F4F2),
      onSurfaceVariant: muted,
      outline: line,
      outlineVariant: line,
      error: JovxColors.error,
    );

    final baseTheme = isDark ? ThemeData.dark() : ThemeData.light();
    final base = baseTheme.textTheme.apply(
      fontFamily: JovxTypography.family,
      fontFamilyFallback: JovxTypography.fallbacks,
      bodyColor: text,
      displayColor: text,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: JovxTypography.family,
      fontFamilyFallback: JovxTypography.fallbacks,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      splashFactory: InkRipple.splashFactory,
      textTheme: base.copyWith(
        displaySmall: JovxTypography.display.copyWith(color: text),
        headlineLarge: JovxTypography.h1.copyWith(color: text),
        headlineMedium: JovxTypography.h2.copyWith(color: text),
        headlineSmall: JovxTypography.h3.copyWith(color: text),
        titleLarge: JovxTypography.title.copyWith(color: text),
        titleMedium: JovxTypography.label.copyWith(color: text, fontWeight: FontWeight.w600),
        bodyLarge: JovxTypography.body.copyWith(color: text),
        bodyMedium: JovxTypography.body.copyWith(color: text, fontSize: 14),
        bodySmall: JovxTypography.caption.copyWith(color: muted),
        labelLarge: JovxTypography.buttonLabel.copyWith(color: text),
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: background,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: JovxTypography.h3.copyWith(color: isDark ? text : JovxColors.evergreen),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(JovxRadii.md),
          side: BorderSide(color: line, width: .8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        labelStyle: JovxTypography.label.copyWith(color: muted),
        hintStyle: JovxTypography.body.copyWith(color: muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(JovxRadii.md),
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(JovxRadii.md),
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(JovxRadii.md),
          borderSide: const BorderSide(color: JovxColors.emerald, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: JovxColors.evergreen,
          foregroundColor: JovxColors.white,
          disabledBackgroundColor: isDark ? const Color(0xFF31584E) : JovxColors.lightGray,
          disabledForegroundColor: muted,
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JovxRadii.md)),
          textStyle: JovxTypography.buttonLabel,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark ? JovxColors.mint : JovxColors.evergreen,
          side: BorderSide(color: isDark ? const Color(0xFF55786F) : JovxColors.lightGray),
          minimumSize: const Size(48, 50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JovxRadii.md)),
          textStyle: JovxTypography.buttonLabel,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isDark ? JovxColors.mint : JovxColors.evergreen,
          textStyle: JovxTypography.buttonLabel,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: isDark ? const Color(0xFF24594B) : JovxColors.mintSoft,
        side: BorderSide(color: line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JovxRadii.sm)),
        labelStyle: JovxTypography.label.copyWith(color: text),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        elevation: 0,
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: isDark ? const Color(0xFF24594B) : JovxColors.mintSoft,
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? JovxColors.emerald : muted,
        )),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => JovxTypography.caption.copyWith(
          color: states.contains(WidgetState.selected) ? (isDark ? JovxColors.mint : JovxColors.evergreen) : muted,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
        )),
      ),

      listTileTheme: ListTileThemeData(
        iconColor: isDark ? JovxColors.mint : JovxColors.evergreen,
        textColor: text,
        subtitleTextStyle: JovxTypography.caption.copyWith(color: muted, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JovxRadii.md)),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.all(isDark ? JovxColors.mint : JovxColors.evergreen),
          overlayColor: WidgetStateProperty.all(JovxColors.emerald.withValues(alpha: .08)),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) ? JovxColors.evergreen : surface),
          foregroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) ? JovxColors.white : text),
          side: WidgetStateProperty.all(BorderSide(color: line)),
          shape: WidgetStateProperty.all(RoundedRectangleBorder(borderRadius: BorderRadius.circular(JovxRadii.md))),
          textStyle: WidgetStateProperty.all(JovxTypography.label.copyWith(fontWeight: FontWeight.w600)),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: isDark ? JovxColors.mint : JovxColors.evergreen,
        unselectedLabelColor: muted,
        indicatorColor: JovxColors.emerald,
        dividerColor: line,
        labelStyle: JovxTypography.label.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: JovxTypography.label,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? JovxColors.evergreen : Colors.transparent),
        checkColor: WidgetStateProperty.all(JovxColors.white),
        side: BorderSide(color: line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? JovxColors.emerald : muted),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? JovxColors.white : JovxColors.gray),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? JovxColors.emerald : line),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: JovxColors.evergreen,
        foregroundColor: JovxColors.white,
        elevation: 0,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: JovxColors.emerald,
        linearTrackColor: isDark ? const Color(0xFF31584E) : JovxColors.mintSoft,
      ),
      dividerTheme: DividerThemeData(color: line, thickness: .8, space: 1),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? JovxColors.white : JovxColors.evergreen,
        contentTextStyle: JovxTypography.bodyStrong.copyWith(
          color: isDark ? JovxColors.ink : JovxColors.white,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JovxRadii.sm)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JovxRadii.lg)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(JovxRadii.lg)),
        ),
      ),
    );
  }
}
