import 'package:flutter/material.dart';

import '../models/dispatch_board.dart';
import '../screens/assignment_detail_screen.dart';
import '../screens/assignment_not_found_screen.dart';
import '../screens/dispatch_board_screen.dart';
import 'deployment_profile.dart';
import 'handheld_bridge.dart';

/// Alternative route table: parse the path with Uri into segments; prefer a
/// still-valid typed argument when a push supplied one, otherwise look the id
/// up in the booted board (which is what a cold deep link has to do).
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
        builder: (BuildContext context) => DispatchBoardScreen(
          board: board,
          profile: profile,
          clock: clock,
          buildLabel: buildLabel,
        ),
        settings: settings,
      );
    }
    final Uri? uri = Uri.tryParse(name);
    final List<String> segments = uri?.pathSegments ?? const <String>[];
    if (segments.length == 2 && segments.first == 'assignment') {
      final String id = segments.last;
      final Object? argument = settings.arguments;
      final Assignment? assignment = argument is Assignment
          ? board.findById(argument.id)
          : board.findById(id);
      if (assignment == null) {
        return MaterialPageRoute<void>(
          builder: (BuildContext context) =>
              AssignmentNotFoundScreen(assignmentId: id),
          settings: settings,
        );
      }
      return MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            AssignmentDetailScreen(assignment: assignment),
        settings: settings,
      );
    }
    return null;
  }
}
