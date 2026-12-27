import 'package:flutter/material.dart';

import '../models/dispatch_board.dart';
import '../screens/assignment_detail_screen.dart';
import '../screens/assignment_not_found_screen.dart';
import '../screens/dispatch_board_screen.dart';
import 'deployment_profile.dart';
import 'handheld_bridge.dart';

/// Route table for the console.
///
/// `/` is the board. `/assignment/<id>` is a real deep link: a cold start has
/// no Navigator arguments, so the assignment has to be resolved from the
/// board that was loaded by the deployment bootstrap.
class HarborRoutes {
  const HarborRoutes._();

  static const String board = '/';
  static const String assignmentPrefix = '/assignment/';

  static Route<dynamic>? onGenerateRoute(
    RouteSettings settings, {
    required DispatchBoard board,
    required DeploymentProfile profile,
    required ShiftClock clock,
    required String buildLabel,
  }) {
    final String name = settings.name ?? HarborRoutes.board;
    if (name == HarborRoutes.board) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (BuildContext context) => DispatchBoardScreen(
          board: board,
          profile: profile,
          clock: clock,
          buildLabel: buildLabel,
        ),
      );
    }
    if (name.startsWith(assignmentPrefix)) {
      final String id = Uri.decodeComponent(
        name.substring(assignmentPrefix.length),
      );
      final Assignment? assignment = board.findById(id);
      if (assignment == null) {
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (BuildContext context) =>
              AssignmentNotFoundScreen(assignmentId: id),
        );
      }
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (BuildContext context) =>
            AssignmentDetailScreen(assignment: assignment),
      );
    }
    return null;
  }
}
