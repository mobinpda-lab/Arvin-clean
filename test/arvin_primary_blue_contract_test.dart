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
      expect(ArvinColors.homeHeader, const Color(0xFF2688E8));
      expect(ArvinColors.background, const Color(0xFFF3F8FF));
      expect(ArvinColors.surface, const Color(0xFFFFFFFF));
    });
  });
}
