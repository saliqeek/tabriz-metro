import '../../data/models/models.dart';

/// One scheduled run (a trip) at one instant of simulated time.
///
/// A trip is a simulated service, not a physical fleet unit. The [id] is
/// derived from the direction and trip index in the timetable, not from any
/// real train number.
class SimulatedTrain {
  const SimulatedTrain({
    required this.id,
    required this.direction,
    required this.scheduleType,
    required this.serviceDay,
    required this.tripIndex,
    required this.fromIndex,
    required this.toIndex,
    required this.progress,
    required this.fromMinutes,
    required this.toMinutes,
    required this.stopsRemaining,
    required this.originDepartureMinutes,
    required this.destinationArrivalMinutes,
    required this.nextDepartureMinutes,
    required this.next2DepartureMinutes,
    required this.position,
    required this.bearingDegrees,
    required this.distanceAlongMeters,
    required this.geometryIssue,
  });

  /// `toward-noor#12` style identifier of this scheduled run.
  final String id;
  final Direction direction;
  final ScheduleType scheduleType;
  final DateTime serviceDay;
  final int tripIndex;

  /// Station the train last left.
  final int fromIndex;

  /// Station the train is heading to.
  final int toIndex;

  /// 0..1 fraction of the running time of the segment.
  final double progress;

  /// Scheduled times (minutes since midnight).
  final int fromMinutes;
  final int toMinutes;

  /// Stops left until the destination terminal (0 at destination arrival).
  final int stopsRemaining;

  final int originDepartureMinutes;
  final int destinationArrivalMinutes;

  /// Scheduled departure from [toIndex], if this is not the last stop.
  final int? nextDepartureMinutes;

  /// Scheduled arrival at the station after [toIndex], if any.
  final int? next2DepartureMinutes;

  /// Position on the real shape, or null when geometry is unavailable.
  final GeoPoint? position;

  /// Bearing of travel in degrees, or null when geometry is unavailable.
  final double? bearingDegrees;

  /// Distance from the start of the shape in metres.
  final double? distanceAlongMeters;

  /// Non-null when [position] could not be computed.
  final String? geometryIssue;

  bool get hasGeometry => position != null;

  /// Seconds until the train reaches [toIndex], given the current simulated
  /// time in fractional minutes of the day.
  double secondsToNextStation(double minutesOfDay) =>
      ((toMinutes - minutesOfDay) * 60).clamp(0, double.infinity);

  /// Seconds until the train reaches the destination terminal.
  double secondsToDestination(double minutesOfDay) =>
      ((destinationArrivalMinutes - minutesOfDay) * 60).clamp(
        0,
        double.infinity,
      );
}
