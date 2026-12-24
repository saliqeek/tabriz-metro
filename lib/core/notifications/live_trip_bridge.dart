import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Data for the Android 16 progress-centric live update of an active trip.
class LiveTripUpdate {
  const LiveTripUpdate({
    required this.channelName,
    required this.channelDescription,
    required this.title,
    required this.text,
    required this.shortText,
    required this.progress,
    required this.progressMax,
    required this.color,
    required this.segments,
    required this.points,
  });

  final String channelName;
  final String channelDescription;
  final String title;
  final String text;

  /// Very short text (max 7 characters) for the status bar and lock screen.
  final String shortText;
  final int progress;
  final int progressMax;
  final int color;

  /// Segments as `[length, color]` pairs. At most 10.
  final List<List<int>> segments;

  /// Milestone points as `[position, color]` pairs. At most 4.
  final List<List<int>> points;

  Map<String, Object> toMap() => {
    'channelName': channelName,
    'channelDescription': channelDescription,
    'title': title,
    'text': text,
    'shortText': shortText,
    'progress': progress,
    'progressMax': progressMax,
    'color': color,
    'segments': segments,
    'points': points,
  };
}

/// Bridge to the native Android 16 live update notification.
/// On other versions and platforms every call is a safe no-op.
abstract final class LiveTripBridge {
  static const _channel = MethodChannel('ir.irdev.tabriz_metro/live');

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// True when the device runs Android 16 or newer.
  static Future<bool> isSupported() async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('supported') ?? false;
    } on Object {
      return false;
    }
  }

  static Future<void> show(LiveTripUpdate update) async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('show', update.toMap());
    } on Object {
      // The older fallback notification stays in place.
    }
  }

  static Future<void> cancel() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('cancel');
    } on Object {
      // ignore
    }
  }
}
