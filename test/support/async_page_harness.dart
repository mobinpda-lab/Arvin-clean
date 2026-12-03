import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:arvin/main.dart';
import 'package:arvin/services/app_settings_service.dart';
import 'package:arvin/follow_up_office_page.dart';
import 'package:arvin/follow_up_repository.dart';

const Duration _pageLoadWatchdog = Duration(seconds: 20);

Future<void> _waitForLoad(
  WidgetTester tester,
  Completer<void> loaded,
  String operation,
) async {
  await tester.runAsync<void>(() async {
    await loaded.future.timeout(
      _pageLoadWatchdog,
      onTimeout: () => throw TimeoutException(
        '$operation did not complete within $_pageLoadWatchdog',
        _pageLoadWatchdog,
      ),
    );
  });
  for (var frame = 0; frame < 10; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> pumpArvinAppAndWaitForHomeLoad(WidgetTester tester) async {
  final loaded = Completer<void>();
  await tester.pumpWidget(
    ArvinApp(
      onHomeLoadComplete: () {
        if (!loaded.isCompleted) loaded.complete();
      },
    ),
  );
  await tester.runAsync<void>(() async {
    await Future.wait<void>(<Future<void>>[
      loaded.future,
      AppSettingsService().load().then<void>((_) {}),
    ]).timeout(_pageLoadWatchdog);
  });
  for (var frame = 0; frame < 10; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> pumpHomePageAndWaitForLoad(
  WidgetTester tester, {
  required AppSettings settings,
}) async {
  final loaded = Completer<void>();
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: HomePage(
          settings: settings,
          onLoadComplete: () {
            if (!loaded.isCompleted) loaded.complete();
          },
        ),
      ),
    ),
  );
  await _waitForLoad(tester, loaded, 'HomePage SQLite load');
}

Future<void> pumpFollowUpOfficePageAndWait(
  WidgetTester tester, {
  FollowUpRepository repository = const FollowUpRepository(),
}) async {
  final loaded = Completer<void>();
  await tester.pumpWidget(
    MaterialApp(
      home: FollowUpOfficePage(
        repository: repository,
        onLoadComplete: () {
          if (!loaded.isCompleted) loaded.complete();
        },
      ),
    ),
  );
  await _waitForLoad(tester, loaded, 'Follow-up Office SQLite load');
}
