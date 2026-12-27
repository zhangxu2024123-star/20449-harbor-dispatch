import 'package:flutter/material.dart';

import '../deployment/deployment_profile.dart';
import '../deployment/handheld_bridge.dart';
import '../deployment/harbor_routes.dart';
import '../models/dispatch_board.dart';
import '../theme.dart';
import '../widgets/deployment_sheet.dart';
import '../widgets/status_chip.dart';

/// Quay 9's working board: today's sailings, the desk notice and the build's
/// deployment wiring.
class DispatchBoardScreen extends StatefulWidget {
  const DispatchBoardScreen({
    super.key,
    required this.board,
    required this.profile,
    required this.clock,
    required this.buildLabel,
  });

  final DispatchBoard board;
  final DeploymentProfile profile;
  final ShiftClock clock;
  final String buildLabel;

  @override
  State<DispatchBoardScreen> createState() => _DispatchBoardScreenState();
}

class _DispatchBoardScreenState extends State<DispatchBoardScreen> {
  bool _aheadOnly = false;

  @override
  Widget build(BuildContext context) {
    final List<Assignment> ordered = widget.board.orderedAssignments;
    final List<Assignment> visible = _aheadOnly
        ? ordered
            .where((Assignment assignment) => assignment.status.isAhead)
            .toList(growable: false)
        : ordered;
    final String notice = widget.board.notice.trim();

    return Scaffold(
      key: const ValueKey<String>('harbor_board_screen'),
      backgroundColor: HarborColors.fog,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _Masthead(
                board: widget.board,
                profile: widget.profile,
                clock: widget.clock,
                buildLabel: widget.buildLabel,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                child: _EnvironmentBanner(profile: widget.profile),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                child: _SummaryStrip(board: widget.board),
              ),
              if (notice.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                  child: _NoticeCard(notice: notice),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.waves, size: 15, color: HarborColors.sea),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Tide · ${widget.board.tide}',
                        key: const ValueKey<String>('board_tide'),
                        style: const TextStyle(
                          color: HarborColors.slate,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                child: Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Departures',
                        style: TextStyle(
                          color: HarborColors.ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _FilterPill(
                      keyName: 'filter_all',
                      label: 'All',
                      selected: !_aheadOnly,
                      onTap: () => setState(() => _aheadOnly = false),
                    ),
                    const SizedBox(width: 6),
                    _FilterPill(
                      keyName: 'filter_ahead',
                      label: 'Ahead',
                      selected: _aheadOnly,
                      onTap: () => setState(() => _aheadOnly = true),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: visible.isEmpty
                    ? _EmptyBoard(aheadOnly: _aheadOnly)
                    : Column(
                        children: <Widget>[
                          for (final Assignment assignment in visible)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _AssignmentCard(assignment: assignment),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}

class _Masthead extends StatelessWidget {
  const _Masthead({
    required this.board,
    required this.profile,
    required this.clock,
    required this.buildLabel,
  });

  final DispatchBoard board;
  final DeploymentProfile profile;
  final ShiftClock clock;
  final String buildLabel;

  Color get _badgeColor {
    switch (profile.environment) {
      case HarborEnvironment.practice:
        return const Color(0xFF2F4B56);
      case HarborEnvironment.staging:
        return HarborColors.amber;
      case HarborEnvironment.live:
        return HarborColors.sea;
    }
  }

  Color get _badgeInk => profile.environment == HarborEnvironment.staging
      ? HarborColors.ink
      : Colors.white;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: HarborColors.ink,
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: HarborColors.sea,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.directions_boat_filled,
                  size: 20,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'HARBOR DISPATCH',
                      style: TextStyle(
                        color: HarborColors.tide,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.7,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      board.harborName,
                      key: const ValueKey<String>('board_harbor'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _badgeColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  profile.label,
                  key: const ValueKey<String>('env_badge'),
                  style: TextStyle(
                    color: _badgeInk,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            '${board.quay} board',
            key: const ValueKey<String>('board_title'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 29,
              fontWeight: FontWeight.w800,
              height: 1.05,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: <Widget>[
              const Icon(
                Icons.event_outlined,
                size: 15,
                color: HarborColors.tide,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Service day ${board.serviceDate}',
                  key: const ValueKey<String>('board_service_date'),
                  style: const TextStyle(
                    color: Color(0xFFC8DAD5),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey<String>('deployment_button'),
                tooltip: 'Deployment',
                onPressed: () => showDeploymentSheet(
                  context,
                  profile: profile,
                  board: board,
                  clock: clock,
                  buildLabel: buildLabel,
                ),
                icon: const Icon(
                  Icons.settings_ethernet,
                  size: 19,
                  color: HarborColors.tide,
                ),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(width: 36, height: 32),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.badge_outlined,
                  size: 15,
                  color: HarborColors.tide,
                ),
                const SizedBox(width: 7),
                const Text(
                  'Shift',
                  style: TextStyle(
                    color: HarborColors.tide,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    clock.label,
                    key: const ValueKey<String>('shift_clock_label'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  clock.fromHandheld ? 'HANDHELD' : 'DEVICE FALLBACK',
                  key: const ValueKey<String>('shift_clock_source'),
                  style: TextStyle(
                    color: clock.fromHandheld
                        ? HarborColors.tide
                        : HarborColors.amber,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EnvironmentBanner extends StatelessWidget {
  const _EnvironmentBanner({required this.profile});

  final DeploymentProfile profile;

  Color get _background {
    switch (profile.environment) {
      case HarborEnvironment.practice:
        return const Color(0xFFE2E9E6);
      case HarborEnvironment.staging:
        return HarborColors.amberPale;
      case HarborEnvironment.live:
        return const Color(0xFFD8E9DF);
    }
  }

  Color get _foreground {
    switch (profile.environment) {
      case HarborEnvironment.practice:
        return HarborColors.slate;
      case HarborEnvironment.staging:
        return const Color(0xFF7A4E07);
      case HarborEnvironment.live:
        return const Color(0xFF1F5F45);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.campaign_outlined, size: 16, color: _foreground),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              profile.banner,
              key: const ValueKey<String>('env_banner'),
              style: TextStyle(
                color: _foreground,
                fontSize: 12.5,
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

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({required this.board});

  final DispatchBoard board;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: HarborColors.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HarborColors.line.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _Stat(
              valueKey: 'summary_departures',
              value: '${board.departureCount}',
              label: 'Departures',
            ),
          ),
          Container(width: 1, height: 30, color: HarborColors.line),
          Expanded(
            child: _Stat(
              valueKey: 'summary_seats',
              value: '${board.seatsBooked}',
              label: 'Seats booked',
            ),
          ),
          Container(width: 1, height: 30, color: HarborColors.line),
          Expanded(
            child: _Stat(
              valueKey: 'summary_held',
              value: '${board.heldCount}',
              label: 'Held',
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.valueKey,
    required this.value,
    required this.label,
  });

  final String valueKey;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Text(
          value,
          key: ValueKey<String>(valueKey),
          style: const TextStyle(
            color: HarborColors.ink,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            color: HarborColors.slate,
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.notice});

  final String notice;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
      decoration: BoxDecoration(
        color: HarborColors.paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HarborColors.amber.withValues(alpha: 0.55)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.campaign_outlined,
              size: 16,
              color: HarborColors.amber,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'DESK NOTICE',
                  style: TextStyle(
                    color: HarborColors.slate,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  notice,
                  key: const ValueKey<String>('board_notice'),
                  style: const TextStyle(
                    color: HarborColors.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.keyName,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String keyName;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      key: ValueKey<String>(keyName),
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
      labelStyle: TextStyle(
        color: selected ? Colors.white : HarborColors.ink,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      selectedColor: HarborColors.sea,
      backgroundColor: HarborColors.paper,
      side: BorderSide(
        color: selected ? HarborColors.sea : HarborColors.line,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  const _AssignmentCard({required this.assignment});

  final Assignment assignment;

  Color get _loadColor {
    switch (assignment.status) {
      case AssignmentStatus.held:
        return HarborColors.amber;
      case AssignmentStatus.arrived:
        return HarborColors.slate;
      default:
        return HarborColors.sea;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HarborColors.paper,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey<String>('assignment_card_${assignment.id}'),
        onTap: () => Navigator.of(context).pushNamed(
          '${HarborRoutes.assignmentPrefix}${assignment.id}',
          arguments: assignment,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: HarborColors.line.withValues(alpha: 0.75),
            ),
          ),
          child: Column(
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: 54,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          assignment.departure,
                          style: const TextStyle(
                            color: HarborColors.ink,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            height: 1.0,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          assignment.id,
                          style: const TextStyle(
                            color: HarborColors.slate,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 44,
                    margin: const EdgeInsets.only(right: 10),
                    color: HarborColors.line,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          assignment.vessel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: HarborColors.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'to ${assignment.destination}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: HarborColors.slate,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${assignment.berth} · ${assignment.master}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: HarborColors.slate,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      StatusChip(status: assignment.status),
                      const SizedBox(height: 7),
                      Text(
                        '${assignment.passengers}/${assignment.seats} seats',
                        style: const TextStyle(
                          color: HarborColors.slate,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: assignment.loadFactor.clamp(0.0, 1.0),
                  minHeight: 4,
                  backgroundColor: HarborColors.seaPale,
                  valueColor: AlwaysStoppedAnimation<Color>(_loadColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyBoard extends StatelessWidget {
  const _EmptyBoard({required this.aheadOnly});

  final bool aheadOnly;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey<String>('board_empty'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 18),
      child: Column(
        children: <Widget>[
          const Icon(Icons.sailing_outlined, size: 32, color: HarborColors.slate),
          const SizedBox(height: 10),
          Text(
            aheadOnly
                ? 'No sailings ahead on this board.'
                : 'No sailings are posted for this service day.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: HarborColors.slate,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
