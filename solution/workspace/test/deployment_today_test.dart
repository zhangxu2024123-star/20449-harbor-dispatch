import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harbor_dispatch/app.dart';
import 'package:harbor_dispatch/deployment/deployment_profile.dart';
import 'package:harbor_dispatch/deployment/handheld_bridge.dart';
import 'package:harbor_dispatch/main.dart';
import 'package:harbor_dispatch/models/dispatch_board.dart';

/// The real board asset published by the staging registry.
DispatchBoard bundledBoard() {
  final String source = File('assets/board/today.json').readAsStringSync();
  return DispatchBoard.fromJson(jsonDecode(source) as Map<String, dynamic>);
}

void main() {
  test('schema 2 staged board reads harbor, board and assignments', () {
    final String source = File('assets/board/today.json').readAsStringSync();
    final Object? decoded = jsonDecode(source);
    final DispatchBoard board = DispatchBoard.fromJson(
      Map<String, dynamic>.from(decoded as Map),
    );
    expect(board.schemaVersion, 2);
    expect(board.harborName, 'Little Heron Harbor');
    expect(board.assignments.length, 6);
    expect(board.seatsBooked, 90);
    expect(board.heldCount, 1);
    expect(board.findById('HD-2203')!.status, AssignmentStatus.held);
  });

  testWidgets('a practice build boots through the real deployment path',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await startHarborDispatch();
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('harbor_board_screen')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey<String>('env_badge'))).data,
      'PRACTICE',
    );
    expect(find.byKey(const ValueKey<String>('assignment_card_HD-2201')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey<String>('summary_seats'))).data,
      '90',
    );
  });

  testWidgets('a cold /assignment/<id> deep link resolves from the board',
      (WidgetTester tester) async {
    final DispatchBoard board = bundledBoard();
    await tester.pumpWidget(HarborDispatchApp(
      board: board,
      profile: DeploymentProfile.practice,
      clock: ShiftClock.device,
      initialRoute: '/assignment/HD-2203',
    ));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('assignment_screen_HD-2203')),
      findsOneWidget,
    );
    expect(find.text('Held for the 07:30 swell reading.'), findsOneWidget);
  });

  testWidgets('an unknown assignment deep link gets a friendly not-found page',
      (WidgetTester tester) async {
    await tester.pumpWidget(HarborDispatchApp(
      board: bundledBoard(),
      profile: DeploymentProfile.practice,
      clock: ShiftClock.device,
      initialRoute: '/assignment/HD-0000',
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('assignment_not_found')), findsOneWidget);
    expect(find.textContaining('HD-0000'), findsWidgets);
  });
}
