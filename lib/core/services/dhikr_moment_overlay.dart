import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/dhikr_overlay_palettes.dart';
import 'dhikr_moment_service.dart';

/// In-app Dhikr Moment overlay used on iOS/desktop platforms where Android's
/// system floating window isn't available. Mirrors [DhikrMomentStyle] 1:1.
class DhikrMomentOverlay extends StatefulWidget {
  final Widget child;
  const DhikrMomentOverlay({super.key, required this.child});

  @override
  State<DhikrMomentOverlay> createState() => _DhikrMomentOverlayState();
}

class _DhikrMomentOverlayState extends State<DhikrMomentOverlay>
    with WidgetsBindingObserver {
  Timer? _timer;
  bool _visible = false;
  int? _lastShownMinuteKey;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    DhikrMomentService.settingsNotifier.addListener(_configureTimer);
    DhikrMomentService.load().then((_) {
      _configureTimer();
      unawaited(DhikrMomentService.syncOverlayService());
    });
  }

  void _configureTimer() {
    _timer?.cancel();
    final settings = DhikrMomentService.settingsNotifier.value;
    if (!settings.enabled) return;
    if (DhikrMomentService.scheduledMinutes(settings).isEmpty) return;
    _timer = Timer.periodic(AppMotion.ambient, (_) {
      if (!mounted ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      final now = DateTime.now();
      final minute = now.hour * 60 + now.minute;
      final minuteKey =
          now.year * 100000000 + now.month * 1000000 + now.day * 10000 + minute;
      if (!DhikrMomentService.scheduledMinutes(settings).contains(minute) ||
          _lastShownMinuteKey == minuteKey) {
        return;
      }
      _lastShownMinuteKey = minuteKey;
      DhikrMomentService.rotate(settings.content);
      setState(() => _visible = true);
      final dismissAfter = AppMotion.oneSecond * settings.style.durationSeconds;
      Future<void>.delayed(dismissAfter, () {
        if (mounted) setState(() => _visible = false);
      });
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(DhikrMomentService.syncOverlayService());
    }
    if (state != AppLifecycleState.resumed && mounted) {
      setState(() => _visible = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    DhikrMomentService.settingsNotifier.removeListener(_configureTimer);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = DhikrMomentService.settingsNotifier.value;
    final style = settings.style;
    final cardPalette = style.palette;
    final align = style.centerText ? TextAlign.center : TextAlign.start;
    final crossAlign = style.centerText
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;
    final verticalAlignment = switch (style.position) {
      DhikrOverlayPosition.top => Alignment.topCenter,
      DhikrOverlayPosition.center => Alignment.center,
      DhikrOverlayPosition.bottom => Alignment.bottomCenter,
    };

    return Stack(
      children: [
        widget.child,
        if (!Platform.isAndroid && _visible && settings.enabled)
          SafeArea(
            child: Align(
              alignment: verticalAlignment,
              child: Padding(
                padding: const EdgeInsetsDirectional.all(AppSpace.lg),
                child: FractionallySizedBox(
                  widthFactor: style.widthFraction,
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: AppRadius.lgRadius,
                    child: Container(
                      padding: const EdgeInsetsDirectional.all(AppSpace.md),
                      decoration: BoxDecoration(
                        gradient: cardPalette.buildGradient(
                          opacity: style.opacity,
                        ),
                        borderRadius: AppRadius.lgRadius,
                        border: Border.all(color: cardPalette.border),
                      ),
                      child: ValueListenableBuilder<DhikrMomentItem>(
                        valueListenable: DhikrMomentService.cardItemNotifier,
                        builder: (_, item, _) => Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: crossAlign,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                if (style.showCategory)
                                  Flexible(
                                    child: Text(
                                      item.categoryLabel,
                                      style:
                                          DhikrOverlayPalette.buildCardTextStyle(
                                            color: cardPalette.accent,
                                            fontSize: style.labelFontSp,
                                            fontFamily:
                                                style.flutterFontFamilyName,
                                            fontWeight: FontWeight.bold,
                                            height: 1.2,
                                          ),
                                    ),
                                  )
                                else
                                  const SizedBox.shrink(),
                                IconButton(
                                  tooltip: 'إخفاء',
                                  onPressed: () =>
                                      setState(() => _visible = false),
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: AppIcon.sm,
                                    color: cardPalette.accent,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              item.text,
                              textAlign: align,
                              style: DhikrOverlayPalette.buildCardTextStyle(
                                color: cardPalette.text,
                                fontSize: style.bodyFontSp,
                                fontFamily: style.flutterFontFamilyName,
                                fontWeight: FontWeight.bold,
                                height: 1.5,
                              ),
                            ),
                            if (style.showMeaning &&
                                item.meaning.isNotEmpty) ...[
                              const SizedBox(height: AppSpace.xxs),
                              Text(
                                item.meaning,
                                textAlign: align,
                                style: DhikrOverlayPalette.buildCardTextStyle(
                                  color: cardPalette.meaning,
                                  fontSize: style.meaningFontSp,
                                  fontFamily: style.flutterFontFamilyName,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
