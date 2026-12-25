import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/core/services/location_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocationService.clearCache();
  });

  group('R158 — Auto Location Update on Travel', () {
    test('indoor GPS jitter under 2km in same timezone does not trigger travel update', () {
      // ~200m shift inside Tunis
      final moved = LocationService.hasMovedSignificantly(
        prevLat: 36.8065,
        prevLon: 10.1815,
        newLat: 36.8080,
        newLon: 10.1825,
        prevTzOffsetMinutes: 60,
        newTzOffsetMinutes: 60,
      );
      expect(moved, isFalse);
    });

    test('moving to another city/capital (>= 2km) triggers travel update', () {
      // Tunis -> Sfax (~240km)
      final moved = LocationService.hasMovedSignificantly(
        prevLat: 36.8065,
        prevLon: 10.1815,
        newLat: 34.7406,
        newLon: 10.7603,
        prevTzOffsetMinutes: 60,
        newTzOffsetMinutes: 60,
      );
      expect(moved, isTrue);
    });

    test('changing timezone offset (new country) triggers travel update immediately', () {
      final moved = LocationService.hasMovedSignificantly(
        prevLat: 36.8065,
        prevLon: 10.1815,
        newLat: 36.8065,
        newLon: 10.1815,
        prevTzOffsetMinutes: 60,
        newTzOffsetMinutes: 180,
      );
      expect(moved, isTrue);
    });

    test('missing previous coordinates triggers update', () {
      final moved = LocationService.hasMovedSignificantly(
        prevLat: null,
        prevLon: null,
        newLat: 21.3891,
        newLon: 39.8579,
        prevTzOffsetMinutes: null,
        newTzOffsetMinutes: 180,
      );
      expect(moved, isTrue);
    });

    test('refreshIfMoved respects explicit manual city override', () async {
      SharedPreferences.setMockInitialValues({
        'manual_location_enabled': true,
        'manual_city': 'صفاقس',
        'manual_lat': 34.7406,
        'manual_lon': 10.7603,
      });

      final moved = await LocationService().refreshIfMoved(force: true);
      expect(moved, isFalse);
    });
  });
}
