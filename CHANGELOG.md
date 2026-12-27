# Changelog

All notable changes to this project are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.1.4] - 2026-12-25

### Added

- Cafe Bazaar store build (`--dart-define=BAZAAR_STORE=true`): no GitHub
  self-installer, no update channel settings and no install-packages or
  media permissions. Bazaar updates the app itself.
- Public privacy policy in `PRIVACY.md` (Persian and English) for the store
  listing.

### Changed

- Version bumped to `1.1.4+7`.
- Store build hides the GitHub project completely: in the Bazaar build the
  About screen has no open-source pill, no source code / report issue / star
  links and no “Project” section. It shows the support email
  `salitubex@gmail.com` and the project website
  `https://metrotabriz.loc.cc/` instead, and the share text points to the
  Bazaar app page.
- Launcher icon and store icon are full-bleed from the logo artwork (no white
  margin), so the logo fills the whole icon.
- Universal release APK with `arm64-v8a`, `armeabi-v7a` and `x86_64`.
- Store screenshots `01-about.png` and `05-settings.png` retaken from the
  Bazaar build.

## [1.1.3] - 2026-12-25

### Fixed

- Launcher icon: removed the adaptive icon inset so the logo fills the icon
  area at the same size as other icons and all logo details are visible.
- Version bumped to `1.1.3+5`.

## [1.1.2] - 2026-12-24

### Added

- Android 16 “Live Updates” trip notification: progress bar with walk, wait and
  ride segments, station points and a short status text on the lock screen and
  in the status bar. Older Android versions keep the simple ongoing notification.
- Cafe Bazaar in-app update card (BazaarUpdater SDK): version state, open the
  Bazaar update page, install a downloaded update, and an auto-update switch
  that opens Bazaar’s own request screen.
- Bazaar rating and review entry points from the About screen. When Bazaar is
  not installed, the buttons open the Bazaar web page.
- Store files for Cafe Bazaar in `docs/store-files/`: 512×512 icon, nine
  Persian screenshots and the listing texts with manual Pishkhan steps.

### Changed

- Release signing moved to `android/upload-keystore.jks` with
  `android/key.properties`; `docs/15-SIGNING.md` and
  `docs/18-SECURITY-PRIVACY.md` now cover the new key, the Bazaar SDK and the
  Bazaar intents.
- Version bumped to `1.1.2+4`.

## [1.0.0] - 2026-10-24

### Added

- Line 1 timetables (weekday and Friday/holiday) for all 18 stations.
- Home screen with next departures in both directions and live countdown.
- Schematic line map with timetable-based train positions; OpenStreetMap city
  map with nearest station, walking time and walking directions.
- Per-station timetable grouped by hour; station search with Persian
  normalization; favorites.
- Trip planner with walking, waiting and riding estimates.
- Local-notification automations: leave-now, destination alert, last train,
  daily commute; auto nearest station; automatic weekday/holiday detection.
- Settings: theme, text size, digits, language, walking speed, schedule mode,
  update channel.
- GitHub Releases updater with SHA-256 verification (Android).
- Persian (RTL) and English localization; Vazirmatn font.

[Unreleased]: https://github.com/saliqeek/tabriz-metro/compare/v1.1.4...HEAD
[1.1.4]: https://github.com/saliqeek/tabriz-metro/releases/tag/v1.1.4
[1.0.0]: https://github.com/saliqeek/tabriz-metro/releases/tag/v1.0.0
[1.1.3]: https://github.com/saliqeek/tabriz-metro/releases/tag/v1.1.3
