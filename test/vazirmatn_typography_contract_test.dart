import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const Map<int, String> _approvedVazirmatnFonts = <int, String>{
  300: 'assets/fonts/ui/vazirmatn/Vazirmatn-Light.ttf',
  400: 'assets/fonts/ui/vazirmatn/Vazirmatn-Regular.ttf',
  500: 'assets/fonts/ui/vazirmatn/Vazirmatn-Medium.ttf',
  600: 'assets/fonts/ui/vazirmatn/Vazirmatn-SemiBold.ttf',
  700: 'assets/fonts/ui/vazirmatn/Vazirmatn-Bold.ttf',
};

int _readOpenTypeWeight(ByteData font) {
  if (font.lengthInBytes < 12) {
    throw const FormatException('Truncated OpenType font header');
  }
  final tableCount = font.getUint16(4, Endian.big);
  for (var index = 0; index < tableCount; index++) {
    final recordOffset = 12 + index * 16;
    if (recordOffset + 16 > font.lengthInBytes) {
      throw const FormatException('Truncated OpenType table directory');
    }
    final tagBytes = font.buffer.asUint8List(
      font.offsetInBytes + recordOffset,
      4,
    );
    if (String.fromCharCodes(tagBytes) != 'OS/2') continue;
    final tableOffset = font.getUint32(recordOffset + 8, Endian.big);
    if (tableOffset + 6 > font.lengthInBytes) {
      throw const FormatException('Truncated OpenType OS/2 table');
    }
    return font.getUint16(tableOffset + 4, Endian.big);
  }
  throw const FormatException('OpenType font has no OS/2 table');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('packaged Vazirmatn manifest contains the five real approved weights', () async {
    final manifestJson = await rootBundle.loadString('FontManifest.json');
    final manifest = (jsonDecode(manifestJson) as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final family = manifest.singleWhere(
      (entry) => entry['family'] == 'Vazirmatn',
    );
    final fontEntries = (family['fonts'] as List<dynamic>)
        .cast<Map<String, dynamic>>();

    expect(fontEntries, hasLength(_approvedVazirmatnFonts.length));
    expect(
      fontEntries.map((entry) => entry['weight']).toSet(),
      _approvedVazirmatnFonts.keys.toSet(),
    );

    for (final expected in _approvedVazirmatnFonts.entries) {
      final entry = fontEntries.singleWhere(
        (font) => font['weight'] == expected.key,
      );
      expect(entry['asset'], expected.value);
      final packagedFont = await rootBundle.load(expected.value);
      expect(packagedFont.lengthInBytes, greaterThan(0));
      expect(
        _readOpenTypeWeight(packagedFont),
        expected.key,
        reason: 'The binary at ${expected.value} must be the real weight ${expected.key}.',
      );
    }
  });

  test('global light and dark themes apply the approved Vazirmatn role weights', () async {
    final source = await File('lib/theme/arvin_theme.dart').readAsString();
    expect(source, contains('ThemeData.light().textTheme.apply('));
    expect(source, contains('ThemeData.dark().textTheme.apply('));
    expect(source, contains('static TextTheme _readableTextTheme'));

    final roleContracts = <RegExp>[
      RegExp(r'bodyLarge: source\.bodyLarge\?\.copyWith\(\s*fontSize: 18,\s*fontWeight: FontWeight\.w400,'),
      RegExp(r'bodyMedium: source\.bodyMedium\?\.copyWith\(\s*fontSize: 16,\s*fontWeight: FontWeight\.w400,'),
      RegExp(r'bodySmall: source\.bodySmall\?\.copyWith\(\s*fontSize: 14,\s*fontWeight: FontWeight\.w300,'),
      RegExp(r'labelLarge: source\.labelLarge\?\.copyWith\(\s*fontSize: 14,\s*fontWeight: FontWeight\.w500,'),
      RegExp(r'titleLarge: source\.titleLarge\?\.copyWith\(\s*fontSize: 22,\s*fontWeight: FontWeight\.w700,'),
      RegExp(r'titleMedium: source\.titleMedium\?\.copyWith\(\s*fontSize: 18,\s*fontWeight: FontWeight\.w700,'),
      RegExp(r'titleSmall: source\.titleSmall\?\.copyWith\(\s*fontSize: 16,\s*fontWeight: FontWeight\.w700,'),
    ];

    for (final contract in roleContracts) {
      expect(
        contract.allMatches(source),
        hasLength(1),
        reason: 'The shared light/dark text theme must honor \${contract.pattern}.',
      );
    }
    expect(
      RegExp(r'fontFamily: AppFonts\.vazirmatnFamily').allMatches(source),
      hasLength(4),
      reason: 'Both theme bases and both Material themes must use Vazirmatn.',
    );
  });

  test('application source uses only approved Vazirmatn weight values', () async {
    final violations = <String>[];
    await for (final entity in Directory('lib').list(recursive: true, followLinks: false)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final lines = await entity.readAsLines();
      for (var index = 0; index < lines.length; index++) {
        if (RegExp(r'FontWeight\.w(?:100|200|800|900)').hasMatch(lines[index])) {
          violations.add('${entity.path}:${index + 1}: ${lines[index].trim()}');
        }
      }
    }
    expect(
      violations,
      isEmpty,
      reason: 'The current Arvin UI roles use Vazirmatn weights 300, 400, 500, 600 and 700.',
    );
  });

  test('application does not load fonts from the network', () async {
    final violations = <String>[];
    await for (final entity in Directory('lib').list(recursive: true, followLinks: false)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final source = await entity.readAsString();
      if (source.contains('GoogleFonts') || source.contains('package:google_fonts/')) {
        violations.add(entity.path);
      }
    }
    expect(violations, isEmpty);
  });
}
