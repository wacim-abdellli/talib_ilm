part of 'home_widget_snapshot.dart';

Future<void> _savePrayerSnapshotImpl(
  EvaluatedPrayerWidgetState eval, {
  Map<String, DateTime>? allPrayers,
  bool? preResolvedDark,
  String? cityName,
}) async {
  HomeWidgetSnapshot.lastSyncError = null;
  try {
    final adhanSettings = await AdhanSettingsService().getSettings();
    final int epochMs;
    final String countdownPrefix;
    switch (eval.phase) {
      case PrayerWidgetPhase.beforeAdhan:
      case PrayerWidgetPhase.postSalah:
        epochMs = eval.targetPrayerTime.millisecondsSinceEpoch;
        countdownPrefix = 'بعد ';
        break;
      case PrayerWidgetPhase.betweenAdhanAndIqama:
        final iqamaMinutes = PrayerWidgetStateEvaluator.getIqamaMinutes(
          eval.activePrayerName,
          isJumua:
              eval.targetPrayerTime.weekday == DateTime.friday &&
              eval.activePrayerName == AppStrings.prayerDhuhr,
          iqamaOverrides: adhanSettings.iqamaMinutesAfterAdhan,
        );
        final iqamaTime = eval.targetPrayerTime.add(
          Duration(minutes: iqamaMinutes),
        );
        epochMs = iqamaTime.millisecondsSinceEpoch;
        countdownPrefix = 'الإقامة بعد ';
        break;
      case PrayerWidgetPhase.atAdhan:
      case PrayerWidgetPhase.inSalah:
        epochMs =
            0; // Chronometer hidden during active adhan or congregational prayer
        countdownPrefix = '';
        break;
    }

    final isPrayerActive =
        eval.phase == PrayerWidgetPhase.atAdhan ||
        eval.phase == PrayerWidgetPhase.inSalah;

    final prefs = await SharedPreferences.getInstance();
    final useDark =
        preResolvedDark ?? await HomeWidgetSnapshot.resolveWidgetIsDark();
    final palette = useDark ? AppPalette.dark : AppPalette.light;
    final selectedWidgetMode = prefs.getString(HomeWidgetSnapshot.themeModeKey);
    final widgetMode = switch (selectedWidgetMode) {
      'dark' => 'dark',
      'light' => 'light',
      'auto' => 'auto',
      _ => preResolvedDark != null
          ? (preResolvedDark ? 'dark' : 'light')
          : 'auto',
    };
    final appThemeMode = prefs.getString('theme_mode') ?? 'system';
    final resolvedCity = cityName?.trim().isNotEmpty == true
        ? cityName!.trim()
        : LocationService.cachedLocation?.city.trim();
    final prayerColor = palette.prayer(eval.activePrayerName);
    final prayerColorInt = prayerColor.toARGB32();
    final textColorInt = palette.text.toARGB32();
    final version = ++HomeWidgetSnapshot._snapshotVersion;

    await prefs.setInt('next_prayer_epoch_ms', epochMs);
    await prefs.setString('next_prayer_name', eval.activePrayerName);
    await prefs.setString('prayer_display_title', eval.displayTitle);
    await prefs.setInt('prayer_color_value', prayerColorInt);
    await prefs.setInt('widget_text_color', textColorInt);
    await prefs.setBool('widget_is_dark', useDark);
    await prefs.setString(HomeWidgetSnapshot.themeModeKey, widgetMode);
    await prefs.setString('countdown_prefix', countdownPrefix);
    await prefs.setString('prayer_status_label', eval.statusLabel);
    await prefs.setBool('is_prayer_active', isPrayerActive);
    await prefs.setInt('widget_snapshot_version', version);
    await prefs.remove('widget_ribbon_width');
    await prefs.remove('widget_ribbon_height');
    await prefs.remove('widget_large_width');
    await prefs.remove('widget_large_height');

    final nowDt = DateTime.now();
    HijriCalendar.setLocal('ar');
    final hijri = HijriCalendar.fromDate(nowDt);
    final hijriStr = '${hijri.hDay} ${hijri.longMonthName} ${hijri.hYear} هـ';

    String gemText = '';
    String gemAuthor = '';
    try {
      final gem = await SalafGemsRepository.instance.getDailyGem();
      gemText = gem.text;
      gemAuthor = gem.author;
      await prefs.setString('daily_gem_text', gemText);
      await prefs.setString('daily_gem_author', gemAuthor);
    } catch (_) {}

    // Write common attributes
    await HomeWidgetSnapshot.writeWidgetValue<int>(
      'next_prayer_epoch_ms',
      epochMs,
    );
    await HomeWidgetSnapshot.writeWidgetValue<String>(
      'next_prayer_name',
      eval.activePrayerName,
    );
    await HomeWidgetSnapshot.writeWidgetValue<String>(
      'prayer_display_title',
      eval.displayTitle,
    );
    await HomeWidgetSnapshot.writeWidgetValue<int>(
      'prayer_color_value',
      prayerColorInt,
    );
    await HomeWidgetSnapshot.writeWidgetValue<int>(
      'widget_text_color',
      textColorInt,
    );
    await HomeWidgetSnapshot.writeWidgetValue<bool>('widget_is_dark', useDark);
    await HomeWidgetSnapshot.writeWidgetValue<String>(
      HomeWidgetSnapshot.themeModeKey,
      widgetMode,
    );
    await HomeWidgetSnapshot.writeWidgetValue<String>(
      'theme_mode',
      appThemeMode,
    );
    await HomeWidgetSnapshot.writeWidgetValue<String>(
      'countdown_prefix',
      countdownPrefix,
    );
    await HomeWidgetSnapshot.writeWidgetValue<String>(
      'prayer_status_label',
      eval.statusLabel,
    );
    await HomeWidgetSnapshot.writeWidgetValue<bool>(
      'is_prayer_active',
      isPrayerActive,
    );
    await HomeWidgetSnapshot.writeWidgetValue<int>(
      'widget_snapshot_version',
      version,
    );
    await HomeWidgetSnapshot.writeWidgetValue<String>('hijri_date', hijriStr);
    if (resolvedCity != null && resolvedCity.isNotEmpty) {
      await HomeWidgetSnapshot.writeWidgetValue<String>(
        'location_city',
        resolvedCity,
      );
    }
    if (gemText.isNotEmpty) {
      await HomeWidgetSnapshot.writeWidgetValue<String>(
        'daily_gem_text',
        gemText,
      );
      await HomeWidgetSnapshot.writeWidgetValue<String>(
        'daily_gem_author',
        gemAuthor,
      );
    }

    final cachedLoc = LocationService.cachedLocation;
    if (cachedLoc != null) {
      await HomeWidgetSnapshot.writeWidgetValue<double>(
        'location_latitude',
        cachedLoc.latitude,
      );
      await HomeWidgetSnapshot.writeWidgetValue<double>(
        'location_longitude',
        cachedLoc.longitude,
      );
    }

    final prayersPayload = <String, dynamic>{};
    bool resolvedIsFriday = nowDt.weekday == DateTime.friday;
    int resolvedIqamaFajr = PrayerWidgetStateEvaluator.getIqamaMinutes(
      AppStrings.prayerFajr,
      iqamaOverrides: adhanSettings.iqamaMinutesAfterAdhan,
    );
    int resolvedIqamaDhuhr = PrayerWidgetStateEvaluator.getIqamaMinutes(
      AppStrings.prayerDhuhr,
      isJumua: resolvedIsFriday,
      iqamaOverrides: adhanSettings.iqamaMinutesAfterAdhan,
    );
    int resolvedIqamaAsr = PrayerWidgetStateEvaluator.getIqamaMinutes(
      AppStrings.prayerAsr,
      iqamaOverrides: adhanSettings.iqamaMinutesAfterAdhan,
    );
    int resolvedIqamaMaghrib = PrayerWidgetStateEvaluator.getIqamaMinutes(
      AppStrings.prayerMaghrib,
      iqamaOverrides: adhanSettings.iqamaMinutesAfterAdhan,
    );
    int resolvedIqamaIsha = PrayerWidgetStateEvaluator.getIqamaMinutes(
      AppStrings.prayerIsha,
      iqamaOverrides: adhanSettings.iqamaMinutesAfterAdhan,
    );
    int? tomorrowFajrEpochMs;

    // Persist full 24-hour prayer schedule for autonomous native widget evaluation
    if (allPrayers != null && allPrayers.isNotEmpty) {
      final fajrTime = allPrayers[AppStrings.prayerFajr];
      final dhuhrTime = allPrayers[AppStrings.prayerDhuhr];
      final asrTime = allPrayers[AppStrings.prayerAsr];
      final maghribTime = allPrayers[AppStrings.prayerMaghrib];
      final ishaTime = allPrayers[AppStrings.prayerIsha];
      final tomorrowFajrTime = fajrTime != null
          ? DateTime(
              fajrTime.year,
              fajrTime.month,
              fajrTime.day + 1,
              fajrTime.hour,
              fajrTime.minute,
              fajrTime.second,
            )
          : null;

      final refTime = dhuhrTime ?? DateTime.now();
      resolvedIsFriday = refTime.weekday == DateTime.friday;

      resolvedIqamaDhuhr = PrayerWidgetStateEvaluator.getIqamaMinutes(
        AppStrings.prayerDhuhr,
        isJumua: resolvedIsFriday,
        iqamaOverrides: adhanSettings.iqamaMinutesAfterAdhan,
      );

      final fajrColor = palette.prayer(AppStrings.prayerFajr).toARGB32();
      final dhuhrColor =
          (resolvedIsFriday
                  ? palette.success
                  : palette.prayer(AppStrings.prayerDhuhr))
              .toARGB32();
      final asrColor = palette.prayer(AppStrings.prayerAsr).toARGB32();
      final maghribColor = palette.prayer(AppStrings.prayerMaghrib).toARGB32();
      final ishaColor = palette.prayer(AppStrings.prayerIsha).toARGB32();

      if (fajrTime != null) {
        final s = formatPrayerTime12h(fajrTime);
        await HomeWidgetSnapshot.writeWidgetValue<int>(
          'prayer_fajr_epoch_ms',
          fajrTime.millisecondsSinceEpoch,
        );
        await HomeWidgetSnapshot.writeWidgetValue<String>(
          'prayer_fajr_time_str',
          s,
        );
        prayersPayload['fajr'] = {
          'epoch_ms': fajrTime.millisecondsSinceEpoch,
          'time_str': s,
        };
      }
      if (dhuhrTime != null) {
        final s = formatPrayerTime12h(dhuhrTime);
        await HomeWidgetSnapshot.writeWidgetValue<int>(
          'prayer_dhuhr_epoch_ms',
          dhuhrTime.millisecondsSinceEpoch,
        );
        await HomeWidgetSnapshot.writeWidgetValue<String>(
          'prayer_dhuhr_time_str',
          s,
        );
        prayersPayload['dhuhr'] = {
          'epoch_ms': dhuhrTime.millisecondsSinceEpoch,
          'time_str': s,
        };
      }
      if (asrTime != null) {
        final s = formatPrayerTime12h(asrTime);
        await HomeWidgetSnapshot.writeWidgetValue<int>(
          'prayer_asr_epoch_ms',
          asrTime.millisecondsSinceEpoch,
        );
        await HomeWidgetSnapshot.writeWidgetValue<String>(
          'prayer_asr_time_str',
          s,
        );
        prayersPayload['asr'] = {
          'epoch_ms': asrTime.millisecondsSinceEpoch,
          'time_str': s,
        };
      }
      if (maghribTime != null) {
        final s = formatPrayerTime12h(maghribTime);
        await HomeWidgetSnapshot.writeWidgetValue<int>(
          'prayer_maghrib_epoch_ms',
          maghribTime.millisecondsSinceEpoch,
        );
        await HomeWidgetSnapshot.writeWidgetValue<String>(
          'prayer_maghrib_time_str',
          s,
        );
        prayersPayload['maghrib'] = {
          'epoch_ms': maghribTime.millisecondsSinceEpoch,
          'time_str': s,
        };
      }
      if (ishaTime != null) {
        final s = formatPrayerTime12h(ishaTime);
        await HomeWidgetSnapshot.writeWidgetValue<int>(
          'prayer_isha_epoch_ms',
          ishaTime.millisecondsSinceEpoch,
        );
        await HomeWidgetSnapshot.writeWidgetValue<String>(
          'prayer_isha_time_str',
          s,
        );
        prayersPayload['isha'] = {
          'epoch_ms': ishaTime.millisecondsSinceEpoch,
          'time_str': s,
        };
      }
      if (tomorrowFajrTime != null) {
        tomorrowFajrEpochMs = tomorrowFajrTime.millisecondsSinceEpoch;
        await HomeWidgetSnapshot.writeWidgetValue<int>(
          'prayer_tomorrow_fajr_epoch_ms',
          tomorrowFajrEpochMs,
        );
        prayersPayload['tomorrow_fajr_epoch_ms'] = tomorrowFajrEpochMs;
      }

      await HomeWidgetSnapshot.writeWidgetValue<bool>(
        'is_friday',
        resolvedIsFriday,
      );
      await HomeWidgetSnapshot.writeWidgetValue<int>(
        'iqama_fajr_min',
        resolvedIqamaFajr,
      );
      await HomeWidgetSnapshot.writeWidgetValue<int>(
        'iqama_dhuhr_min',
        resolvedIqamaDhuhr,
      );
      await HomeWidgetSnapshot.writeWidgetValue<int>(
        'iqama_asr_min',
        resolvedIqamaAsr,
      );
      await HomeWidgetSnapshot.writeWidgetValue<int>(
        'iqama_maghrib_min',
        resolvedIqamaMaghrib,
      );
      await HomeWidgetSnapshot.writeWidgetValue<int>(
        'iqama_isha_min',
        resolvedIqamaIsha,
      );

      await HomeWidgetSnapshot.writeWidgetValue<int>(
        'prayer_color_fajr',
        fajrColor,
      );
      await HomeWidgetSnapshot.writeWidgetValue<int>(
        'prayer_color_dhuhr',
        dhuhrColor,
      );
      await HomeWidgetSnapshot.writeWidgetValue<int>(
        'prayer_color_asr',
        asrColor,
      );
      await HomeWidgetSnapshot.writeWidgetValue<int>(
        'prayer_color_maghrib',
        maghribColor,
      );
      await HomeWidgetSnapshot.writeWidgetValue<int>(
        'prayer_color_isha',
        ishaColor,
      );
    }

    // Include a 7-day pre-calculated schedule so native widgets keep exact times
    // (including regional precautions & user offsets) for an entire week offline.
    final scheduleDays = <String, dynamic>{};
    try {
      final upcoming = PrayerTimeService().getCachedUpcomingDays(count: 7);
      for (final d in upcoming) {
        final key =
            '${d.date.year.toString().padLeft(4, '0')}-${d.date.month.toString().padLeft(2, '0')}-${d.date.day.toString().padLeft(2, '0')}';
        HijriCalendar.setLocal('ar');
        final dayHijri = HijriCalendar.fromDate(d.date);
        scheduleDays[key] = {
          'fajr_epoch_ms':
              d.prayers[AppStrings.prayerFajr]?.millisecondsSinceEpoch,
          'dhuhr_epoch_ms':
              d.prayers[AppStrings.prayerDhuhr]?.millisecondsSinceEpoch,
          'asr_epoch_ms':
              d.prayers[AppStrings.prayerAsr]?.millisecondsSinceEpoch,
          'maghrib_epoch_ms':
              d.prayers[AppStrings.prayerMaghrib]?.millisecondsSinceEpoch,
          'isha_epoch_ms':
              d.prayers[AppStrings.prayerIsha]?.millisecondsSinceEpoch,
          'is_friday': d.date.weekday == DateTime.friday,
          'hijri':
              '${dayHijri.hDay} ${dayHijri.longMonthName} ${dayHijri.hYear} هـ',
        };
      }
    } catch (_) {}

    final nowEpochMs = DateTime.now().millisecondsSinceEpoch;
    final countryCode =
        cachedLoc?.countryCode ?? PrayerTimeService.lastCountryCode ?? '';
    final calcMethod =
        PrayerTimeService.lastCalculationMethod ??
        cachedLoc?.calculationMethod ??
        '';
    final madhab = PrayerTimeService.lastMadhab ?? 'shafi';

    // Write complete JSON snapshot for unified native Swift/Kotlin consumption
    final fullPayload = <String, dynamic>{
      'version': version,
      'updated_at_epoch_ms': nowEpochMs,
      'city': resolvedCity ?? '',
      'location_city': resolvedCity ?? '',
      'country_code': countryCode,
      'calculation_method': calcMethod,
      'madhab': madhab,
      'latitude': cachedLoc?.latitude,
      'longitude': cachedLoc?.longitude,
      'hijri': hijriStr,
      'hijri_date': hijriStr,
      'next_prayer_epoch_ms': epochMs,
      'next_prayer_name': eval.activePrayerName,
      'prayer_display_title': eval.displayTitle,
      'countdown_prefix': countdownPrefix,
      'is_prayer_active': isPrayerActive,
      'widget_is_dark': useDark,
      'prayer_widget_theme_mode': widgetMode,
      'theme_mode': appThemeMode,
      'theme_user_selected': prefs.getBool('theme_user_selected') ?? false,
      'widget_theme_user_selected':
          prefs.getBool('widget_theme_user_selected') ?? false,
      'is_friday': resolvedIsFriday,
      'iqama_fajr_min': resolvedIqamaFajr,
      'iqama_dhuhr_min': resolvedIqamaDhuhr,
      'iqama_asr_min': resolvedIqamaAsr,
      'iqama_maghrib_min': resolvedIqamaMaghrib,
      'iqama_isha_min': resolvedIqamaIsha,
      if (tomorrowFajrEpochMs != null)
        'prayer_tomorrow_fajr_epoch_ms': tomorrowFajrEpochMs,
      if (prayersPayload['fajr'] is Map)
        'prayer_fajr_epoch_ms': (prayersPayload['fajr'] as Map)['epoch_ms'],
      if (prayersPayload['dhuhr'] is Map)
        'prayer_dhuhr_epoch_ms': (prayersPayload['dhuhr'] as Map)['epoch_ms'],
      if (prayersPayload['asr'] is Map)
        'prayer_asr_epoch_ms': (prayersPayload['asr'] as Map)['epoch_ms'],
      if (prayersPayload['maghrib'] is Map)
        'prayer_maghrib_epoch_ms':
            (prayersPayload['maghrib'] as Map)['epoch_ms'],
      if (prayersPayload['isha'] is Map)
        'prayer_isha_epoch_ms': (prayersPayload['isha'] as Map)['epoch_ms'],
      'daily_gem_text': gemText,
      'daily_gem_author': gemAuthor,
      'prayers': prayersPayload,
      if (scheduleDays.isNotEmpty) 'schedule_days': scheduleDays,
    };
    final encodedJson = jsonEncode(fullPayload);
    await HomeWidgetSnapshot.writeWidgetValue<String>(
      'prayer_data_json',
      encodedJson,
    );

    if (!kIsWeb && Platform.isIOS) {
      try {
        final bridgeRes = await HomeWidgetSnapshot._iosBridgeChannel
            .invokeMapMethod<String, dynamic>('syncSnapshot', {
          'json': encodedJson,
          'prefs': {
            'prayer_widget_theme_mode': widgetMode,
            'theme_mode': appThemeMode,
            'widget_is_dark': useDark,
            'theme_user_selected': prefs.getBool('theme_user_selected') ?? false,
            'widget_theme_user_selected':
                prefs.getBool('widget_theme_user_selected') ?? false,
            if (resolvedCity != null && resolvedCity.isNotEmpty)
              'location_city': resolvedCity,
            if (cachedLoc != null) 'location_latitude': cachedLoc.latitude,
            if (cachedLoc != null) 'location_longitude': cachedLoc.longitude,
            'hijri_date': hijriStr,
            'is_friday': resolvedIsFriday,
            'iqama_fajr_min': resolvedIqamaFajr,
            'iqama_dhuhr_min': resolvedIqamaDhuhr,
            'iqama_asr_min': resolvedIqamaAsr,
            'iqama_maghrib_min': resolvedIqamaMaghrib,
            'iqama_isha_min': resolvedIqamaIsha,
            if (prayersPayload['fajr'] is Map)
              'prayer_fajr_epoch_ms':
                  (prayersPayload['fajr'] as Map)['epoch_ms'],
            if (prayersPayload['dhuhr'] is Map)
              'prayer_dhuhr_epoch_ms':
                  (prayersPayload['dhuhr'] as Map)['epoch_ms'],
            if (prayersPayload['asr'] is Map)
              'prayer_asr_epoch_ms':
                  (prayersPayload['asr'] as Map)['epoch_ms'],
            if (prayersPayload['maghrib'] is Map)
              'prayer_maghrib_epoch_ms':
                  (prayersPayload['maghrib'] as Map)['epoch_ms'],
            if (prayersPayload['isha'] is Map)
              'prayer_isha_epoch_ms':
                  (prayersPayload['isha'] as Map)['epoch_ms'],
            if (tomorrowFajrEpochMs != null)
              'prayer_tomorrow_fajr_epoch_ms': tomorrowFajrEpochMs,
            'widget_snapshot_version': version,
          },
        });
        if (bridgeRes != null) {
          final accessible = bridgeRes['containerAccessible'] as bool? ?? false;
          final kcAccessible = bridgeRes['keychainAccessible'] as bool? ?? false;
          HomeWidgetSnapshot._iosContainerAccessible = accessible;
          HomeWidgetSnapshot._iosKeychainAccessible = kcAccessible;
          final active = bridgeRes['activeAppGroup'] as String?;
          if (active != null && active.isNotEmpty) {
            HomeWidgetSnapshot._resolvedIosAppGroup = active;
          }
          if (!accessible && !kcAccessible) {
            HomeWidgetSnapshot.lastSyncError =
                'iOS App Group & Keychain unavailable in current signing profile';
          } else {
            HomeWidgetSnapshot.lastSyncError = null;
          }
        }
      } catch (_) {}
    }
  } catch (error) {
    HomeWidgetSnapshot.lastSyncError = error.toString();
    debugPrint('Home widget snapshot sync failed: $error');
  }
}
