import 'package:flutter/material.dart';

import 'admin_tokens.dart';

ThemeData buildAdminTheme() {
  final generated = ColorScheme.fromSeed(
    seedColor: AdminPalette.emerald,
    brightness: Brightness.light,
  );

  final scheme = generated.copyWith(
    primary: AdminPalette.forest,
    onPrimary: AdminPalette.surface,
    primaryContainer: AdminPalette.greenSoft,
    onPrimaryContainer: AdminPalette.forest,
    secondary: AdminPalette.emerald,
    onSecondary: AdminPalette.ink,
    secondaryContainer: AdminPalette.mint,
    onSecondaryContainer: AdminPalette.forest,
    tertiary: AdminPalette.gold,
    onTertiary: AdminPalette.ink,
    tertiaryContainer: AdminPalette.goldSoft,
    onTertiaryContainer: AdminPalette.ink,
    surface: AdminPalette.surface,
    onSurface: AdminPalette.ink,
    onSurfaceVariant: AdminPalette.muted,
    surfaceContainerLowest: AdminPalette.surface,
    surfaceContainerLow: AdminPalette.canvas,
    surfaceContainer: AdminPalette.softGray,
    surfaceContainerHigh: AdminPalette.softGray,
    surfaceContainerHighest: AdminPalette.surfaceContainer,
    surfaceBright: AdminPalette.surface,
    surfaceDim: AdminPalette.line,
    surfaceTint: Colors.transparent,
    outline: AdminPalette.line,
    outlineVariant: AdminPalette.line,
    error: AdminPalette.danger,
    onError: AdminPalette.surface,
    errorContainer: AdminPalette.dangerSoft,
    onErrorContainer: AdminPalette.danger,
  );

  final baseText = ThemeData.light().textTheme.apply(
        fontFamily: 'IBMPlexSansArabic',
        fontFamilyFallback: ['IBMPlexSans'],
        bodyColor: AdminPalette.ink,
        displayColor: AdminPalette.ink,
      );

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'IBMPlexSansArabic',
    fontFamilyFallback: ['IBMPlexSans'],
    colorScheme: scheme,
    scaffoldBackgroundColor: AdminPalette.canvas,
    textTheme: baseText.copyWith(
      headlineSmall: baseText.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      labelLarge: baseText.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      bodySmall: baseText.bodySmall?.copyWith(
        color: AdminPalette.muted,
      ),
    ),
    appBarTheme: const AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      backgroundColor: AdminPalette.canvas,
      foregroundColor: AdminPalette.forest,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(fontFamily: 'IBMPlexSansArabic', fontFamilyFallback: ['IBMPlexSans'], 
        color: AdminPalette.forest,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: const CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: AdminPalette.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(AdminRadius.large),
        ),
        side: BorderSide(
          color: AdminPalette.line,
          width: 0.8,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AdminPalette.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 15,
      ),
      border: OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(AdminRadius.medium),
        borderSide:
            const BorderSide(color: AdminPalette.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(AdminRadius.medium),
        borderSide:
            const BorderSide(color: AdminPalette.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(AdminRadius.medium),
        borderSide: const BorderSide(
          color: AdminPalette.emerald,
          width: 1.5,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AdminPalette.forest,
        foregroundColor: AdminPalette.surface,
        disabledBackgroundColor: AdminPalette.line,
        disabledForegroundColor: AdminPalette.muted,
        minimumSize: const Size(48, 50),
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(AdminRadius.medium),
        ),
        textStyle: const TextStyle(fontFamily: 'IBMPlexSansArabic', fontFamilyFallback: ['IBMPlexSans'], 
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AdminPalette.forest,
        side: const BorderSide(
          color: AdminPalette.line,
        ),
        minimumSize: const Size(48, 50),
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(AdminRadius.medium),
        ),
        textStyle: const TextStyle(fontFamily: 'IBMPlexSansArabic', fontFamilyFallback: ['IBMPlexSans'], 
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AdminPalette.forest,
        textStyle: const TextStyle(fontFamily: 'IBMPlexSansArabic', fontFamilyFallback: ['IBMPlexSans'], 
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      elevation: 0,
      backgroundColor: AdminPalette.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AdminPalette.greenSoft,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AdminPalette.emerald
              : AdminPalette.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(fontFamily: 'IBMPlexSansArabic', fontFamilyFallback: ['IBMPlexSans'], 
          color: states.contains(WidgetState.selected)
              ? AdminPalette.forest
              : AdminPalette.muted,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          fontSize: 12,
        ),
      ),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: AdminPalette.forest,
      unselectedLabelColor: AdminPalette.muted,
      indicatorColor: AdminPalette.emerald,
      dividerColor: AdminPalette.line,
      labelStyle: TextStyle(fontFamily: 'IBMPlexSansArabic', fontFamilyFallback: ['IBMPlexSans'], fontWeight: FontWeight.w700, fontSize: 12),
      unselectedLabelStyle: TextStyle(fontFamily: 'IBMPlexSansArabic', fontFamilyFallback: ['IBMPlexSans'], fontWeight: FontWeight.w700, fontSize: 12),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AdminPalette.surface,
      selectedColor: AdminPalette.greenSoft,
      side: const BorderSide(color: AdminPalette.line),
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.circular(AdminRadius.pill),
      ),
      labelStyle: const TextStyle(fontFamily: 'IBMPlexSansArabic', fontFamilyFallback: ['IBMPlexSans'], 
        color: AdminPalette.ink,
        fontWeight: FontWeight.w700,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AdminPalette.line,
      thickness: 0.8,
      space: 1,
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: AdminPalette.forest,
      textColor: AdminPalette.ink,
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.disabled)
                ? AdminPalette.muted
                : AdminPalette.forest),
        overlayColor: WidgetStatePropertyAll(
          AdminPalette.emerald.withValues(alpha: .08),
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AdminPalette.forest
                : AdminPalette.surface),
        foregroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.disabled)
                ? AdminPalette.muted
                : states.contains(WidgetState.selected)
                    ? AdminPalette.surface
                    : AdminPalette.ink),
        side: const WidgetStatePropertyAll(BorderSide(color: AdminPalette.line)),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.disabled)
              ? AdminPalette.line
              : states.contains(WidgetState.selected)
                  ? AdminPalette.forest
                  : Colors.transparent),
      checkColor: const WidgetStatePropertyAll(AdminPalette.surface),
      side: const BorderSide(color: AdminPalette.muted),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) =>
          !states.contains(WidgetState.disabled) &&
                  states.contains(WidgetState.selected)
              ? AdminPalette.emerald
              : AdminPalette.muted),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? AdminPalette.surface
              : AdminPalette.muted),
      trackColor: WidgetStateProperty.resolveWith((states) =>
          !states.contains(WidgetState.disabled) &&
                  states.contains(WidgetState.selected)
              ? AdminPalette.emerald
              : AdminPalette.line),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AdminPalette.forest,
      foregroundColor: AdminPalette.surface,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AdminPalette.surface,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AdminPalette.surface,
      surfaceTintColor: Colors.transparent,
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: AdminPalette.surface,
      surfaceTintColor: Colors.transparent,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: AdminPalette.forest,
      selectionColor: AdminPalette.emerald.withValues(alpha: .24),
      selectionHandleColor: AdminPalette.forest,
    ),
    progressIndicatorTheme:
        const ProgressIndicatorThemeData(
      color: AdminPalette.emerald,
      linearTrackColor: AdminPalette.greenSoft,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AdminPalette.forest,
      contentTextStyle: TextStyle(fontFamily: 'IBMPlexSansArabic', fontFamilyFallback: ['IBMPlexSans'], 
        color: AdminPalette.surface,
        fontWeight: FontWeight.w700,
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
