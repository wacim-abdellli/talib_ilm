import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/services/compass_service.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/utils/magnetic_declination.dart';

/// Location badge + GPS quick refresh button + fallback location alert for QiblaPage.
class QiblaLocationBar extends StatelessWidget {
  final LocationResult position;
  final bool isFacingQibla;
  final bool isRefreshingGps;
  final VoidCallback onOpenLocationSettings;
  final VoidCallback onRefreshGps;

  const QiblaLocationBar({
    super.key,
    required this.position,
    required this.isFacingQibla,
    required this.isRefreshingGps,
    required this.onOpenLocationSettings,
    required this.onRefreshGps,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final gold = palette.gold;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Semantics(
                button: true,
                label: 'تغيير مدينة القبلة الحالية: ${position.city}',
                child: InkWell(
                  onTap: onOpenLocationSettings,
                  borderRadius: AppRadius.pillRadius,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: AppSize.tap),
                    child: Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpace.lg,
                        vertical: AppSpace.xs,
                      ),
                      decoration: BoxDecoration(
                        color: isFacingQibla
                            ? palette.goldSoft
                            : palette.surfaceMuted,
                        borderRadius: AppRadius.pillRadius,
                        border: Border.all(
                          color: isFacingQibla ? gold : palette.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_city_rounded,
                            size: AppIcon.sm,
                            color: isFacingQibla ? gold : palette.textMuted,
                          ),
                          const SizedBox(width: AppSpace.xs),
                          Flexible(
                            child: Text(
                              position.city,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.captionBold.copyWith(
                                color: isFacingQibla ? gold : palette.text,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpace.xs),
                          Icon(
                            Icons.edit_location_alt_rounded,
                            size: AppIcon.sm,
                            color: isFacingQibla ? gold : palette.textSubtle,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.xs),
            IconButton(
              tooltip: 'تحديث الموقع عبر GPS',
              onPressed: isRefreshingGps ? null : onRefreshGps,
              icon: isRefreshingGps
                  ? SizedBox(
                      width: AppIcon.md,
                      height: AppIcon.md,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: gold,
                      ),
                    )
                  : Icon(
                      Icons.my_location_rounded,
                      size: AppIcon.md,
                      color: gold,
                    ),
            ),
          ],
        ),
        if (position.isFallback) ...[
          const SizedBox(height: AppSpace.xs),
          Semantics(
            button: true,
            label: 'الموقع افتراضي، اضغط لتحديد مدينتك بدقة',
            child: InkWell(
              onTap: onOpenLocationSettings,
              borderRadius: AppRadius.pillRadius,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSize.tap),
                child: Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpace.md,
                    vertical: AppSpace.xs,
                  ),
                  decoration: BoxDecoration(
                    color: palette.goldSoft,
                    borderRadius: AppRadius.pillRadius,
                    border: Border.all(color: gold),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: AppIcon.sm,
                        color: gold,
                      ),
                      const SizedBox(width: AppSpace.xs),
                      Flexible(
                        child: Text(
                          'الموقع افتراضي (مكة) • اضغط لتحديد مدينتك',
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.captionHeavy.copyWith(color: gold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Real-time turn left/right or aligned Qibla guidance banner.
class QiblaGuidanceBanner extends StatelessWidget {
  final bool isFacingQibla;
  final bool isSensorAvailable;
  final bool nearKaaba;
  final double signedDelta;
  final double qibla;

  const QiblaGuidanceBanner({
    super.key,
    required this.isFacingQibla,
    required this.isSensorAvailable,
    required this.nearKaaba,
    required this.signedDelta,
    required this.qibla,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final gold = palette.gold;

    final IconData icon;
    final String message;
    final bool highlight = nearKaaba || isFacingQibla;

    if (nearKaaba) {
      icon = Icons.mosque_rounded;
      message = 'أنت في رحاب الكعبة المشرفة';
    } else if (!isSensorAvailable) {
      icon = Icons.explore_outlined;
      message =
          'اتجه بزاوية ${qibla.toStringAsFixed(0)}° (${arabicCardinalDirection(qibla)}) عن الشمال';
    } else if (isFacingQibla) {
      icon = Icons.check_circle_rounded;
      message = 'أنت تواجه القبلة المشرفة مباشرة';
    } else if (signedDelta >= 0) {
      icon = Icons.turn_right_rounded;
      message = 'أدر الهاتف لليمين ${signedDelta.round()}°';
    } else {
      icon = Icons.turn_left_rounded;
      message = 'أدر الهاتف لليسار ${signedDelta.abs().round()}°';
    }

    return AnimatedContainer(
      duration: AppMotion.base,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.xl,
        vertical: AppSpace.sm,
      ),
      decoration: BoxDecoration(
        color: highlight ? palette.goldSoft : palette.surfaceMuted,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: highlight ? gold : palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: AppIcon.md,
            color: highlight ? gold : palette.textMuted,
          ),
          const SizedBox(width: AppSpace.sm),
          Flexible(
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: (highlight ? textTheme.bodyHeavy : textTheme.bodyBold)
                  .copyWith(color: highlight ? gold : palette.text),
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive sensor calibration, interference, and tilt status pill.
class QiblaCalibrationPill extends StatelessWidget {
  final CompassReading? reading;
  final bool isInitializingCompass;
  final VoidCallback onOpenCalibration;

  const QiblaCalibrationPill({
    super.key,
    required this.reading,
    required this.isInitializingCompass,
    required this.onOpenCalibration,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    final Color dotColor;
    final Color bgColor;
    final Color borderColor;
    final Color textColor;
    final String label;

    final current = reading;
    if (isInitializingCompass) {
      dotColor = palette.gold;
      bgColor = palette.surfaceMuted;
      borderColor = palette.border;
      textColor = palette.textMuted;
      label = 'جاري تهيئة مستشعر البوصلة...';
    } else if (current == null || !current.isSensorAvailable) {
      dotColor = palette.textMuted;
      bgColor = palette.surfaceMuted;
      borderColor = palette.border;
      textColor = palette.textMuted;
      label = 'مستشعر البوصلة غير متوفر • استدل بالشمال الحقيقي';
    } else if (current.magneticInterference) {
      dotColor = palette.error;
      bgColor = palette.errorSoft;
      borderColor = palette.error;
      textColor = palette.error;
      final field = current.fieldStrengthMicroTesla?.round();
      label = field != null
          ? 'تداخل مغناطيسي ($field µT) • أبعد المعادن وحرّك ∞'
          : 'تداخل مغناطيسي • أبعد الغلاف المعدني والمغناطيس';
    } else if (current.tiltDegrees > 42.0) {
      dotColor = palette.gold;
      bgColor = palette.goldSoft;
      borderColor = palette.gold;
      textColor = palette.gold;
      label = 'أبقِ الهاتف مسطحاً أفقياً لدقة أعلى';
    } else if (current.calibration == CompassCalibrationLevel.uncalibrated ||
        current.calibration == CompassCalibrationLevel.low) {
      dotColor = palette.gold;
      bgColor = palette.goldSoft;
      borderColor = palette.gold;
      textColor = palette.gold;
      label = 'دقة منخفضة • حرّك الهاتف على شكل ∞ للمعايرة';
    } else if (current.calibration == CompassCalibrationLevel.medium) {
      dotColor = palette.gold;
      bgColor = palette.surfaceMuted;
      borderColor = palette.border;
      textColor = palette.text;
      label = 'دقة متوسطة • اضغط للمعايرة بحركة ∞';
    } else {
      dotColor = palette.success;
      bgColor = palette.surfaceMuted;
      borderColor = palette.border;
      textColor = palette.text;
      label = 'دقة عالية • الشمال الحقيقي مُفعّل';
    }

    return InkWell(
      onTap: onOpenCalibration,
      borderRadius: AppRadius.pillRadius,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.tap),
        child: Container(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpace.md,
            vertical: AppSpace.xs,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: AppRadius.pillRadius,
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: AppSpace.sm,
                height: AppSpace.sm,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: textTheme.captionBold.copyWith(color: textColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom Qibla bearing, Kaaba distance, and True-North declination card.
class QiblaBottomSummaryCard extends StatelessWidget {
  final LocationResult position;
  final CompassReading? reading;
  final double? qiblaDirection;
  final String formattedDistance;

  const QiblaBottomSummaryCard({
    super.key,
    required this.position,
    required this.reading,
    required this.qiblaDirection,
    required this.formattedDistance,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final qibla = qiblaDirection ?? 0.0;
    final decl = reading?.declinationDeg ??
        MagneticDeclination.estimate(position.latitude, position.longitude)
            .declinationDeg;
    final declPrefix = decl >= 0 ? '+' : '';

    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadius.lgRadius,
        border: Border.all(color: palette.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Text(
                      'زاوية القبلة (${arabicCardinalDirection(qibla)})',
                      textAlign: TextAlign.center,
                      style:
                          textTheme.caption.copyWith(color: palette.textMuted),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      qiblaDirection != null
                          ? '${qiblaDirection!.toStringAsFixed(1)}°'
                          : '--',
                      style: textTheme.titleHeavy.copyWith(color: palette.text),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: AppSpace.xxxl,
                color: palette.border,
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      'المسافة إلى الكعبة',
                      textAlign: TextAlign.center,
                      style:
                          textTheme.caption.copyWith(color: palette.textMuted),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      formattedDistance,
                      style: textTheme.titleHeavy.copyWith(color: palette.text),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Divider(height: 1, color: palette.border),
          const SizedBox(height: AppSpace.xs),
          Text(
            'مصحّح نحو الشمال الحقيقي (انحراف مغناطيسي $declPrefix${decl.toStringAsFixed(1)}°)',
            textAlign: TextAlign.center,
            style: textTheme.caption.copyWith(color: palette.textSubtle),
          ),
        ],
      ),
    );
  }
}
