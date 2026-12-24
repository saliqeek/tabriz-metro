import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bazaar/bazaar_bridge.dart';

/// Current Bazaar update situation for this app.
final bazaarVersionProvider = FutureProvider<BazaarNewVersion>((ref) async {
  if (!BazaarBridge.isSupported) return BazaarNewVersion.unknown;
  return BazaarBridge.newVersionState();
});

/// Bazaar daily auto-update state for this app.
final bazaarAutoUpdateProvider = FutureProvider<BazaarAutoUpdate>((ref) async {
  if (!BazaarBridge.isSupported) return BazaarAutoUpdate.notSupported;
  return BazaarBridge.autoUpdateState();
});
