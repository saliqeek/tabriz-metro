/// Project-wide constants. The GitHub repository is configured only here.
abstract final class AppConfig {
  static const repoOwner = 'saliqeek';
  static const repoName = 'tabriz-metro';

  /// True in the Cafe Bazaar build (`--dart-define=BAZAAR_STORE=true`).
  /// Bazaar updates the app itself, so this build has no GitHub self-installer.
  static const bazaarStoreBuild = bool.fromEnvironment('BAZAAR_STORE');

  static const repoUrl = 'https://github.com/$repoOwner/$repoName';
  static const issuesNewUrl = '$repoUrl/issues/new';
  static const releasesUrl = '$repoUrl/releases';
  static const releasesApi =
      'https://api.github.com/repos/$repoOwner/$repoName/releases';

  /// Public project website, shown in the Bazaar build instead of GitHub.
  /// Source: https://github.com/saliqeek/tabriz-metro-website
  static const websiteUrl = 'https://metrotabriz.loc.cc/';

  static const developerEmail = 'dev.cfg.ir@gmail.com';

  /// Support email shown in the Bazaar build (matches the store listing).
  static const supportEmail = 'salitubex@gmail.com';

  /// Store listing for ratings and reviews.
  static const packageId = 'ir.irdev.tabriz_metro';
  static const bazaarUrl = 'bazaar://details?id=$packageId';
  static const bazaarWebUrl = 'https://cafebazaar.ir/app/$packageId';

  /// User agent for OSM tiles and the GitHub API.
  static const userAgentPackage = 'ir.irdev.tabriz_metro';

  /// CARTO basemaps (OpenStreetMap data); `{r}` becomes `@2x` on retina.
  static const cartoLightTileUrl =
      'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png';
  static const cartoDarkTileUrl =
      'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png';

  /// Fallback when CARTO tiles fail to load.
  static const osmTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
}
