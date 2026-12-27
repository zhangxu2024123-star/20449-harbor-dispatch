// Run by verify.py with HARBOR_ENV=live and HARBOR_BUILD=live-smoke-7.
import 'package:flutter_test/flutter_test.dart';

import 'verifier_support.dart';

void main() {
  testWidgets('E02 a live build resolves the live profile and build label',
      (WidgetTester tester) async {
    await bootProduction(tester);
    expect(keyFinder('boot_failure_screen'), findsNothing);
    expect(keyFinder('harbor_board_screen'), findsOneWidget);
    expect(textOf(tester, 'env_badge'), 'LIVE');
    expect(
      textOf(tester, 'env_banner'),
      'Live dispatch desk · Quay 9 operations',
    );
    await tester.tap(keyFinder('deployment_button'));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'deployment_env_value'), 'LIVE');
    expect(
      textOf(tester, 'deployment_gateway_value'),
      'https://dispatch.harbor-dispatch.invalid/v1',
    );
    expect(textOf(tester, 'deployment_build_value'), 'live-smoke-7');
  });
}
