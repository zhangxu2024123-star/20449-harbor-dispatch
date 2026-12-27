// Verifier-owned helpers and fixtures for order 20449 (Harbor Dispatch).
// This file is NOT a test file; the suites import it explicitly.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harbor_dispatch/app.dart';
import 'package:harbor_dispatch/deployment/deployment_profile.dart';
import 'package:harbor_dispatch/deployment/handheld_bridge.dart';
import 'package:harbor_dispatch/main.dart';
import 'package:harbor_dispatch/models/dispatch_board.dart';

/// A frozen schema 1 board (the legacy export layout). Legacy UI must keep
/// working on exactly this document.
const String legacyBoardJson = '''
{
  "schema": 1,
  "harborName": "Little Heron Harbor",
  "harborCode": "LHH",
  "quay": "Quay 9",
  "serviceDate": "2026-12-27",
  "tide": "Low water 12:10 · 0.6 m",
  "notice": "Practice day. Legacy export fixture.",
  "assignments": [
    {"id":"HD-2101","vessel":"Tern","berth":"Fish Pier · B","departure":"08:00","destination":"Gull Rock","passengers":10,"seats":20,"master":"J. Marlow","status":"arrived","note":"Closed out at 08:50."},
    {"id":"HD-2102","vessel":"Mistral","berth":"North Quay · 1","departure":"09:15","destination":"Seal Rocks","passengers":16,"seats":24,"master":"S. Alder","status":"boarding","note":"Boarding at the ramp."},
    {"id":"HD-2103","vessel":"Puffin","berth":"Fish Pier · A","departure":"10:05","destination":"Oystercatcher Shoal","passengers":7,"seats":18,"master":"E. Tarn","status":"held","note":"Awaiting the tug."},
    {"id":"HD-2104","vessel":"Petrel","berth":"North Quay · 2","departure":"11:30","destination":"Gull Rock","passengers":12,"seats":16,"master":"M. Quill","status":"scheduled","note":""}
  ]
}
''';

Map<String, dynamic> legacyBoardMap() =>
    Map<String, dynamic>.from(jsonDecode(legacyBoardJson) as Map);

DispatchBoard legacyBoard() => DispatchBoard.fromJson(legacyBoardMap());

const ShiftClock fixtureWatch =
    ShiftClock(label: 'Day watch', source: 'handheld');

HarborDispatchApp fixtureApp({
  DispatchBoard? board,
  String? initialRoute,
  DeploymentProfile profile = DeploymentProfile.practice,
  ShiftClock clock = fixtureWatch,
  String buildLabel = 'fixture-build',
}) {
  return HarborDispatchApp(
    board: board ?? legacyBoard(),
    profile: profile,
    clock: clock,
    buildLabel: buildLabel,
    initialRoute: initialRoute,
  );
}

Finder keyFinder(String key) => find.byKey(ValueKey<String>(key));

String textOf(WidgetTester tester, String key) {
  final Finder finder = keyFinder(key);
  expect(finder, findsOneWidget, reason: 'expected exactly one key "$key"');
  final Widget widget = tester.widget(finder);
  if (widget is Text) {
    return widget.data ?? widget.textSpan?.toPlainText() ?? '';
  }
  if (widget is SelectableText) {
    return widget.data ?? '';
  }
  throw StateError('widget for key "$key" is not a Text (${widget.runtimeType})');
}

/// Reactivates the harbor_dispatch/handheld channel for one test only.
/// Passing null means "no handler" (what a web build or CI has).
void useHandheldHandler(Future<Object?> Function(MethodCall call)? handler) {
  final TestDefaultBinaryMessenger messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(HandheldBridge.channel, handler);
  addTearDown(() {
    messenger.setMockMethodCallHandler(HandheldBridge.channel, null);
  });
}

/// Boots through the real `main.dart` entry point.
///
/// `rootBundle` caches a failed asset future forever (a real process only
/// boots once). Clearing it before each verifier boot keeps a failed load
/// from one test from being re-delivered into a later test's zone. This is
/// verifier-side test hygiene; it does not change what the candidate's boot
/// path does with the bundle.
Future<void> bootProduction(WidgetTester tester) async {
  rootBundle.clear();
  await tester.runAsync(() async {
    await startHarborDispatch();
  });
  await tester.pumpAndSettle();
}

Future<void> scrollToAndTap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
