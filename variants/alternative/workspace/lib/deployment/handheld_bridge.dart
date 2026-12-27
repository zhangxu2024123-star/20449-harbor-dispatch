import 'package:flutter/services.dart';

class HandheldBridge {
  const HandheldBridge._();

  static const String channelName = 'harbor_dispatch/handheld';
  static const String shiftLabelMethod = 'shiftLabel';
  static const MethodChannel channel = MethodChannel(channelName);
}

class ShiftClock {
  const ShiftClock({required this.label, required this.source});

  final String label;
  final String source;

  bool get fromHandheld => source == 'handheld';

  static const ShiftClock device =
      ShiftClock(label: 'Device clock', source: 'device');
}

/// Alternative fallback: explicit exception arms instead of one broad catch.
/// A null / non-string / blank reply is also treated as "no handheld here".
Future<ShiftClock> readShiftClock() async {
  try {
    final Object? reply =
        await HandheldBridge.channel.invokeMethod<Object?>(HandheldBridge.shiftLabelMethod);
    if (reply is String) {
      final String trimmed = reply.trim();
      if (trimmed.isNotEmpty) {
        return ShiftClock(label: trimmed, source: 'handheld');
      }
    }
    return ShiftClock.device;
  } on MissingPluginException {
    return ShiftClock.device;
  } on PlatformException {
    return ShiftClock.device;
  }
}
