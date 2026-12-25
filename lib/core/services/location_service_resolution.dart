part of 'location_service.dart';

extension _LocationServiceResolutionHandlers on LocationService {
  Future<LocationResult> _resolvePositionImpl(
    Position position,
    String fallbackCity, {
    String? fallbackCountry,
    String? fallbackCountryCode,
    LocationSource source = LocationSource.gps,
  }) async {
    // 1. Cross-reference exact GPS coordinates with VerifiedCitiesCatalog
    // Within 45km of an official Wilaya/City center to cover the entire governorate/wilaya!
    final nearest = VerifiedCitiesCatalog.findNearest(
      position.latitude,
      position.longitude,
      maxDistanceKm: 45.0,
    );

    if (nearest != null) {
      return LocationResult(
        // Retain exact GPS coordinates for mathematical prayer accuracy!
        latitude: position.latitude,
        longitude: position.longitude,
        city: nearest.name,
        province: nearest.province,
        country: nearest.country,
        countryCode: nearest.countryCode,
        source: source,
        calculationMethod: nearest.calculationMethod,
      );
    }

    var city = fallbackCity;
    String? province;
    String? country = fallbackCountry;
    String? countryCode = fallbackCountryCode;

    // 2. Check user consent for remote reverse-geocoding before ANY platform or external call
    final allowRemote = await LocationService.isRemoteGeocodingAllowed();

    if (allowRemote) {
      // User explicitly opted in: attempt platform geocoder, fallback to BigDataCloud
      try {
        final placemarks = await LocationService._platformGeocoder(
          position.latitude,
          position.longitude,
        ).timeout(AppPolicy.networkFast);
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          country = p.country?.trim() ?? country;
          countryCode = p.isoCountryCode?.trim().toUpperCase() ?? countryCode;
          if (p.administrativeArea != null &&
              p.administrativeArea!.trim().isNotEmpty) {
            province = LocationService._cleanAdministrativeName(
              p.administrativeArea!.trim(),
            );
          }

          final picked = _pickCleanCity(placemarks);
          if (picked != null) city = picked;
        }
      } catch (_) {}

      // Fallback: HTTP reverse geocoding if platform geocoder threw or found no clean city
      if (city == fallbackCity) {
        final arabicGeo = await reverseGeocodeHttp(
          position.latitude,
          position.longitude,
        );
        if (arabicGeo != null) {
          if (arabicGeo['city'] != null) city = arabicGeo['city']!;
          if (arabicGeo['province'] != null) province = arabicGeo['province'];
          if (arabicGeo['country'] != null) country = arabicGeo['country'];
          if (arabicGeo['countryCode'] != null) {
            countryCode = arabicGeo['countryCode'];
          }
        }
      }
    } else {
      // User has not opted in (clean install default): strictly ZERO network/platform geocoder calls.
      // Offline broader catalog fallback without remote coordinate transmission
      final nearestBroad = VerifiedCitiesCatalog.findNearest(
        position.latitude,
        position.longitude,
        maxDistanceKm: 250.0,
      );
      if (nearestBroad != null) {
        city = nearestBroad.name;
        province = nearestBroad.province;
        country = nearestBroad.country;
        countryCode = nearestBroad.countryCode;
      }
    }

    if (city == LocationService._defaultCity &&
        (position.latitude != LocationService._defaultLat)) {
      city = province ?? country ?? AppStrings.locationCurrent;
    }

    return LocationResult(
      latitude: position.latitude,
      longitude: position.longitude,
      city: city,
      province: province,
      country: country,
      countryCode: countryCode,
      source: source,
    );
  }

  Future<bool> _refreshIfMovedImpl({
    bool force = false,
    SharedPreferences? existingPrefs,
  }) async {
    if (LocationService._isGpsRefreshing) return false;
    final prefs = existingPrefs ?? await SharedPreferences.getInstance();

    // Respect explicit manual-city override chosen by the user.
    if (prefs.getBool(LocationService._keyManualEnabled) ?? false) {
      return false;
    }

    final currentTzOffsetMin = DateTime.now().timeZoneOffset.inMinutes;
    final savedTzOffsetMin = prefs.getInt(LocationService._keyTzOffsetMin);
    final tzChanged =
        savedTzOffsetMin != null && savedTzOffsetMin != currentTzOffsetMin;

    // Bypass throttle immediately when timezone changes (e.g. landing in a new country).
    if (!force &&
        !tzChanged &&
        LocationService._lastGpsRefreshTime != null &&
        DateTime.now().difference(LocationService._lastGpsRefreshTime!) <
            const Duration(minutes: 2)) {
      return false;
    }

    LocationService._isGpsRefreshing = true;
    LocationService._lastGpsRefreshTime = DateTime.now();
    try {
      final permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return false;
      }
      final isServiceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!isServiceEnabled) return false;

      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: AppPolicy.locationBackground,
        ),
      );

      if (LocationService._isAndroidEmulatorMockCoordinate(
        position.latitude,
        position.longitude,
      )) {
        return false;
      }

      final prevLat = prefs.getDouble(LocationService._keyLat);
      final prevLon = prefs.getDouble(LocationService._keyLon);
      final prevCity = prefs.getString(LocationService._keyCity);
      final prevCountryCode = prefs.getString(LocationService._keyCountryCode);

      final moved = LocationService.hasMovedSignificantly(
        prevLat: prevLat,
        prevLon: prevLon,
        newLat: position.latitude,
        newLon: position.longitude,
        prevTzOffsetMinutes: savedTzOffsetMin,
        newTzOffsetMinutes: currentTzOffsetMin,
      );

      if (!moved && !force) {
        return false;
      }

      await _ensureLocale();
      final resolved = await _resolvePosition(
        position,
        LocationService._defaultCity,
        source: LocationSource.gps,
      );

      final locationChanged =
          moved ||
          resolved.city != prevCity ||
          resolved.countryCode != prevCountryCode;

      await _saveLastKnown(
        prefs,
        city: resolved.city,
        province: resolved.province,
        country: resolved.country,
        countryCode: resolved.countryCode,
        latitude: resolved.latitude,
        longitude: resolved.longitude,
        isVerifiedGps: true,
      );

      LocationService._notifyLocationChanged(resolved);
      return locationChanged;
    } catch (_) {
      return false;
    } finally {
      LocationService._isGpsRefreshing = false;
    }
  }
}
