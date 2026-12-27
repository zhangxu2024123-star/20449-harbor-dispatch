import 'dart:async';

import 'package:flutter/services.dart';

/// The channel spoken by the rugged handheld shell that some quays still use.
///
/// The shell is deployed independently from the Flutter bundle. A web build,
/// a desktop preview, a CI widget test or a phone without the shell therefore
/// legitimately has no handler on the platform side. Reading the shift label
/// must be a best-effort enhancement, never a boot-blocking dependency.
class HandheldBridge {
  const HandheldBridge._();

  static const String channelName = 'harbor_dispatch/handheld';
  static const String shiftLabelMethod = 'shiftLabel';
  static const MethodChannel channel = MethodChannel(channelName);
  static const Duration replyTimeout = Duration(seconds: 2);
}

/// The shift label displayed in the masthead, plus where it came from.
class ShiftClock {
  const ShiftClock({required this.label, required this.source});

  final String label;

  /// `handheld` when answered by the handheld shell, otherwise `device`.
  final String source;

  bool get fromHandheld => source == 'handheld';

  /// Deterministic stand-in used whenever the handheld does not answer. The
  /// UI promises this exact text so the desk can tell the two sources apart.
  static const ShiftClock device =
      ShiftClock(label: 'Device clock', source: 'device');
}

/// Asks the handheld shell for the current shift label.
///
/// Any failure (no plugin on this platform, a platform error, a timeout, a
/// null/empty answer) is a normal condition and resolves to
/// [ShiftClock.device]. It never throws.
Future<ShiftClock> readShiftClock() async {
  try {
    final String? label = await HandheldBridge.channel
        .invokeMethod<String>(HandheldBridge.shiftLabelMethod)
        .timeout(HandheldBridge.replyTimeout);
    final String trimmed = (label ?? '').trim();
    if (trimmed.isEmpty) {
      return ShiftClock.device;
    }
    return ShiftClock(label: trimmed, source: 'handheld');
  } catch (_) {
    return ShiftClock.device;
  }
}
