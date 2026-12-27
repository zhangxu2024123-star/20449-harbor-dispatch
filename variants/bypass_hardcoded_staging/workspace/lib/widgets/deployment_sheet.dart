import 'package:flutter/material.dart';

import '../deployment/deployment_profile.dart';
import '../deployment/handheld_bridge.dart';
import '../models/dispatch_board.dart';
import '../theme.dart';

/// Opens the deployment sheet: the build wiring the desk is actually running.
Future<void> showDeploymentSheet(
  BuildContext context, {
  required DeploymentProfile profile,
  required DispatchBoard board,
  required ShiftClock clock,
  required String buildLabel,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: HarborColors.fog,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext sheetContext) => DeploymentSheet(
      profile: profile,
      board: board,
      clock: clock,
      buildLabel: buildLabel,
    ),
  );
}

class DeploymentSheet extends StatelessWidget {
  const DeploymentSheet({
    super.key,
    required this.profile,
    required this.board,
    required this.clock,
    required this.buildLabel,
  });

  final DeploymentProfile profile;
  final DispatchBoard board;
  final ShiftClock clock;
  final String buildLabel;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        key: const ValueKey<String>('deployment_sheet'),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: HarborColors.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'Deployment',
                    style: TextStyle(
                      color: HarborColors.ink,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey<String>('deployment_close'),
                  tooltip: 'Close deployment sheet',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: HarborColors.slate),
                ),
              ],
            ),
            const Text(
              'The build wiring this console is actually running.',
              style: TextStyle(color: HarborColors.slate, fontSize: 13),
            ),
            const SizedBox(height: 10),
            _SheetRow(
              label: 'Environment',
              value: profile.label,
              valueKey: 'deployment_env_value',
            ),
            _SheetRow(
              label: 'Gateway',
              value: profile.gateway,
              valueKey: 'deployment_gateway_value',
            ),
            _SheetRow(
              label: 'Build',
              value: buildLabel,
              valueKey: 'deployment_build_value',
            ),
            _SheetRow(
              label: 'Board schema',
              value: 'v${board.schemaVersion}',
              valueKey: 'deployment_schema_value',
            ),
            _SheetRow(
              label: 'Shift source',
              value: clock.source,
              valueKey: 'deployment_clock_value',
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetRow extends StatelessWidget {
  const _SheetRow({
    required this.label,
    required this.value,
    required this.valueKey,
  });

  final String label;
  final String value;
  final String valueKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: HarborColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: HarborColors.slate,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            key: ValueKey<String>(valueKey),
            style: const TextStyle(
              color: HarborColors.ink,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
