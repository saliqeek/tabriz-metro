import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Which update situation Bazaar reports for this app.
enum BazaarNewVersion {
  /// Bazaar knows a newer version that is not downloaded yet.
  available,

  /// Bazaar downloaded a newer version and only the install is left.
  downloaded,

  /// The installed version is the newest one Bazaar knows.
  none,

  /// The check failed, or Bazaar is absent or too old.
  unknown,
}

/// Whether Bazaar's daily automatic update is on for this app.
enum BazaarAutoUpdate { enabled, disabled, notSupported }

/// Bridge to Cafe Bazaar through the native channel in `MainActivity.kt`.
/// Every call returns a safe default on other platforms and on errors.
abstract final class BazaarBridge {
  static const _channel = MethodChannel('ir.irdev.tabriz_metro/bazaar');

  /// Bazaar exists only on Android.
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<T?> _invoke<T>(String method) async {
    if (!isSupported) return null;
    try {
      return await _channel.invokeMethod<T>(method);
    } on Object {
      return null;
    }
  }

  static BazaarNewVersion _versionFrom(String? name) => switch (name) {
    'NEW_VERSION_AVAILABLE' => BazaarNewVersion.available,
    'NEW_VERSION_DOWNLOADED' => BazaarNewVersion.downloaded,
    'NO_NEW_VERSION' => BazaarNewVersion.none,
    _ => BazaarNewVersion.unknown,
  };

  /// Asks Bazaar whether a newer version of this app exists.
  static Future<BazaarNewVersion> newVersionState() async =>
      _versionFrom(await _invoke<String>('newVersionState'));

  /// Opens Bazaar on this app's update page.
  static Future<bool> updateApplication() async =>
      await _invoke<bool>('updateApplication') ?? false;

  /// Opens Bazaar's install flow for the update it already downloaded.
  static Future<bool> installDownloadedUpdate() async =>
      await _invoke<bool>('installDownloadedUpdate') ?? false;

  /// Reads Bazaar's daily automatic update state for this app.
  static Future<BazaarAutoUpdate> autoUpdateState() async {
    final name = await _invoke<String>('autoUpdateState');
    return switch (name) {
      'ENABLED' => BazaarAutoUpdate.enabled,
      'DISABLED' => BazaarAutoUpdate.disabled,
      _ => BazaarAutoUpdate.notSupported,
    };
  }

  /// Opens Bazaar's auto update settings page for this app.
  static Future<bool> enableAutoUpdate() async =>
      await _invoke<bool>('enableAutoUpdate') ?? false;

  /// Opens this app's page in Bazaar (`ACTION_VIEW`).
  static Future<bool> openRating() async =>
      await _invoke<bool>('openRating') ?? false;

  /// Opens this app's review page in Bazaar (`ACTION_EDIT`).
  static Future<bool> openReview() async =>
      await _invoke<bool>('openReview') ?? false;
}
