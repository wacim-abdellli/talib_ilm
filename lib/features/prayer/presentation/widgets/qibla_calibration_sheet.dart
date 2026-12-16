import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/services/compass_service.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/utils/magnetic_declination.dart';
import '../../../../shared/widgets/app_card.dart';

/// Interactive modal sheet guiding the user through Figure-8 magnetometer
/// calibration, magnetic interference checks, and True-North Qibla verification.
class QiblaCalibrationSheet extends StatefulWidget {
  final LocationResult location;
  final CompassReading? reading;
  final double? qiblaDirection;

  const QiblaCalibrationSheet({
    super.key,
    required this.location,
    required this.reading,
    required this.qiblaDirection,
  });

  static Future<void> show(
    BuildContext context, {
    required LocationResult location,
    required CompassReading? reading,
    required double? qiblaDirection,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QiblaCalibrationSheet(
        location: location,
        reading: reading,
        qiblaDirection: qiblaDirection,
      ),
    );
  }

  @override
  State<QiblaCalibrationSheet> createState() => _QiblaCalibrationSheetState();
}

class _QiblaCalibrationSheetState extends State<QiblaCalibrationSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _figure8Controller;

  @override
  void initState() {
    super.initState();
    _figure8Controller = AnimationController(
      vsync: this,
      duration: AppMotion.toast,
    )..repeat();
  }

  @override
  void dispose() {
    _figure8Controller.dispose();
    super.dispose();
  }

  String _calibrationLabel(CompassReading? r) {
    if (r == null) return 'جاري القراءة...';
    if (!r.isSensorAvailable) return 'مستشعر البوصلة غير متوفر';
    if (r.magneticInterference) return 'يوجد تداخل مغناطيسي قريب';
    switch (r.calibration) {
      case CompassCalibrationLevel.high:
        return 'دقة عالية ومستقرة';
      case CompassCalibrationLevel.medium:
        return 'دقة متوسطة (يُستحسن المعايرة)';
      case CompassCalibrationLevel.low:
        return 'دقة منخفضة (حرّك الهاتف ∞)';
      case CompassCalibrationLevel.uncalibrated:
        return 'تحتاج إلى معايرة فورية (∞)';
      case CompassCalibrationLevel.unavailable:
        return 'مستشعر البوصلة غير متوفر';
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final reading = widget.reading;
    final estimate = MagneticDeclination.estimate(
      widget.location.latitude,
      widget.location.longitude,
    );
    final appliedDeclination =
        reading?.declinationDeg ?? estimate.declinationDeg;
    final declSign = appliedDeclination >= 0 ? '+' : '';
    final fieldText = reading?.fieldStrengthMicroTesla != null
        ? '${reading!.fieldStrengthMicroTesla!.toStringAsFixed(0)} ميكروتسلا'
        : '—';

    return SafeArea(
      child: Container(
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: AppRadius.sheetTopRadius,
          border: Border.all(color: palette.border),
        ),
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.xl,
          AppSpace.md,
          AppSpace.xl,
          AppSpace.xl,
        ),
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: AppSize.headerBadge,
                  height: AppSpace.xs,
                  decoration: BoxDecoration(
                    color: palette.border,
                    borderRadius: AppRadius.pillRadius,
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'معايرة البوصلة وفحص الدقة',
                      style: textTheme.titleHeavy.copyWith(color: palette.text),
                    ),
                  ),
                  IconButton(
                    tooltip: 'إغلاق',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      size: AppIcon.md,
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.sm),

              // Animated Figure-8 calibration demonstration
              AppCard(
                color: palette.surfaceMuted,
                border: Border.all(color: palette.border),
                padding: const EdgeInsetsDirectional.all(AppSpace.md),
                child: Column(
                  children: [
                    SizedBox(
                      height: AppSize.navH + AppSpace.lg,
                      width: double.infinity,
                      child: AnimatedBuilder(
                        animation: _figure8Controller,
                        builder: (context, _) => CustomPaint(
                          painter: _Figure8Painter(
                            progress: _figure8Controller.value,
                            palette: palette,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      'حرّك هاتفك في الهواء على شكل رقم 8 (∞) ثلاث مرات وأنت تدوّره برفق',
                      textAlign: TextAlign.center,
                      style: textTheme.captionBold.copyWith(color: palette.gold),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),

              _TipTile(
                icon: Icons.screen_rotation_rounded,
                title: 'أبقِ الهاتف مسطحاً أفقياً',
                subtitle: 'استعن بمؤشر التوازن في وسط البوصلة لدقة قصوى.',
              ),
              const SizedBox(height: AppSpace.xs),
              _TipTile(
                icon: Icons.phonelink_erase_rounded,
                title: 'تجنّب الأغطية المغناطيسية والمعادن',
                subtitle:
                    'انزع الغلاف المغناطيسي وابتعد عن الحواسيب والسيارات والمكبرات الصوتية.',
              ),
              const SizedBox(height: AppSpace.xs),
              _TipTile(
                icon: Icons.explore_rounded,
                title: 'التحقق بالشمال الحقيقي',
                subtitle: widget.qiblaDirection != null
                    ? 'القبلة عند ${widget.qiblaDirection!.toStringAsFixed(1)}° (${arabicCardinalDirection(widget.qiblaDirection!)}) بالنسبة للشمال الحقيقي.'
                    : 'القبلة محسوبة بالنسبة للشمال الحقيقي بعد تصحيح الانحراف المغناطيسي.',
              ),
              const SizedBox(height: AppSpace.md),

              // Live telemetry diagnostics box
              Container(
                padding: const EdgeInsetsDirectional.all(AppSpace.md),
                decoration: BoxDecoration(
                  color: palette.surfaceRaised,
                  borderRadius: AppRadius.mdRadius,
                  border: Border.all(color: palette.border),
                ),
                child: Column(
                  children: [
                    _DiagnosticRow(
                      label: 'حالة المستشعر',
                      value: _calibrationLabel(reading),
                      valueColor: (reading != null && reading.needsCalibration)
                          ? palette.error
                          : palette.success,
                    ),
                    const SizedBox(height: AppSpace.xs),
                    _DiagnosticRow(
                      label: 'المجال المغناطيسي المقاس',
                      value: '$fieldText (الطبيعي 22–68)',
                      valueColor: reading?.magneticInterference == true
                          ? palette.error
                          : palette.text,
                    ),
                    const SizedBox(height: AppSpace.xs),
                    _DiagnosticRow(
                      label: 'تصحيح الانحراف المغناطيسي',
                      value: '$declSign${appliedDeclination.toStringAsFixed(1)}° تلقائياً',
                      valueColor: palette.text,
                    ),
                    const SizedBox(height: AppSpace.xs),
                    _DiagnosticRow(
                      label: 'مصدر الإحداثيات',
                      value: '${widget.location.city} • ${widget.location.sourceLabel}',
                      valueColor: widget.location.isFallback
                          ? palette.gold
                          : palette.textMuted,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _TipTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: AppSize.headerBadge,
          height: AppSize.headerBadge,
          decoration: BoxDecoration(
            color: palette.goldSoft,
            borderRadius: AppRadius.mdRadius,
          ),
          alignment: AlignmentDirectional.center,
          child: Icon(icon, size: AppIcon.md, color: palette.gold),
        ),
        const SizedBox(width: AppSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.labelBold.copyWith(color: palette.text)),
              const SizedBox(height: AppSpace.xxs),
              Text(
                subtitle,
                style: textTheme.caption.copyWith(color: palette.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DiagnosticRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _DiagnosticRow({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: textTheme.caption.copyWith(color: palette.textMuted)),
        const SizedBox(width: AppSpace.sm),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: textTheme.captionBold.copyWith(color: valueColor),
          ),
        ),
      ],
    );
  }
}

class _Figure8Painter extends CustomPainter {
  final double progress;
  final AppPalette palette;

  const _Figure8Painter({
    required this.progress,
    required this.palette,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final rx = math.min(size.width * 0.34, 84.0);
    final ry = math.min(size.height * 0.36, 28.0);

    final trackPath = Path();
    const steps = 60;
    for (int i = 0; i <= steps; i++) {
      final t = (i / steps) * 2 * math.pi;
      final x = cx + rx * math.sin(t);
      final y = cy + ry * math.sin(2 * t);
      if (i == 0) {
        trackPath.moveTo(x, y);
      } else {
        trackPath.lineTo(x, y);
      }
    }
    trackPath.close();

    final trackPaint = Paint()
      ..color = palette.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawPath(trackPath, trackPaint);

    final t = progress * 2 * math.pi;
    final dotCenter = Offset(
      cx + rx * math.sin(t),
      cy + ry * math.sin(2 * t),
    );
    canvas.drawCircle(
      dotCenter,
      10,
      Paint()..color = palette.goldSoft,
    );
    canvas.drawCircle(
      dotCenter,
      5,
      Paint()..color = palette.gold,
    );
  }

  @override
  bool shouldRepaint(covariant _Figure8Painter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.palette != palette;
}
