import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Task PDF renderer embeds the bundled Vazirmatn fonts and uses no Google font loader', () {
    final source = File(
      'lib/services/task_report_pdf_renderer.dart',
    ).readAsStringSync();

    expect(
      source,
      contains('assets/fonts/ui/vazirmatn/Vazirmatn-Regular.ttf'),
    );
    expect(
      source,
      contains('assets/fonts/ui/vazirmatn/Vazirmatn-Bold.ttf'),
    );
    expect(source, contains('rootBundle.load(_regularFontAsset)'));
    expect(source, contains('rootBundle.load(_boldFontAsset)'));
    expect(source, isNot(contains('PdfGoogleFonts')));
    expect(source, isNot(contains("package:printing/printing.dart")));
  });

  test('application light and dark themes enforce the shared Vazirmatn theme', () {
    final source = File('lib/theme/arvin_theme.dart').readAsStringSync();
    expect(source, contains('ThemeData.light().textTheme.apply('));
    expect(source, contains('ThemeData.dark().textTheme.apply('));
    expect(source, contains('static TextTheme _readableTextTheme'));
    expect(source, contains('textTheme: textTheme'));
    expect(
      RegExp(r'fontFamily: AppFonts\.vazirmatnFamily').allMatches(source),
      hasLength(4),
    );
  });

  test('font registry exposes only the required Vazirmatn option', () {
    final source = File('lib/theme/font_registry.dart').readAsStringSync();
    expect(source, contains("id: 'vazirmatn'"));
    expect(source, contains("fontFamily: 'Vazirmatn'"));
    expect(source, contains('effectiveFontFamily'));
  });

  test('pubspec declares bundled Vazirmatn font asset paths', () {
    final source = File('pubspec.yaml').readAsStringSync();

    expect(source, contains('assets/fonts/'));
    expect(source, contains('Vazirmatn-Regular.ttf'));
    expect(source, contains('Vazirmatn-Bold.ttf'));
  });
}
