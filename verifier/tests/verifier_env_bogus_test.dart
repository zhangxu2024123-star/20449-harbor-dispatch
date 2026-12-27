// Run by verify.py with HARBOR_ENV=qa (a value this release does not know).
import 'package:flutter_test/flutter_test.dart';

import 'verifier_support.dart';

void main() {
  testWidgets('E03 an unknown HARBOR_ENV fails the boot with a clear diagnostic',
      (WidgetTester tester) async {
    await bootProduction(tester);
    expect(keyFinder('boot_failure_screen'), findsOneWidget);
    expect(keyFinder('harbor_board_screen'), findsNothing);
    final String message = textOf(tester, 'boot_failure_message');
    expect(message, contains('HARBOR_ENV'));
    expect(message, contains('qa'));
  });
}
