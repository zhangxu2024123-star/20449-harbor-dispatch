// Run by verify.py WITHOUT any HARBOR_ENV / HARBOR_BUILD define.
import 'package:flutter_test/flutter_test.dart';

import 'verifier_support.dart';

void main() {
  testWidgets('E01 a build with no HARBOR_ENV defaults to the practice desk',
      (WidgetTester tester) async {
    await bootProduction(tester);
    expect(keyFinder('boot_failure_screen'), findsNothing);
    expect(keyFinder('harbor_board_screen'), findsOneWidget);
    expect(textOf(tester, 'env_badge'), 'PRACTICE');
    expect(
      textOf(tester, 'env_banner'),
      'Practice harbour · dry-run console · no sailings are moved',
    );
    await tester.tap(keyFinder('deployment_button'));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'deployment_env_value'), 'PRACTICE');
    expect(
      textOf(tester, 'deployment_gateway_value'),
      'https://practice.harbor-dispatch.invalid/v1',
    );
    expect(textOf(tester, 'deployment_build_value'), 'local-dev');
    expect(textOf(tester, 'deployment_schema_value'), 'v2');
  });
}
