import 'package:flutter/foundation.dart';

import '../../data/models/models.dart';
import 'simulated_train.dart';
import 'simulation_speed.dart';

/// Attribution of positions. Simulations are never labelled live GPS.
enum PositionSourceStatus {
  scheduledSimulation('scheduled_simulation', 'simulation'),
  verifiedRealtime('verified_realtime', 'live'),
  cached('cached', 'cached'),
  unavailable('unavailable', 'unavailable');

  const PositionSourceStatus(this.code, this.key);
  final String code;
  final String key;
}

/// Immutable snapshot of the whole line at one simulated instant. Shared by
/// every renderer (schematic, geographic map, 3D, home preview, details).
@immutable
class SimulationSnapshot {
  const SimulationSnapshot({
    required this.time,
    required this.scheduleType,
    required this.trains,
    required this.geometryAvailable,
    required this.generatedAt,
    this.source = PositionSourceStatus.scheduledSimulation,
  });

  /// Simulated time (Tehran transit clock).
  final DateTime time;
  final ScheduleType scheduleType;
  final List<SimulatedTrain> trains;
  final bool geometryAvailable;

  /// Real wall-clock time at which this snapshot was produced.
  final DateTime generatedAt;
  final PositionSourceStatus source;

  List<SimulatedTrain> inDirection(Direction direction) => [
    for (final t in trains)
      if (t.direction == direction) t,
  ];

  SimulatedTrain? byId(String? id) {
    if (id == null) return null;
    for (final t in trains) {
      if (t.id == id) return t;
    }
    return null;
  }
}

/// Playback state of the shared simulation clock and its viewers.
@immutable
class SimulationState {
  const SimulationState({
    required this.time,
    required this.speed,
    required this.playing,
    required this.followingRealTime,
    this.directionFilter,
    this.selectedTrainId,
    this.followedTrainId,
  });

  final DateTime time;
  final SimulationSpeed speed;
  final bool playing;

  /// True while the clock is anchored to the real Asia/Tehran time at 1×.
  final bool followingRealTime;

  /// When set, only trains of this direction are shown.
  final Direction? directionFilter;

  /// Train whose info card is open.
  final String? selectedTrainId;

  /// Train the map camera follows.
  final String? followedTrainId;

  bool get isLive => followingRealTime && speed == SimulationSpeed.x1;

  SimulationState copyWith({
    DateTime? time,
    SimulationSpeed? speed,
    bool? playing,
    bool? followingRealTime,
    Direction? directionFilter,
    bool clearDirectionFilter = false,
    String? selectedTrainId,
    bool clearSelectedTrain = false,
    String? followedTrainId,
    bool clearFollowedTrain = false,
  }) => SimulationState(
    time: time ?? this.time,
    speed: speed ?? this.speed,
    playing: playing ?? this.playing,
    followingRealTime: followingRealTime ?? this.followingRealTime,
    directionFilter: clearDirectionFilter
        ? null
        : (directionFilter ?? this.directionFilter),
    selectedTrainId: clearSelectedTrain
        ? null
        : (selectedTrainId ?? this.selectedTrainId),
    followedTrainId: clearFollowedTrain
        ? null
        : (followedTrainId ?? this.followedTrainId),
  );
}
