import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../app/theme/app_palette.dart';

class AstrolabeCompass extends StatelessWidget {
  final double heading;
  final double? qiblaDirection;
  final bool isAligned;
  final double pitchDegrees;
  final double rollDegrees;
  final bool showLevelIndicator;
  final bool hasMagneticInterference;
  final bool uprightMarkers;
  final double dialSize;

  const AstrolabeCompass({
    super.key,
    required this.heading,
    required this.qiblaDirection,
    required this.isAligned,
    this.pitchDegrees = 0.0,
    this.rollDegrees = 0.0,
    this.showLevelIndicator = false,
    this.hasMagneticInterference = false,
    this.uprightMarkers = false,
    this.dialSize = 310.0,
    Color? gold,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final gold = palette.gold;
    final scale = dialSize / 310.0;
    final kaabaOrbitOffset = -114.0 * scale;
    final kaabaBadgeSize = 44.0 * scale;

    final Color pointerColor;
    if (hasMagneticInterference) {
      pointerColor = palette.error;
    } else if (isAligned) {
      pointerColor = gold;
    } else {
      pointerColor = palette.text;
    }

    return Container(
      width: dialSize,
      height: dialSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: palette.shadow,
      ),
      child: Stack(
        alignment: AlignmentDirectional.center,
        children: [
          // Fixed Top Alignment Needle Pointer
          Positioned(
            top: 4 * scale,
            child: Icon(
              Icons.arrow_drop_down_rounded,
              size: AppIcon.xl,
              color: pointerColor,
            ),
          ),

          // Rotating Dial with Compass Ring & Kaaba
          Transform.rotate(
            angle: -heading * (math.pi / 180),
            child: SizedBox(
              width: dialSize,
              height: dialSize,
              child: Stack(
                alignment: AlignmentDirectional.center,
                children: [
                  // Astrolabe dial canvas
                  CustomPaint(
                    size: Size(dialSize, dialSize),
                    painter: AstrolabeDialPainter(
                      palette: palette,
                      hasMagneticInterference: hasMagneticInterference,
                    ),
                  ),

                  // Cardinal points in Cairo bold
                  _buildCardinalDirection(context, 'ش', 0, gold, scale),
                  _buildCardinalDirection(
                      context, 'شر', 90, palette.textMuted, scale),
                  _buildCardinalDirection(
                      context, 'ج', 180, palette.textMuted, scale),
                  _buildCardinalDirection(
                      context, 'غر', 270, palette.textMuted, scale),

                  // Kaaba Target Icon on outer orbit
                  if (qiblaDirection != null)
                    Transform.rotate(
                      angle: (qiblaDirection!) * (math.pi / 180),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Transform.translate(
                            offset: Offset(0, kaabaOrbitOffset),
                            child: Transform.rotate(
                              angle: uprightMarkers
                                  ? (heading - qiblaDirection!) *
                                      (math.pi / 180)
                                  : -(qiblaDirection!) * (math.pi / 180),
                              child: Container(
                                width: kaabaBadgeSize,
                                height: kaabaBadgeSize,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isAligned
                                      ? gold
                                      : palette.surfaceRaised,
                                  border: Border.all(
                                    color: hasMagneticInterference
                                        ? palette.error
                                        : gold,
                                    width: 1.5,
                                  ),
                                  boxShadow: palette.shadow,
                                ),
                                child: Icon(
                                  Icons.mosque_rounded,
                                  size: AppIcon.md,
                                  color: isAligned ? palette.onGold : gold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Inner Qibla needle
                  if (qiblaDirection != null)
                    Transform.rotate(
                      angle: (qiblaDirection!) * (math.pi / 180),
                      child: CustomPaint(
                        size: Size(dialSize, dialSize),
                        painter: AstrolabeNeedlePainter(palette: palette),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Live horizontal spirit-level indicator at pivot when enabled
          if (showLevelIndicator) _buildLevelBubble(palette, scale),
        ],
      ),
    );
  }

  Widget _buildLevelBubble(AppPalette palette, double scale) {
    final normRoll = (rollDegrees / 40.0).clamp(-1.0, 1.0);
    final normPitch = (-pitchDegrees / 40.0).clamp(-1.0, 1.0);
    final tiltSq = normRoll * normRoll + normPitch * normPitch;
    final clampedMag = math.sqrt(tiltSq);
    final dx = clampedMag > 1.0 ? normRoll / clampedMag : normRoll;
    final dy = clampedMag > 1.0 ? normPitch / clampedMag : normPitch;
    final isLevel =
        rollDegrees.abs() <= 10.0 && pitchDegrees.abs() <= 10.0;
    final bubbleColor = hasMagneticInterference
        ? palette.error
        : (isLevel ? palette.success : palette.gold);

    return IgnorePointer(
      child: Transform.translate(
        offset: Offset(dx * 5.0 * scale, dy * 5.0 * scale),
        child: Container(
          width: 9.0 * scale,
          height: 9.0 * scale,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: bubbleColor,
          ),
        ),
      ),
    );
  }

  Widget _buildCardinalDirection(
    BuildContext context,
    String text,
    double angleDeg,
    Color color,
    double scale,
  ) {
    final radius = 95.0 * scale;
    final x = radius * math.sin(angleDeg * (math.pi / 180));
    final y = -radius * math.cos(angleDeg * (math.pi / 180));

    final label = Text(
      text,
      style: context.text.title.copyWith(
        color: color,
        fontWeight: FontWeight.bold,
      ),
    );

    return Transform.translate(
      offset: Offset(x, y),
      child: uprightMarkers
          ? Transform.rotate(
              angle: heading * (math.pi / 180),
              child: label,
            )
          : label,
    );
  }
}

/// Ornate Astrolabe dial painter with celestial double rings and tick marks.
class AstrolabeDialPainter extends CustomPainter {
  final AppPalette palette;
  final bool hasMagneticInterference;

  AstrolabeDialPainter({
    required this.palette,
    this.hasMagneticInterference = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final gold = palette.gold;
    final ringBaseColor = hasMagneticInterference ? palette.error : gold;

    // Background disc
    final discPaint = Paint()
      ..color = palette.surfaceMuted.withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius - 4, discPaint);

    // Outer double brass rings
    final ringPaint = Paint()
      ..color = ringBaseColor.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, radius - 4, ringPaint);
    canvas.drawCircle(
      center,
      radius - 16,
      ringPaint..color = ringBaseColor.withValues(alpha: 0.25),
    );

    // Inner subtle ring
    canvas.drawCircle(
      center,
      radius * 0.52,
      ringPaint..color = ringBaseColor.withValues(alpha: 0.18),
    );

    // Degree Ticks
    for (int i = 0; i < 360; i += 5) {
      final isMajor = i % 30 == 0;
      final isMedium = i % 15 == 0;
      final tickLength = isMajor ? 12.0 : (isMedium ? 8.0 : 4.0);
      final angle = (i - 90) * (math.pi / 180);

      final p1 = Offset(
        center.dx + (radius - 16 - tickLength) * math.cos(angle),
        center.dy + (radius - 16 - tickLength) * math.sin(angle),
      );
      final p2 = Offset(
        center.dx + (radius - 16) * math.cos(angle),
        center.dy + (radius - 16) * math.sin(angle),
      );

      final tickPaint = Paint()
        ..color = isMajor
            ? gold.withValues(alpha: 0.85)
            : palette.border.withValues(alpha: isMedium ? 0.6 : 0.3)
        ..strokeWidth = isMajor ? 1.5 : 1;

      canvas.drawLine(p1, p2, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant AstrolabeDialPainter oldDelegate) =>
      oldDelegate.hasMagneticInterference != hasMagneticInterference ||
      oldDelegate.palette != palette;
}

/// Dynamic Needle Painter towards Qibla.
class AstrolabeNeedlePainter extends CustomPainter {
  final AppPalette palette;
  AstrolabeNeedlePainter({required this.palette});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final scale = size.width / 310.0;
    final gold = palette.gold;

    final path = Path();
    path.moveTo(center.dx, center.dy - 88 * scale); // Needle tip
    path.lineTo(center.dx - 10 * scale, center.dy);
    path.lineTo(center.dx + 10 * scale, center.dy);
    path.close();

    // Shadow
    canvas.drawShadow(path, palette.border, 4, true);

    // Golden Needle
    final paint = Paint()
      ..color = gold
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, paint);

    // Center Gold Pivot Cap
    canvas.drawCircle(
      center,
      12 * scale,
      Paint()..color = gold,
    );
    canvas.drawCircle(
      center,
      6 * scale,
      Paint()..color = palette.bg,
    );
  }

  @override
  bool shouldRepaint(covariant AstrolabeNeedlePainter oldDelegate) =>
      oldDelegate.palette != palette;
}
