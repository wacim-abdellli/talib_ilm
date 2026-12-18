import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quran/quran.dart' as quran;

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../../../shared/widgets/app_card.dart';
import 'surah_objectives_sheet.dart';

/// Authentic 8-pointed Rub el Hizb geometric medallion for Surah/Juz/Hizb numbers.
class SurahNumberMedallion extends StatelessWidget {
  final int number;
  final double size;
  final bool isActive;

  const SurahNumberMedallion({
    super.key,
    required this.number,
    this.size = AppIcon.hero + AppSpace.xs,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final fillColor = isActive ? palette.primary : palette.goldSoft;
    final strokeColor = isActive
        ? palette.gold
        : palette.gold.withValues(alpha: 0.65);
    final innerRingColor = isActive
        ? palette.onPrimary.withValues(alpha: 0.35)
        : palette.gold.withValues(alpha: 0.35);
    final textColor = isActive ? palette.onPrimary : palette.onPrimarySoft;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RubElHizbMedallionPainter(
          fillColor: fillColor,
          strokeColor: strokeColor,
          innerRingColor: innerRingColor,
        ),
        child: Center(
          child: FractionallySizedBox(
            widthFactor: 0.56,
            heightFactor: 0.56,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$number',
                style: context.text.labelHeavy.copyWith(color: textColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RubElHizbMedallionPainter extends CustomPainter {
  final Color fillColor;
  final Color strokeColor;
  final Color innerRingColor;

  static final Map<double, Path> _starPathCache = {};

  const _RubElHizbMedallionPainter({
    required this.fillColor,
    required this.strokeColor,
    required this.innerRingColor,
  });

  static Path _starPathForDim(double dim) {
    return _starPathCache.putIfAbsent(dim, () {
      // Inscribed square side so the 45-degree rotated square stays inside bounds.
      final squareSide = dim * 0.67;
      final corner = Radius.circular(dim * 0.08);
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: squareSide,
        height: squareSide,
      );
      final rrect = RRect.fromRectAndRadius(rect, corner);
      final squarePath = Path()..addRRect(rrect);

      final rotate45 = Matrix4.identity()..rotateZ(math.pi / 4);
      final rotatedSquarePath = squarePath.transform(rotate45.storage);
      return Path.combine(
        PathOperation.union,
        squarePath,
        rotatedSquarePath,
      );
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final dim = math.min(size.width, size.height);
    final half = (dim * 0.67) / 2;
    final starPath = _starPathForDim(dim);

    canvas.save();
    canvas.translate(center.dx, center.dy);

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(starPath, fillPaint);

    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, dim * 0.03)
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    canvas.drawPath(starPath, strokePaint);

    final innerRingPaint = Paint()
      ..color = innerRingColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.7, dim * 0.018)
      ..isAntiAlias = true;
    canvas.drawCircle(Offset.zero, half * 0.84, innerRingPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RubElHizbMedallionPainter oldDelegate) {
    return fillColor != oldDelegate.fillColor ||
        strokeColor != oldDelegate.strokeColor ||
        innerRingColor != oldDelegate.innerRingColor;
  }
}

class _KaabaGlyphPainter extends CustomPainter {
  final Color bodyColor;
  final Color bandColor;

  const _KaabaGlyphPainter({required this.bodyColor, required this.bandColor});

  @override
  void paint(Canvas canvas, Size size) {
    final dim = math.min(size.width, size.height);
    final inset = dim * 0.14;
    final boxRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(inset, inset, dim - inset * 2, dim - inset * 2),
      Radius.circular(dim * 0.14),
    );
    canvas.drawRRect(
      boxRect,
      Paint()
        ..color = bodyColor
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
    final bandTop = inset + (dim - inset * 2) * 0.28;
    final bandHeight = (dim - inset * 2) * 0.16;
    canvas.drawRect(
      Rect.fromLTWH(inset, bandTop, dim - inset * 2, bandHeight),
      Paint()
        ..color = bandColor
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _KaabaGlyphPainter oldDelegate) {
    return bodyColor != oldDelegate.bodyColor ||
        bandColor != oldDelegate.bandColor;
  }
}

/// Scholarly revelation badge for Makkah vs Madinah Surahs.
class _RevelationBadge extends StatelessWidget {
  final bool isMakki;

  const _RevelationBadge({required this.isMakki});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textColor = isMakki ? palette.onPrimarySoft : palette.success;
    final iconColor = isMakki ? palette.onPrimarySoft : palette.success;
    final borderColor = isMakki ? palette.gold : palette.success;
    final bg = isMakki
        ? palette.goldSoft
        : palette.success.withValues(alpha: 0.12);

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.xxs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(
          color: borderColor.withValues(alpha: 0.35),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isMakki)
            SizedBox(
              width: AppIcon.sm,
              height: AppIcon.sm,
              child: CustomPaint(
                painter: _KaabaGlyphPainter(
                  bodyColor: iconColor,
                  bandColor: palette.gold,
                ),
              ),
            )
          else
            Icon(Icons.mosque_rounded, size: AppIcon.sm, color: iconColor),
          const SizedBox(width: AppSpace.xxs),
          Text(
            isMakki ? 'مكية' : 'مدنية',
            style: context.text.captionHeavy.copyWith(color: textColor),
          ),
        ],
      ),
    );
  }
}

/// Illuminated Calm-Scholar Surah card for the 114 Suwar index.
class SurahCard extends StatelessWidget {
  final int surahNumber;
  final bool isBookmarked;
  final bool isLastRead;
  final VoidCallback onTap;
  final VoidCallback onBookmarkTap;
  final Widget? trailing;
  final void Function(int surah, int ayah)? onNavigateToVerse;

  const SurahCard({
    super.key,
    required this.surahNumber,
    required this.isBookmarked,
    this.isLastRead = false,
    required this.onTap,
    required this.onBookmarkTap,
    this.trailing,
    this.onNavigateToVerse,
  });

  static String _formatVerseCount(int count) {
    if (count >= 3 && count <= 10) return '$count آيات';
    return '$count آية';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final surahName = quran.getSurahNameArabic(surahNumber);
    final versesCount = quran.getVerseCount(surahNumber);
    final place = quran.getPlaceOfRevelation(surahNumber);
    final isMakki = place == 'Makkah';
    final startPage = quran.getSurahPages(surahNumber)[0];
    final juzNumber = quran.getJuzNumber(surahNumber, 1);
    final accentColor = isLastRead
        ? palette.gold
        : (isMakki
              ? palette.gold.withValues(alpha: 0.45)
              : palette.success.withValues(alpha: 0.45));

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.xs,
      ),
      child: AppCard(
        onTap: onTap,
        color: palette.surface,
        borderRadius: AppRadius.lgRadius,
        border: Border.all(
          color: isLastRead ? palette.gold : palette.border,
          width: isLastRead ? 1.4 : 1.0,
        ),
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.sm,
          AppSpace.md,
          AppSpace.xs,
          AppSpace.md,
        ),
        child: Row(
          children: [
            // Subtle revelation / active-reading accent bar
            Container(
              width: AppSpace.xs,
              height: AppIcon.hero,
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: AppRadius.pillRadius,
              ),
            ),
            const SizedBox(width: AppSpace.sm),

            // 8-pointed Rub el Hizb geometric medallion
            SurahNumberMedallion(
              number: surahNumber,
              size: AppSize.tap,
              isActive: isLastRead,
            ),
            const SizedBox(width: AppSpace.md),

            // Surah title, active badge, and metadata pills
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpace.xs,
                    runSpacing: AppSpace.xxs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'سورة $surahName',
                        style: textTheme.titleSmall.copyWith(
                          color: palette.text,
                          fontWeight: FontWeight.bold,
                          height: 1.25,
                        ),
                      ),
                      if (isLastRead)
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpace.sm,
                            vertical: AppSpace.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: palette.goldSoft,
                            borderRadius: AppRadius.pillRadius,
                            border: Border.all(
                              color: palette.gold.withValues(alpha: 0.45),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            'آخر قراءة',
                            style: textTheme.captionHeavy.copyWith(
                              color: palette.onPrimarySoft,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Wrap(
                    spacing: AppSpace.xs,
                    runSpacing: AppSpace.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _RevelationBadge(isMakki: isMakki),
                      Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: AppSpace.sm,
                          vertical: AppSpace.xxs,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surfaceMuted,
                          borderRadius: AppRadius.pillRadius,
                          border: Border.all(color: palette.border, width: 0.7),
                        ),
                        child: Text(
                          'ص $startPage',
                          style: textTheme.captionBold.copyWith(
                            color: palette.primary,
                          ),
                        ),
                      ),
                      Text(
                        '${_formatVerseCount(versesCount)} • الجزء $juzNumber',
                        style: textTheme.caption.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Trailing Actions (48x48dp accessible Info & Bookmark buttons)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: AppSize.tap,
                    minHeight: AppSize.tap,
                  ),
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    Icons.info_outline_rounded,
                    color: palette.textMuted,
                    size: AppIcon.md,
                  ),
                  tooltip: 'بطاقة التعريف بالسورة ومقاصدها',
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    SurahObjectivesSheet.show(
                      context,
                      surahNumber: surahNumber,
                      onNavigateToVerse:
                          onNavigateToVerse ?? (s, a) => onTap(),
                    );
                  },
                ),
                trailing ??
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: AppSize.tap,
                        minHeight: AppSize.tap,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        isBookmarked
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        color: isBookmarked ? palette.gold : palette.textMuted,
                        size: AppIcon.md,
                      ),
                      tooltip: isBookmarked
                          ? 'إزالة من المحفوظات'
                          : 'إضافة للمحفوظات',
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        onBookmarkTap();
                      },
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
