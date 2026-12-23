/// Playback speeds supported by the shared simulation clock.
enum SimulationSpeed {
  x025(0.25, '0.25×'),
  x05(0.5, '0.5×'),
  x1(1, '1×'),
  x2(2, '2×'),
  x5(5, '5×'),
  x10(10, '10×');

  const SimulationSpeed(this.factor, this.label);

  final double factor;
  final String label;
}
