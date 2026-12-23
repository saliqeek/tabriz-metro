import 'package:flutter_test/flutter_test.dart';
import 'package:tabriz_metro/data/models/models.dart';
import 'package:tabriz_metro/domain/schedule/holiday_calendar.dart';
import 'package:tabriz_metro/domain/schedule/schedule_engine.dart';
import 'package:tabriz_metro/domain/simulation/position_interpolator.dart';
import 'package:tabriz_metro/domain/simulation/route_geometry.dart';
import 'package:tabriz_metro/domain/simulation/simulation_clock.dart';
import 'package:tabriz_metro/domain/simulation/simulation_engine.dart';
import 'package:tabriz_metro/domain/simulation/simulation_speed.dart';

import '../helpers.dart';

void main() {
  late Timetable tt;
  late HolidayCalendar cal;
  late ScheduleEngine schedule;
  late RouteGeometry geometry;
  late SimulationEngine sim;

  setUpAll(() {
    tt = loadTimetable();
    cal = loadHolidays();
    schedule = ScheduleEngine(tt, cal);
    final g = RouteGeometry.tryBuild(
      shape: tt.shape,
      stationLocations: [for (final s in tt.stations) s.location],
    );
    expect(g, isNotNull, reason: 'bundled shape must be usable');
    geometry = g!;
    sim = SimulationEngine(schedule, geometry: geometry);
  });

  // 2026-10-24 is a Saturday (weekday schedule).
  final saturday = DateTime(2026, 10, 24);

  group('data validation', () {
    test('18 stations with unique ids in timetable and geo data', () {
      expect(tt.stationCount, 18);
      expect(tt.stations.map((s) => s.id).toSet().length, 18);
      expect(tt.stations[8].id, 'salar-melli');
      expect(geometry.stationCount, 18);
    });

    test('every trip has 18 ordered times and direction matches', () {
      for (final type in ScheduleType.values) {
        final s = tt[type];
        for (final direction in Direction.values) {
          final dir = s[direction];
          expect(dir.trips, isNotEmpty);
          final order = travelOrder(direction, tt.stationCount);
          for (final (i, trip) in dir.trips.indexed) {
            expect(trip.minutes.length, 18);
            for (var k = 1; k < order.length; k++) {
              expect(
                trip.at(order[k]),
                greaterThan(trip.at(order[k - 1])),
                reason: '$type $direction trip $i',
              );
            }
          }
          expect(dir.firstDeparture, dir.trips.first.at(order.first));
          expect(dir.lastDeparture, dir.trips.last.at(order.first));
        }
      }
    });

    test('every station lies close to the shape', () {
      expect(geometry.lengthMeters, greaterThan(10000));
      for (var s = 1; s < geometry.stationCount; s++) {
        expect(
          geometry.stationAlongMeters[s],
          greaterThan(geometry.stationAlongMeters[s - 1]),
        );
      }
      expect(geometry.issues, isEmpty);
    });

    test('missing or invalid geometry is rejected', () {
      final shape = tt.shape;
      final locs = [for (final s in tt.stations) s.location];
      expect(
        RouteGeometry.tryBuild(
          shape: shape,
          stationLocations: [...locs]..[4] = null,
        ),
        isNull,
      );
      expect(
        RouteGeometry.tryBuild(
          shape: shape,
          stationLocations: [...locs]..swap(3, 5),
        ),
        isNull,
      );
      expect(
        RouteGeometry.tryBuild(
          shape: const [GeoPoint(38, 46), GeoPoint(38, 46)],
          stationLocations: locs,
        ),
        isNull,
      );
      final invalid = RouteGeometry.tryBuild(
        shape: [...shape, const GeoPoint(999, 999)],
        stationLocations: locs,
      );
      expect(invalid, isNotNull);
      expect(invalid!.issues, isNotEmpty);
    });
  });

  group('simulation regression', () {
    test('05:55 train at 06:00:30 is between stations 2 and 3 at 0.75', () {
      final snap = sim.snapshotAt(DateTime(2026, 10, 24, 6, 0, 30));
      final train = snap.trains.firstWhere((t) => t.tripIndex == 0);
      expect(train.direction, Direction.towardNoor);
      expect(train.fromIndex, 2);
      expect(train.toIndex, 3);
      expect(train.progress, closeTo(0.75, 1e-6));
      expect(train.fromMinutes, 5 * 60 + 59);
      expect(train.toMinutes, 6 * 60 + 1);
      expect(train.hasGeometry, isTrue);
      expect(train.bearingDegrees, isNotNull);
      expect(snap.source.name, 'scheduledSimulation');
    });

    test('sub-second progress follows the trip own segment times', () {
      final trip = tt[ScheduleType.weekday][Direction.towardNoor].trips.first;
      final a = trip.at(2), b = trip.at(3);
      final mid = DateTime(
        2026,
        10,
        24,
        0,
        a,
      ).add(Duration(seconds: ((b - a) * 30)));
      final train = sim
          .snapshotAt(mid)
          .trains
          .firstWhere((t) => t.tripIndex == 0);
      expect(train.fromIndex, 2);
      expect(train.progress, closeTo(0.5, 1e-6));
    });

    test('train is not shown before departure or after arrival', () {
      final dir = tt[ScheduleType.weekday][Direction.towardNoor];
      final first = dir.trips.first.at(0);
      final before = sim.snapshotAt(DateTime(2026, 10, 24, 0, first - 1));
      expect(
        before.trains.where((t) => t.direction == Direction.towardNoor),
        isEmpty,
      );
      final lastTrip = dir.trips.last;
      final lastArrival = lastTrip.at(17);
      final after = sim.snapshotAt(DateTime(2026, 10, 24, 0, lastArrival));
      expect(
        after.trains.where(
          (t) =>
              t.direction == Direction.towardNoor &&
              t.tripIndex == dir.trips.length - 1,
        ),
        isEmpty,
      );
    });

    test('both directions run concurrently and all active trips appear', () {
      final snap = sim.snapshotAt(DateTime(2026, 10, 24, 8, 0));
      expect(
        snap.trains.where((t) => t.direction == Direction.towardNoor),
        isNotEmpty,
      );
      expect(
        snap.trains.where((t) => t.direction == Direction.towardEylGoli),
        isNotEmpty,
      );
      // Every active train is strictly on its route and has unique id.
      expect(snap.trains.map((t) => t.id).toSet().length, snap.trains.length);
      for (final t in snap.trains) {
        final geo = geometry.pointBetween(t.fromIndex, t.toIndex, t.progress);
        expect(t.position, geo);
        if (t.direction == Direction.towardNoor) {
          expect(t.toIndex, t.fromIndex + 1);
        } else {
          expect(t.toIndex, t.fromIndex - 1);
        }
      }
      final reverse = snap.trains.firstWhere(
        (t) => t.direction == Direction.towardEylGoli,
      );
      final fwdBearing = geometry.bearingBetween(
        reverse.fromIndex,
        reverse.toIndex,
        reverse.progress,
      );
      expect(reverse.bearingDegrees, closeTo(fwdBearing, 1e-6));
    });

    test('Friday uses the holiday schedule', () {
      final friday = DateTime(2026, 10, 30, 8, 0);
      final snap = sim.snapshotAt(friday);
      expect(snap.scheduleType, ScheduleType.holiday);
    });

    test('service start and end are empty', () {
      expect(sim.snapshotAt(DateTime(2026, 10, 24, 3, 0)).trains, isEmpty);
      expect(sim.snapshotAt(DateTime(2026, 10, 24, 23, 30)).trains, isEmpty);
    });

    test(
      'train near destination has zero remaining stops and no next stop',
      () {
        final last =
            tt[ScheduleType.weekday][Direction.towardEylGoli].trips.first;
        final t0 = last.at(1), t1 = last.at(0);
        final mid = DateTime(
          2026,
          10,
          24,
          0,
          t0,
        ).add(Duration(seconds: (t1 - t0) * 30));
        final train = sim
            .snapshotAt(mid)
            .trains
            .firstWhere(
              (t) => t.direction == Direction.towardEylGoli && t.tripIndex == 0,
            );
        expect(train.fromIndex, 1);
        expect(train.toIndex, 0);
        expect(train.stopsRemaining, 0);
        expect(train.next2DepartureMinutes, isNull);
      },
    );

    test(
      'geometry missing leaves positions null but trains still simulated',
      () {
        final noGeo = SimulationEngine(schedule);
        final snap = noGeo.snapshotAt(DateTime(2026, 10, 24, 8, 0));
        expect(snap.trains, isNotEmpty);
        expect(snap.geometryAvailable, isFalse);
        for (final t in snap.trains) {
          expect(t.position, isNull);
          expect(t.geometryIssue, isNotNull);
        }
      },
    );

    test('snapshot is deterministic', () {
      final at = DateTime(2026, 10, 24, 9, 17, 42);
      final a = sim.snapshotAt(at);
      final b = sim.snapshotAt(at);
      expect(a.trains.length, b.trains.length);
      for (var i = 0; i < a.trains.length; i++) {
        expect(a.trains[i].position, b.trains[i].position);
        expect(a.trains[i].progress, b.trains[i].progress);
      }
    });
  });

  group('route geometry', () {
    test('interpolation lies on great-circle segment and is reversible', () {
      final shape = geometry.shape;
      final a = shape[0], b = shape[1];
      final mid = interpolateGreatCircle(a, b, 0.5);
      final rev = interpolateGreatCircle(b, a, 0.5);
      expect(mid.lat, closeTo(rev.lat, 1e-9));
      expect(mid.lng, closeTo(rev.lng, 1e-9));
      final back = bearingDegrees(b, a);
      final fwd = bearingDegrees(a, b);
      // 1e-4 deg ~ 1 cm: tolerance for spherical atan2 rounding at this latitude.
      expect((fwd - back + 360) % 360, closeTo(180, 1e-4));
    });

    test('reverse travel bearing is opposite within a segment', () {
      final a = 3, b = 4;
      final fwd = geometry.bearingBetween(a, b, 0.4);
      final rev = geometry.bearingBetween(b, a, 0.6);
      expect((fwd - rev + 360) % 360, closeTo(180, 1e-4));
    });

    test('pointBetween endpoints coincide with station projections', () {
      for (var s = 0; s < 17; s++) {
        final p0 = geometry.pointBetween(s, s + 1, 0);
        final p1 = geometry.pointBetween(s, s + 1, 1);
        final q0 = geometry.pointAtDistance(geometry.stationAlongMeters[s]);
        final q1 = geometry.pointAtDistance(geometry.stationAlongMeters[s + 1]);
        expect(p0.lat, closeTo(q0.lat, 1e-9));
        expect(p1.lng, closeTo(q1.lng, 1e-9));
      }
    });
  });

  group('simulation clock', () {
    final t0 = DateTime(2026, 10, 24, 6, 0, 0);

    test('1x without wall clock advances with deltas', () {
      final c = SimulationClock(initialTime: t0);
      for (var i = 0; i < 60; i++) {
        c.tick(const Duration(milliseconds: 16));
      }
      expect(
        c.time.difference(t0).inMicroseconds,
        closeTo(60 * 16000 * 1.0, 1),
      );
    });

    test('speed scales elapsed time without cumulative error', () {
      final c = SimulationClock(initialTime: t0, followingRealTime: false);
      c.setSpeed(SimulationSpeed.x10);
      c.tick(const Duration(milliseconds: 100));
      c.tick(const Duration(milliseconds: 250));
      c.tick(const Duration(milliseconds: 50));
      expect(c.time.difference(t0), const Duration(milliseconds: 4000));
    });

    test('pause freezes, play resumes from paused time', () {
      final c = SimulationClock(initialTime: t0, followingRealTime: false);
      c.tick(const Duration(seconds: 2));
      c.pause();
      final frozen = c.time;
      c.tick(const Duration(seconds: 30));
      expect(c.time, frozen);
      c.play();
      c.tick(const Duration(seconds: 3));
      expect(c.time, frozen.add(const Duration(seconds: 3)));
      expect(c.playing, isTrue);
    });

    test('seek and step move to exact instants and stop following', () {
      final c = SimulationClock(initialTime: t0);
      c.seek(DateTime(2026, 10, 25, 23, 59, 30));
      expect(c.followingRealTime, isFalse);
      c.step(const Duration(seconds: 45));
      expect(c.time, DateTime(2026, 10, 26, 0, 0, 15));
      c.setSpeed(SimulationSpeed.x05);
      c.tick(const Duration(seconds: 4));
      expect(
        c.time.difference(DateTime(2026, 10, 26, 0, 0, 15)).inMilliseconds,
        2000,
      );
    });

    test('reset to real time restores 1x and live following', () {
      final c = SimulationClock(initialTime: t0);
      c.setSpeed(SimulationSpeed.x5);
      c.pause();
      final real = DateTime(2026, 12, 23, 12, 0, 0);
      c.resetToRealTime(real);
      expect(c.time, real);
      expect(c.speed, SimulationSpeed.x1);
      expect(c.playing, isTrue);
      expect(c.followingRealTime, isTrue);
    });

    test('wall-clock following uses real time and survives tick', () {
      var wall = t0;
      final c = SimulationClock(initialTime: t0, wallClock: () => wall);
      wall = t0.add(const Duration(seconds: 75));
      c.tick(const Duration(milliseconds: 16));
      expect(c.time, wall);
      expect(c.followingRealTime, isTrue);
    });

    test('selectDate and selectTime set date and time of day', () {
      final c = SimulationClock(initialTime: t0, followingRealTime: false);
      c.selectDate(DateTime(2026, 10, 30));
      expect(c.time, DateTime(2026, 10, 30, 6, 0));
      c.selectTime(21, 15);
      expect(c.time, DateTime(2026, 10, 30, 21, 15));
    });
  });
}

extension on List<GeoPoint?> {
  void swap(int i, int j) {
    final tmp = this[i];
    this[i] = this[j];
    this[j] = tmp;
  }
}
