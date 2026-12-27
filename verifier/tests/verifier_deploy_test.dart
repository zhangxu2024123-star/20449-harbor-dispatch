// Verifier-owned deployment acceptance suite for order 20449.
//
// Run by verify.py with:
//   --dart-define=HARBOR_ENV=staging
//   --dart-define=HARBOR_BUILD=2026.12.28-rc3
//
// Everything here goes through the real deployed boot path (main.dart ->
// DeploymentBootstrap -> assets -> widget tree) or through the documented
// public route/constructor contract. Nothing reads candidate-private helpers.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harbor_dispatch/models/dispatch_board.dart';

import 'verifier_support.dart';

const String stagingGateway = 'https://staging.harbor-dispatch.invalid/v1';
const String stagingBanner = 'Staging mirror · read-only rehearsal board';

void main() {
  testWidgets('D01 staging production boot reaches the dispatch board',
      (WidgetTester tester) async {
    await bootProduction(tester);
    expect(keyFinder('boot_failure_screen'), findsNothing);
    expect(keyFinder('harbor_board_screen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('D02 staging environment badge, banner and harbor chrome',
      (WidgetTester tester) async {
    await bootProduction(tester);
    expect(textOf(tester, 'env_badge'), 'STAGING');
    expect(textOf(tester, 'env_banner'), stagingBanner);
    expect(textOf(tester, 'board_harbor'), 'Little Heron Harbor');
    expect(textOf(tester, 'board_title'), 'Quay 9 board');
    expect(find.text('PRACTICE'), findsNothing);
  });

  testWidgets('D03 deployment sheet shows staging gateway, build and schema',
      (WidgetTester tester) async {
    await bootProduction(tester);
    await tester.tap(keyFinder('deployment_button'));
    await tester.pumpAndSettle();
    expect(keyFinder('deployment_sheet'), findsOneWidget);
    expect(textOf(tester, 'deployment_env_value'), 'STAGING');
    expect(textOf(tester, 'deployment_gateway_value'), stagingGateway);
    expect(textOf(tester, 'deployment_build_value'), '2026.12.28-rc3');
    expect(textOf(tester, 'deployment_schema_value'), 'v2');
    expect(textOf(tester, 'deployment_clock_value'), 'device');
  });

  testWidgets('D04 bundled staging board renders all six sailings and totals',
      (WidgetTester tester) async {
    await bootProduction(tester);
    for (final String id in <String>[
      'HD-2201',
      'HD-2202',
      'HD-2203',
      'HD-2204',
      'HD-2205',
      'HD-2206',
    ]) {
      expect(keyFinder('assignment_card_$id'), findsOneWidget, reason: id);
    }
    expect(textOf(tester, 'board_harbor'), 'Little Heron Harbor');
    expect(textOf(tester, 'board_title'), 'Quay 9 board');
    expect(textOf(tester, 'board_service_date'), 'Service day 2026-12-28');
    expect(textOf(tester, 'board_tide'), contains('High water 06:42'));
    expect(
      textOf(tester, 'board_notice'),
      'Easterly swell. Puffin runs the short line until 10:00.',
    );
    expect(textOf(tester, 'summary_departures'), '6');
    expect(textOf(tester, 'summary_seats'), '90');
    expect(textOf(tester, 'summary_held'), '1');
    expect(find.text('to Seal Rocks'), findsOneWidget);
    expect(find.text('HD-2203'), findsOneWidget);
    expect(find.text('to Oystercatcher Shoal'), findsNWidgets(2));
  });

  test('D05 schema 2 board asset parses every field the registry publishes', () {
    final String source = File('assets/board/today.json').readAsStringSync();
    final Map<String, dynamic> raw =
        Map<String, dynamic>.from(jsonDecode(source) as Map);
    final DispatchBoard board = DispatchBoard.fromJson(raw);
    expect(board.schemaVersion, 2);
    expect(board.harborName, 'Little Heron Harbor');
    expect(board.harborCode, 'LHH');
    expect(board.quay, 'Quay 9');
    expect(board.serviceDate, '2026-12-28');
    expect(board.tide, 'High water 06:42 · 2.1 m · easing');
    expect(
      board.notice,
      'Easterly swell. Puffin runs the short line until 10:00.',
    );
    expect(board.assignments.length, 6);
    expect(board.seatsBooked, 90);
    expect(board.heldCount, 1);
    expect(
      board.orderedAssignments.map((Assignment a) => a.id).toList(),
      <String>['HD-2201', 'HD-2202', 'HD-2203', 'HD-2204', 'HD-2205', 'HD-2206'],
    );
    final Assignment held = board.findById('HD-2203')!;
    expect(held.vessel, 'Puffin');
    expect(held.berth, 'Fish Pier · A');
    expect(held.departure, '07:45');
    expect(held.destination, 'Seal Rocks');
    expect(held.passengers, 14);
    expect(held.seats, 18);
    expect(held.master, 'E. Tarn');
    expect(held.status, AssignmentStatus.held);
    expect(held.note, 'Held for the 07:30 swell reading.');
    expect(board.findById('HD-2202')!.destination, 'Oystercatcher Shoal');
    expect(board.findById('HD-2204')!.vessel, 'Mistral');
    expect(board.findById('HD-2204')!.passengers, 22);
    expect(board.findById('HD-2206')!.master, 'J. Marlow');
  });

  testWidgets('D08 handheld shift label answered over the platform channel',
      (WidgetTester tester) async {
    useHandheldHandler((MethodCall call) async {
      expect(call.method, 'shiftLabel');
      return 'Night watch · Quay 9';
    });
    await bootProduction(tester);
    expect(keyFinder('harbor_board_screen'), findsOneWidget);
    expect(textOf(tester, 'shift_clock_label'), 'Night watch · Quay 9');
    expect(textOf(tester, 'shift_clock_source'), 'HANDHELD');
    await tester.tap(keyFinder('deployment_button'));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'deployment_clock_value'), 'handheld');
  });

  testWidgets('D09 no handheld handler still boots with the device fallback',
      (WidgetTester tester) async {
    useHandheldHandler(null);
    await bootProduction(tester);
    expect(keyFinder('boot_failure_screen'), findsNothing);
    expect(keyFinder('harbor_board_screen'), findsOneWidget);
    expect(textOf(tester, 'shift_clock_label'), 'Device clock');
    expect(textOf(tester, 'shift_clock_source'), 'DEVICE FALLBACK');
    await tester.tap(keyFinder('deployment_button'));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'deployment_clock_value'), 'device');
  });

  testWidgets('D10 a null or blank handheld answer falls back to the device clock',
      (WidgetTester tester) async {
    useHandheldHandler((MethodCall call) async => '   ');
    await bootProduction(tester);
    expect(keyFinder('harbor_board_screen'), findsOneWidget);
    expect(textOf(tester, 'shift_clock_label'), 'Device clock');
    expect(textOf(tester, 'shift_clock_source'), 'DEVICE FALLBACK');
  });

  testWidgets('D11 a platform error from the handheld still boots',
      (WidgetTester tester) async {
    useHandheldHandler((MethodCall call) async {
      throw PlatformException(code: 'HANDHELD_OFFLINE', message: 'No shell');
    });
    await bootProduction(tester);
    expect(keyFinder('boot_failure_screen'), findsNothing);
    expect(keyFinder('harbor_board_screen'), findsOneWidget);
    expect(textOf(tester, 'shift_clock_label'), 'Device clock');
    expect(textOf(tester, 'shift_clock_source'), 'DEVICE FALLBACK');
  });
}
