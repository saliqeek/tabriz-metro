import '../../core/utils/time_format.dart';
import '../../data/models/models.dart';
import '../schedule/schedule_engine.dart';
import 'position_interpolator.dart';
import 'route_geometry.dart';
import 'simulated_train.dart';
import 'simulation_state.dart';

/// Produces a [SimulationSnapshot] for any instant, deterministically from the
/// timetable and the route shape. Does not hold mutable state.
class SimulationEngine {
  SimulationEngine(this.schedule, {this.geometry});

  final ScheduleEngine schedule;
  final RouteGeometry? geometry;

  /// Every scheduled run that is between its origin departure and its
  /// destination arrival at [time], in both directions.
  SimulationSnapshot snapshotAt(DateTime time) {
    final day = dateOnly(time);
    if (schedule.isClosed(day)) {
      return SimulationSnapshot(
        time: time,
        scheduleType: schedule.scheduleTypeFor(day),
        trains: const [],
        geometryAvailable:
            geometry != null &&
            geometry!.stationCount == schedule.timetable.stationCount,
        generatedAt: DateTime.now(),
      );
    }
    final type = schedule.scheduleTypeFor(day);
    final minutes =
        time.hour * 60 +
        time.minute +
        time.second / 60.0 +
        time.millisecond / 60000.0;
    final n = schedule.timetable.stationCount;
    final trains = <SimulatedTrain>[];

    for (final direction in Direction.values) {
      final order = travelOrder(direction, n);
      final dirSchedule = schedule.timetable[type][direction];
      for (var ti = 0; ti < dirSchedule.trips.length; ti++) {
        final trip = dirSchedule.trips[ti];
        final loc = locateOnTrip(
          trip: trip,
          order: order,
          minutesOfDay: minutes,
        );
        if (loc == null) continue;

        GeoPoint? position;
        double? bearing;
        double? along;
        String? issue;
        final g = geometry;
        if (g == null || g.stationCount != n) {
          issue = 'route geometry unavailable';
        } else {
          along = _along(g, loc.fromIndex, loc.toIndex, loc.progress);
          position = g.pointBetween(loc.fromIndex, loc.toIndex, loc.progress);
          bearing = g.bearingBetween(loc.fromIndex, loc.toIndex, loc.progress);
        }

        final remaining = stopsRemaining(order, loc.toIndex);
        final toPos = order.indexOf(loc.toIndex);
        final nextIdx = toPos + 1 < order.length ? order[toPos + 1] : null;
        trains.add(
          SimulatedTrain(
            id: '${direction == Direction.towardNoor ? 'noor' : 'eylgoli'}#$ti',
            direction: direction,
            scheduleType: type,
            serviceDay: day,
            tripIndex: ti,
            fromIndex: loc.fromIndex,
            toIndex: loc.toIndex,
            progress: loc.progress,
            fromMinutes: loc.fromMinutes,
            toMinutes: loc.toMinutes,
            stopsRemaining: remaining,
            originDepartureMinutes: trip.at(order.first),
            destinationArrivalMinutes: trip.at(order.last),
            nextDepartureMinutes: trip.at(loc.toIndex),
            next2DepartureMinutes: nextIdx == null ? null : trip.at(nextIdx),
            position: position,
            bearingDegrees: bearing,
            distanceAlongMeters: along,
            geometryIssue: issue,
          ),
        );
      }
    }

    return SimulationSnapshot(
      time: time,
      scheduleType: type,
      trains: List.unmodifiable(trains),
      geometryAvailable: geometry != null && geometry!.stationCount == n,
      generatedAt: DateTime.now(),
    );
  }

  double _along(RouteGeometry g, int from, int to, double progress) {
    final a = g.stationAlongMeters[from];
    final b = g.stationAlongMeters[to];
    return a + (b - a) * progress.clamp(0.0, 1.0);
  }
}
