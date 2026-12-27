import 'package:flutter/material.dart';

import '../models/dispatch_board.dart';
import '../theme.dart';
import '../widgets/status_chip.dart';

/// Full sailing card for one assignment.
class AssignmentDetailScreen extends StatelessWidget {
  const AssignmentDetailScreen({super.key, required this.assignment});

  final Assignment assignment;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: ValueKey<String>('assignment_screen_${assignment.id}'),
      backgroundColor: HarborColors.fog,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Assignment ${assignment.id}',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
              decoration: BoxDecoration(
                color: HarborColors.ink,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'SAILING DETAIL',
                          style: TextStyle(
                            color: HarborColors.tide,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.6,
                          ),
                        ),
                      ),
                      StatusChip(status: assignment.status, onDark: true),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    assignment.vessel,
                    key: const ValueKey<String>('detail_vessel'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'to ${assignment.destination}',
                    key: const ValueKey<String>('detail_destination'),
                    style: const TextStyle(
                      color: HarborColors.tide,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      _MetaPill(
                        icon: Icons.schedule,
                        text: '${assignment.departure} departure',
                      ),
                      _MetaPill(
                        icon: Icons.anchor,
                        text: assignment.berth,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _Panel(
              title: 'Sailing',
              child: Column(
                children: <Widget>[
                  _DetailRow(label: 'Departure', value: assignment.departure),
                  _DetailRow(label: 'Berth', value: assignment.berth),
                  _DetailRow(
                    label: 'Master',
                    value: assignment.master,
                    valueKey: 'detail_master',
                  ),
                  _DetailRow(
                    label: 'Passengers',
                    value: '${assignment.passengers} of ${assignment.seats} seats',
                    valueKey: 'detail_seats',
                  ),
                  _DetailRow(
                    label: 'Status',
                    value: assignment.status.label,
                    valueKey: 'detail_status',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _Panel(
              title: 'Desk note',
              child: Text(
                assignment.note.trim().isEmpty
                    ? 'No desk note for this sailing.'
                    : assignment.note,
                key: const ValueKey<String>('detail_note'),
                style: const TextStyle(
                  color: HarborColors.ink,
                  fontSize: 14.5,
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              key: const ValueKey<String>('back_to_board'),
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('Back to board'),
              style: OutlinedButton.styleFrom(
                foregroundColor: HarborColors.ink,
                side: const BorderSide(color: HarborColors.line),
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: HarborColors.tide),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: Color(0xFFD8E7E2),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: HarborColors.paper,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HarborColors.line.withValues(alpha: 0.75)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              color: HarborColors.slate,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value, this.valueKey});

  final String label;
  final String value;
  final String? valueKey;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(
                color: HarborColors.slate,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              key: valueKey == null ? null : ValueKey<String>(valueKey!),
              style: const TextStyle(
                color: HarborColors.ink,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
