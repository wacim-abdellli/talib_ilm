import 'dart:async';
import 'dart:math' as math;

import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../../../app/constants/app_strings.dart';
import '../../../app/theme/app_palette.dart';
import '../../../core/services/compass_service.dart';
import '../../../core/services/location_service.dart';
import '../../../core/utils/magnetic_declination.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/primary_app_bar.dart';
import 'location_settings_sheet.dart';
import 'widgets/astrolabe_compass.dart';
import 'widgets/qibla_calibration_sheet.dart';
import 'widgets/qibla_status_cards.dart';

class QiblaPage extends StatefulWidget {
  @visibleForTesting
  final Stream<CompassReading>? compassStream;

  @visibleForTesting
  final Future<LocationResult> Function()? locationLoader;

  const QiblaPage({
    super.key,
    this.compassStream,
    this.locationLoader,
  });

  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage>
    with SingleTickerProviderStateMixin {
  final LocationService _locationService = LocationService();

  LocationResult? _currentPosition;
  double? _qiblaDirection;
  double? _distanceMeters;
  bool _wasAligned = false;
  bool _isRefreshingGps = false;

  late final AnimationController _calibrationController;

  @override
  void initState() {
    super.initState();
    _calibrationController = AnimationController(
      vsync: this,
      duration: AppMotion.twoSeconds,
    )..repeat(reverse: true);

    LocationService.onLocationChanged.addListener(_onGlobalLocationChanged);
    unawaited(_initLocation());
  }

  @override
  void dispose() {
    LocationService.onLocationChanged.removeListener(_onGlobalLocationChanged);
    _calibrationController.dispose();
    super.dispose();
  }

  void _onGlobalLocationChanged() {
    final updated = LocationService.onLocationChanged.value;
    if (updated == null || !mounted) return;
    _applyPosition(updated);
  }

  LocationResult _fallbackMakkahLocation() {
    return const LocationResult(
      latitude: 21.3891,
      longitude: 39.8579,
      city: AppStrings.locationDefaultCity,
      source: LocationSource.defaultCity,
    );
  }

  void _applyPosition(LocationResult position) {
    final myCoords = Coordinates(position.latitude, position.longitude);
    final qibla = Qibla(myCoords);
    final distanceInMeters = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      Qibla.MAKKAH.latitude,
      Qibla.MAKKAH.longitude,
    );

    unawaited(
      CompassService().updateLocation(position.latitude, position.longitude),
    );

    if (!mounted) return;
    setState(() {
      _currentPosition = position;
      _qiblaDirection = normalizeDegrees(qibla.direction);
      _distanceMeters = distanceInMeters.isFinite ? distanceInMeters : 0.0;
    });
  }

  Future<void> _initLocation() async {
    try {
      final position = await (widget.locationLoader != null
          ? widget.locationLoader!()
          : _locationService.getLocation());
      _applyPosition(position);
    } catch (e) {
      debugPrint('Error getting location for Qibla: $e');
      if (mounted && _currentPosition == null) {
        _applyPosition(_fallbackMakkahLocation());
      }
    }
  }

  Future<void> _refreshGpsNow() async {
    if (_isRefreshingGps) return;
    HapticFeedback.lightImpact();
    setState(() => _isRefreshingGps = true);
    try {
      final fresh = await _locationService.refreshGpsLocation();
      _applyPosition(fresh);
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'تم تحديث موقعك بدقة (${fresh.city})',
          type: AppSnackbarType.success,
          hasNavBar: false,
        );
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'تعذّر تحديد الموقع عبر GPS، يمكنك اختيار مدينتك يدوياً',
          type: AppSnackbarType.error,
          hasNavBar: false,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRefreshingGps = false);
      }
    }
  }

  bool _computeIsAligned(double heading, double qibla) {
    final delta = signedAngularDelta(heading, qibla).abs();
    // Hysteresis prevents rapid vibration/flicker right on the alignment seam
    return _wasAligned ? delta <= 3.2 : delta <= 2.5;
  }

  String _formatDistance(double? meters) {
    if (meters == null || !meters.isFinite) return '--';
    if (meters < 1000) return '${meters.round()} م';
    return '${(meters / 1000).round()} كم';
  }

  void _openCalibrationSheet(LocationResult position, CompassReading? reading) {
    HapticFeedback.selectionClick();
    QiblaCalibrationSheet.show(
      context,
      location: position,
      reading: reading,
      qiblaDirection: _qiblaDirection,
    );
  }

  void _openLocationSheet() {
    HapticFeedback.selectionClick();
    LocationSettingsSheet.show(context, onSaved: _initLocation);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final position = _currentPosition;

    return Scaffold(
      backgroundColor: palette.bg,
      appBar: const PrimaryAppBar(
        title: AppStrings.qiblaTitle,
        showBack: true,
      ),
      body: position == null
          ? Center(
              child: CircularProgressIndicator(color: palette.gold),
            )
          : StreamBuilder<CompassReading>(
              stream: widget.compassStream ?? CompassService().stream,
              builder: (context, snapshot) {
                final reading = snapshot.data;
                final isInitializing =
                    snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData &&
                        !snapshot.hasError;

                if (snapshot.hasError) {
                  return _buildContent(
                    context,
                    position: position,
                    reading: const CompassReading(
                      heading: 0,
                      isSensorAvailable: false,
                      calibration: CompassCalibrationLevel.unavailable,
                      engineName: 'none',
                    ),
                    isInitializingCompass: false,
                  );
                }

                return _buildContent(
                  context,
                  position: position,
                  reading: reading,
                  isInitializingCompass: isInitializing,
                );
              },
            ),
    );
  }

  Widget _buildContent(
    BuildContext context, {
    required LocationResult position,
    required CompassReading? reading,
    required bool isInitializingCompass,
  }) {
    final palette = context.palette;
    final textTheme = context.text;
    final gold = palette.gold;

    final isSensorAvailable = reading?.isSensorAvailable ?? false;
    final heading = reading?.heading ?? 0.0;
    final qibla = _qiblaDirection ?? 0.0;
    final nearKaaba = _distanceMeters != null && _distanceMeters! < 50.0;
    final isFacingQibla =
        !nearKaaba && isSensorAvailable && _computeIsAligned(heading, qibla);

    if (isFacingQibla &&
        !_wasAligned &&
        !(reading?.magneticInterference ?? false)) {
      HapticFeedback.mediumImpact();
      _wasAligned = true;
    } else if (!isFacingQibla && _wasAligned) {
      _wasAligned = false;
    }

    final signedDelta = signedAngularDelta(heading, qibla);

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxDialWidth = math.min(
            280.0,
            math.max(200.0, constraints.maxWidth - (AppSpace.xxl * 2)),
          );
          final dialSize = constraints.maxHeight < 760
              ? math.min(maxDialWidth, 232.0)
              : maxDialWidth;

          return SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.sm,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0.0, constraints.maxHeight - AppSpace.lg),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  QiblaLocationBar(
                    position: position,
                    isFacingQibla: isFacingQibla,
                    isRefreshingGps: _isRefreshingGps,
                    onOpenLocationSettings: _openLocationSheet,
                    onRefreshGps: _refreshGpsNow,
                  ),
                  const SizedBox(height: AppSpace.sm),
                  AstrolabeCompass(
                    heading: heading,
                    qiblaDirection: _qiblaDirection,
                    isAligned: isFacingQibla,
                    pitchDegrees: reading?.pitchDegrees ?? 0.0,
                    rollDegrees: reading?.rollDegrees ?? 0.0,
                    showLevelIndicator: isSensorAvailable,
                    hasMagneticInterference:
                        reading?.magneticInterference ?? false,
                    uprightMarkers: true,
                    dialSize: dialSize,
                  ),
                  const SizedBox(height: AppSpace.md),
                  QiblaGuidanceBanner(
                    isFacingQibla: isFacingQibla,
                    isSensorAvailable: isSensorAvailable,
                    nearKaaba: nearKaaba,
                    signedDelta: signedDelta,
                    qibla: qibla,
                  ),
                  const SizedBox(height: AppSpace.sm),
                  QiblaCalibrationPill(
                    reading: reading,
                    isInitializingCompass: isInitializingCompass,
                    onOpenCalibration: () =>
                        _openCalibrationSheet(position, reading),
                  ),
                  const SizedBox(height: AppSpace.md),
                  QiblaBottomSummaryCard(
                    position: position,
                    reading: reading,
                    qiblaDirection: _qiblaDirection,
                    formattedDistance: _formatDistance(_distanceMeters),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Semantics(
                    button: true,
                    label: 'فتح دليل المعايرة وفحص دقة البوصلة',
                    child: InkWell(
                      onTap: () => _openCalibrationSheet(position, reading),
                      borderRadius: AppRadius.pillRadius,
                      child: ConstrainedBox(
                        constraints:
                            const BoxConstraints(minHeight: AppSize.tap),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpace.md,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FadeTransition(
                                opacity: _calibrationController,
                                child: Icon(
                                  Icons.screen_rotation_rounded,
                                  size: AppIcon.sm,
                                  color: gold,
                                ),
                              ),
                              const SizedBox(width: AppSpace.xs),
                              Flexible(
                                child: Text(
                                  'دليل المعايرة وفحص الدقة',
                                  textAlign: TextAlign.center,
                                  style: textTheme.captionBold.copyWith(
                                    color: gold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
