import 'simulation_speed.dart';

/// Pure-Dart playback clock for the shared simulation.
///
/// Simulated time is always recomputed from an anchor and the real elapsed
/// time: `sim = anchorSim + (accumReal - anchorReal) * speed`. It never adds
/// per-frame increments to the previous simulated time, so there is no
/// cumulative drift. Driving the clock is the caller's job (`tick` is called
/// per frame with the real frame delta).
class SimulationClock {
  SimulationClock({
    required DateTime initialTime,
    DateTime Function()? wallClock,
    SimulationSpeed speed = SimulationSpeed.x1,
    bool playing = true,
    bool followingRealTime = true,
  }) : _wallClock = wallClock,
       _simTime = initialTime,
       _anchorSim = initialTime,
       _speed = speed,
       _playing = playing,
       _followingRealTime = followingRealTime;

  final DateTime Function()? _wallClock;

  DateTime _simTime;
  int _accumRealUs = 0;
  int _anchorRealUs = 0;
  DateTime _anchorSim;
  SimulationSpeed _speed;
  bool _playing;
  bool _followingRealTime;

  DateTime get time => _simTime;
  SimulationSpeed get speed => _speed;
  bool get playing => _playing;
  bool get followingRealTime => _followingRealTime;

  /// Advance the clock by one real frame delta.
  void tick(Duration delta) {
    if (delta <= Duration.zero) return;
    if (!_playing) return;
    _accumRealUs += delta.inMicroseconds;
    if (_followingRealTime &&
        _speed == SimulationSpeed.x1 &&
        _wallClock != null) {
      // Anchored to the wall clock: no drift, and resumes correctly after the
      // app was paused in the background.
      _simTime = _wallClock();
      _anchorSim = _simTime;
      _anchorRealUs = _accumRealUs;
      return;
    }
    _simTime = _compute();
  }

  DateTime _compute() {
    final elapsedUs = _accumRealUs - _anchorRealUs;
    return _anchorSim.add(
      Duration(microseconds: (elapsedUs * _speed.factor).round()),
    );
  }

  void _reanchor() {
    _anchorSim = _simTime;
    _anchorRealUs = _accumRealUs;
  }

  void play() {
    if (_playing) return;
    _reanchor();
    _playing = true;
  }

  void pause() {
    if (!_playing) return;
    _simTime = _compute();
    _reanchor();
    _playing = false;
  }

  /// Pause and leave the clock where it is.
  void stop() => pause();

  void seek(DateTime time) {
    _simTime = time;
    _anchorSim = time;
    _anchorRealUs = _accumRealUs;
    _followingRealTime = false;
  }

  void step(Duration delta) {
    final base = _playing ? _compute() : _simTime;
    seek(base.add(delta));
  }

  void setSpeed(SimulationSpeed speed) {
    _simTime = _playing ? _compute() : _simTime;
    _reanchor();
    _speed = speed;
    if (speed != SimulationSpeed.x1) _followingRealTime = false;
  }

  /// Jump back to the real time, 1×, playing.
  void resetToRealTime(DateTime realNow) {
    _speed = SimulationSpeed.x1;
    _playing = true;
    _followingRealTime = true;
    _simTime = realNow;
    _anchorSim = realNow;
    _anchorRealUs = _accumRealUs;
  }

  /// Change the calendar date, keeping the time of day.
  void selectDate(DateTime date) {
    final base = _playing ? _compute() : _simTime;
    seek(
      DateTime(
        date.year,
        date.month,
        date.day,
        base.hour,
        base.minute,
        base.second,
        base.millisecond,
      ),
    );
  }

  /// Change the time of day, keeping the date.
  void selectTime(int hour, int minute) {
    final base = _playing ? _compute() : _simTime;
    seek(DateTime(base.year, base.month, base.day, hour, minute));
  }
}
