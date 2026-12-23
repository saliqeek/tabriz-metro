import '../../data/models/models.dart';

/// Where a trip is at a given time, in travel order.
class TemporalProgress {
  const TemporalProgress({
    required this.fromIndex,
    required this.toIndex,
    required this.progress,
    required this.fromMinutes,
    required this.toMinutes,
  });

  /// Station the train left last (or is standing at, progress == 0).
  final int fromIndex;

  /// Station the train is heading to.
  final int toIndex;

  /// 0..1 fraction of the segment's scheduled running time elapsed.
  final double progress;

  /// Scheduled departure from [fromIndex] (minutes since midnight).
  final int fromMinutes;

  /// Scheduled arrival at [toIndex] (minutes since midnight).
  final int toMinutes;
}

/// Travel order of station indices for [direction]:
/// 0 → 17 toward Noor, 17 → 0 toward Eyl Goli.
List<int> travelOrder(Direction direction, int stationCount) =>
    direction == Direction.towardNoor
    ? List<int>.generate(stationCount, (i) => i)
    : List<int>.generate(stationCount, (i) => stationCount - 1 - i);

/// Preserves a station's passage time as a single instant even when the train
/// is standing at a station (progress 0) or arrives at the destination.
///
/// Pure function of the trip's own station times; no interpolation across
/// stations beyond the actual segment times of the same trip.
TemporalProgress? locateOnTrip({
  required Trip trip,
  required List<int> order,
  required double minutesOfDay,
}) {
  if (order.length < 2) return null;
  for (var k = 0; k < order.length - 1; k++) {
    final a = trip.at(order[k]);
    final b = trip.at(order[k + 1]);
    if (b <= a) continue;
    if (minutesOfDay >= a && minutesOfDay < b) {
      final p = ((minutesOfDay - a) / (b - a)).clamp(0.0, 1.0);
      return TemporalProgress(
        fromIndex: order[k],
        toIndex: order[k + 1],
        progress: p,
        fromMinutes: a,
        toMinutes: b,
      );
    }
  }
  return null;
}

/// Remaining stops (segments) from station [stationIndex] to the end of
/// [order].
int stopsRemaining(List<int> order, int stationIndex) {
  final pos = order.indexOf(stationIndex);
  if (pos < 0) return 0;
  return order.length - 1 - pos;
}
