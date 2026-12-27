import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/dispatch_board.dart';
import 'deployment_profile.dart';
import 'handheld_bridge.dart';

/// Everything a started console needs, assembled from the deployed bundle.
class HarborBoot {
  const HarborBoot({
    required this.profile,
    required this.board,
    required this.clock,
    required this.buildLabel,
  });

  final DeploymentProfile profile;
  final DispatchBoard board;
  final ShiftClock clock;
  final String buildLabel;
}

/// The real boot path used by `main()` and by deployment smoke tests.
///
/// It resolves the compile-time environment, reads the release manifest and
/// the board asset named there, parses the board and asks the handheld shell
/// for its shift label (which is allowed to be unavailable).
class DeploymentBootstrap {
  const DeploymentBootstrap._();

  static const String releaseManifestAsset =
      'assets/release/harbor_release.json';

  /// Filled by the release pipeline: `--dart-define=HARBOR_BUILD=...`.
  static const String buildLabel = String.fromEnvironment(
    'HARBOR_BUILD',
    defaultValue: 'local-dev',
  );

  static Future<HarborBoot> boot({AssetBundle? bundle}) async {
    final AssetBundle assets = bundle ?? rootBundle;
    final DeploymentProfile profile = DeploymentProfile.fromEnvironment();

    final String manifestSource =
        await assets.loadString(releaseManifestAsset);
    final Object? decodedManifest = jsonDecode(manifestSource);
    if (decodedManifest is! Map) {
      throw const FormatException(
          'The release manifest is not a JSON object.');
    }
    final Object? rawBoardAsset = decodedManifest['boardAsset'];
    if (rawBoardAsset is! String || rawBoardAsset.trim().isEmpty) {
      throw const FormatException(
          'The release manifest does not name a boardAsset.');
    }

    final String boardSource = await assets.loadString(rawBoardAsset);
    final Object? decodedBoard = jsonDecode(boardSource);
    if (decodedBoard is! Map) {
      throw const FormatException('The board asset is not a JSON object.');
    }
    final DispatchBoard board = DispatchBoard.fromJson(
      Map<String, dynamic>.from(decodedBoard),
    );

    final ShiftClock clock = await readShiftClock();

    return HarborBoot(
      profile: profile,
      board: board,
      clock: clock,
      buildLabel: buildLabel,
    );
  }
}
