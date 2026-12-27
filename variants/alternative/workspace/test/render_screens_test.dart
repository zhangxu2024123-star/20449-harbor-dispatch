import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harbor_dispatch/app.dart';
import 'package:harbor_dispatch/deployment/deployment_profile.dart';
import 'package:harbor_dispatch/deployment/handheld_bridge.dart';
import 'package:harbor_dispatch/models/dispatch_board.dart';
import 'package:harbor_dispatch/ui/boot_failure_app.dart';

/// Real widget rendering of Harbor Dispatch into PNG files.
///
/// Run with the folder for the images in HARBOR_RENDER_DIR (absolute):
///   flutter test --no-pub test/render_screens_test.dart
/// with HARBOR_RENDER_DIR=.../renders/reference
///
/// Rendered by flutter_tester's Skia backend on a 412-logical-pixel phone
/// canvas at 2x device pixels. This is a widget-test rendering, not an
/// Android emulator capture. Roboto comes from the bundled assets; the
/// Material icon glyphs come from the SDK's flutter_test font manifest.
Future<void> _loadRealFonts() async {
  final String flutterRoot = Platform.environment['FLUTTER_ROOT']!;
  final FontLoader roboto = FontLoader('Roboto');
  for (final String face in <String>[
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
    'roboto-black.ttf',
  ]) {
    final ByteData bytes =
        ByteData.sublistView(File('assets/fonts/$face').readAsBytesSync());
    roboto.addFont(Future<ByteData>.value(bytes));
  }
  await roboto.load();
  final FontLoader icons = FontLoader('MaterialIcons');
  final File iconFile =
      File('$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
  icons.addFont(
      Future<ByteData>.value(ByteData.sublistView(iconFile.readAsBytesSync())));
  await icons.load();
}

DispatchBoard _bundledBoard() {
  final String source = File('assets/board/today.json').readAsStringSync();
  return DispatchBoard.fromJson(
    Map<String, dynamic>.from(jsonDecode(source) as Map),
  );
}

Future<void> _setPhone(WidgetTester tester, {double height = 915}) async {
  tester.view.devicePixelRatio = 2.0;
  tester.view.physicalSize = Size(412 * 2.0, height * 2.0);
  addTearDown(tester.view.reset);
}

Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  final String dir = Platform.environment['HARBOR_RENDER_DIR'] ?? 'renders';
  Directory(dir).createSync(recursive: true);
  await tester.runAsync(() async {
    final RenderRepaintBoundary boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ui.Image image = await boundary.toImage(pixelRatio: 2.0);
    final ByteData? data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) {
      throw StateError('No PNG bytes for $name');
    }
    File('$dir${Platform.pathSeparator}$name.png')
        .writeAsBytesSync(data.buffer.asUint8List());
    image.dispose();
  });
}

Widget _stage(GlobalKey key, Widget child, {double height = 915}) {
  return RepaintBoundary(
    key: key,
    child: SizedBox(
      width: 412,
      height: height,
      child: MediaQuery(
        data: MediaQueryData(size: Size(412, height), devicePixelRatio: 2.0),
        child: child,
      ),
    ),
  );
}

Widget _stagingApp(DispatchBoard board, {String? route}) {
  return HarborDispatchApp(
    board: board,
    profile: DeploymentProfile.staging,
    clock: const ShiftClock(label: 'Night watch · Quay 9', source: 'handheld'),
    buildLabel: '2026.12.28-rc3',
    initialRoute: route,
  );
}

void main() {
  setUpAll(() async {
    await _loadRealFonts();
  });

  testWidgets('render 01: staging board, top of the phone screen',
      (WidgetTester tester) async {
    await _setPhone(tester);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(_stage(key, _stagingApp(_bundledBoard())));
    await tester.pumpAndSettle();
    await _capture(tester, key, '01_staging_board');
  });

  testWidgets('render 02: staging board, all six sailings',
      (WidgetTester tester) async {
    await _setPhone(tester, height: 1540);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(
      _stage(key, _stagingApp(_bundledBoard()), height: 1540),
    );
    await tester.pumpAndSettle();
    await _capture(tester, key, '02_staging_board_full');
  });

  testWidgets('render 03: assignment detail, boarding Mistral HD-2201',
      (WidgetTester tester) async {
    await _setPhone(tester);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(
      _stage(key, _stagingApp(_bundledBoard(), route: '/assignment/HD-2201')),
    );
    await tester.pumpAndSettle();
    await _capture(tester, key, '03_assignment_detail_boarding');
  });

  testWidgets('render 04: held Puffin HD-2203 opened by cold deep link',
      (WidgetTester tester) async {
    await _setPhone(tester);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(
      _stage(key, _stagingApp(_bundledBoard(), route: '/assignment/HD-2203')),
    );
    await tester.pumpAndSettle();
    await _capture(tester, key, '04_assignment_detail_held');
  });

  testWidgets('render 05: deployment sheet on the staging build',
      (WidgetTester tester) async {
    await _setPhone(tester);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(_stage(key, _stagingApp(_bundledBoard())));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('deployment_button')));
    await tester.pumpAndSettle();
    await _capture(tester, key, '05_deployment_sheet_staging');
  });

  testWidgets('render 06: practice board with device-clock fallback',
      (WidgetTester tester) async {
    await _setPhone(tester);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(_stage(
      key,
      HarborDispatchApp(
        board: _bundledBoard(),
        profile: DeploymentProfile.practice,
        clock: ShiftClock.device,
        buildLabel: 'local-dev',
      ),
    ));
    await tester.pumpAndSettle();
    await _capture(tester, key, '06_practice_board_fallback_clock');
  });

  testWidgets('render 07: unknown assignment deep link',
      (WidgetTester tester) async {
    await _setPhone(tester);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(_stage(
      key,
      _stagingApp(_bundledBoard(), route: '/assignment/HD-0000'),
    ));
    await tester.pumpAndSettle();
    await _capture(tester, key, '07_assignment_not_found');
  });

  testWidgets('render 08: boot-failure diagnostic screen',
      (WidgetTester tester) async {
    await _setPhone(tester);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(_stage(
      key,
      BootFailureApp(
        error: const FormatException('Unsupported dispatch board schema 2.'),
      ),
    ));
    await tester.pumpAndSettle();
    await _capture(tester, key, '08_boot_failure_diagnostic');
  });
}
