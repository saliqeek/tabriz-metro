import 'package:url_launcher/url_launcher.dart';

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

/// Opens the app page in Bazaar so the user can rate and review it.
/// Falls back to the Bazaar web page when the app is not installed.
Future<bool> openBazaarRating() async {
  final app = await openExternal(AppConfig.bazaarUrl);
  if (app) return true;
  return openExternal(AppConfig.bazaarWebUrl);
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
