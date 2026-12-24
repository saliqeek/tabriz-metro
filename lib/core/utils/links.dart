import 'package:url_launcher/url_launcher.dart';

import '../bazaar/bazaar_bridge.dart';
import '../config/app_config.dart';

/// Opens [url] in an external app/browser; returns false on failure.
Future<bool> openExternal(String url) async {
  try {
    return await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } on Object {
    return false;
  }
}

/// Opens the app page in Bazaar so the user can rate it.
/// Falls back to the Bazaar web page when the app is not installed.
Future<bool> openBazaarRating() async {
  if (await BazaarBridge.openRating()) return true;
  final app = await openExternal(AppConfig.bazaarUrl);
  if (app) return true;
  return openExternal(AppConfig.bazaarWebUrl);
}

/// Opens Bazaar's review page for the app, ready for a comment.
/// Falls back to the app page when the review intent is not handled.
Future<bool> openBazaarReview() async {
  if (await BazaarBridge.openReview()) return true;
  return openBazaarRating();
}

/// Walking directions to a point in the user's map app.
Future<bool> openWalkingDirections(double lat, double lng, {String? label}) {
  final url = Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': '$lat,$lng',
    'travelmode': 'walking',
  });
  return openExternal(url.toString());
}
