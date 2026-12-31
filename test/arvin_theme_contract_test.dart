import 'package:arvin/arvin_colors.dart';
import 'package:arvin/theme/app_fonts.dart';
import 'package:arvin/theme/arvin_design_tokens.dart';
import 'package:arvin/theme/arvin_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ArvinTheme light contract', () {
    final theme = ArvinTheme.light;

    test('keeps the canonical brand, surfaces and Vazirmatn typography', () {
      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.primary, ArvinColors.primary);
      expect(theme.colorScheme.secondary, ArvinColors.project);
      expect(theme.scaffoldBackgroundColor, ArvinColors.background);
      expect(theme.colorScheme.surface, ArvinColors.surface);
      expect(theme.colorScheme.onSurface, ArvinColors.textPrimary);
      expect(theme.textTheme.bodyLarge?.fontFamily, AppFonts.vazirmatnFamily);
      expect(theme.textTheme.bodyLarge?.fontSize, 18);
      expect(theme.textTheme.titleLarge?.fontWeight, FontWeight.w700);
    });

    test('keeps the approved card, floating menu and AppBar geometry', () {
      expect(theme.cardTheme.color, ArvinColors.surface);
      expect(theme.cardTheme.elevation, ArvinElevation.card);
      expect(theme.cardTheme.margin, const EdgeInsets.symmetric(vertical: 2));
      final cardShape = theme.cardTheme.shape! as RoundedRectangleBorder;
      expect(cardShape.borderRadius, BorderRadius.circular(ArvinRadius.card));
      expect(cardShape.side.color, ArvinColors.border);

      expect(theme.popupMenuTheme.color, ArvinColors.surface);
      expect(theme.popupMenuTheme.elevation, ArvinElevation.menu);
      expect(
        theme.popupMenuTheme.menuPadding,
        const EdgeInsets.symmetric(vertical: 6),
      );
      expect(theme.appBarTheme.backgroundColor, ArvinColors.homeHeader);
      expect(theme.appBarTheme.foregroundColor, Colors.white);
    });
  });

  group('ArvinTheme dark contract', () {
    final theme = ArvinTheme.dark;

    test('keeps the canonical dark palette and Vazirmatn typography', () {
      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.brightness, Brightness.dark);
      expect(theme.colorScheme.primary, ArvinColors.darkPrimary);
      expect(theme.colorScheme.onPrimary, ArvinColors.darkOnPrimary);
      expect(theme.colorScheme.secondary, ArvinColors.darkSecondary);
      expect(theme.colorScheme.error, ArvinColors.darkError);
      expect(theme.textTheme.bodyLarge?.fontFamily, AppFonts.vazirmatnFamily);
      expect(theme.textTheme.bodyLarge?.fontSize, 18);
      expect(theme.cardTheme.color, ArvinColors.darkSurface);
      expect(theme.cardTheme.shadowColor, ArvinColors.shadowDark);
      expect(theme.popupMenuTheme.color, ArvinColors.darkSurface);
      expect(theme.popupMenuTheme.elevation, 8);
    });
  });
}
