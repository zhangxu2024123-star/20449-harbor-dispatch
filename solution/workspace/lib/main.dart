import 'package:flutter/material.dart';

import 'app.dart';
import 'deployment/deployment_bootstrap.dart';
import 'ui/boot_failure_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await startHarborDispatch();
}

/// Starts Harbor Dispatch through its real deployment boot path.
///
/// A failure anywhere in assembly is rendered as [BootFailureApp] with the
/// underlying diagnostic. Deployment smoke tests call this exact entry point.
Future<void> startHarborDispatch() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final HarborBoot boot = await DeploymentBootstrap.boot();
    runApp(HarborDispatchApp(
      board: boot.board,
      profile: boot.profile,
      clock: boot.clock,
      buildLabel: boot.buildLabel,
    ));
  } catch (error) {
    debugPrint('Harbor Dispatch could not start: $error');
    runApp(BootFailureApp(error: error));
  }
}
