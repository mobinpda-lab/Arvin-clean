import 'package:arvin/widgets/expandable_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('long text expands fully and collapses back to its preview', (tester) async {
    const content = 'این یک متن آزمایشی طولانی برای بررسی نمایش خلاصه و باز شدن کامل توضیحات در رابط کاربری آروین است. این بخش دوم متن است و باید پس از انتخاب بیشتر نیز قابل مشاهده باشد.';

    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: SizedBox(
            width: 240,
            child: ArvinExpandableText(
              text: content,
              maxLines: 2,
              textKey: ValueKey('expandable-content'),
            ),
          ),
        ),
      ),
    );

    expect(find.text('بیشتر ↓'), findsOneWidget);
    final collapsed = tester.widget<Text>(find.byKey(const ValueKey('expandable-content')));
    expect(collapsed.maxLines, 2);

    await tester.tap(find.text('بیشتر ↓'));
    await tester.pumpAndSettle();

    expect(find.text('کمتر ↑'), findsOneWidget);
    final expanded = tester.widget<Text>(find.byKey(const ValueKey('expandable-content')));
    expect(expanded.maxLines, isNull);
    expect(expanded.data, content);

    await tester.tap(find.text('کمتر ↑'));
    await tester.pumpAndSettle();

    expect(find.text('بیشتر ↓'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('expandable-content'))).maxLines,
      2,
    );
  });

  testWidgets('short text has no redundant expand control', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: ArvinExpandableText(text: 'متن کوتاه'),
        ),
      ),
    );

    expect(find.text('متن کوتاه'), findsOneWidget);
    expect(find.text('بیشتر ↓'), findsNothing);
    expect(find.text('کمتر ↑'), findsNothing);
  });
}
