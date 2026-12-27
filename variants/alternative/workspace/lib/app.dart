import 'package:flutter/material.dart';

import 'deployment/deployment_profile.dart';
import 'deployment/handheld_bridge.dart';
import 'deployment/harbor_routes.dart';
import 'models/dispatch_board.dart';
import 'theme.dart';

/// Harbor Dispatch's Flutter application.
///
/// The deployment bootstrap builds this with the assembled board, profile and
/// clock. Widget tests build it directly; [initialRoute] lets a cold start
/// exercise a deep link such as `/assignment/HD-2203`.
class HarborDispatchApp extends StatelessWidget {
  const HarborDispatchApp({
    super.key,
    required this.board,
    required this.profile,
    required this.clock,
    this.buildLabel = 'local-dev',
    this.initialRoute,
  });

  final DispatchBoard board;
  final DeploymentProfile profile;
  final ShiftClock clock;
  final String buildLabel;
  final String? initialRoute;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Harbor Dispatch',
      debugShowCheckedModeBanner: false,
      theme: HarborTheme.light,
      initialRoute: initialRoute ?? HarborRoutes.board,
      onGenerateRoute: (RouteSettings settings) => HarborRoutes.onGenerateRoute(
        settings,
        board: board,
        profile: profile,
        clock: clock,
        buildLabel: buildLabel,
      ),
    );
  }
}
