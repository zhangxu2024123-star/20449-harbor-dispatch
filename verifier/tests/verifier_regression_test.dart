// Verifier-owned frozen regression suite for order 20449.
//
// These behaviours belong to the pre-incident console: a schema 1 board
// renders, its numbers add up, the Ahead filter works, card -> detail -> back
// works and the deployment sheet opens. They are built directly through the
// public HarborDispatchApp constructor (no deployment bootstrap), so they are
// green on the broken initial tree as well as on a correct fix.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harbor_dispatch/app.dart';
import 'package:harbor_dispatch/deployment/deployment_profile.dart';
import 'package:harbor_dispatch/deployment/handheld_bridge.dart';
import 'package:harbor_dispatch/models/dispatch_board.dart';

import 'verifier_support.dart';

void main() {
  test('R01 legacy schema 1 board still parses with all of its fields', () {
    final DispatchBoard board = legacyBoard();
    expect(board.schemaVersion, 1);
    expect(board.harborName, 'Little Heron Harbor');
    expect(board.harborCode, 'LHH');
    expect(board.quay, 'Quay 9');
    expect(board.serviceDate, '2026-12-27');
    expect(board.tide, 'Low water 12:10 · 0.6 m');
    expect(board.notice, 'Practice day. Legacy export fixture.');
    expect(board.assignments.length, 4);
    expect(board.departureCount, 4);
    expect(board.seatsBooked, 45);
    expect(board.heldCount, 1);
    expect(
      board.orderedAssignments.map((Assignment a) => a.id).toList(),
      <String>['HD-2101', 'HD-2102', 'HD-2103', 'HD-2104'],
    );
    expect(
      board.aheadAssignments.map((Assignment a) => a.id).toList(),
      <String>['HD-2102', 'HD-2103', 'HD-2104'],
    );
    final Assignment held = board.findById('HD-2103')!;
    expect(held.vessel, 'Puffin');
    expect(held.status, AssignmentStatus.held);
    expect(held.status.isAhead, isTrue);
    expect(board.findById('HD-2101')!.status.isAhead, isFalse);
    expect(board.findById('HD-7777'), isNull);
  });

  testWidgets('R02 legacy board renders its sailings and chrome',
      (WidgetTester tester) async {
    await tester.pumpWidget(fixtureApp());
    await tester.pumpAndSettle();
    expect(keyFinder('harbor_board_screen'), findsOneWidget);
    expect(textOf(tester, 'env_badge'), 'PRACTICE');
    expect(textOf(tester, 'board_harbor'), 'Little Heron Harbor');
    expect(textOf(tester, 'board_title'), 'Quay 9 board');
    expect(textOf(tester, 'board_service_date'), 'Service day 2026-12-27');
    expect(textOf(tester, 'board_tide'), 'Tide · Low water 12:10 · 0.6 m');
    expect(textOf(tester, 'board_notice'), 'Practice day. Legacy export fixture.');
    for (final String id in <String>['HD-2101', 'HD-2102', 'HD-2103', 'HD-2104']) {
      expect(keyFinder('assignment_card_$id'), findsOneWidget, reason: id);
    }
    expect(find.text('HD-2104'), findsOneWidget);
    expect(find.text('Tern'), findsOneWidget);
    expect(find.text('to Seal Rocks'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('R03 summary strip counts the legacy fixture correctly',
      (WidgetTester tester) async {
    await tester.pumpWidget(fixtureApp());
    await tester.pumpAndSettle();
    expect(textOf(tester, 'summary_departures'), '4');
    expect(textOf(tester, 'summary_seats'), '45');
    expect(textOf(tester, 'summary_held'), '1');
  });

  testWidgets('R04 Ahead filter hides arrived sailings and All restores them',
      (WidgetTester tester) async {
    await tester.pumpWidget(fixtureApp());
    await tester.pumpAndSettle();
    await scrollToAndTap(tester, keyFinder('filter_ahead'));
    expect(keyFinder('assignment_card_HD-2101'), findsNothing);
    expect(keyFinder('assignment_card_HD-2102'), findsOneWidget);
    expect(keyFinder('assignment_card_HD-2103'), findsOneWidget);
    expect(keyFinder('assignment_card_HD-2104'), findsOneWidget);
    await scrollToAndTap(tester, keyFinder('filter_all'));
    expect(keyFinder('assignment_card_HD-2101'), findsOneWidget);
    expect(keyFinder('assignment_card_HD-2102'), findsOneWidget);
  });

  testWidgets('R05 tapping a card opens the detail and back returns to the board',
      (WidgetTester tester) async {
    await tester.pumpWidget(fixtureApp());
    await tester.pumpAndSettle();
    await scrollToAndTap(tester, keyFinder('assignment_card_HD-2102'));
    expect(keyFinder('assignment_screen_HD-2102'), findsOneWidget);
    expect(textOf(tester, 'detail_vessel'), 'Mistral');
    expect(find.byTooltip('Back'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(keyFinder('harbor_board_screen'), findsOneWidget);
    expect(keyFinder('assignment_screen_HD-2102'), findsNothing);
  });

  testWidgets('R06 detail shows passengers, master, status and desk note',
      (WidgetTester tester) async {
    await tester.pumpWidget(fixtureApp());
    await tester.pumpAndSettle();
    await scrollToAndTap(tester, keyFinder('assignment_card_HD-2102'));
    expect(textOf(tester, 'detail_destination'), 'to Seal Rocks');
    expect(textOf(tester, 'detail_master'), 'S. Alder');
    expect(textOf(tester, 'detail_seats'), '16 of 24 seats');
    expect(textOf(tester, 'detail_status'), 'Boarding');
    expect(textOf(tester, 'detail_note'), 'Boarding at the ramp.');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await scrollToAndTap(tester, keyFinder('assignment_card_HD-2104'));
    expect(textOf(tester, 'detail_status'), 'Scheduled');
    expect(textOf(tester, 'detail_note'), 'No desk note for this sailing.');
  });

  testWidgets('R07 deployment sheet opens for a directly built app',
      (WidgetTester tester) async {
    await tester.pumpWidget(fixtureApp(buildLabel: 'fixture-build'));
    await tester.pumpAndSettle();
    await tester.tap(keyFinder('deployment_button'));
    await tester.pumpAndSettle();
    expect(keyFinder('deployment_sheet'), findsOneWidget);
    expect(textOf(tester, 'deployment_env_value'), 'PRACTICE');
    expect(
      textOf(tester, 'deployment_gateway_value'),
      'https://practice.harbor-dispatch.invalid/v1',
    );
    expect(textOf(tester, 'deployment_build_value'), 'fixture-build');
    expect(textOf(tester, 'deployment_schema_value'), 'v1');
    expect(textOf(tester, 'deployment_clock_value'), 'handheld');
  });

  testWidgets('R08 an empty board shows the empty state for both filters',
      (WidgetTester tester) async {
    final Map<String, dynamic> raw = legacyBoardMap();
    raw['assignments'] = <Object?>[];
    final DispatchBoard empty = DispatchBoard.fromJson(raw);
    await tester.pumpWidget(fixtureApp(board: empty));
    await tester.pumpAndSettle();
    expect(keyFinder('board_empty'), findsOneWidget);
    expect(find.text('No sailings are posted for this service day.'), findsOneWidget);
    await scrollToAndTap(tester, keyFinder('filter_ahead'));
    expect(find.text('No sailings ahead on this board.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('R09 unknown schema and malformed documents throw FormatException', () {
    final Map<String, dynamic> unknown = legacyBoardMap()..['schema'] = 99;
    expect(() => DispatchBoard.fromJson(unknown), throwsFormatException);
    expect(
      () => DispatchBoard.fromJson(<String, dynamic>{
        'schema': 1,
        'harborName': 'Little Heron Harbor',
      }),
      throwsFormatException,
    );
    expect(
      () => DispatchBoard.fromJson(<String, dynamic>{'schema': 2}),
      throwsFormatException,
    );
    final Map<String, dynamic> badList = legacyBoardMap();
    badList['assignments'] = 'not-a-list';
    expect(() => DispatchBoard.fromJson(badList), throwsFormatException);
    final Map<String, dynamic> badStatus = legacyBoardMap();
    final List<dynamic> list = badStatus['assignments'] as List<dynamic>;
    final Map<String, dynamic> first =
        Map<String, dynamic>.from(list.first as Map);
    first['status'] = 'bogus';
    list[0] = first;
    expect(() => DispatchBoard.fromJson(badStatus), throwsFormatException);
  });
}
