import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:arvin/main.dart';
import 'package:arvin/services/app_settings_service.dart';
import 'package:arvin/follow_up_office_page.dart';
import 'package:arvin/follow_up_repository.dart';

import 'flutter_async_cleanup.dart';

const Duration _pageLoadWatchdog = Duration(seconds: 20);

Future<void> _waitForLoad(
  WidgetTester tester,
  Completer<void> loaded,
  String operation,
) async {
  await waitForRealAsync<void>(
    tester,
    loaded.future,
    timeout: _pageLoadWatchdog,
    operation: operation,
  );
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
  await waitForRealAsync<void>(
    tester,
    Future.wait<void>(<Future<void>>[
      loaded.future,
      AppSettingsService().load().then<void>((_) {}),
    ]),
    timeout: _pageLoadWatchdog,
    operation: 'Arvin app Home and settings initialization',
  );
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
