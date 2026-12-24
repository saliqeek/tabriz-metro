import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/settings.dart';
import '../../core/utils/time_format.dart';
import '../../data/models/models.dart';
import '../../domain/schedule/schedule_engine.dart';
import '../../domain/simulation/route_geometry.dart';
import '../../domain/simulation/simulation_clock.dart';
import '../../domain/simulation/simulation_engine.dart';
import '../../domain/simulation/simulation_speed.dart';
import '../../domain/simulation/simulation_state.dart';

/// Route geometry built from `stations-geo.json`; null when unusable.
final routeGeometryProvider = Provider<RouteGeometry?>((ref) {
  final tt = ref.watch(timetableProvider);
  return RouteGeometry.tryBuild(
    shape: tt.shape,
    stationLocations: [for (final s in tt.stations) s.location],
  );
});

/// Shared simulation engine. Every renderer gets its snapshots from here.
final simulationEngineProvider = Provider<SimulationEngine>((ref) {
  final data = ref.watch(appDataProvider);
  final geometry = ref.watch(routeGeometryProvider);
  final override = ref.watch(
    settingsProvider.select((s) => s.scheduleOverride),
  );
  return SimulationEngine(
    ScheduleEngine(
      data.timetable,
      data.holidays,
      override: override,
      closures: data.closures,
    ),
    geometry: geometry,
  );
});

/// Drives the shared [SimulationClock] from a frame [Ticker] and exposes:
/// * [snapshot] — a [ValueNotifier] updated every frame with an immutable
///   [SimulationSnapshot]; renderers listen to it directly so only the moving
///   layers repaint.
/// * `state` — playback controls and open second, so widgets that show the
///   clock text or buttons rebuild at most once per second.
///
/// The ticker runs only while at least one viewer is attached and the app is
/// in the foreground.
final simulationControllerProvider =
    NotifierProvider<SimulationController, SimulationState>(
      SimulationController.new,
    );

class SimulationController extends Notifier<SimulationState> {
  SimulationEngine? _engine;
  SimulationClock? _clock;
  Ticker? _ticker;
  ValueNotifier<SimulationSnapshot>? _snapshot;
  AppLifecycleListener? _lifecycle;
  Duration _lastElapsed = Duration.zero;
  int _viewers = 0;
  bool _foreground = true;

  /// Per-frame snapshots. Never null after [build].
  ValueNotifier<SimulationSnapshot> get snapshot => _snapshot!;

  @override
  SimulationState build() {
    final engine = ref.read(simulationEngineProvider);
    ref.listen<SimulationEngine>(simulationEngineProvider, (_, next) {
      _engine = next;
      _publish(force: true);
    });
    _engine = engine;
    final clock = SimulationClock(
      initialTime: ref.read(nowProvider),
      wallClock: tehranNow,
    );
    _clock = clock;
    _snapshot = ValueNotifier(engine.snapshotAt(clock.time));
    _ticker = Ticker(_onTick, debugLabel: 'SimulationTicker');
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
    ref.onDispose(() {
      _viewers = 0;
      _ticker?.stop();
      _ticker?.dispose();
      _ticker = null;
      _lifecycle?.dispose();
      _lifecycle = null;
      _snapshot?.dispose();
      _snapshot = null;
    });
    return SimulationState(
      time: clock.time,
      speed: clock.speed,
      playing: clock.playing,
      followingRealTime: clock.followingRealTime,
    );
  }

  /// A view starts consuming per-frame snapshots.
  void attach() {
    _viewers++;
    _syncTicker();
  }

  /// A view stops consuming per-frame snapshots.
  void detach() {
    if (_viewers > 0) _viewers--;
    _syncTicker();
  }

  void _onLifecycle(AppLifecycleState s) {
    _foreground = s == AppLifecycleState.resumed;
    _syncTicker();
    if (_foreground) _publish(force: true);
  }

  void _syncTicker() {
    final t = _ticker;
    if (t == null) return;
    final shouldRun = _viewers > 0 && _foreground;
    if (shouldRun && !t.isActive) {
      _lastElapsed = Duration.zero;
      t.start();
    } else if (!shouldRun && t.isActive) {
      // Do not publish here: detach() runs inside dispose(), where writing the
      // provider state is not allowed. The last tick already published the
      // current clock time.
      t.stop();
    }
  }

  void _onTick(Duration elapsed) {
    final delta = elapsed - _lastElapsed;
    _lastElapsed = elapsed;
    _clock?.tick(delta);
    _publish();
  }

  void _publish({bool force = false}) {
    final clock = _clock;
    final engine = _engine;
    final notifier = _snapshot;
    if (clock == null || engine == null || notifier == null) return;
    final snap = engine.snapshotAt(clock.time);
    notifier.value = snap;
    final s = state;
    final changedSecond =
        snap.time.second != s.time.second ||
        snap.time.minute != s.time.minute ||
        snap.time.hour != s.time.hour ||
        snap.time.day != s.time.day;
    if (force || changedSecond) {
      state = state.copyWith(
        time: clock.time,
        speed: clock.speed,
        playing: clock.playing,
        followingRealTime: clock.followingRealTime,
      );
    }
  }

  // ---- Playback controls -------------------------------------------------

  void togglePlay() {
    final c = _clock;
    if (c == null) return;
    if (c.playing) {
      c.pause();
    } else {
      c.play();
    }
    _publish(force: true);
  }

  void setSpeed(SimulationSpeed speed) {
    _clock?.setSpeed(speed);
    _publish(force: true);
  }

  /// Moves the simulation to [time] and stops following real time.
  void seek(DateTime time) {
    _clock?.seek(time);
    _publish(force: true);
  }

  void step(Duration delta) {
    _clock?.step(delta);
    _publish(force: true);
  }

  void selectDate(DateTime date) {
    _clock?.selectDate(date);
    _publish(force: true);
  }

  void selectTime(int hour, int minute) {
    _clock?.selectTime(hour, minute);
    _publish(force: true);
  }

  void resetToRealTime() {
    _clock?.resetToRealTime(tehranNow());
    _publish(force: true);
  }

  // ---- Viewer state (no clock change) ------------------------------------

  void setDirectionFilter(Direction? direction) {
    state = direction == null
        ? state.copyWith(clearDirectionFilter: true)
        : state.copyWith(directionFilter: direction);
  }

  void selectTrain(String? id) {
    state = id == null
        ? state.copyWith(clearSelectedTrain: true)
        : state.copyWith(selectedTrainId: id);
  }

  void followTrain(String? id) {
    state = id == null
        ? state.copyWith(clearFollowedTrain: true)
        : state.copyWith(followedTrainId: id);
  }
}
