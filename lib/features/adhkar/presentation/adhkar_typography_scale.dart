/// Canonical scale bounds, steppers, and presets for Adhkar session typography.
abstract final class AdhkarTypographyScale {
  static const double minimum = 0.50;
  static const double maximum = 1.60;
  static const double step = 0.05;
  static const double defaultScale = 0.55;

  static const List<double> presets = [
    0.60,
    0.80,
    1.00,
    1.30,
  ];
}
