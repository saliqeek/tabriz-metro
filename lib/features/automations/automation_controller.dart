import 'dart:async';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/settings.dart';
import '../../core/notifications/live_trip_bridge.dart';
import '../../core/utils/format.dart';
import '../../core/utils/time_format.dart';
import '../../data/models/models.dart';
import '../../domain/automation/reminders.dart';
import '../../domain/geo/geo.dart';
import '../../domain/trip/trip_planner.dart';
import '../../l10n/generated/app_localizations.dart';
import '../location/location_controller.dart';
import 'notification_service.dart';

class L10nReminderTexts implements ReminderTexts {
  L10nReminderTexts(this.l, this.fmt, {required this.persian});

  final AppLocalizations l;
  final Fmt fmt;
  final bool persian;

  @override
  String clock(DateTime t) => fmt.clock(t);
  @override
  String commuteBody(String time, String arrival) =>
      l.notifCommuteBody(time, arrival);
  @override
  String commuteTitle(String from, String to) => l.notifCommuteTitle(from, to);
  @override
  String destinationBody(String time) => l.notifDestBody(time);
  @override
  String destinationTitle(String station) => l.notifDestTitle(station);
  @override
  String boardTitle() => l.notifBoardTitle;
  @override
  String boardBody(String station) => l.notifBoardBody(station);
  @override
  String arrivalTitle(String station) => l.notifArriveTitle(station);
  @override
  String arrivalBody(String station, String time) =>
      l.notifArriveBody(station, time);
  @override
  String lastTrainBody(String station, String times) =>
      l.notifLastTrainBody(station, times);
  @override
  String lastTrainTitle() => l.notifLastTrainTitle;
  @override
  String leaveNowBody(String station, String time) =>
      l.notifLeaveNowBody(time, station);
  @override
  String leaveNowTitle() => l.notifLeaveNowTitle;
  @override
  String stationName(Station s) => s.name(persian: persian);
}

/// Keeps scheduled local notifications in sync with the automation
/// settings. Reminders are planned a week ahead and re-planned on every
/// launch and settings change.
class AutomationController {
  AutomationController(this.ref);

  final Ref ref;
  Timer? _debounce;
  Timer? _tripTimer;

  ReminderTexts _texts() {
    final s = ref.read(settingsProvider);
    final l = lookupAppLocalizations(Locale(s.languageCode));
    return L10nReminderTexts(
      l,
      ref.read(formatProvider),
      persian: s.languageCode == 'fa',
    );
  }

  void scheduleSoon() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), rescheduleAll);
  }

  Future<void> rescheduleAll() async {
    final svc = ref.read(notificationServiceProvider);
    if (!svc.supported) return;
    final s = ref.read(settingsProvider);
    final engine = ref.read(engineProvider);
    final tt = engine.timetable;
    final texts = _texts();
    final now = tehranNow();

    await svc.cancelBlock(ReminderIds.leaveNow);
    final ln = s.leaveNow;
    final lnStation = tt.stationById(ln.stationId ?? '');
    if (ln.enabled && lnStation != null) {
      for (final r in planLeaveNow(
        engine: engine,
        texts: texts,
        now: now,
        station: lnStation,
        direction: ln.direction,
        time: ln.time,
        walkMinutes: ln.walkMinutes,
      )) {
        await svc.schedule(r);
      }
    }

    await svc.cancelBlock(ReminderIds.lastTrain);
    if (s.lastTrainReminder) {
      final station = ref.read(selectedStationProvider);
      for (final r in planLastTrain(
        engine: engine,
        texts: texts,
        now: now,
        station: tt.stationById(s.defaultStationId ?? '') ?? station,
      )) {
        await svc.schedule(r);
      }
    }

    await svc.cancelBlock(ReminderIds.commute);
    final c = s.commute;
    final home = tt.stationById(c.homeStationId ?? '');
    final work = tt.stationById(c.workStationId ?? '');
    if (c.enabled && home != null && work != null) {
      for (final r in planCommute(
        engine: engine,
        texts: texts,
        now: now,
        home: home,
        work: work,
        time: c.time,
      )) {
        await svc.schedule(r);
      }
    }
  }

  /// Starts the trip, schedules its alerts and shows the persistent trip
  /// notification in the notification bar.
  Future<bool> startTrip(TripPlan plan) async {
    final svc = ref.read(notificationServiceProvider);
    ref.read(activeTripProvider.notifier).start(plan);
    _startTripTicker();
    if (!ref.read(settingsProvider).destinationAlert) {
      ref.read(activeTripProvider.notifier).setNotificationsOk(true);
      return true;
    }
    final granted = await svc.requestPermission();
    final ok = granted || !svc.supported;
    ref.read(activeTripProvider.notifier).setNotificationsOk(ok);
    await svc.cancelBlock(ReminderIds.destination);
    final now = tehranNow();
    for (final r in planTripAlerts(plan: plan, texts: _texts(), now: now)) {
      await svc.schedule(r);
    }
    await _updateOngoing();
    return ok;
  }

  /// Ends the active trip and removes its alerts and notification.
  Future<void> stopTrip() async {
    final svc = ref.read(notificationServiceProvider);
    _tripTimer?.cancel();
    _tripTimer = null;
    await svc.cancelOngoing();
    await LiveTripBridge.cancel();
    await svc.cancelBlock(ReminderIds.destination);
    ref.read(activeTripProvider.notifier).clear();
  }

  void _startTripTicker() {
    _tripTimer?.cancel();
    _tripTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _updateOngoing(),
    );
  }

  void _onTripCleared() {
    _tripTimer?.cancel();
    _tripTimer = null;
    ref.read(notificationServiceProvider).cancelOngoing().ignore();
    LiveTripBridge.cancel().ignore();
  }

  /// Updates the persistent trip notification with the current phase, next
  /// station and progress.
  Future<void> _updateOngoing() async {
    final trip = ref.read(activeTripProvider);
    final svc = ref.read(notificationServiceProvider);
    if (trip == null) return;
    if (!svc.supported) return;
    final plan = trip.plan;
    final s = ref.read(settingsProvider);
    final l = lookupAppLocalizations(Locale(s.languageCode));
    final fa = s.languageCode == 'fa';
    final fmt = ref.read(formatProvider);
    final now = tehranNow();
    final String body;
    var progress = 0;
    if (!now.isBefore(plan.arrival)) {
      body = l.notifTripArrived(plan.destination.name(persian: fa));
      progress = 1000;
    } else if (now.isBefore(plan.arriveAtOrigin)) {
      final mins = plan.arriveAtOrigin.difference(now).inMinutes;
      body = l.notifTripWalk(
        plan.origin.name(persian: fa),
        fmt.digits(mins < 1 ? 1 : mins),
      );
    } else if (now.isBefore(plan.boardAt)) {
      body = l.notifTripWait(fmt.clock(plan.boardAt));
    } else {
      final total = plan.arrival.difference(plan.boardAt).inMilliseconds;
      final done = now.difference(plan.boardAt).inMilliseconds;
      final p = total <= 0 ? 1.0 : (done / total).clamp(0.0, 1.0);
      progress = (p * 1000).round();
      var nextName = plan.destination.name(persian: fa);
      for (final stop in plan.stops) {
        if (stop.time.isAfter(now)) {
          nextName = stop.station.name(persian: fa);
          break;
        }
      }
      final left = plan.arrival.difference(now).inMinutes;
      body = l.notifTripRide(nextName, fmt.digits(left < 1 ? 1 : left));
    }
    await svc.showOngoing(
      title: l.notifTripTitle,
      body: body,
      progress: progress,
      payload: 'active',
    );
    await _showLiveUpdate(plan, l, fmt, fa: fa, now: now, body: body);
  }

  /// Android 16+ live update: progress bar with walk, wait and ride segments,
  /// station points and a short critical text for the lock screen.
  Future<void> _showLiveUpdate(
    TripPlan plan,
    AppLocalizations l,
    Fmt fmt, {
    required bool fa,
    required DateTime now,
    required String body,
  }) async {
    if (!await LiveTripBridge.isSupported()) return;
    final totalMs = plan.arrival.difference(plan.startAt).inMilliseconds;
    if (totalMs <= 0) return;
    final elapsed = now
        .difference(plan.startAt)
        .inMilliseconds
        .clamp(0, totalMs);
    final barMax = 10000;
    int pos(DateTime t) =>
        (t.difference(plan.startAt).inMilliseconds.clamp(0, totalMs) *
                barMax /
                totalMs)
            .round();
    int length(DateTime a, DateTime b) {
      final ms = b.difference(a).inMilliseconds.clamp(0, totalMs);
      return (ms * barMax / totalMs).round();
    }

    const walkColor = 0xFF94A3B8;
    const waitColor = 0xFFF59E0B;
    const rideColor = 0xFF0B5F66;
    final segments = <List<int>>[];
    if (length(plan.startAt, plan.arriveAtOrigin) > 0) {
      segments.add([length(plan.startAt, plan.arriveAtOrigin), walkColor]);
    }
    if (length(plan.arriveAtOrigin, plan.boardAt) > 0) {
      segments.add([length(plan.arriveAtOrigin, plan.boardAt), waitColor]);
    }
    segments.add([length(plan.boardAt, plan.arrival), rideColor]);

    final points = <List<int>>[
      [pos(plan.arriveAtOrigin), walkColor],
      for (final stop in plan.stops.where((s) => s.time.isAfter(plan.boardAt)))
        [pos(stop.time), rideColor],
    ];

    final remaining = plan.arrival.difference(now);
    final mins = (remaining.inSeconds / 60).ceil().clamp(0, 999);
    final shortText = now.isBefore(plan.arrival)
        ? '${fmt.digits(mins)} ${l.minutesUnit}'
        : l.arrivedAtDestination;

    await LiveTripBridge.show(
      LiveTripUpdate(
        channelName: l.notifTripChannelName,
        channelDescription: l.notifTripChannelDesc,
        title:
            '${plan.origin.name(persian: fa)} ← ${plan.destination.name(persian: fa)}',
        text: body,
        shortText: shortText,
        progress: (elapsed * barMax / totalMs).round(),
        progressMax: barMax,
        color: rideColor,
        segments: segments,
        points: points.take(4).toList(),
      ),
    );
  }

  /// Foreground geofence: when the rider is within [radius] of the stop
  /// before the destination, notify immediately (and only once).
  void onPosition(GeoPoint? pos, {double radius = 250}) {
    final trip = ref.read(activeTripProvider);
    if (trip == null || pos == null || trip.geofenceFired) return;
    if (!ref.read(settingsProvider).destinationGeofence) return;
    final target = trip.plan.penultimateStop.station.location;
    if (target == null || haversineMeters(pos, target) > radius) return;
    ref.read(activeTripProvider.notifier).markGeofenceFired();
    final r = planDestinationAlert(
      plan: trip.plan,
      texts: _texts(),
      now: trip.plan.startAt,
    );
    if (r != null) {
      ref.read(notificationServiceProvider).show(r).ignore();
    }
  }
}

class ActiveTrip {
  const ActiveTrip(
    this.plan, {
    this.geofenceFired = false,
    this.notificationsOk = true,
  });

  final TripPlan plan;
  final bool geofenceFired;
  final bool notificationsOk;
}

class ActiveTripNotifier extends Notifier<ActiveTrip?> {
  @override
  ActiveTrip? build() => null;

  void start(TripPlan plan) => state = ActiveTrip(plan);

  void setNotificationsOk(bool ok) {
    if (state != null) {
      state = ActiveTrip(
        state!.plan,
        geofenceFired: state!.geofenceFired,
        notificationsOk: ok,
      );
    }
  }

  void markGeofenceFired() {
    if (state != null) state = ActiveTrip(state!.plan, geofenceFired: true);
  }

  void clear() => state = null;
}

final activeTripProvider = NotifierProvider<ActiveTripNotifier, ActiveTrip?>(
  ActiveTripNotifier.new,
);

final automationControllerProvider = Provider<AutomationController>((ref) {
  final c = AutomationController(ref);
  ref.listen<AppSettings>(settingsProvider, (prev, next) {
    if (prev == null ||
        prev.leaveNow != next.leaveNow ||
        prev.commute != next.commute ||
        prev.lastTrainReminder != next.lastTrainReminder ||
        prev.defaultStationId != next.defaultStationId ||
        prev.scheduleMode != next.scheduleMode ||
        prev.languageCode != next.languageCode ||
        prev.persianDigits != next.persianDigits) {
      c.scheduleSoon();
    }
  });
  ref.listen<LocationState>(
    locationProvider,
    (_, next) => c.onPosition(next.position),
  );
  ref.listen<ActiveTrip?>(activeTripProvider, (_, next) {
    if (next == null) c._onTripCleared();
  });
  ref.onDispose(() {
    c._debounce?.cancel();
    c._tripTimer?.cancel();
  });
  return c;
});
