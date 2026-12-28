import 'package:flutter/material.dart';

import '../arvin_colors.dart';
import 'app_fonts.dart';
import 'arvin_design_tokens.dart';

/// Canonical light and dark Material themes for the Arvin product.
///
/// This centralizes theme composition without creating a second palette,
/// font registry, or design-token owner. Semantic colors remain in
/// [ArvinColors], typography remains Vazirmatn via [AppFonts], and geometry
/// remains in the existing design-token definitions.
abstract final class ArvinTheme {
  static final ThemeData light = _buildLight();
  static final ThemeData dark = _buildDark();

  static TextTheme _readableTextTheme(TextTheme source) => source.copyWith(
        bodyLarge: source.bodyLarge?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w400,
        ),
        bodyMedium: source.bodyMedium?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w400,
        ),
        bodySmall: source.bodySmall?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w300,
        ),
        titleLarge: source.titleLarge?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: source.titleMedium?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        titleSmall: source.titleSmall?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        labelLarge: source.labelLarge?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      );

  static ThemeData _buildLight() {
    final textTheme = _readableTextTheme(
      ThemeData.light().textTheme.apply(
            fontFamily: AppFonts.vazirmatnFamily,
            bodyColor: ArvinColors.textPrimary,
            displayColor: ArvinColors.textPrimary,
          ),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: ArvinColors.primary,
        brightness: Brightness.light,
      ).copyWith(
        primary: ArvinColors.primary,
        onPrimary: ArvinColors.surface,
        secondary: ArvinColors.project,
        onSecondary: ArvinColors.surface,
        error: ArvinColors.error,
        onError: ArvinColors.surface,
        surface: ArvinColors.surface,
        onSurface: ArvinColors.textPrimary,
        outline: ArvinColors.border,
      ),
      scaffoldBackgroundColor: ArvinColors.background,
      cardTheme: const CardThemeData(
        color: ArvinColors.surface,
        elevation: ArvinElevation.card,
        shadowColor: ArvinColors.shadowSoft,
        margin: EdgeInsets.symmetric(vertical: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(ArvinRadius.card)),
          side: BorderSide(color: ArvinColors.border),
        ),
      ),
      fontFamily: AppFonts.vazirmatnFamily,
      textTheme: textTheme,
      iconTheme: const IconThemeData(color: ArvinColors.neutral, size: 24),
      dividerTheme: const DividerThemeData(
        color: ArvinColors.border,
        thickness: 1,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: ArvinColors.surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: ArvinColors.shadowSoft,
        elevation: ArvinElevation.menu,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ArvinRadius.menu),
          side: const BorderSide(color: ArvinColors.border),
        ),
        menuPadding: const EdgeInsets.symmetric(vertical: 6),
        textStyle: textTheme.bodyMedium?.copyWith(
          color: ArvinColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: ArvinColors.homeHeader,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: ArvinColors.surface,
        labelStyle: TextStyle(
          color: ArvinColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(color: ArvinColors.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: ArvinColors.border, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: ArvinColors.border, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: ArvinColors.primary, width: 1.8),
        ),
      ),
    );
  }

  static ThemeData _buildDark() {
    final textTheme = _readableTextTheme(
      ThemeData.dark().textTheme.apply(
            fontFamily: AppFonts.vazirmatnFamily,
          ),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: ArvinColors.primary,
        brightness: Brightness.dark,
      ).copyWith(
        primary: ArvinColors.darkPrimary,
        onPrimary: ArvinColors.darkOnPrimary,
        secondary: ArvinColors.darkSecondary,
        error: ArvinColors.darkError,
      ),
      cardTheme: const CardThemeData(
        color: ArvinColors.darkSurface,
        elevation: 1,
        shadowColor: ArvinColors.shadowDark,
        margin: EdgeInsets.symmetric(vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
          side: BorderSide(color: ArvinColors.darkBorder),
        ),
      ),
      fontFamily: AppFonts.vazirmatnFamily,
      textTheme: textTheme,
      dividerTheme: const DividerThemeData(
        color: ArvinColors.darkDivider,
        thickness: 1,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: ArvinColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        shadowColor: ArvinColors.shadowDark,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: ArvinColors.darkBorder),
        ),
        menuPadding: const EdgeInsets.symmetric(vertical: 6),
        textStyle: textTheme.bodyMedium?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
      ),
      appBarTheme: const AppBarTheme(),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: ArvinColors.darkSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: ArvinColors.darkOutline, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: ArvinColors.darkOutline, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: ArvinColors.darkPrimary, width: 1.8),
        ),
      ),
    );
  }
}
