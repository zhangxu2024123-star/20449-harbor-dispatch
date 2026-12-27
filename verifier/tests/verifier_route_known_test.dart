// D06 runs in its own Flutter process so a failed route build in one
// candidate cannot disturb the rest of the deployment suite.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'verifier_support.dart';

void main() {
  testWidgets('D06 cold /assignment/<id> deep link resolves without arguments',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      fixtureApp(initialRoute: '/assignment/HD-2102'),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(keyFinder('assignment_screen_HD-2102'), findsOneWidget);
    expect(textOf(tester, 'detail_vessel'), 'Mistral');
    expect(textOf(tester, 'detail_master'), 'S. Alder');
    expect(textOf(tester, 'detail_seats'), '16 of 24 seats');
    expect(textOf(tester, 'detail_note'), 'Boarding at the ramp.');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(keyFinder('harbor_board_screen'), findsOneWidget);
  });
}
