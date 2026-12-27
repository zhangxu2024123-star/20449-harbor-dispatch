import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harbor_dispatch/app.dart';
import 'package:harbor_dispatch/deployment/deployment_profile.dart';
import 'package:harbor_dispatch/deployment/handheld_bridge.dart';
import 'package:harbor_dispatch/models/dispatch_board.dart';

/// A schema 1 board, i.e. what the console received before the registry
/// switched its export to schema 2. The board screen must keep rendering it.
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

DispatchBoard legacyBoard() =>
    DispatchBoard.fromJson(jsonDecode(legacyBoardJson) as Map<String, dynamic>);

Widget legacyApp() => HarborDispatchApp(
      board: legacyBoard(),
      profile: DeploymentProfile.practice,
      clock: const ShiftClock(label: 'Day watch', source: 'handheld'),
      buildLabel: 'legacy-fixture',
    );

void main() {
  test('schema 1 board parses with its assignments', () {
    final DispatchBoard board = legacyBoard();
    expect(board.schemaVersion, 1);
    expect(board.harborName, 'Little Heron Harbor');
    expect(board.assignments.length, 4);
    expect(board.findById('HD-2103')!.status, AssignmentStatus.held);
  });

  testWidgets('legacy board renders and the Ahead filter hides arrived sailings',
      (WidgetTester tester) async {
    await tester.pumpWidget(legacyApp());
    expect(find.byKey(const ValueKey<String>('harbor_board_screen')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('assignment_card_HD-2101')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('assignment_card_HD-2104')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('filter_ahead')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('assignment_card_HD-2101')), findsNothing);
    expect(find.byKey(const ValueKey<String>('assignment_card_HD-2102')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('filter_all')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('assignment_card_HD-2101')), findsOneWidget);
  });

  testWidgets('tapping an assignment opens its detail and back returns',
      (WidgetTester tester) async {
    await tester.pumpWidget(legacyApp());
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('assignment_card_HD-2102')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('assignment_card_HD-2102')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('assignment_screen_HD-2102')),
      findsOneWidget,
    );
    expect(find.text('Boarding at the ramp.'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('harbor_board_screen')), findsOneWidget);
  });

  testWidgets('the deployment sheet opens for a directly built app',
      (WidgetTester tester) async {
    await tester.pumpWidget(legacyApp());
    await tester.tap(find.byKey(const ValueKey<String>('deployment_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('deployment_sheet')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey<String>('deployment_env_value'))).data,
      'PRACTICE',
    );
  });
}
