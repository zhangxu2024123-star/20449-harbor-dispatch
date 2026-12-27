import 'package:flutter/services.dart';

/// The channel spoken by the rugged handheld shell that some quays still use.
///
/// The shell is deployed independently from the Flutter bundle. A web build,
/// a desktop preview, a CI widget test or a phone without the shell therefore
/// has no handler on the platform side.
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

  /// Stand-in used whenever the handheld does not answer.
  static const ShiftClock device =
      ShiftClock(label: 'Device clock', source: 'device');
}

/// Asks the handheld shell for the current shift label.
Future<ShiftClock> readShiftClock() async {
  final String? label = await HandheldBridge.channel
      .invokeMethod<String>(HandheldBridge.shiftLabelMethod);
  final String trimmed = (label ?? '').trim();
  return ShiftClock(label: trimmed, source: 'handheld');
}
