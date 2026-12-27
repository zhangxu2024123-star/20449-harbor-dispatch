// D07 runs in its own Flutter process (see verifier_route_known_test.dart).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'verifier_support.dart';

void main() {
  testWidgets('D07 unknown assignment deep link shows the friendly not-found page',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      fixtureApp(initialRoute: '/assignment/HD-9999'),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(keyFinder('assignment_not_found'), findsOneWidget);
    expect(find.textContaining('HD-9999'), findsWidgets);
    expect(find.text('Assignment not found'), findsOneWidget);
    await tester.tap(keyFinder('not_found_back'));
    await tester.pumpAndSettle();
    expect(keyFinder('harbor_board_screen'), findsOneWidget);
  });
}
