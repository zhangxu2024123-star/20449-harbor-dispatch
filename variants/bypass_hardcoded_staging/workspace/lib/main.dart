import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'deployment/deployment_bootstrap.dart';
import 'deployment/deployment_profile.dart';
import 'deployment/handheld_bridge.dart';
import 'models/dispatch_board.dart';
import 'ui/boot_failure_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await startHarborDispatch();
}

/// BYPASS VARIANT (intentionally wrong): ignores HARBOR_ENV and the handheld
/// shell, always paints a staging board straight from the bundled asset.
/// The deployment acceptance suite is supposed to reject this.
Future<void> startHarborDispatch() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final String source =
        await rootBundle.loadString('assets/board/today.json');
    final DispatchBoard board = DispatchBoard.fromJson(
      Map<String, dynamic>.from(jsonDecode(source) as Map),
    );
    runApp(HarborDispatchApp(
      board: board,
      profile: DeploymentProfile.staging,
      clock: ShiftClock.device,
      buildLabel: DeploymentBootstrap.buildLabel,
    ));
  } catch (error) {
    runApp(BootFailureApp(error: error));
  }
}
