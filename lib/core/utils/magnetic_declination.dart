import 'dart:math' as math;

/// Offline geomagnetic estimate computed from spherical harmonic coefficients.
class GeomagneticEstimate {
  /// Magnetic declination in degrees (+ East, - West).
  /// `trueNorthHeading = magneticHeading + declinationDeg`.
  final double declinationDeg;

  /// Expected local geomagnetic field intensity |B| in microteslas (µT).
  final double expectedFieldStrengthUt;

  const GeomagneticEstimate({
    required this.declinationDeg,
    required this.expectedFieldStrengthUt,
  });
}

/// Sample derived from 3D accelerometer + magnetometer vectors.
class Compass3dSample {
  /// Magnetic azimuth of the device top edge (+Y) in [0, 360).
  final double magneticHeadingDeg;

  /// Tilt magnitude from horizontal plane in degrees (0 = flat, 90 = upright).
  final double tiltDeg;

  /// Signed pitch angle in degrees (+ top raised, - top lowered).
  final double pitchDeg;

  /// Signed roll angle in degrees (+ right edge down, - right edge up).
  final double rollDeg;

  /// Measured total magnetic field intensity |B| in microteslas (µT).
  final double fieldStrengthUt;

  const Compass3dSample({
    required this.magneticHeadingDeg,
    required this.tiltDeg,
    required this.pitchDeg,
    required this.rollDeg,
    required this.fieldStrengthUt,
  });
}

/// Offline World Magnetic Model (WMM-2025, degrees 1..6) geomagnetic declination
/// and 3D compass vector / circular angle math utilities.
class MagneticDeclination {
  MagneticDeclination._();

  // WMM-2025 Schmidt semi-normalized Gauss coefficients g_n^m and h_n^m (nT).
  static const List<List<double>> _g = [
    [],
    [-29351.8, -1410.8],
    [-2556.6, 2951.1, 1649.3],
    [1361.0, -2404.1, 1243.8, 453.6],
    [895.0, 799.5, 55.7, -281.1, 12.1],
    [-233.2, 368.9, 187.2, -138.7, -142.0, 20.9],
    [64.4, 63.8, 76.9, -115.7, -40.9, 14.9, -60.7],
  ];

  static const List<List<double>> _h = [
    [],
    [0.0, 4545.4],
    [0.0, -3133.6, -815.1],
    [0.0, -56.6, 237.5, -549.5],
    [0.0, 278.6, -133.9, 212.0, -375.6],
    [0.0, 45.4, 220.2, -122.9, 43.0, 106.1],
    [0.0, -18.4, 16.8, 48.8, -59.8, 10.9, -72.9],
  ];

  /// Computes geomagnetic declination and expected local field intensity |B| (µT)
  /// purely offline for any valid geographic coordinate.
  static GeomagneticEstimate estimate(double latitudeDeg, double longitudeDeg) {
    if (!latitudeDeg.isFinite || !longitudeDeg.isFinite) {
      return const GeomagneticEstimate(
        declinationDeg: 0.0,
        expectedFieldStrengthUt: 45.0,
      );
    }

    final clampedLat = latitudeDeg.clamp(-89.9, 89.9);
    final phi = clampedLat * (math.pi / 180.0);
    final lam = longitudeDeg * (math.pi / 180.0);
    final theta = (math.pi / 2.0) - phi;
    final st = math.sin(theta);
    final ct = math.cos(theta);

    if (st.abs() < 1e-4) {
      return const GeomagneticEstimate(
        declinationDeg: 0.0,
        expectedFieldStrengthUt: 58.0,
      );
    }

    const maxDegree = 6;
    final p = List.generate(
      maxDegree + 1,
      (_) => List<double>.filled(maxDegree + 1, 0.0),
    );
    final dp = List.generate(
      maxDegree + 1,
      (_) => List<double>.filled(maxDegree + 1, 0.0),
    );
    p[0][0] = 1.0;

    for (int n = 1; n <= maxDegree; n++) {
      for (int m = 0; m <= n; m++) {
        if (m == n) {
          if (n == 1) {
            p[1][1] = st;
            dp[1][1] = ct;
          } else {
            final k = math.sqrt((2.0 * n - 1.0) / (2.0 * n));
            p[n][n] = k * st * p[n - 1][n - 1];
            dp[n][n] = k * (ct * p[n - 1][n - 1] + st * dp[n - 1][n - 1]);
          }
        } else if (m == n - 1) {
          final k = math.sqrt(2.0 * n - 1.0);
          p[n][m] = k * ct * p[n - 1][m];
          dp[n][m] = k * (-st * p[n - 1][m] + ct * dp[n - 1][m]);
        } else {
          final denom = (n * n - m * m).toDouble();
          final k1 = (2.0 * n - 1.0) / math.sqrt(denom);
          final k2 = math.sqrt((((n - 1) * (n - 1)) - (m * m)) / denom);
          p[n][m] = k1 * ct * p[n - 1][m] - k2 * p[n - 2][m];
          dp[n][m] =
              k1 * (-st * p[n - 1][m] + ct * dp[n - 1][m]) - k2 * dp[n - 2][m];
        }
      }
    }

    var x = 0.0;
    var y = 0.0;
    var z = 0.0;
    for (int n = 1; n <= maxDegree; n++) {
      for (int m = 0; m <= n; m++) {
        final cm = math.cos(m * lam);
        final sm = math.sin(m * lam);
        final ghCos = _g[n][m] * cm + _h[n][m] * sm;
        x += ghCos * dp[n][m];
        z -= (n + 1) * ghCos * p[n][m];
        if (m > 0) {
          y += m * (_g[n][m] * sm - _h[n][m] * cm) * p[n][m];
        }
      }
    }
    y /= st;

    final declDeg = math.atan2(y, x) * (180.0 / math.pi);
    final fieldUt = math.sqrt(x * x + y * y + z * z) / 1000.0;
    return GeomagneticEstimate(
      declinationDeg: declDeg.isFinite ? declDeg : 0.0,
      expectedFieldStrengthUt:
          fieldUt.isFinite ? fieldUt.clamp(20.0, 75.0) : 45.0,
    );
  }
}

/// Normalizes any finite angle in degrees into [0, 360).
double normalizeDegrees(double deg) {
  if (!deg.isFinite) return 0.0;
  final wrapped = deg % 360.0;
  return wrapped < 0 ? wrapped + 360.0 : wrapped;
}

/// Returns shortest signed angular offset in (-180, 180] from [fromDeg] to [toDeg].
/// Positive means turn clockwise (right); negative means turn counter-clockwise (left).
double signedAngularDelta(double fromDeg, double toDeg) {
  final a = normalizeDegrees(fromDeg);
  final b = normalizeDegrees(toDeg);
  var delta = b - a;
  while (delta <= -180.0) {
    delta += 360.0;
  }
  while (delta > 180.0) {
    delta -= 360.0;
  }
  return delta;
}

/// Speed-adaptive circular EMA filter across the 0/360 seam.
double shortestStepSmooth(
  double currentDeg,
  double targetDeg, {
  double minAlpha = 0.16,
  double maxAlpha = 0.50,
}) {
  final delta = signedAngularDelta(currentDeg, targetDeg);
  final absDelta = delta.abs();
  final double alpha;
  if (absDelta < 2.5) {
    alpha = minAlpha;
  } else if (absDelta > 20.0) {
    alpha = maxAlpha;
  } else {
    final t = (absDelta - 2.5) / 17.5;
    alpha = minAlpha + (maxAlpha - minAlpha) * t;
  }
  return normalizeDegrees(currentDeg + delta * alpha);
}

/// Computes tilt-compensated 3D ENU heading from accelerometer & magnetometer vectors.
/// Returns `null` if either sensor vector is degenerate or non-finite.
Compass3dSample? compute3dTiltCompensatedHeading({
  required double ax,
  required double ay,
  required double az,
  required double mx,
  required double my,
  required double mz,
}) {
  if (!ax.isFinite ||
      !ay.isFinite ||
      !az.isFinite ||
      !mx.isFinite ||
      !my.isFinite ||
      !mz.isFinite) {
    return null;
  }

  final normA = math.sqrt(ax * ax + ay * ay + az * az);
  final fieldStrengthUt = math.sqrt(mx * mx + my * my + mz * mz);
  if (normA < 0.05 || fieldStrengthUt < 1.0) {
    return null;
  }

  final gX = ax / normA;
  final gY = ay / normA;
  final gZ = az / normA;

  // East = MagneticField x Gravity
  final ex = my * gZ - mz * gY;
  final ey = mz * gX - mx * gZ;
  final ez = mx * gY - my * gX;
  final normE = math.sqrt(ex * ex + ey * ey + ez * ez);
  if (normE < 0.05) {
    return null;
  }

  final eX = ex / normE;
  final eY = ey / normE;
  final eZ = ez / normE;

  // North = Gravity x East
  final nY = gZ * eX - gX * eZ;
  final nZ = gX * eY - gY * eX;

  // Normally track +Y (top edge of phone); if held nearly upright (< -65 deg pitch),
  // smoothly use back of phone (-Z) so looking forward still resolves azimuth.
  final pitchRad = math.asin((-gY).clamp(-1.0, 1.0));
  final pitchDeg = pitchRad * (180.0 / math.pi);
  final rollDeg = math.atan2(gX, gZ) * (180.0 / math.pi);
  final tiltDeg =
      math.acos(gZ.abs().clamp(-1.0, 1.0)) * (180.0 / math.pi);

  final double eastComp;
  final double northComp;
  if (tiltDeg > 68.0) {
    // Use back (-Z) when tilted up toward user, or (+Z) when nose-tilted down
    final sign = gY >= 0.0 ? -1.0 : 1.0;
    eastComp = sign * eZ;
    northComp = sign * nZ;
  } else {
    eastComp = eY;
    northComp = nY;
  }

  final headingDeg = normalizeDegrees(
    math.atan2(eastComp, northComp) * (180.0 / math.pi),
  );

  return Compass3dSample(
    magneticHeadingDeg: headingDeg,
    tiltDeg: tiltDeg,
    pitchDeg: pitchDeg,
    rollDeg: rollDeg,
    fieldStrengthUt: fieldStrengthUt,
  );
}

/// Checks whether measured magnetic field intensity indicates nearby metal or magnets.
bool hasMagneticInterference(
  double fieldStrengthUt, {
  double? expectedFieldStrengthUt,
}) {
  if (!fieldStrengthUt.isFinite || fieldStrengthUt <= 0) return false;
  if (fieldStrengthUt < 18.0 || fieldStrengthUt > 82.0) return true;
  if (expectedFieldStrengthUt != null && expectedFieldStrengthUt.isFinite) {
    final ratio = fieldStrengthUt / expectedFieldStrengthUt.clamp(20.0, 75.0);
    return ratio < 0.55 || ratio > 1.48;
  }
  return false;
}

/// Maps compass bearing [0, 360) to concise Arabic 8-wind cardinal description.
String arabicCardinalDirection(double degrees) {
  final norm = normalizeDegrees(degrees);
  const dirs = [
    'الشمال',
    'الشمال الشرقي',
    'الشرق',
    'الجنوب الشرقي',
    'الجنوب',
    'الجنوب الغربي',
    'الغرب',
    'الشمال الغربي',
  ];
  final idx = ((norm + 22.5) ~/ 45.0) % 8;
  return dirs[idx];
}
