import 'dart:math' as math;

import '../../data/models/models.dart';

const double _earthRadiusMeters = 6371008.8;

double _rad(double deg) => deg * math.pi / 180.0;
double _deg(double rad) => rad * 180.0 / math.pi;

/// True when [p] is a finite WGS84 coordinate.
bool isValidGeoPoint(GeoPoint p) =>
    p.lat.isFinite &&
    p.lng.isFinite &&
    p.lat >= -90 &&
    p.lat <= 90 &&
    p.lng >= -180 &&
    p.lng <= 180;

double _ringDistance(GeoPoint a, GeoPoint b) {
  final dLat = _rad(b.lat - a.lat);
  final dLng = _rad(b.lng - a.lng);
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(_rad(a.lat)) *
          math.cos(_rad(b.lat)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 *
      _earthRadiusMeters *
      math.asin(math.min(1.0, math.sqrt(h.toDouble())));
}

/// Great-circle interpolation between [a] and [b] at fraction [t] (0..1).
GeoPoint interpolateGreatCircle(GeoPoint a, GeoPoint b, double t) {
  final f = t.clamp(0.0, 1.0);
  final lat1 = _rad(a.lat), lon1 = _rad(a.lng);
  final lat2 = _rad(b.lat), lon2 = _rad(b.lng);
  final x1 = math.cos(lat1) * math.cos(lon1);
  final y1 = math.cos(lat1) * math.sin(lon1);
  final z1 = math.sin(lat1);
  final x2 = math.cos(lat2) * math.cos(lon2);
  final y2 = math.cos(lat2) * math.sin(lon2);
  final z2 = math.sin(lat2);
  final dot = (x1 * x2 + y1 * y2 + z1 * z2).clamp(-1.0, 1.0);
  final omega = math.acos(dot);
  if (omega < 1e-12) {
    return GeoPoint(a.lat + (b.lat - a.lat) * f, a.lng + (b.lng - a.lng) * f);
  }
  final sinO = math.sin(omega);
  final wa = math.sin((1 - f) * omega) / sinO;
  final wb = math.sin(f * omega) / sinO;
  final x = wa * x1 + wb * x2;
  final y = wa * y1 + wb * y2;
  final z = wa * z1 + wb * z2;
  final lat = _deg(math.atan2(z, math.sqrt(x * x + y * y)));
  final lng = _deg(math.atan2(y, x));
  return GeoPoint(lat, lng);
}

/// Initial bearing from [a] to [b] in degrees (0 = north, clockwise).
double bearingDegrees(GeoPoint a, GeoPoint b) {
  final lat1 = _rad(a.lat), lat2 = _rad(b.lat);
  final dLon = _rad(b.lng - a.lng);
  final y = math.sin(dLon) * math.cos(lat2);
  final x =
      math.cos(lat1) * math.sin(lat2) -
      math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
  return (_deg(math.atan2(y, x)) + 360) % 360;
}

class _Projection {
  const _Projection(this.offsetMeters, this.alongMeters);
  final double offsetMeters;
  final double alongMeters;
}

/// Projects [p] onto segment [a]–[b], which starts at [segStart] metres along
/// the route and has length [segLen].
_Projection _project(
  GeoPoint p,
  GeoPoint a,
  GeoPoint b,
  double segStart,
  double segLen,
) {
  final lat0 = _rad((a.lat + b.lat) / 2);
  const mPerDegLat = 111320.0;
  final mPerDegLng = 111320.0 * math.cos(lat0);
  final ax = 0.0, ay = 0.0;
  final bx = (b.lng - a.lng) * mPerDegLng, by = (b.lat - a.lat) * mPerDegLat;
  final px = (p.lng - a.lng) * mPerDegLng, py = (p.lat - a.lat) * mPerDegLat;
  final len2 = (bx - ax) * (bx - ax) + (by - ay) * (by - ay);
  var t = len2 <= 0
      ? 0.0
      : ((px - ax) * (bx - ax) + (py - ay) * (by - ay)) / len2;
  t = t.clamp(0.0, 1.0);
  final foot = interpolateGreatCircle(a, b, t);
  return _Projection(_ringDistance(p, foot), segStart + t * segLen);
}

/// Immutable route geometry: the shape polyline with cumulative distances and
/// the along-route position of every station.
///
/// Built once from `stations-geo.json`. Returns `null` from [tryBuild] when the
/// geometry is unusable (missing coordinates, non-monotonic station order,
/// degenerate shape). Issues are recorded in [issues] when the route is still
/// usable, or thrown away with the result if it is not.
class RouteGeometry {
  RouteGeometry._({
    required this.shape,
    required this.cumulativeMeters,
    required this.stationAlongMeters,
    required this.issues,
  });

  final List<GeoPoint> shape;

  /// cumulativeMeters[i] = distance from shape.first to shape[i].
  final List<double> cumulativeMeters;

  /// stationAlongMeters[s] = distance from shape.first to station [s].
  final List<double> stationAlongMeters;

  final List<String> issues;

  double get lengthMeters => cumulativeMeters.last;

  int get stationCount => stationAlongMeters.length;

  static RouteGeometry? tryBuild({
    required List<GeoPoint> shape,
    required List<GeoPoint?> stationLocations,
  }) {
    final issues = <String>[];
    final clean = <GeoPoint>[];
    for (final p in shape) {
      if (!isValidGeoPoint(p)) {
        issues.add('invalid shape point removed: $p');
        continue;
      }
      if (clean.isNotEmpty && clean.last == p) continue;
      clean.add(p);
    }
    if (clean.length < 2) return null;

    final cumulative = <double>[0];
    for (var i = 1; i < clean.length; i++) {
      cumulative.add(cumulative.last + _ringDistance(clean[i - 1], clean[i]));
    }
    if (cumulative.last <= 0) return null;

    final along = <double>[];
    for (var s = 0; s < stationLocations.length; s++) {
      final loc = stationLocations[s];
      if (loc == null || !isValidGeoPoint(loc)) return null;
      var bestOffset = double.infinity;
      var bestAlong = 0.0;
      for (var i = 0; i < clean.length - 1; i++) {
        final segLen = cumulative[i + 1] - cumulative[i];
        if (segLen <= 0) continue;
        final proj = _project(
          loc,
          clean[i],
          clean[i + 1],
          cumulative[i],
          segLen,
        );
        if (proj.offsetMeters < bestOffset) {
          bestOffset = proj.offsetMeters;
          bestAlong = proj.alongMeters;
        }
      }
      if (bestOffset.isInfinite) return null;
      if (bestOffset > 200) {
        issues.add(
          'station $s is ${bestOffset.toStringAsFixed(1)} m from shape',
        );
      }
      along.add(bestAlong);
    }

    for (var s = 1; s < along.length; s++) {
      if (along[s] <= along[s - 1]) {
        // Station order is not monotonic along the shape: unusable.
        return null;
      }
    }

    return RouteGeometry._(
      shape: List.unmodifiable(clean),
      cumulativeMeters: List.unmodifiable(cumulative),
      stationAlongMeters: List.unmodifiable(along),
      issues: List.unmodifiable(issues),
    );
  }

  int _segmentIndexAt(double distance) {
    final d = distance.clamp(0.0, lengthMeters);
    var lo = 0;
    var hi = cumulativeMeters.length - 2;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (cumulativeMeters[mid] <= d) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }

  /// Point on the shape at [distance] metres from the start of the shape.
  GeoPoint pointAtDistance(double distance) {
    final d = distance.clamp(0.0, lengthMeters);
    final i = _segmentIndexAt(d);
    final segLen = cumulativeMeters[i + 1] - cumulativeMeters[i];
    if (segLen <= 0) return shape[i];
    final t = (d - cumulativeMeters[i]) / segLen;
    return interpolateGreatCircle(shape[i], shape[i + 1], t);
  }

  /// Bearing of the shape (in the shape's stored direction) at [distance].
  double bearingAtDistance(double distance) {
    final d = distance.clamp(0.0, lengthMeters);
    final i = _segmentIndexAt(d);
    return bearingDegrees(shape[i], shape[i + 1]);
  }

  /// Route length between station [fromIndex] and station [toIndex].
  double distanceBetweenStations(int fromIndex, int toIndex) =>
      (stationAlongMeters[toIndex] - stationAlongMeters[fromIndex]).abs();

  /// Position between station [fromIndex] and [toIndex] at temporal [progress]
  /// (0..1). Works in both directions of travel.
  GeoPoint pointBetween(int fromIndex, int toIndex, double progress) {
    final a = stationAlongMeters[fromIndex];
    final b = stationAlongMeters[toIndex];
    return pointAtDistance(a + (b - a) * progress.clamp(0.0, 1.0));
  }

  /// Bearing of travel from station [fromIndex] to [toIndex] at [progress].
  double bearingBetween(int fromIndex, int toIndex, double progress) {
    final a = stationAlongMeters[fromIndex];
    final b = stationAlongMeters[toIndex];
    final d = a + (b - a) * progress.clamp(0.0, 1.0);
    final forward = bearingAtDistance(d);
    return b < a ? (forward + 180) % 360 : forward;
  }
}
