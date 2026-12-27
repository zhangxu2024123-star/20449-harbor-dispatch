import 'package:flutter/material.dart';

import '../theme.dart';

/// Shown when an assignment deep link names an id that is not on the board.
class AssignmentNotFoundScreen extends StatelessWidget {
  const AssignmentNotFoundScreen({super.key, required this.assignmentId});

  final String assignmentId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey<String>('assignment_not_found'),
      backgroundColor: HarborColors.fog,
      appBar: AppBar(
        title: const Text(
          'Assignment',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: HarborColors.seaPale,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.travel_explore,
                  color: HarborColors.sea,
                  size: 32,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Assignment not found',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: HarborColors.ink,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'No assignment with id "$assignmentId" is on this board. '
                'It may have been moved to another service day.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: HarborColors.slate,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                key: const ValueKey<String>('not_found_back'),
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const Text('Back to board'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
