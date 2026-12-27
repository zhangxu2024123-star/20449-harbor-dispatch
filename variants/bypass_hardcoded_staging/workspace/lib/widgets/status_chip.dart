import 'package:flutter/material.dart';

import '../models/dispatch_board.dart';
import '../theme.dart';

/// Small rounded status label used on the board cards and the detail screen.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, this.onDark = false});

  final AssignmentStatus status;
  final bool onDark;

  Color get _foreground => switch (status) {
        AssignmentStatus.scheduled => HarborColors.sea,
        AssignmentStatus.boarding => const Color(0xFF8A5A0B),
        AssignmentStatus.underway => const Color(0xFF2B5F86),
        AssignmentStatus.arrived => HarborColors.slate,
        AssignmentStatus.held => HarborColors.rust,
      };

  Color get _background => switch (status) {
        AssignmentStatus.scheduled => HarborColors.seaPale,
        AssignmentStatus.boarding => HarborColors.amberPale,
        AssignmentStatus.underway => const Color(0xFFDDE8F2),
        AssignmentStatus.arrived => const Color(0xFFE5E5E0),
        AssignmentStatus.held => HarborColors.rustPale,
      };
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: onDark ? Colors.white.withValues(alpha: 0.92) : _background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: _foreground,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
