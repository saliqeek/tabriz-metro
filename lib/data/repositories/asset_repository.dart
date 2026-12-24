import 'package:flutter/services.dart';

import '../../app/providers.dart';
import '../../domain/schedule/holiday_calendar.dart';
import '../../domain/schedule/service_closures.dart';
import '../timetable_parser.dart';

const scheduleAsset = 'data/tabriz-metro-line1-schedules.json';
const stationsGeoAsset = 'data/stations-geo.json';
const holidaysAsset = 'data/iran-holidays.json';
const closuresAsset = 'data/metro-service-closures.json';

/// Loads and parses the bundled timetable, coordinates and holiday list.
/// Missing optional files (coordinates, holidays) degrade gracefully.
Future<AppData> loadAppData([AssetBundle? bundle]) async {
  final b = bundle ?? rootBundle;
  final schedule = await b.loadString(scheduleAsset);
  String? geo;
  try {
    geo = await b.loadString(stationsGeoAsset);
  } on Object {
    geo = null;
  }
  HolidayCalendar holidays;
  try {
    holidays = HolidayCalendar.fromJson(await b.loadString(holidaysAsset));
  } on Object {
    holidays = HolidayCalendar.fridaysOnly();
  }
  ServiceClosures closures = ServiceClosures.none();
  try {
    closures = ServiceClosures.fromJson(await b.loadString(closuresAsset));
  } on Object {
    closures = ServiceClosures.none();
  }
  return AppData(
    timetable: parseTimetable(schedule, geoJson: geo),
    holidays: holidays,
    closures: closures,
  );
}
