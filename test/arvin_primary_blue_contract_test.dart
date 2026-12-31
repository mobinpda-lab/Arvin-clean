import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arvin/arvin_colors.dart';

void main() {
  group('REV10 owner-locked Primary Blue', () {
    test('uses the exact canonical name', () {
      expect(ArvinColors.primaryName, 'Primary Blue');
    });

    test('uses the exact owner-approved HEX value', () {
      expect(ArvinColors.primary, const Color(0xFF4169A1));
    });

    test('keeps the reference header and ice-blue surfaces as separate roles', () {
      expect(ArvinColors.homeHeader, const Color(0xFF4169A1));
      expect(ArvinColors.background, const Color(0xFFF0F5FC));
      expect(ArvinColors.primarySoft, const Color(0xFFE5EDF8));
      expect(ArvinColors.lightNeutral, const Color(0xFFF4F6F9));
      expect(ArvinColors.textPrimary, const Color(0xFF27364B));
      expect(ArvinColors.notebookOrange, const Color(0xFFC76B16));
      expect(ArvinColors.priorityP1, const Color(0xFFDC2626));
      expect(ArvinColors.priorityP2, const Color(0xFFD97706));
      expect(ArvinColors.priorityP3, const Color(0xFF2563EB));
      expect(ArvinColors.priorityP4, const Color(0xFF80829C));
      expect(ArvinColors.homeHeaderShadow, const Color(0x403A86EF));
      expect(ArvinColors.statusRed, const Color(0xFFE85B5B));
      expect(ArvinColors.statusAmber, const Color(0xFFD99024));
      expect(ArvinColors.statusGreen, const Color(0xFF31CE9A));
      expect(ArvinColors.statusViolet, const Color(0xFF7976F1));
      expect(ArvinColors.detailVioletSoft, const Color(0xFFE1E4FC));
      expect(ArvinColors.detailTealSoft, const Color(0xFFDDF1EE));
      expect(ArvinColors.detailAmberSoft, const Color(0xFFFDF0D5));
      expect(ArvinColors.detailRedSoft, const Color(0xFFF9D7D8));
      expect(ArvinColors.timelineLine, const Color(0xFFBCBED0));
      expect(ArvinColors.surface, const Color(0xFFFFFFFF));
    });
  });
}
