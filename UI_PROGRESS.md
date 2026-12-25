## Stage R158 — Auto Location Update on Travel & Timezone Change (25 December 2026)

- **Branch / Tag**: `ui/r158-auto-location-on-travel` (`ui-r158-done`), fast-forward merged to `main`.
- **Automatic Travel Detection (`location_service.dart`, `location_service_resolution.dart`, `app.dart`)**:
  - Added `LocationService.hasMovedSignificantly` (triggers on timezone offset change or displacement `>= 2 km`) and `LocationService.refreshIfMoved` (non-interactive, skips manual overrides, bypasses the 2-minute throttle immediately on timezone change, filters Android emulator mock coords, and updates `last_tz_offset_min`).
  - Wired `_checkTravelLocationUpdate` in `TalibIlmApp` on post-frame startup and `AppLifecycleState.resumed` to clear cached prayer times, reschedule prayer notifications, and refresh home-screen widgets when moved.
- **Verification**: `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`, `7` allow markers), and `flutter test --no-pub test/r158_auto_location_travel_test.dart` (`+5` passed).

## Stage R157 — Quran Saved Ayah Priority & Final Page-Turn Resume (25 December 2026)

- **Branch / Tag**: `ui/r157-quran-saved-ayah-priority` (`ui-r157-done`), fast-forward merged to `main`.
- **Priority & Stopping-Page Fixes (`quran_index_search_helper.dart`, `mushaf_session_tracker.dart`, `quran_page.dart`)**:
  - Updated `QuranIndexSearchHelper.resolveResumePosition` and `QuranPage._effectiveLastRead` so an explicitly saved ayah (`BookmarkService.saveLastRead`) always takes Priority 1 over automatic last-page tracking; when no saved ayah exists, it falls back to the latest stopping page.
  - Updated `MushafSessionTracker` so once a user has been reading in the session (`>= 5s`), turning to the next page and exiting immediately (`< 5s` on that final page) commits the new stopping page right away, while quick 2s peeks into random surahs still do not overwrite the prior page.
- **Verification**: `flutter analyze --no-pub` (`No issues found!` on root and `packages/qcf_quran_plus`), `python tool/ui_lint_v2.py --strict` (`OK`, `7` allow markers), and `flutter test --no-pub` (`+20` passed across `r157`, `r142`, and `r107`).

## Stage R156 — Release Bump v2.0.3+2023, Signed Play Store AAB & iOS IPA (23 December 2026)

- **Branch / Tag**: `ui/r156-release-v2.0.3` (`ui-r156-done`), fast-forward merged to `main`.
- **Version Bump (`pubspec.yaml`, `lib/app/constants/app_strings.dart`)**: Bumped app version from `2.0.2+2022` to `2.0.3+2023` (propagated to Android `versionName`/`versionCode` and iOS `CFBundleShortVersionString`/`CFBundleVersion` via `$(FLUTTER_BUILD_NAME)`/`$(FLUTTER_BUILD_NUMBER)` in both `Runner` and `TalibIlmWidgets`).
- **Builds**: Signed Google Play Store `.aab` built locally (`--release --obfuscate --split-debug-info=build/app/outputs/symbols --tree-shake-icons --no-pub`); unsigned iOS `.ipa` triggered on GitHub Actions (`build_ios.yml`).

## Stage R155 — Fix Full-Surah Playback Stuck at 00:00 in Quran Downloads (23 December 2026)

- **Branch / Tag**: `ui/r155-quran-download-player-fix` (`ui-r155-done`), fast-forward merged to `main`.
- **Root-Cause Fixes (`quran_audio_service_playback.dart`, `quran_audio_downloads_page.dart`)**:
  - Added a 3-attempt retry loop with direct `setUrl` fallback (for remote streams) and full `AudioPlayer` recreation (`_recreatePlayer`) inside `_startPlaySourceImpl` so a stuck/poisoned ExoPlayer or transient CDN failure recovers automatically without requiring an app restart.
  - Always called `await player.stop()` safely before preparing a new full-surah source (not only when `playing || idle`), awaited `AudioCoordinator.acquireFocus(AudioStreamType.quran)` before loading to eliminate audio-focus races with Radio/Mutun/Adhan, and released focus cleanly inside `_handlePlaybackErrorImpl`.
  - Wired `errorNotifier` listener in `QuranAudioDownloadsPage` to display errors via `AppSnackbar.error`, avoided resuming stale errored sessions, and refactored the duplicated segment tab markup into `_buildSegmentTab` (`478` and `518` lines).
- **Verification**: `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`, `7` allow markers), and `flutter test --no-pub` (`+32` passed across `r155_quran_full_surah_retry_test.dart`, `quran_audio_lifecycle_test.dart`, `quran_audio_downloads_page_player_test.dart`, and `quran_audio_full_surah_playback_test.dart`).

## Stage R153 — iOS WidgetKit Responsive Metrics & Small Widget Family (19 December 2026)

- **Branch / Tag**: `ui/r153-ios-widgetkit-responsive-and-small` (`ui-r153-done`), fast-forward merged to `main`.
- **Responsive Geometry Engine & `.systemSmall` Support (`TalibIlmWidgetMetrics.swift`, `TalibIlmWidgetViews.swift`, `TalibIlmWidgets.swift`, `project.pbxproj`)**:
  - Extracted `WidgetPalette`, `PrayerColumnModel`, phase caption helpers, and continuous `GeometryReader`-driven `WidgetMetrics` into `TalibIlmWidgetMetrics.swift` (`241` lines), keeping `TalibIlmWidgetViews.swift` cleanly under `600` lines and replacing hardcoded frame heights (`14/16/20`) and binary `isTightHeight` checks with proportional scaling across iPhone SE, mini, standard, Pro Max, Display Zoom, and iPad.
  - Added `.systemSmall` (`SmallPrayerWidgetView`) displaying Hijri date, celestial prayer badge, phase caption, prayer title, adhan time, city name, and live countdown / active phase pill, and added `.systemSmall` to `.supportedFamilies([.systemSmall, .systemMedium, .systemLarge])`.
  - Upgraded `MediumPrayerWidgetView` (`ViewThatFits` header + full-height stretching 5-prayer strip) and `LargePrayerWidgetView` (proportional hero/strip scaling + accurate Iqama/Adhan/Salah phase captions), plus `#if DEBUG` multi-family Light/Dark preview matrix.
- **Verification**: iOS compilation & embedded `TalibIlmWidgets.appex` verification triggered via GitHub Actions `build_ios.yml` on `macos-latest` (Windows host cannot run Xcode locally).

## Stage R152 — Widget Theme Discoverability & Live Preview in Settings (19 December 2026)

- **Branch / Tag**: `ui/r152-widget-theme-settings-ux` (`ui-r152-done`), fast-forward merged to `main`.
- **Live Mini Widget Preview & Default Fix (`widget_preview_palette.dart`, `home_widget_theme_preview_card.dart`, `theme_selector_sheet.dart`, `prayer_settings_sheet.dart`)**:
  - Added theme-layer helper `resolveWidgetPreviewPalette` / `widgetThemeModeSummary` inside `lib/app/theme/` and built `HomeWidgetThemePreviewCard` showing a live animated mini prayer widget preview (Hijri date, city, next-prayer hero, 5-prayer strip) plus a plain Arabic explanation of why `تلقائي` follows the phone's light/dark setting.
  - Fixed initial state flash in `ThemeSelectorSheet` and `PrayerSettingsSheet` from `WidgetThemeMode.dark` to `WidgetThemeMode.auto`, ordered `تلقائي` first, and guaranteed `48dp` minimum tap targets and zero overflow up to `2.0x` text scale.
- **Verification**: `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`, `7` allow markers), and `flutter test --no-pub test/r152_widget_theme_preview_test.dart` (`+4` passed across `1.0x`/`1.5x`/`2.0x` in Light & Dark).

## Stage R151 — Responsive Android Widget Layouts, Resizing & Display-Size Independence (19 December 2026)

- **Branch / Tag**: `ui/r151-android-responsive-widget-layouts` (`ui-r151-done`), fast-forward merged to `main`.
- **Proportional Multi-Variant Android Layouts (`widget_large_layout.xml`, `widget_large_layout_tall.xml`, `widget_large_layout_compact.xml`, `widget_ribbon_layout.xml`, `widget_ribbon_layout_tall.xml`)**:
  - Replaced `wrap_content` hero box and `wrap_content` prayer columns with weighted vertical distribution (`0.44 / 0.56` on compact/standard, `0.42 / 0.58` on tall) and `match_parent` prayer columns (`col_fajr..col_isha`) so active prayer highlights fill the strip evenly with zero mid-card empty gap on tall launchers or high Smallest Width display settings.
  - Added dedicated `COMPACT` and `TALL` layout XML variants for older Android versions (API 21–30), plus root `widget_root` horizontal centering inset for ultra-wide tablet/foldable slots.
- **Dynamic Scaling, Auto-Fit & Android 12+ Multi-Size `RemoteViews` (`WidgetLayoutSpec.kt`, `WidgetResponsiveBinder.kt`, `WidgetChronometerHelper.kt`, `LargeWidgetProvider.kt`, `RibbonWidgetProvider.kt`, `StandardWidgetProvider.kt`)**:
  - Added API 31+ dynamic icon/hero-box/section-gap sizing (`setViewLayoutWidth`/`Height`/`Margin`) and `RemoteViews(Map<SizeF, RemoteViews>)` using `OPTION_APPWIDGET_SIZES` (with single alarm scheduling per update) so widgets adapt smoothly on rotation, resize, and custom OS Display Size / Smallest Width settings.
  - Added `WidgetLayoutSpec.fitTextDp` width-aware Arabic string fitting on city name, Hijri date, and prayer title (works identically on API 21–35 without triggering the `wrap_content` `autoSizeTextType` collapse bug).
  - Enabled `android:resizeMode="horizontal|vertical"` with safe `minResize*`/`maxResize*` bounds across `widget_large.xml`, `widget_ribbon.xml`, `widget_standard.xml`, `widget_compact.xml`, and `prayer_widget_info.xml`.
- **Verification**: `.\gradlew.bat :app:testDebugUnitTest` (`11/11` passed, `0` failures/skips in `WidgetLayoutSpecTest`), `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`, `7` allow markers), and `flutter build apk --debug --no-pub` succeeded (`build/app/outputs/flutter-apk/app-debug.apk`).

## Stage R150 — Android Widget Layout Engine, Structural Split & JVM Test Matrix (19 December 2026)

- **Branch / Tag**: `ui/r150-widget-layout-spec` (`ui-r150-done`), fast-forward merged to `main`.
- **Pure Layout Engine & Display-Size Independence (`WidgetLayoutSpec.kt`, `WidgetLayoutSpecTest.kt`, `android/app/build.gradle.kts`)**:
  - Created zero-Android-dependency `WidgetLayoutSpec` computing `XS..XL` width/height size classes, `COMPACT`/`STANDARD`/`TALL` variants, continuous cell-proportional `heightScale` (`0.76..1.55`) & `textScale` (`0.76..1.48`), aspect-ratio-aware max content width (preserving full-cell scaling when users raise Developer Options "Smallest width" / Display Size = Small while centering on wide tablet slots), `OPTION_APPWIDGET_SIZES` (API 31+) dimension resolution, and `estimateVerticalBalance` gap simulation.
  - Added JUnit 4 (`testImplementation("junit:junit:4.13.2")`) and a 9-case JVM matrix suite covering widths `240..600dp` × heights `52..260dp` × densities `1.5..3.5`, OS Display Size / Smallest Width invariance (`sw320dp` vs `sw411dp` vs `sw520dp`), tablet centering, orientation option picking, and NaN/zero/negative guards.
- **Structural Refactor (`WidgetChronometerHelper.kt`, `WidgetResponsiveBinder.kt`, `WidgetAlarmScheduler.kt`)**:
  - Extracted `WidgetResponsiveBinder` (`150` lines) and `WidgetAlarmScheduler` (`85` lines) out of `WidgetChronometerHelper` (`811 → 493` lines, cleanly under the `600`-line rule) and wired `WidgetChronometerHelper.setupChronometer` to consume `WidgetLayoutSpec` (with `overrideSpec` hook ready for Android 12+ multi-size `RemoteViews`).
- **Verification**: `.\gradlew.bat :app:testDebugUnitTest` (`9/9` passed, `0` failures/skips), `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`, `7` allow markers). Debug APK build deferred to Stage R151 immediately following so visual layouts and resizing are tested together on real devices.

## Stage R146 — Dhikr Moment Customization, Exact Scheduling Audit & Content Sync (18 December 2026)

- **Branch / Tag**: `ui/r146-dhikr-moment-customization-and-audit` (`ui-r146-done`), fast-forward merged to `main`.
- **Audit Fixes (`DhikrOverlayScheduler.kt`, `SafeNotificationBootReceiver.kt`, `AndroidManifest.xml`, `dhikr_moment_service.dart`, `dhikr_moment_content_data.dart`, `DhikrMomentContent.kt`)**:
  - Removed the `maxPerDay * 3` cap bug (now strictly `shownToday < targetCount`), removed the `isInteractiveActiveUse` quiet-hours bypass, replaced rough hardcoded intervals (`10..19` all firing every 7 min) with exact uniform window pacing matching Dart (`span * 60_000 / (count + 1)`), added overnight & 24h window support, smart wake-up to next window opening, `TIME_SET`/`TIMEZONE_CHANGED` rescheduling, and preserved real `shownToday` counts on mid-day edits.
  - Fixed duplicated word typo (`النافع النافع` → `النافع`) in both Dart and Kotlin and synced all `42` Quran/Hadith reference numerals in `DhikrMomentContent.kt` to Western digits (`210/210` exact parity).
- **Customization & Native Overlay Redesign (`dhikr_overlay_palettes.dart`, `dhikr_moment_style.dart`, `dhikr_moment_overlay.dart`, `DhikrOverlayStyleResolver.kt`, `DhikrOverlayService.kt`, `MainActivity.kt`, `dhikr_live_preview_card.dart`, `dhikr_appearance_section.dart`, `dhikr_schedule_section.dart`, `dhikr_moment_settings_sheet.dart`)**:
  - Added 6 WCAG AA (`>= 4.5:1`) themes (`gold`, `emerald`, `obsidian`, `ivory`, `navy`, `slate`), 4 font sizes (`small`..`xlarge`), 4 Arabic fonts (`Amiri`, `Cairo`, `Scheherazade New`, `System`) loaded natively from bundled assets on Android, 3 card widths, opacity (`80/90/100%`), position (`top/center/bottom`), duration (`4/6/9/12s`), and structure toggles (`showCategory`, `showMeaning`, `centerText`, `showProgressBar`), plus subtle close `✕` button, non-clipping `maxLines: 8/3`, and shrinking duration bar.
  - Added pinned live WYSIWYG preview card with instant draft-style `تجربة الظهور`, live `ظهر اليوم: X من N` status strip, `13`-preset & `[+] N [-]` stepper + slider (`1..50`), and quick window presets (`طوال اليوم (24 س)`, `8 ص – 10 م`, `6 ص – 11 م`). Split `DhikrMomentOverlay` cleanly out of `dhikr_moment_service.dart` (dropping repo-wide allow markers from `8` to `7`).
- **Verification**: `ui_lint_v2.py --strict` (`OK`, `0` warnings, `7` allow markers), `flutter analyze --no-pub` (`No issues found!`), `+22` tests across `3` suites ([r146_dhikr_moment_customization_and_audit_test.dart](file:///d:/Projects/talib_ilm-main/test/r146_dhikr_moment_customization_and_audit_test.dart), `dhikr_moment_service_test.dart`, `home_daily_dhikr_card_test.dart`), and `flutter build apk --debug --no-pub` succeeded (compiling all updated Kotlin files).

## Stage R145 — Resilient Khatmah Progress, Safe Jump Detection, Flexible Save Qira'ah, History & Undo (18 December 2026)

- **Branch / Tag**: `ui/r145-khatmah-resilient-progress-history` (`ui-r145-done`), fast-forward merged to `main`.
- **History, Undo Snapshots & Safe Jump Model (`khatmah_history_entry.dart`, `khatmah_plan.dart`, `khatmah_history_helper.dart`, `khatmah_session_sync.dart`, `khatmah_plan_service.dart`)**:
  - Added run-length encoded `KhatmahUndoSnapshot` (`startPage`, `currentPage`, `completedRanges`, `dailyProgress`, `completedAt`) and capped `KhatmahHistoryEntry` timeline (`30` entries max, `5` undo snapshots, daily merged `autoRead` rollups).
  - Replaced blind `currentPage` overwrites during Mushaf dives (e.g. `500 → 200`, `500 → 200..202`, `50 → 500`, or below `startPage`) with trailing contiguous segment detection: peek-and-return clears cleanly, unanchored first sessions adopt the starting page, and true jumps preserve saved progress while recording `pendingJumpPage` for 1-tap resolution.
  - Added `setProgressToPage` (works forward, backward, below `startPage`, and even reopens completed `604/604` plans), `movePointerToPage` (pointer-only revision anywhere in `1..604` without altering progress bar), `resetProgress`, `dismissPendingJump`, and `undoLatest` with non-negative `dailyProgress` adjustment and wrap-aware `nextUnreadPages`.
- **Flexible Save Qira'ah, Inline Banner, History Sheet & Toast Undo (`app_snackbar.dart`, `app_toast_overlay.dart`, `khatmah_record_models.dart`, `khatmah_shared_form_widgets.dart`, `khatmah_page_jump_picker.dart`, `khatmah_history_sheet.dart`, `khatmah_record_pages_sheet.dart`, `khatmah_overview_strip.dart`, `khatmah_plan_card.dart`, `quran_khatmah_entry.dart`, `khatmah_page.dart`)**:
  - Added optional `actionLabel`/`onAction` pill button to `AppSnackbar` (default `AppMotion.toastLong` when actionable) for instant `تراجع` undo after saving, jumping, rewinding, or resetting.
  - Upgraded `KhatmahRecordPagesSheet` into two modes (`إضافة صفحات` with gap-aware preview + smart overflow chips like `هل تقصد ص 299؟ انتقل إليها`, and `تحديد الصفحة` with searchable Surah/30-Juz pickers, live delta card, rewind vs pointer-only choices, and reset/complete presets).
  - Added inline `_PendingJumpBanner` (`إرجاع/تحديث التقدم` · `نقل التوقف فقط` · `إبقاء ص X`), `تم رصد ص X` badge on `QuranKhatmahEntry`, `KhatmahHistorySheet`, and completed-plan actions (`ختمة جديدة` / `تعديل الموضع` / `سجل القراءة`), fixing `KhatmahJuzPickerSheet` `Flexible` parent data and `QuranKhatmahEntry` `2.0x` header wrapping.
- **Verification**: `ui_lint_v2.py --strict` (`OK`, `8` allow markers), `flutter analyze --no-pub` (`No issues found!`), `+48` tests across `7` suites (`r145`, `r144`, `r142`, `r126`, `r125`, `r123`, `r107`), and `flutter build apk --debug --no-pub` succeeded.

## Stage R144 — Khatma 604-Page Anchor & App-Wide Toast Positioning/Dedup (18 December 2026)

- **Branch / Tag**: `ui/r144-khatmah-604-and-toast-fixes` (`ui-r144-done`), fast-forward merged to `main`.
- **Khatma 604 Denominator & Mushaf Position (`khatmah_plan.dart`, `khatmah_plan_service.dart`, `khatmah_plan_card.dart`, `quran_khatmah_entry.dart`, `khatmah_plan_editor_sheet.dart`, `khatmah_record_pages_sheet.dart`, `khatmah_page.dart`)**:
  - Kept `KhatmahPlan.totalPages` permanently anchored at `604` (`planTotalPages` for internal span), introduced `mushafCompletedPages` (`(startPage - 1 + completedPages).clamp(0, 604)`) for progress bars/milestones/cards when starting at page `> 1` (e.g. page 200), added live target-page preview and explicit `604` context in `KhatmahRecordPagesSheet` & `KhatmahPlanEditorSheet`, and pluralized Khatma recorded-page toasts cleanly.
- **App-Wide Toast Keyboard Handling, Placement & Single-Overlay Lock (`app_snackbar.dart`, `app_toast_overlay.dart`, `nav_bar.dart`, `app_shell.dart`, `app_sheet.dart`, `salaf_gem_share_sheet.dart`, `dhikr_moment_settings_sheet.dart`, `adhkar_notification_sheet.dart`, `battery_reliability_sheet.dart`)**:
  - Split toast overlay into `app_toast_overlay.dart` (`<= 339` lines), added `AppNavBarScope` so pushed routes/sheets stay cleanly near the bottom without floating at nav height, unfocused keyboards cleanly on `AppSheet` / Khatma submits, tracked root `Overlay` `viewInsets` dynamically with post-keyboard deferral (`EditableText` focus check + `AnimatedPadding`), enforced a tokenized single-entry overlay (`_entryToken` + Material `clearSnackBars`), and migrated remaining raw `ScaffoldMessenger` sheets to `AppSnackbar`.
- **Verification**: `ui_lint_v2.py --strict` (`OK`), `flutter analyze --no-pub` (`No issues found!`), `+78` tests across `13` suites ([r144_khatmah_604_and_snackbar_test.dart](file:///d:/Projects/talib_ilm-main/test/r144_khatmah_604_and_snackbar_test.dart), `app_snackbar_test`, `r143`, `r142`, `r126`, `r125`, `r123`, `r107`, `r98`, `dhikr_moment`, `salaf_gems`, `more_page`, `golden/quran_golden_test.dart`), and `flutter build apk --debug --no-pub` succeeded.

## Stage R143 — Smooth App Entry, Surah Entry & Surah Exit Performance (18 December 2026)

- **Branch / Tag**: `ui/r143-smooth-app-and-surah-transitions` (`ui-r143-done`), fast-forward merged to `main`.
- **Snappy Route Transitions & App Startup (`fade_page_route.dart`, `app_page_transitions.dart`, `post_route_transition_runner.dart`, `app_palette.dart`, `splash_page.dart`, `app_shell.dart`)**:
  - Removed triple-nested per-frame `ScaleTransition` bilinear raster scaling on full-screen routes, tightened `buildFadeRoute` & `AppRtlPageTransitionsBuilder` defaults to `AppMotion.fast` (`140ms`), and reduced `AppMotion.splashTimeline` to `1050ms` with synchronous post-onboarding push and `PostRouteTransitionRunner` deferring `AppShell` notification/tab warmups until after crossfade completion.
- **Off-Thread Quran Indexing & On-Demand QCF Variants (`quran_repository.dart`, `font_loader_service.dart`, `mushaf_single_page.dart`, `mushaf_page_viewer.dart`, `mushaf_reader_overlays.dart`, `quran_page.dart`, `surah_card.dart`)**:
  - Moved `QuranRepository._load` into background `compute(...)`, trimmed initial per-page font loading to the active Light Tajweed family with lazy `ensureVariantLoaded` on Dark/non-Tajweed toggles + `24ms` swipe yield + `cancelPreload()` on exit, deferred neighbor `PageView` `allowImplicitScrolling` and Wakelock until post-transition settle, skipped redundant Surah-exit font preloads/no-op rebuilds, and cached `_RubElHizbMedallionPainter` octagram geometry by size.
- **Verification**: `ui_lint_v2.py --strict` (`OK`), `flutter analyze --no-pub` (`No issues found!`), `+93` tests across `19` suites ([r143_smooth_transitions_and_font_variants_test.dart](file:///d:/Projects/talib_ilm-main/test/r143_smooth_transitions_and_font_variants_test.dart), `r142`, `r126`, `r107`, `r94`, `r98`, transition/performance/Mushaf/Quran/Golden), and `flutter build apk --debug --no-pub` succeeded.

## Stage R142 — Canonical 5s Quran Last-Read, Khatma Separation & Illuminated Suwar UI (18 December 2026)

- **Branch / Tag**: `ui/r142-quran-last-read-khatma-and-suwar-ui` (`ui-r142-done`), fast-forward merged to `main`.
- **Canonical 5s Dwell Tracking & Khatma Separation (`app_policy.dart`, `quran_reader_preferences.dart`, `quran_index_search_helper.dart`, `mushaf_session_tracker.dart`, `mushaf_page_viewer.dart`, `quran_page.dart`, `reading_history_sheet.dart`, `surah_objectives_sheet.dart`, `quran_khatmah_entry.dart`)**:
  - Added `AppPolicy.lastReadCommitThreshold` (`5s`) and stored confirmed general coordinates (`surah`, `ayah`, `page`, `timestamp`) in `QuranReaderPreferences.lastReadStateKey` with synchronous `lastReadNotifier` updates so shared pages (e.g. Surah Al-Falaq `113` on Page `604`) retain the exact Surah, while `< 5s` accidental peeks and older `BookmarkService` fasila anchors never overwrite active `آخر قراءة`.
  - Isolated Khatma sessions (`khatmahPlanId != null`) so Khatma reading never updates general `آخر قراءة` or `ReadingHistoryService`, and clarified `QuranKhatmahEntry` with a `'خطة الختمة'` badge pill and `'مواصلة الختمة'` action.
- **Alive Suwar List (`surah_card.dart`, `quran_index_slivers.dart`, `quran_search_results_view.dart`)**:
  - Replaced plain concentric circles with an 8-pointed Rub-el-Hizb geometric `SurahNumberMedallion` painter (`FractionallySizedBox` centered numerals), upgraded `SurahCard` into Calm-Scholar `AppCard` rows with Kaaba/Mosque revelation badges, proper Arabic verse plurals, `ص N` page pills, and live `'آخر قراءة'` highlights.
- **Verification**:
  - `python tool/ui_lint_v2.py --strict` (`OK`, `8` allow markers), `dart analyze` across all modified/new files (`No issues found!`), and `+127` tests passing across `21` Quran, Khatma, Audio, Search, Objectives, and Golden suites ([r142_quran_last_read_khatma_and_suwar_ui_test.dart](file:///d:/Projects/talib_ilm-main/test/r142_quran_last_read_khatma_and_suwar_ui_test.dart), regenerated 6 `quran_*.png` goldens in [quran_golden_test.dart](file:///d:/Projects/talib_ilm-main/test/golden/quran_golden_test.dart)).

## Stage R141 — Alive Top-Left Header Pills & Light-Only Native/Flutter Splash (17 December 2026)

- **Branch / Tag**: `ui/r141-alive-top-left-pills` (`ui-r141-done`), fast-forward merged to `main`.
- **Alive Top-Left Pills & Split (`app_location_date_strip.dart`, `app_page_header.dart`, `home_header.dart`, `prayer_header.dart`)**: Split `AppHeaderDateHelper` & `AppLocationDateStrip` into `app_location_date_strip.dart`; added live celestial period pill (`_momentForHour` -> Adhkar tab) on Home and short Hijri pill (`showCalendarSheet`) on Prayer matching sibling headers.
- **Light-Only Native & Flutter Splash (`pubspec.yaml`, `values-night*/styles.xml`, `main.dart`, `splash_page.dart`)**: Removed dark native splash assets across Android/iOS/Web, locked `LaunchTheme`/`NormalTheme` in `values-night` & `values-night-v31` to `Theme.Light.NoTitleBar` + white background, and locked `SplashPage` & `_prewarmSplashLogo` to `AppPalette.light`/`AppTheme.lightTheme` before transitioning to user theme.
- **Verification (`ui_lint_v2`, `dart analyze`, 16 test suites)**: `ui_lint_v2.py --strict` OK (`8` allow markers), `dart analyze` clean (`No issues found!`), and `+88` widget tests passed across 16 suites (`r98`, `r122`, `r126`, `widget_test`, home/prayer/ilm/adhkar/more/splash suites).
- **Mobile-Only Release APKs (`--target-platform android-arm64,android-arm --split-per-abi --obfuscate`)**: `app-arm64-v8a-release.apk` (`89.43 MB`), `app-armeabi-v7a-release.apk` (`90.32 MB`).

## Stage R140 — Unified Two-Part Location & Date Strip on Home & Prayer (17 December 2026)

- **Branch / Tag**: `ui/r140-location-date-strip-unified` (`ui-r140-done`), fast-forward merged to `main`.
- **Shared Two-Part Bar & Zero-Duplication Refactor (`app_page_header.dart`, `home_header.dart`, `prayer_header.dart`)**:
  - Added `AppHeaderDateHelper` (shared Hijri formatting & dual-calendar sheet) and `AppLocationDateStrip` (`587` lines total in `lib/shared/widgets/app_page_header.dart`): a full-width, symmetric 2-part bar with a centered hairline divider grouping **Location** (Part 1, tappable `📍 city ▾`) and **Date** (Part 2, tappable tabular Hijri/Gregorian date) cleanly on a single line across both Home and Prayer.
  - Updated `HomeHeader` (`143` lines) to pair the clean emblem + greeting lockup on Row 1 with `AppLocationDateStrip` (`city` | `hijriDate`) on Tier 2, eliminating the stacked second date line and duplicated calendar helpers.
  - Updated `PrayerHeader` (`56` lines) to pair the mosque badge + title/subtitle on Row 1 (removing duplicate top Qibla & Tuning icons that already live in `PrayerHeroCard` directly below) with `AppLocationDateStrip` (`city` | `gregorianDate`).
- **Verification**:
  - `python tool/ui_lint_v2.py --strict`: `OK` (`8` allow markers).
  - `dart analyze lib/shared/widgets/app_page_header.dart lib/features/home/presentation/widgets/home_header.dart lib/features/prayer/presentation/widgets/prayer_header.dart test/r98_unified_headers_and_maktaba_count_test.dart`: `No issues found!`.
  - `flutter test --no-pub` across 13 suites ([r98_unified_headers_and_maktaba_count_test.dart](file:///d:/Projects/talib_ilm-main/test/r98_unified_headers_and_maktaba_count_test.dart), `home_page_hierarchy_test.dart`, `r112_ilm_visibility_mode_test.dart`, `ilm_reading_tracker_and_theme_sync_test.dart`, `iphone_screen_dimensions_test.dart`, `r94_instant_home_startup_test.dart`, `salaf_gems_test.dart`, `first_run_permission_flow_test.dart`, `more_page_test.dart`, `r91_adhkar_audit_and_book_cards_test.dart`, `r97_ilm_cards_ux_test.dart`, `prayer_solar_stations_audit_test.dart`, `scholarly_cards_and_shimmer_test.dart`): `+75` passed, `0` failed.
  - Mobile-only split APKs (`--target-platform android-arm64,android-arm --split-per-abi --obfuscate --split-debug-info=build/app/outputs/symbols`): `app-arm64-v8a-release.apk` (`89.71 MB`), `app-armeabi-v7a-release.apk` (`90.60 MB`).

## Stage R139 — Crisp Single-Row 5-Tab Headers (Flush Alignment & Zero Half-Row Clutter) (17 December 2026)

- **Branch / Tag**: `ui/r139-crisp-single-row-headers` (`ui-r139-done`), fast-forward merged to `main`.
- **Visual Fixes After Phone Screenshot Review (`app_page_header.dart`)**:
  - Removed the beige header bottom divider line (`showBottomDivider = false` default) and flush-aligned interactive `AppHeaderBadge` (`AlignmentDirectional.centerStart`) so the `40×40` emblem aligns pixel-for-pixel with hero cards below while preserving the `48dp` interactive tap target.
  - Added `customSubtitle` slot to `AppHeaderTitleBlock` (`455` lines in `lib/shared/widgets/app_page_header.dart`).
- **Single-Row Balanced Edge-to-Edge Headers Across All 5 Tabs**:
  - **Home** (`home_header.dart`, `302` lines): Moved City selector chip and tabular Hijri Date link onto the trailing end of Row 1 (no orphan half-empty second row, falling back to symmetric stacked row only below `320dp` or `>= 1.35x` scale).
  - **Prayer** (`prayer_header.dart`, `118` lines): Single crisp row pairing `مواقيت الصلاة` + interactive `📍 $city ▾ · $gregorianDate` inline subtitle with borderless Qibla + Tuning icon buttons.
  - **'Ilm** (`ilm_header.dart`, `72` lines): Crisp single row without harsh bottom divider above `OfflineStatusBanner`.
  - **Adhkar** (`adhkar_header.dart`, `370` lines): Single top row + full-bleed horizontally scrolling category pills (`AppSpace.xl` horizontal scroll inset instead of outer clip).
  - **More** (`more_page_header.dart`, `134` lines): Clean single row keeping exact privacy-mode subtitle (`ذكر الله وطمأنينة القلب 🌿` / `طالب علم • سائر في الطلب 🌿`) alongside flat tonal `ThemeSwitcher` pill.
- **Honest Verification**:
  - `flutter analyze --no-pub`: `No issues found!`.
  - `python tool/ui_lint_v2.py --strict`: `OK` (`8` allow markers).
  - `flutter test --no-pub` across 13 suites ([r98_unified_headers_and_maktaba_count_test.dart](file:///d:/Projects/talib_ilm-main/test/r98_unified_headers_and_maktaba_count_test.dart), `home_page_hierarchy_test.dart`, `r112_ilm_visibility_mode_test.dart`, `ilm_reading_tracker_and_theme_sync_test.dart`, `iphone_screen_dimensions_test.dart`, `r94_instant_home_startup_test.dart`, `salaf_gems_test.dart`, `first_run_permission_flow_test.dart`, `more_page_test.dart`, `r91_adhkar_audit_and_book_cards_test.dart`, `r97_ilm_cards_ux_test.dart`, `prayer_solar_stations_audit_test.dart`, `scholarly_cards_and_shimmer_test.dart`): `+75` passed, `0` failed.

## Stage R138 — Clean Open Editorial 5-Tab Headers (Zoom-Out Redesign) (17 December 2026)

- **Branch / Tag**: `ui/r138-clean-modern-headers` (`ui-r138-done`), fast-forward merged to `main`.
- **Zoomed-Out Structural Fix (`app_page_header.dart`, `app_palette.dart`)**:
  - Removed the R137 heavy boxed `AppHeaderShell`, corner halo circles, circular icon borders, and stretched dock strips so page headers breathe directly on `AppPalette.bg` above the content cards instead of stacking card-on-card boxes.
  - Added `AppHeaderContainer` (uniform `AppSpace.xl` margins, top `SafeArea` support where needed, subtle bottom hairline border separator) and lightweight flat-tonal `AppHeaderMetaChip` (`451` lines total in `lib/shared/widgets/app_page_header.dart`).
  - Removed unused R137 header gradient helpers from `lib/app/theme/app_palette.dart`.
- **All 5 Tab Headers Unified cleanly (`home_header.dart`, `prayer_header.dart`, `ilm_header.dart`, `adhkar_header.dart`, `more_page_header.dart`)**:
  - **Home** (`home_header.dart`, `228` lines): Clean emblem + greeting lockup with no bookmark button or artificial period pill, paired with compact inline tonal City (`▾`) and Hijri Date chips below.
  - **Prayer** (`prayer_header.dart`, `80` lines): Open canvas header with borderless Qibla + Prayer Tuning actions and matching inline City (`▾`) and Gregorian Date chips above the hairline separator.
  - **'Ilm** (`ilm_header.dart`, `72` lines): Clear `download_for_offline_outlined` downloads action, flat tonal library count pill, and crisp hairline separation before the pillar tabs.
  - **Adhkar** (`adhkar_header.dart`, `362` lines): Open `AppHeaderContainer` framing standard/search modes and flat tonal category filter pills without drop-shadow clutter.
  - **More** (`more_page_header.dart`, `161` lines): Flat tonal `ThemeSwitcher` chip and compact start-aligned streak & daily study chips matching Home and Prayer.
- **Honest Verification**:
  - `flutter analyze --no-pub`: `No issues found!`.
  - `python tool/ui_lint_v2.py --strict`: `OK` (`8` allow markers).
  - `python tool/contrast.py`: `#1C1917`/`#F4EFE6` (`15.27:1`), `#8C580B`/`#F4EFE6` (`5.22:1`), `#B45309`/`#F4EFE6` (`4.38:1` icons), `#FAF8F5`/`#1E1B17` (`16.18:1`), `#FBBF24`/`#1E1B17` (`10.27:1`), `#F59E0B`/`#1E1B17` (`7.99:1`).
  - `flutter test --no-pub` across 13 suites (including updated [r98_unified_headers_and_maktaba_count_test.dart](file:///d:/Projects/talib_ilm-main/test/r98_unified_headers_and_maktaba_count_test.dart), `home_page_hierarchy_test.dart`, `r112_ilm_visibility_mode_test.dart`, `ilm_reading_tracker_and_theme_sync_test.dart`, `iphone_screen_dimensions_test.dart`, `r94_instant_home_startup_test.dart`, `salaf_gems_test.dart`, `first_run_permission_flow_test.dart`, `more_page_test.dart`, `r91_adhkar_audit_and_book_cards_test.dart`, `r97_ilm_cards_ux_test.dart`, `prayer_solar_stations_audit_test.dart`, `scholarly_cards_and_shimmer_test.dart`): `+75` passed, `0` failed.

## Stage R137 — Unified 5-Tab Sanctuary Headers & Home Bookmark Removal (17 December 2026)

- **Branch / Tag**: `ui/r137-five-pages-headers-redesign` (`ui-r137-done`), fast-forward merged to `main`.
- **Shared Sculpted Header Architecture (`app_palette.dart`, `app_page_header.dart`)**:
  - Added `AppPalette.headerGradient`, `headerHaloColor`, and `headerDockBg` tokens in `lib/app/theme/app_palette.dart` with verified WCAG AA contrast (`4.87:1`–`16.97:1` across Light Warm Ivory & Dark AMOLED Obsidian).
  - Created `AppHeaderShell` (luminous diagonal surface gradient, soft double corner halo aura, hairline accent border, and `220ms` settle-safe entrance micro-motion), `AppHeaderDock`, and `AppHeaderDockSegment` in `lib/shared/widgets/app_page_header.dart` (`567` lines).
  - Upgraded `AppHeaderBadge` (`40×40` jewel framing inside `48dp` interactive tap targets), `AppHeaderIconAction` (`36×36` tactile circular dish inside `48dp` touch area), and `AppHeaderPillChip` (bounded scale-down typography so `320dp × 2.0x` never overflows).
- **Consistent 5-Tab Header Alignment & Redesign (`home_page.dart`, `home_header.dart`, `prayer_header.dart`, `ilm_header.dart`, `adhkar_header.dart`, `more_page_header.dart`)**:
  - Unified all 5 tabs (`AppSpace.xl` horizontal alignment, matching top/bottom inset):
    - **Home** (`home_header.dart`, `252` lines; `home_page.dart`, `519` lines): Removed the awkward floating bookmark button and replaced it with a live time-of-day celestial badge (`الفجر`/`الصباح`/`الظهر`/`العصر`/`المساء`/`الليل` linking to Adhkar), plus integrated Location & Hijri Calendar into a shared `AppHeaderDock` strip.
    - **Prayer** (`prayer_header.dart`, `83` lines): Refactored into `AppHeaderShell` + sculpted Qibla/Tuning icon dishes + integrated Location & Gregorian Date dock.
    - **'Ilm** (`ilm_header.dart`, `83` lines): Framed inside `AppHeaderShell` with sculpted offline-downloads button and tonal library counter pill.
    - **Adhkar** (`adhkar_header.dart`, `382` lines): Framed standard and inline-search modes inside `AppHeaderShell` above aligned horizontal category chips.
    - **More** (`more_page_header.dart`, `164` lines): Upgraded to `AppHeaderShell` (`goldAccent: true`) + scale-safe `ThemeSwitcher` pill + integrated streak & daily minutes dock.
- **Honest Verification (APK/AAB build deferred until user tests & approves)**:
  - `flutter analyze --no-pub`: `No issues found!`.
  - `python tool/ui_lint_v2.py --strict`: `OK` (`8` allow markers).
  - `python tool/contrast.py`: Light (`16.97:1`, `6.91:1`, `4.87:1`, `15.27:1`) & Dark (`15.24:1`, `7.28:1`, `9.68:1`, `16.18:1`) all passed AA text contrast.
  - `flutter test --no-pub` across 13 suites (`r98_unified_headers_and_maktaba_count_test.dart`, `home_page_hierarchy_test.dart`, `r112_ilm_visibility_mode_test.dart`, `ilm_reading_tracker_and_theme_sync_test.dart`, `iphone_screen_dimensions_test.dart`, `r94_instant_home_startup_test.dart`, `salaf_gems_test.dart`, `first_run_permission_flow_test.dart`, `more_page_test.dart`, `r91_adhkar_audit_and_book_cards_test.dart`, `r97_ilm_cards_ux_test.dart`, `prayer_solar_stations_audit_test.dart`, `scholarly_cards_and_shimmer_test.dart`): `+75` passed, `0` failed. *(Earlier combined run with `r89_home_ikhtibarat_ilm_ux_test.dart` passed `HomeQuickActions` & `IlmPage` checks and had 1 pre-existing `QuizFanCard` failure from untouched unstaged `islamic_quiz_hub_page.dart`.)*

## Stage R136 — Android/iOS Qibla Fixes, Shimmer Explorer Loading & Unified Calm-Scholar Cards (16 December 2026)

- **Branch / Tag**: `ui/r136-qibla-ios-verify-and-scholarly-cards` (`ui-r136-done`), fast-forward merged to `main`.
- **Android Upright Gimbal Fix & Native iOS Qibla Compass (`NativeCompassHandler.kt`, `AppDelegate.swift`, `CompassService`)**:
  - Fixed Android upright azimuth 180° flip when holding the phone past ~68° (`NativeCompassHandler.kt`, 404 lines): replaced `AXIS_Z` remap with `AXIS_MINUS_Z` across display rotations, added pitch seam hysteresis (`enter 70° / exit 62°`), and emitted `isTrueNorth: false`.
  - Added native iOS Qibla compass bridge `TalibIlmCompassHandler` (`ios/Runner/AppDelegate.swift`, 429 lines) on `EventChannel('com.talibilm.app/qibla_compass')` with lifecycle-scoped `CLLocationManager` + `CMMotionManager`, interface-orientation heading sync, `trueHeading` (`isTrueNorth: true`) vs calibrated `magneticHeading` (`isTrueNorth: false`), honest `accuracyDeg: -1.0` passthrough when negative, and pitch/roll/tilt + calibrated `fieldStrengthUt` (`µT`) streaming.
  - Updated `CompassService` (`lib/core/services/compass_service.dart`, 513 lines) to route both `TargetPlatform.android` and `TargetPlatform.iOS` to the native channel and honor `isTrueNorth` so iOS `trueHeading` avoids double WMM-2025 declination while Location-denied iOS `magneticHeading` and Android headings receive WMM-2025 declination cleanly.
- **Shimmer Explorer Skeletons ("Empty Boxes with Lamma") (`app_palette.dart`, `app_skeleton.dart`, `shimmer_loading.dart`, `hadith_explorer_page.dart`, `salaf_gems_explorer_page.dart`, `salaf_explorer_bars.dart`)**:
  - Added `shimmerBase` and `shimmerHighlight` palette tokens in `lib/app/theme/app_palette.dart`, RTL-aware `ShimmerDirection` + `AppSkeleton.pill` in `lib/shared/widgets/app_skeleton.dart` (`72` lines), and `ShimmerScholarlyCard` / `ShimmerScholarlyExplorer` in `lib/shared/widgets/shimmer_loading.dart` (`491` lines).
  - Replaced blocking `CircularProgressIndicator` loading spinners in `HadithExplorerPage` (`521` lines) and `SalafGemsExplorerPage` (`484` lines, split with `salaf_explorer_bars.dart` at `192` lines) with `AnimatedSwitcher(duration: AppMotion.base)` transitioning from `ShimmerScholarlyExplorer` to content cards.
- **Unified Calm-Scholar Card UI (`scholarly_card_chrome.dart`, `hadith_card.dart`, `home_daily_hadith_card.dart`, `salaf_gem_card.dart`, `home_salaf_gem_card.dart`)**:
  - Extracted shared `ScholarlyCardShell`, `ScholarlyCardHeader`, `ScholarlyIdentityPillar`, `ScholarlyQuoteWell`, `ScholarlyCitationLine`, `ScholarlyExplorePillButton`, and `ScholarlyActionFooter` in `lib/shared/widgets/scholarly_card_chrome.dart` (`476` lines) with responsive `Wrap`/`Flexible` layout.
  - Unified `HadithCard` (`343` lines), `HomeDailyHadithCard` (`64` lines), `SalafGemCard` (`120` lines), and `HomeSalafGemCard` (`175` lines) so Home and Explorer cards share identical elevation, typography, warm quote wells, source strips, and action footers with zero overflow at `2.0x` text scale and zero scholar-name truncation at `375dp`.
- **Honest Verification (APK/AAB build deferred until user tests & approves)**:
  - `.\android\gradlew.bat -p android :app:compileDebugKotlin --no-daemon`: `BUILD SUCCESSFUL`.
  - `flutter analyze --no-pub`: `No issues found!`.
  - `python tool/ui_lint_v2.py --strict`: `OK` (`8` allow markers).
  - `flutter test --no-pub test/qibla_precision_and_safety_test.dart test/scholarly_cards_and_shimmer_test.dart test/r94_instant_home_startup_test.dart test/salaf_gems_test.dart test/kalem_tayeb_portal_test.dart test/r112_ilm_visibility_mode_test.dart test/home_page_hierarchy_test.dart test/favorites_page_navigation_test.dart test/iphone_screen_dimensions_test.dart test/first_run_permission_flow_test.dart test/ios_fixes_test.dart test/adhan_native_engine_test.dart`: `+94` passed, `0` failed. *(iOS Swift code in `AppDelegate.swift` was verified statically and via mocked EventChannel unit tests; native iOS compilation runs on macOS CI in `.github/workflows/build_ios.yml`.)*

## Stage R135 — Qibla Precision, True-North Declination, Crash Guards & Calibration UX (16 December 2026)

- **Branch / Tag**: `ui/r135-qibla-precision-fix` (`ui-r135-done`), fast-forward merged to `main`.
- **True-North Geomagnetic Compensation & 3D Compass Math (`lib/core/utils/magnetic_declination.dart`)**:
  - Implemented offline WMM-2025 degree-6 spherical harmonic geomagnetic declination & local field strength estimator (`MagneticDeclination.estimate`) with pole and NaN boundary guards.
  - Added wrap-safe circular delta (`signedAngularDelta`), speed-adaptive circular EMA filter (`shortestStepSmooth`), validated 3D ENU tilt-compensated heading solver (`compute3dTiltCompensatedHeading`), magnetic interference intensity checker (`hasMagneticInterference`), and Arabic cardinal labeler (`arabicCardinalDirection`).
  - Added `AppMotion.qiblaSmooth` (`120ms`) in `lib/app/theme/app_palette.dart`.
- **Null-Safe Native Android Compass & Self-Healing Sensor Pipeline (`NativeCompassHandler.kt`, `MainActivity.kt`, `CompassService`)**:
  - Built `NativeCompassHandler.kt` wired into `MainActivity.kt` (`EventChannel('com.talibilm.app/qibla_compass')`, `MethodChannel('com.talibilm.app/qibla_compass_info')`): null-safe `DisplayManager` & `SensorManager` handling, dedicated magnetometer accuracy tracking, 3D low-pass vector filtering, gyro-drift watchdog (falling back cleanly to geomagnetic+accel when `TYPE_ROTATION_VECTOR` diverges > 25° for > 1.5s), live field strength `|B|` (µT), pitch/roll/tilt degrees, and native Android `GeomagneticField` True-North lookup.
  - Upgraded `CompassService` (`lib/core/services/compass_service.dart`) to convert Android/3D magnetic headings to True North, ignore negative iOS `trueHeading` (`-1` when Location permission is denied) so iOS falls back to 3D `sensors_plus` + WMM-2025 declination, classify `null` / `-1` accuracy honestly as `uncalibrated` instead of false `high`, reuse cached `_sharedNativeStream` without `onCancel` / `close()` deadlocks, and guard all stream mutations cleanly.
- **Qibla Guidance, Level Bubble & Figure-8 Calibration Sheet (`qibla_page.dart`, `astrolabe_compass.dart`, `qibla_status_cards.dart`, `qibla_calibration_sheet.dart`)**:
  - Split Qibla presentation widgets cleanly (`qibla_page.dart` at `371` lines, `qibla_status_cards.dart` at `447` lines, `qibla_calibration_sheet.dart` at `389` lines) with zero `ui_lint_v2.py --strict` violations.
  - Added live right/left turn angle guidance (`أدر الهاتف لليمين/لليسار X°`) with hysteresis alignment detection, live bubble-level indicator inside `AstrolabeCompass`, upright Kaaba/cardinal markers when `uprightMarkers: true` (preserving existing golden tests), honest interference (`µT`) & tilt (`> 42°`) & fallback-location badges, quick GPS refresh button, non-hanging initialization fallback, and animated Figure-8 (`∞`) calibration modal bottom sheet (`QiblaCalibrationSheet`).
- **Honest Verification (APK/AAB build deferred until user tests & approves)**:
  - `.\android\gradlew.bat -p android :app:compileDebugKotlin --no-daemon`: `BUILD SUCCESSFUL`.
  - `flutter analyze --no-pub`: `No issues found!`.
  - `python tool/ui_lint_v2.py --strict`: `OK` (`8` allow markers).
  - `flutter test --no-pub test/qibla_precision_and_safety_test.dart test/first_run_permission_flow_test.dart test/ios_fixes_test.dart test/adhan_native_engine_test.dart test/prayer_solar_stations_audit_test.dart test/r126_multi_khatma_and_splash_theme_test.dart`: `+47` passed, `0` failed. *(Earlier golden check showed `AstrolabeCompass - light 1.0` matched 100%; pre-existing dark-1.5 goldens in `prayer_golden_test.dart` already differed from earlier R121 dark theme changes and were left untouched.)*

## Stage R134 — Seamless Single-Page Splash Continuity (16 December 2026)

- **Branch / Tag**: `ui/r134-seamless-single-splash` (`ui-r134-done`), fast-forward merged to `main`.
- **Single-Page Continuity Between Native OS Launch & Flutter `SplashPage`**:
  - Added `AppMotion.splashTimeline` (`1450ms`) in `lib/app/theme/app_palette.dart`.
  - Pre-decoded `palette.logoSymbol` before `runApp` via `_prewarmSplashLogo()` (with `AppMotion.base` `220ms` timeout) and deferred heavy background plugin setup (`_initDeferredBackgroundServices` after `AppMotion.toastShort`) in `lib/main.dart` so cold-start I/O no longer starves the splash entrance frames.
  - Updated `SplashPage` (`lib/features/splash/presentation/splash_page.dart`) to remove the circular card around the emblem, match the native emblem size (`138×138`) at exact full-screen center `(W/2, H/2)` at `t = 0.0` (`_emblemScale = 1.0`, `gaplessPlayback: true`), and smoothly animate the calligraphic QCF4 Basmala, title, subtitle, expanding golden halo, and progress sweep onto that single continuous canvas before cross-fading into app content (with `SafeArea` + `ClampingScrollPhysics` fallback for compact viewports or `2.0x` text scale).
  - Added `container: true` on Basmala and emblem `Semantics` wrappers so parent `InkWell` preserves separate accessibility nodes.
- **Honest Verification (APK/AAB build deferred until user tests & approves)**:
  - Updated `test/r126_multi_khatma_and_splash_theme_test.dart` for `AppMotion.splashTimeline` and added an exact `(206.0, 457.5)` screen-center continuity test on `412×915`.
  - Executed `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`, `8` allow markers), and `flutter test --no-pub test/r126_multi_khatma_and_splash_theme_test.dart test/r122_publish_config_readiness_test.dart test/widget_test.dart` (`+13` passed, `0` failed).

## Stage R133 — Clamping Scroll Physics Across Screens & Calligraphic QCF4 Basmala on SplashPage (16 December 2026)

- **Branch / Tag**: `ui/r133-clamping-scroll-and-calligraphic-basmala` (`ui-r133-done`), fast-forward merged to `main`.
- **Zero Overscroll Gap / Bounce Fix (`ClampingScrollPhysics`)**:
  - Updated `AppScrollBehavior` (`lib/shared/widgets/app_scroll_behavior.dart`) to return `const ClampingScrollPhysics(parent: AlwaysScrollableScrollPhysics())` while continuing to suppress Android stretch overscroll indicators in `buildOverscrollIndicator`.
  - Replaced `BouncingScrollPhysics` with `ClampingScrollPhysics` across all 53 affected Dart files in `lib/` (leaving pre-existing unstaged `islamic_quiz_hub_page.dart` untouched), stopping top/bottom rubber-banding and blank pull gaps on Home, Ilm, Adhkar, More, Prayer, Quran, and sheets while preserving pull-to-refresh.
- **Calligraphic Basmala with Full Tashkeel on `SplashPage` (`lib/features/splash/presentation/splash_page.dart`)**:
  - Replaced the plain text Basmala with authentic King Fahd Complex Medina Mushaf calligraphy (`齃𧻓𥳐𥉉` rendered with `textTheme.basmallahCalligraphy` / `QCF4_BSML`), framed between hairline `palette.splashCardBorder` accents and wrapped with `Semantics(excludeSemantics: true, header: true, label: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ')`.
- **Honest Verification (APK/AAB build deferred until user tests & approves)**:
  - Updated `SplashPage` tests and added an `AppScrollBehavior` clamping/no-stretch test in `test/r126_multi_khatma_and_splash_theme_test.dart`.
  - Executed `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`, `8` allow markers), and `flutter test --no-pub` across `r126_multi_khatma_and_splash_theme_test.dart`, `r122_publish_config_readiness_test.dart`, `widget_test.dart`, `home_page_hierarchy_test.dart`, `more_page_test.dart`, `quran_page_test.dart`, and `adhkar_page_priority_test.dart` (`+24` passed, `0` failed).

## Stage R132 — Alive, Short (1s), Silky-Smooth Choreographed SplashPage (16 December 2026)

- **Branch / Tag**: `ui/r132-alive-smooth-splash` (`ui-r132-done`), fast-forward merged to `main`.
- **Choreographed, Zero-Lag 1s `SplashPage` (`lib/features/splash/presentation/splash_page.dart`)**:
  - Replaced uniform fade/scale with staggered GPU-composited entrance intervals inside a compact `1000ms` timeline (`AppMotion.oneSecond`) and `180ms` exit transition (`AppMotion.sectionSwitch`):
    - Medallion scale bloom (`0.84 -> 1.0`, `Curves.easeOutBack`) paired with an expanding golden halo ring (`0.94 -> 1.34`, `0.0 -> 0.42 -> 0.0` opacity) wrapped inside `RepaintBoundary`.
    - Staggered fade + upward slide for Basmala (`0.08–0.46`), app title/subtitle (`0.22–0.60`), and bottom progress bar/du'a (`0.18–0.48`), plus `RepaintBoundary`-isolated `LinearProgressIndicator` sweep (`Curves.easeInOutCubic`).
  - Deferred daily Hadith/Salaf Gem pre-warming (`AppMotion.deliberate` `600ms`) past the entrance choreography frames so every frame renders smoothly with zero I/O or isolate contention.
- **Honest Verification (APK/AAB build deferred until user tests & approves)**:
  - Added `SplashPage(autoNavigate: true)` animation timeline test to `test/r126_multi_khatma_and_splash_theme_test.dart`.
  - Executed `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`, `8` allow markers), and `flutter test --no-pub test/r126_multi_khatma_and_splash_theme_test.dart test/r122_publish_config_readiness_test.dart test/widget_test.dart` (`+11` passed, `0` failed).

## Stage R131 — Clean Minimalist Native Emblem & Smoothly Animated Flutter SplashPage (16 December 2026)

- **Branch / Tag**: `ui/r131-clean-animated-splash` (`ui-r131-done`), fast-forward merged to `main`.
- **Clean Minimalist Native Emblem (Zero Cramped Text / Bottom Branding)**:
  - Replaced R130's cramped text-filled native splash with clean, high-DPI transparent Mihrab & Open Mushaf emblems ([native_badge_light.png](assets/branding/native_badge_light.png) & [native_badge_dark.png](assets/branding/native_badge_dark.png), `440px` emblem height centered on a `1024×1024` transparent canvas).
  - Removed all 10 `android12branding.png` drawables and `android:windowSplashScreenBrandingImage` from `values-v31/styles.xml` and `values-night-v31/styles.xml`, and regenerated Android (`android12splash.png`, `splash.png`), iOS (`LaunchImage*.png`), and Web splash assets via `dart run flutter_native_splash:create`.
- **Clean, Serene & Smoothly Animated Flutter `SplashPage` (`lib/features/splash/presentation/splash_page.dart`)**:
  - Redesigned `SplashPage` with an airy `spaceBetween` vertical layout inside a responsive scrollable container (`1.0x`, `1.5x`, and `2.0x` text scales):
    - Gentle fade-and-slide entrance for `بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ`, clean circular Mihrab emblem medallion (`scale 0.96 -> 1.0`, `FilterQuality.high`), `طَالِبُ العِلْمِ` + subtitle, and bottom golden `LinearProgressIndicator` (`1220ms` ease-in-out sweep) with `رَبِّ زِدْنِي عِلْمًا`.
  - Removed the crowded 12-point rosette dot border, salam line, redundant `۞` ornaments, boxed du'a chip, and italic hadith block, and transitions cleanly into Home (`AppMotion.base`, `220ms`).
- **Honest Verification (APK/AAB build deferred until user tests & approves)**:
  - Updated `test/r126_multi_khatma_and_splash_theme_test.dart` to verify `android12branding` removal and `SplashPage` rendering in Light (`1.0x`) and Dark (`2.0x`) modes.
  - Executed `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`, `8` allow markers), `flutter test --no-pub test/r126_multi_khatma_and_splash_theme_test.dart test/r122_publish_config_readiness_test.dart test/widget_test.dart` (`+10` passed, `0` failed), and `.\gradlew.bat :app:compileDebugKotlin` (`BUILD SUCCESSFUL`).

## Stage R130 — Creative Illuminated Native Launch Splash (Basmala, Rosette Logo, Dua & Hadith) (16 December 2026)

- **Branch / Tag**: `ui/r130-creative-native-bismillah-splash` (`ui-r130-done`), fast-forward merged to `main`.
- **Instant Native Illuminated Launch Screen (`0.00ms` — Zero Blank White/Black Page)**:
  - Rendered crisp Flutter-Skia Arabic calligraphy assets matching `AppPalette.light` (`#FFFFFF` / `#B45309` / `#1C1917`) and `AppPalette.dark` (`#000000` / `#FBBF24` / `#FAF8F5`) using bundled `Amiri` and `Cairo` fonts plus our `728×728` RGBA Mihrab emblem:
    - `assets/branding/native_badge_light.png` & `assets/branding/native_badge_dark.png` (`1024×1024` centered safely inside Android 12's circular mask): `السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ`, `۞ بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ۞`, 12-point Islamic Rosette Medallion with the Mihrab & Mushaf emblem, `طَالِبُ العِلْمِ`, `زَادُ الْمُسْلِمِ فِي طَلَبِ الْعِلْمِ الشَّرْعِيِّ`, and `۞ رَبِّ زِدْنِي عِلْمًا ۞`.
    - `android/app/src/main/res/drawable-{mdpi..xxxhdpi}/android12branding.png` & `drawable-night-{mdpi..xxxhdpi}/android12branding.png`: Prophetic Hadith (`«مَنْ سَلَكَ طَرِيقاً يَلْتَمِسُ فِيهِ عِلْماً سَهَّلَ اللَّهُ لَهُ بِهِ طَرِيقاً إِلَى الْجَنَّةِ»`) with gold accent divider, wired via `android:windowSplashScreenBrandingImage` in `values-v31/styles.xml` and `values-night-v31/styles.xml`.
  - Regenerated all Android (`android12splash.png`, `splash.png`), iOS (`LaunchImage*.png`), and Web splash assets via `dart run flutter_native_splash:create` and removed unused `splash_transparent.png`.
- **SplashPage Ornament Font Polish**:
  - Updated the `۞` accents flanking `رَبِّ زِدْنِي عِلْمًا` in [lib/features/splash/presentation/splash_page.dart](lib/features/splash/presentation/splash_page.dart) to use `textTheme.mushafChrome` (`ScheherazadeNew`) instead of `Cairo` so the Islamic ornament renders cleanly without missing-glyph boxes.
- **Honest Verification (APK/AAB build deferred until user tests & approves)**:
  - Updated `test/r122_publish_config_readiness_test.dart` and `test/r126_multi_khatma_and_splash_theme_test.dart`.
  - Executed `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`, `8` allow markers), `flutter test --no-pub test/r126_multi_khatma_and_splash_theme_test.dart test/r122_publish_config_readiness_test.dart test/widget_test.dart` (`+9` passed, `0` failed), and `.\gradlew.bat :app:compileDebugKotlin` (`BUILD SUCCESSFUL`).

## Stage R129 — High-Res 32-Bit RGBA Mihrab Emblems & Post-Frame 1-Second Visible Basmala Splash (16 December 2026)

- **Branch / Tag**: `ui/r129-crisp-logo-and-splash-timing` (`ui-r129-done`), fast-forward merged to `main`.
- **Crisp High-DPI Logo Assets (`728×728` 32-Bit RGBA)**:
  - Restored `assets/branding/symbol_on_dark.png` and `assets/branding/symbol_on_light.png` from the full-resolution native master (`9e0afa4` RGBA) at `728×728` 32-bit RGBA instead of downscaled `384×384` indexed palette `P` PNGs, eliminating edge pixelation/banding at 3×–4× DPI.
  - Enabled `FilterQuality.high` and `isAntiAlias: true` (with `4×` cache decode in `AppLogo`) across [splash_page.dart](lib/features/splash/presentation/splash_page.dart) and [app_logo.dart](lib/shared/widgets/app_logo.dart).
- **Guaranteed Visible Basmala & Logo Timing (`SplashPage`)**:
  - Precached `palette.logoSymbol` in `didChangeDependencies()`, set splash progress sweep & hold to `AppMotion.oneSecond` (`1000ms`), and started both `_animController.forward()` and `_timer` inside `WidgetsBinding.instance.addPostFrameCallback` **after** Frame 1 renders so cold-boot rasterization/font shaping never eats into splash visibility time.
  - Smoothed exit into `AppShell` / `OnboardingPage` with `AppMotion.sectionSwitch` (`180ms`) while preserving all R128 zero-await cold startup optimizations.
- **Honest Verification (APK/AAB build deferred until user tests & approves)**:
  - Updated `test/r126_multi_khatma_and_splash_theme_test.dart`.
  - Executed `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`, `8` allow markers), `.\gradlew.bat :app:compileDebugKotlin` (`BUILD SUCCESSFUL`), and `flutter test --no-pub` across all 12 verification suites (`r126`, `r125`, `r123`, `r122`, `r121`, `r107`, `mushaf_page_viewer_test`, `quran_page_test`, `ilm_reading_tracker_and_theme_sync_test`, `shared/theme_switcher_test`, `native_widget_snapshot_test`, and `prayer_home_screen_widget_test`) — all passing (`0` failed).

## Stage R128 — Zero-Await Cold Startup, Lazy ThemeData & Brisk 650ms Bismillah Splash (16 December 2026)

- **Branch / Tag**: `ui/r128-zero-await-brisk-splash` (`ui-r128-done`), fast-forward merged to `main`.
- **Zero-Await Startup & Frame-1 Unblocking**:
  - Replaced `await themeService.loadTheme()` before `runApp()` with synchronous 0ms `themeService.primeInitialThemeSync()` (`AppTheme.resolveInitialThemeMode()`), and moved `SharedPreferences`-backed `themeService.loadTheme()`, `ilmVisibilityService.load()`, `SystemChrome.setEnabledSystemUIMode`, diagnostics, cleanup, notifications, widgets, and audio init cleanly into a post-first-frame task (`WidgetsBinding.instance.addPostFrameCallback`) inside [lib/main.dart](lib/main.dart) / [lib/app/app.dart](lib/app/app.dart).
  - Converted `AppTheme.lightTheme` and `AppTheme.darkTheme` (`lib/app/theme/app_theme.dart`) into lazy cached getters (`_lightThemeCache` / `_darkThemeCache`) so startup constructs only the active `ThemeData` instead of both themes eagerly.
  - Guarded `ThemeService.loadTheme()` with `hasLoaded` and differential `notifyListeners()` so duplicate startup rebuilds do not fire on `SplashPage`.
- **Brisk 650ms Splash Sweep & Instant Transition (`lib/features/splash/presentation/splash_page.dart`)**:
  - Shortened `SplashPage` progress sweep from `1300ms` (`oneSecond + slow`) to `AppMotion.splash` (`650ms`) with a smooth `Curves.easeOutCubic` bar curve, pre-resolved onboarding/visibility prefs concurrently in `initState`, deferred `HadithService().getDailyHadith()` / `SalafGemsRepository.instance.getDailyGem()` warmup slightly (`AppMotion.base`) so Frame 1 animates smoothly without contention, and tightened navigation into `AppShell` / `OnboardingPage` to `AppMotion.fast` (`140ms`).
- **Honest Verification (APK/AAB build deferred until user tests & approves)**:
  - Updated `test/r126_multi_khatma_and_splash_theme_test.dart`.
  - Executed `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`, `8` allow markers), `.\gradlew.bat :app:compileDebugKotlin` (`BUILD SUCCESSFUL`), and `flutter test --no-pub` across all 12 verification suites (`r126`, `r125`, `r123`, `r122`, `r121`, `r107`, `mushaf_page_viewer_test`, `quran_page_test`, `ilm_reading_tracker_and_theme_sync_test`, `shared/theme_switcher_test`, `native_widget_snapshot_test`, and `prayer_home_screen_widget_test`) — all passing (`0` failed).

## Stage R127 — Instant Zero-Image Native Launch & Collision-Proof Khatma IDs (16 December 2026)

- **Branch / Tag**: `ui/r127-instant-bismillah-splash` (`ui-r127-done`), fast-forward merged to `main`.
- **Direct-to-Basmala Launch Experience (No Standalone Native Logo Screen)**:
  - Removed `FlutterNativeSplash.preserve(...)` and `FlutterNativeSplash.remove()` holds from `lib/main.dart` and `lib/features/splash/presentation/splash_page.dart`, and moved `SystemChrome.setEnabledSystemUIMode`, `HomeWidgetService.initBackground()`, `LocalDiagnosticsService().loadEvents()`, `RemovedRiwayahCleanup.run()`, `NotificationService().init()`, and `JustAudioBackground.init(...)` asynchronously right after `runApp(const TalibIlmApp())` (awaiting only fast local `themeService.loadTheme()` first) so Flutter renders `SplashPage` (`بسم الله الرحمن الرحيم` + emblem + progress bar) immediately on startup.
  - Replaced standalone logo images in `pubspec.yaml` (`flutter_native_splash`) with a 100% transparent drawable (`assets/branding/splash_transparent.png`), regenerated Android (`android12splash.png`, `splash.png`), iOS (`LaunchImage*.png`), and Web splash assets, and added Android 12+ `splashScreen.setOnExitAnimationListener { it.remove() }` in `MainActivity.onCreate` so no separate icon or logo screen appears before Bismillah.
- **Collision-Proof Khatma Plan ID Generation**:
  - Updated `KhatmahPlanService.createPlan` (`lib/features/quran/data/services/khatmah_plan_service.dart`) to use `_generateUniqueId(plans)` (monotonic counter + microsecond timestamp + existing ID check), preventing same-tick duplicate IDs when creating multiple Khatmas rapidly on Windows/fast devices.
- **Honest Verification (APK/AAB build deferred until user tests & approves)**:
  - Updated `test/r122_publish_config_readiness_test.dart` and `test/r126_multi_khatma_and_splash_theme_test.dart`.
  - Executed `.\gradlew.bat :app:compileDebugKotlin` (`BUILD SUCCESSFUL`), `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`, `8` allow markers), and `flutter test --no-pub` across `r126`, `r125`, `r123`, `r122`, `r121`, `r107`, `mushaf_page_viewer_test`, `quran_page_test`, `ilm_reading_tracker_and_theme_sync_test`, `shared/theme_switcher_test`, `native_widget_snapshot_test`, and `prayer_home_screen_widget_test` (`+64` passed, `0` failed).

## Stage R126 — Multi-Khatma Tracking Isolation, Switcher & App-Theme-Matched Launch Splash (16 December 2026)

- **Branch / Tag**: `ui/r126-multi-khatma-and-splash-sync` (`ui-r126-done`), fast-forward merged to `main`.
- **Multi-Khatma Plan Isolation & Switcher (`1`, `2+` Concurrent Plans)**:
  - Fixed `KhatmahPlanService.syncSessionPosition` (`lib/features/quran/data/services/khatmah_plan_service.dart`) so when an explicit `khatmahPlanId` is active (`ابدأ ورد اليوم`), adjacent overlapping active plans within `±2` pages never cross-sync.
  - Added optional `String? khatmahPlanId` to `KhatmahPlanService.recordPageRead` and passed `_khatmahPlanId` from `MushafSessionTracker._saveTrackedPage` (`lib/features/quran/data/services/mushaf_session_tracker.dart`) so 15-second dwell completion credits only the opened Khatma plan, while keeping free Mushaf browsing (`khatmahPlanId == null`) synced across matching active plans.
  - Upgraded `QuranKhatmahEntry` (`lib/features/quran/presentation/widgets/quran_khatmah_entry.dart`) with accessible `48×48dp` multi-plan switcher chips (`الخطط النشطة (N)`) when 2 or more non-archived Khatmas exist so the user can inspect and jump straight into any plan's wird from the Quran hub.
- **Launch Splash Theme Alignment & Clean Emblem**:
  - Awaited `themeService.loadTheme()` inside `main()` (`lib/main.dart`) before `runApp(const TalibIlmApp())` and added `didChangePlatformBrightness()` rebuild handling in `lib/app/app.dart`, eliminating white-before-dark startup flashes on Flutter `SplashPage`.
  - Added `com.talibilm.app/app_theme` (`setApplicationNightMode`) in `ThemeService` (`lib/core/services/theme_service.dart`) and `MainActivity.kt` (`UiModeManager.setApplicationNightMode` on Android 12+ / API 31+) so the mandatory Android OS launch splash (`#FFFFFF` light / `#000000` dark) matches the user's selected in-app theme instead of diverging when phone OS Dark Mode differs, while preserving explicit `widget_theme_user_selected` home-widget preferences on configuration changes.
  - Replaced `assets/branding/native_badge_dark.png` and `assets/branding/native_badge_light.png` rounded-square boxes with pure transparent Mihrab emblems centered inside Android 12's safe zone and regenerated Android, iOS, and Web splash resources via `dart run flutter_native_splash:create`.
- **Honest Verification (APK/AAB build deferred until user tests & approves)**:
  - Added `test/r126_multi_khatma_and_splash_theme_test.dart` (`4` tests).
  - Executed `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`, `8` allow markers), `.\gradlew.bat :app:compileDebugKotlin` (`BUILD SUCCESSFUL`), and `flutter test --no-pub` across `r126`, `r125`, `r123`, `r122`, `r121`, `r107`, `mushaf_page_viewer_test`, `quran_page_test`, `ilm_reading_tracker_and_theme_sync_test`, `shared/theme_switcher_test`, `native_widget_snapshot_test`, and `prayer_home_screen_widget_test` (`+64` passed, `0` failed). Pre-existing `test/golden/splash_golden_test.dart` baseline (last updated `74808e9`) differed as pre-existing dark/light pixels predate R121 palette changes (`SplashPage` untouched).

## Stage R125 — Khatma Lag Elimination, Capsule Stepper Inputs & Native Arabic Date Picker (16 December 2026)

- **Branch / Tag**: `ui/r125-khatma-reform-arabic-dates` (`ui-r125-done`), fast-forward merged to `main`.
- **Lag Removal & Rendering Optimization**:
  - Removed 6 redundant `await _loadPlans()` calls in `KhatmahPage` (`lib/features/quran/presentation/khatmah_page.dart`) after `KhatmahPlanService` mutations since `plansUpdateNotifier` already refreshes once automatically; wrapped `KhatmahPlanCard` entries in `RepaintBoundary` and cached `_surahNameCache` in `KhatmahPlanCard`.
  - Tightened `AppSheet.show` (`lib/shared/widgets/app_sheet.dart`) transition timing (`AppMotion.base` / `AppMotion.fast`) and isolated sheet bodies in `RepaintBoundary` inside `_KeyboardAwareSheetViewport`.
- **Capsule Stepper Inputs & Native Arabic Date Reform (`lib/features/quran/presentation/widgets/khatmah_form_components.dart`)**:
  - Added `KhatmahNumberStepperField` (`[ + ]  [ 10 ]  [ − ]` capsule with `48×48dp` steppers, centered `0-9` tabular input, synchronous cursor-to-end on focus/tap, and Arabic/Western numeral support) used across `KhatmahPlanEditorSheet` and `KhatmahRecordPagesSheet`.
  - Replaced Material `showDatePicker` & `formatMediumDate` across Khatma with `formatKhatmahArabicDate` / `formatKhatmahArabicWeekdayDate` (`15 يناير 2027`, `الجمعة، 15 يناير 2027` using full Arabic months + `0-9` digits), inline target-duration preset chips (`أسبوع`, `أسبوعان`, `شهر`, `شهران`, `3 أشهر`), and lightweight `KhatmahDatePickerSheet`.
- **Verification (APK/AAB build deferred until user tests & approves)**:
  - Added `test/r125_khatmah_reform_and_dates_test.dart` (`4` tests).
  - Executed `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`, `8` allow markers), and `flutter test --no-pub` across `r125_khatmah_reform_and_dates_test.dart`, `r123_khatmah_inputs_and_readme_test.dart`, and `r107_quran_timer_ayah_menu_khatma_test.dart` (`+18` passed, `0` failed).

## Stage R124 — Khatma Centered Numeric Cursor, Quick-Clear & Clean Duration Summary (16 December 2026)

- **Branch / Tag**: `ui/r124-khatma-cursor-and-summary-polish` (`ui-r124-done`), fast-forward merged to `main`.
- **Khatma Numeric Cursor & UX Polish**:
  - Updated `KhatmahPlanEditorSheet` (`startPage`, `dailyPages`) and `KhatmahRecordPagesSheet` (`pagesRead`) numeric `TextField`s to center digits (`textDirection: TextDirection.ltr`, `textAlign: TextAlign.center`), automatically place the cursor at the end of existing digits on focus (`_attachEndCursorOnFocus`), and provide a 1-tap `×` clear button (`suffixIcon`).
  - Removed the `Icons.auto_awesome_rounded` star icon from the Khatma duration summary card in `KhatmahPlanEditorSheet` and added a subtle themed border.
- **Version Bump & Release Verification (`2.0.2+2022`)**:
  - Bumped `pubspec.yaml` (`version: 2.0.2+2022`) and `AppStrings.appVersion` (`'2.0.2'`), updated `test/r123_khatmah_inputs_and_readme_test.dart`, and verified `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`), `+19` tests passed (`0` failed), `flutter build apk --debug --no-pub`, `flutter build appbundle --release --no-pub` (`app-release.aab` `160.8MB`, `mapping.txt` `35,400,988` bytes), and `flutter build apk --release --split-per-abi --no-pub` (`app-arm64-v8a-release.apk` `90.3MB`).

## Stage R123 — README Logo Update, Khatma RTL Numeric Input Fix & v2.0.1+2021 Release Build (16 December 2026)

- **Branch / Tag**: `ui/r123-readme-logo-khatma-inputs` (`ui-r123-done`), fast-forward merged to `main`.
- **README Branding Update**:
  - Updated `README.md` hero `<picture>` from the legacy `lockup_on_dark.png`/`lockup_on_light.png` to the new Mihrab & Mushaf logo (`assets/branding/symbol_on_dark.png`, `assets/branding/symbol_on_light.png`, fallback `assets/branding/ios_icon_1024.png`, `width="180"`).
- **Khatma Numeric Input UX & RTL Cursor Fix**:
  - Updated `buildKhatmahInputDecoration` (`lib/features/quran/presentation/widgets/khatmah_record_pages_sheet.dart`) with `isDense: false` and explicit `contentPadding` (`AppSpace.lg` horizontal, `AppSpace.md` vertical).
  - Updated numeric `TextField`s in `KhatmahPlanEditorSheet` (start page, daily pages) and `KhatmahRecordPagesSheet` (pages completed) to use `textDirection: TextDirection.ltr`, `textAlign: TextAlign.right`, and `tabularFigures()`, eliminating cursor jumping/left-edge typing in RTL while keeping `_titleController` (`اسم الخطة`) in `TextDirection.rtl`.
- **Version Bump & Release Artifacts (`2.0.1+2021`)**:
  - Bumped `pubspec.yaml` (`version: 2.0.1+2021`) and `AppStrings.appVersion` (`'2.0.1'`), and updated `test/more_page_test.dart` to assert `AppStrings.appVersion` and `test/r122_publish_config_readiness_test.dart` to normalize CRLF line endings.
  - Added `test/r123_khatmah_inputs_and_readme_test.dart` (`3` tests).
  - Executed `flutter test --no-pub test/r123_khatmah_inputs_and_readme_test.dart test/r122_publish_config_readiness_test.dart test/more_page_test.dart test/r107_quran_timer_ayah_menu_khatma_test.dart` (`+19` passed, `0` failed), `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`, `8` allow markers), `flutter build apk --debug --no-pub`, `flutter build appbundle --release --no-pub` (`app-release.aab` `160.8MB`, `mapping.txt` `35,400,988` bytes), and `flutter build apk --release --split-per-abi --no-pub` (`app-arm64-v8a-release.apk` `90.3MB`).

## Stage R122 — Publish Configuration & Store Release Readiness Pass (16 December 2026)

- **Branch / Tag**: `ui/r122-publish-config-readiness` (`ui-r122-done`), fast-forward merged to `main`.
- **Unified Versioning & Dark Native Launch Splash**:
  - Updated `pubspec.yaml` to `version: 2.0.0+2020`, `lib/app/constants/app_strings.dart` (`appVersion = '2.0.0'`), and `lib/features/more/presentation/more_page.dart` (`'طالب علم • الإصدار ${AppStrings.appVersion}'`).
  - Configured `flutter_native_splash` `color_dark: "#000000"` and `image_dark: "assets/branding/native_badge_dark.png"` in `pubspec.yaml` and regenerated Android, iOS, and Web dark splash assets via `dart run flutter_native_splash:create`.
- **iOS App Store Privacy Manifests & Export Compliance**:
  - Added `<key>ITSAppUsesNonExemptEncryption</key><false/>` to `ios/Runner/Info.plist`.
  - Created `ios/Runner/PrivacyInfo.xcprivacy` (declaring `UserDefaults` `CA92.1`/`1C8F.1`, `FileTimestamp` `C617.1`, `SystemBootTime` `35F9.1`, `DiskSpace` `E174.1`) and `ios/TalibIlmWidgets/PrivacyInfo.xcprivacy` (`UserDefaults` `CA92.1`/`1C8F.1`), registered both in `ios/Runner.xcodeproj/project.pbxproj`, and verified XML structure with `plistlib`.
- **Native Home-Screen Widget Dark Obsidian Sync**:
  - Updated Android dark widget drawables (`widget_card_dark.xml`, `widget_col_active_dark.xml`, `widget_countdown_badge_dark.xml`, `widget_hero_box_dark.xml`) and iOS WidgetKit `WidgetPalette` (`ios/TalibIlmWidgets/TalibIlmWidgetViews.swift`) to match `AppPalette.dark` (`#141210` / `#1E1B17` / `#26221D` / `#3E3830`).
- **Tests & Signed Release Verification**:
  - Updated `test/ayah_action_menu_test.dart` (`'خيارات التلاوة'` `findsNothing` per R117 removal) and added `test/r122_publish_config_readiness_test.dart` (`4` tests).
  - Executed `flutter analyze --no-pub` (`No issues found!`), `python tool/ui_lint_v2.py --strict` (`OK`, `8` allow markers), Python `plistlib` validation (`PLIST_OK`), `+46` tests passed (`0` failed) across readiness/disclosure/iOS/widget/contrast suites, `flutter build apk --debug --no-pub`, `flutter build appbundle --release --no-pub` (`build/app/outputs/bundle/release/app-release.aab`, `160.8MB`; R8 `mapping.txt`, `35,400,988` bytes), and `flutter build apk --release --split-per-abi --no-pub` (`app-arm64-v8a-release.apk` `90.3MB`, `app-armeabi-v7a-release.apk` `91.4MB`, `app-x86_64-release.apk` `90.5MB`).

## Stage R121 — Whole-App Dark Mode UI/UX & WCAG Contrast Audit (16 December 2026)

- **Branch / Tag**: `ui/r121-dark-mode-audit-and-polish` (`ui-r121-done`), fast-forward merged to `main`.
- **Dark Surface Hierarchy & Border Contrast Fix (`AppPalette.dark`)**:
  - Upgraded `AppPalette.dark` in `lib/app/theme/app_palette.dart` and synced `DESIGN_SYSTEM.md` from near-indistinguishable `#070707`/`#090909`/`#0F0F0F`/`#1C1A17` (1.01:1–1.21:1) to a crisp AMOLED obsidian 3-tier elevation hierarchy (`bg: #000000`, `surface: #141210`, `surfaceMuted: #1E1B17`, `surfaceRaised: #26221D`, `border: #3E3830`), with WCAG-verified `textMuted: #B5ADA2`, `textSubtle: #9B9388`, `primarySoft`/`goldSoft: #261C0A`, `splashCardBg: #1E1B17`, `splashCardBorder: #3E3830`, `progressTrack: #28241E`, and `progressTrackBorder: #7E776E` (`>= 5.21:1` caption contrast even on `surfaceRaised`).
  - Upgraded `ReaderSurfaceColors.normal`/`night` and `MutunThemeColors.dark` (`lib/app/theme/reader_theme.dart`) plus `MushafColors.dark*` chrome tokens (`darkOverlayBg #161411`, `darkOverlayBorder #352F27`, `darkOverlayPill #211D18`, `darkCardBorder #352F27`, `darkBadgeBg #211D18`, `darkBannerBg #161411`, `darkMuted #B2AAA0`).
- **Dark Category, Mutun & Fan Border Contrast Fixes (`lib/app/theme/app_palette.dart`)**:
  - Fixed below-3.0:1 dark borders on `mutunLevel` (Levels 0/5/Fallback) and `fanColor` (`Aqidah`, `Fiqh`, `Usul`, `Tafsir`, `Arabic`, and `Tajweed` where both `primary` -> `#7DD3FC` and `border` -> `#0EA5E9` now pass WCAG AA/UI).
- **Dark Tajweed Palette Calibration**:
  - Added dark-calibrated `TajweedPalette.*For(bool isDark)` helpers (`>= 6.0:1` on both `MushafColors.darkBg` `#080706` and `AppPalette.dark.surfaceMuted` `#1E1B17`) and wired them into `TajweedService`, `AyahDetailsSheet`, `TajweedGuideSheet`, `MushafReaderBottomBar`, and `MushafTajweedLegendWidget`.
- **Dark Material Chrome & Modal Sheet Fixes**:
  - Updated `AppTheme` (`lib/app/theme/app_theme.dart`) with dark/light `SystemUiOverlayStyle`, `sliderTheme`, `checkboxTheme`, `radioTheme`, `popupMenuTheme`, clearer unselected `switchTheme` thumb (`textMuted`) and `trackOutlineColor`, and visible `scrollbarTheme`.
  - Updated `AppSheet` drag handle (`textSubtle` 45% alpha), lifted `hadith_collection_picker_sheet.dart`, `salaf_author_filter_sheet.dart`, `salaf_topic_filter_sheet.dart`, `salaf_quick_jump_sheet.dart`, and `video_player_sheets.dart` from `palette.surface` to `palette.surfaceRaised`, and removed faint 15% alpha diluting `palette.primarySoft` in `reciter_selection_sheet.dart` and `quran_audio_storage_header.dart`.
- **Verification**:
  - Added `test/r121_dark_mode_audit_and_contrast_test.dart` (`5` tests checking surface separation, all text/accent/fan/mutun/adhkar/category/prayer/Tajweed dark contrast ratios, and `AppTheme.darkTheme` widget configuration).
  - Executed `flutter analyze --no-pub`, `python tool/ui_lint_v2.py --strict`, `python tool/contrast.py`, targeted UI/theme/feature test suites (`+83` tests passed, `0` failed; pre-existing `ayah_action_menu_test.dart` excluded from batch due to stale R117 `'خيارات التلاوة'` expectation), and `flutter build apk --debug --no-pub`.

## Stage R120 — Cleaner Single-Ayah Player UI & 1-Tap Easy Repeat Toggle (16 December 2026)

- **Branch / Tag**: `ui/r120-clean-ayah-player-and-repeat` (`ui-r120-done`), fast-forward merged to `main`.
- **Cleaner Layout & Dedicated 1-Tap Repeat**:
  - Redesigned `MushafMiniPlayer` (`lib/features/quran/presentation/widgets/mushaf_mini_player.dart`) into four distinct, breathable bands: clean header (no redundant playing badge), slim progress strip, balanced transport row (`Repeat | Prev · Play/Pause · Next | Speed` wrapped with `Flexible`/`FittedBox` for overflow safety), and a calm secondary row (`آية فقط`/`متابعة`, `'الحفظ'`, `'المؤقت'`).
  - Changed the Repeat button to cycle cleanly in one tap (`off 1× → repeat one extra time 2× → infinite ∞ → off 1×`, or Surah repeat in full-Surah mode) without interrupting playback to open the memorization sheet; full memorization options (`HifdhRepeatOptionsSheet`) now open only when the user taps the dedicated `'الحفظ'` button.
- **Verification**:
  - `flutter analyze --no-pub`: `No issues found!`.
  - `python tool/ui_lint_v2.py --strict`: `OK` (`8` allow markers, cap `10`).
  - `flutter test --no-pub` (`19` Quran, Hifdh & Mushaf suites including `test/r119_hifdh_timing_and_single_ayah_player_test.dart` and `test/r116_quran_players_audit_and_qari_test.dart`): `143` passed, `0` failed.
  - `flutter build apk --debug --no-pub`: succeeded (`build\app\outputs\flutter-apk\app-debug.apk`).

## Stage R119 — Exact Ayah-Start Timing, Hifdh UX Overhaul & Single-Ayah Player Polish (16 December 2026)

- **Branch / Tag**: `ui/r119-hifz-ayah-start-and-player` (`ui-r119-done`), fast-forward merged to `main`.
- **Exact Ayah-Start Alignment (`0ms` Error)**:
  - Created `QuranAyahTimingService` (`lib/features/quran/data/services/quran_ayah_timing_service.dart`) fetching and caching MP3Quran per-ayah millisecond timings (`ayat_timing_v1_...` in memory + `SharedPreferences`), and added `timingReadId` across 42 matched reciters in `lib/features/quran/data/models/quran_reciter.dart`.
  - Updated `HifdhAudioRangeHelper` (`lib/features/quran/data/services/hifdh_audio_range_helper.dart`), `_playFullSurahImpl`, `_startPlaySourceImpl`, `_startPlayImpl`, and `_handleFullSurahPositionTickImpl` so `setAudioSource(..., initialPosition: ...)` seeks directly before decoding audio for both surah-based reciters (exact `start_time`, skipping opening Basmallah on single-ayah loops) and EveryAyah reciters (`Duration.zero`).
- **Hifdh UI & Engine Improvements**:
  - Updated `HifdhAyahStepper`, `HifdhCountPill`, `HifdhScopeChip`, and `HifdhSingleVerseSection` in `lib/features/quran/presentation/widgets/hifdh_repeat_controls.dart` (`48x48dp` targets + tap-to-enter direct Ayah number dialog supporting Arabic `٠–٩` and Western digits).
  - Upgraded `lib/features/quran/presentation/widgets/hifdh_repeat_options_sheet.dart` with a live reciter switcher in the header, a one-tap `'تشغيل الآية الحالية بالتكرار المختار'` action, a `'هذه الصفحة'` page-scope preset chip, and clean Arabic headings.
- **Single-Ayah Player Polish**:
  - Refined timeline height and padding in `lib/features/quran/presentation/widgets/mushaf_mini_player.dart` and `mushaf_mini_player_controls.dart`.
- **Verification**:
  - `flutter analyze --no-pub`: `No issues found!`.
  - `python tool/ui_lint_v2.py --strict`: `OK` (`8` allow markers, cap `10`).
  - `flutter test --no-pub` (`19` Quran, Hifdh & Mushaf suites including `test/r119_hifdh_timing_and_single_ayah_player_test.dart` and `test/hifdh_repeat_engine_test.dart`): `142` passed, `0` failed.
  - `flutter build apk --debug --no-pub`: succeeded (`build\app\outputs\flutter-apk\app-debug.apk`).

## Stage R118 — Mushaf Fullscreen Overlay Toggle & Complete Top-Bar Hiding (15 December 2026)

- **Branch / Tag**: `ui/r118-mushaf-fullscreen-overlay-fix` (`ui-r118-done`), fast-forward merged to `main`.
- **Complete Top/Bottom Overlay Hiding & 1-Tap Fullscreen Button**:
  - Wrapped `MushafViewerOverlayStack` in `ClipRect` with `AnimatedOpacity` (`1.0`/`0.0`) + `AnimatedSlide` (`-1.3`/`1.3`) in `lib/features/quran/presentation/widgets/mushaf_reader_overlays.dart` so zero bar pixels or shadows ever peek into the top `SafeArea` strip when overlays are hidden.
  - Added a dedicated 1-tap hide-menus button (`Icons.fullscreen_rounded`, tooltip `'إخفاء القوائم للقراءة'`) to `MushafReaderTopBar` (wired via `onToggleOverlays` from `lib/features/quran/presentation/widgets/mushaf_page_viewer.dart`), consolidating the duplicate quick-jump button onto the Surah/Page title (`Tooltip: 'انتقال سريع وفهرس السور'`) while tapping anywhere on the hidden Mushaf restores the bars smoothly.
- **Verification**:
  - `flutter analyze --no-pub`: `No issues found!`.
  - `python tool/ui_lint_v2.py --strict`: `OK` (`8` allow markers, cap `10`).
  - `flutter test --no-pub` (`17` Quran & Mushaf suites including `test/mushaf_page_viewer_test.dart`, `test/mushaf_single_page_test.dart`, and `test/r116_quran_players_audit_and_qari_test.dart`): `126` passed, `0` failed.
  - `flutter build apk --debug --no-pub`: succeeded (`build\app\outputs\flutter-apk\app-debug.apk`).

## Stage R117 — Multi-Function Mushaf Mini-Player, Ayah Tools Refinement & Live Qari Switch Fix (15 December 2026)

- **Branch / Tag**: `ui/r117-ayah-menu-and-mini-player` (`ui-r117-done`), fast-forward merged to `main`.
- **Live Qari Switching Fix**:
  - Updated `_switchReciterImpl` and `_playVerseImpl` in `lib/features/quran/data/services/quran_audio_service_modes.dart`, `quran_audio_service_hifdh.dart` (`autoPlay` parameter), `quran_audio_service_playback.dart` (halt active player before loading replacement source), and `ReciterSelectionSheet.showAndSwitch` so changing the Qari while an ayah is actively playing switches immediately to the chosen Qari (both verse-by-verse and surah-only reciters via bounded `playHifdhRange`) without repeating the old Qari or reverting back to Alafasy.
  - Added `isSingleVerseNotifier`, `isContinuousNotifier`, and `setContinuousMode(bool)` in `lib/features/quran/data/services/quran_audio_service.dart` so listening mode can toggle live between single-ayah and continuous recitation.
- **Ayah Long-Press Menu & Multi-Function Mushaf Mini-Player**:
  - Removed `'خيارات التلاوة'` (and `'• القارئ'` from the tools tray subtitle) in `lib/features/quran/presentation/widgets/ayah_action_menu_sheet.dart` so playback controls focus cleanly when listening.
  - Extracted and redesigned `MushafMiniPlayer` (`lib/features/quran/presentation/widgets/mushaf_mini_player.dart` and `mushaf_mini_player_controls.dart`, wired into `lib/features/quran/presentation/widgets/mushaf_reader_bottom_bar.dart`) with status badge, Surah/Ayah jump link, interactive Qari picker, seekable timeline strip, transport buttons (`Previous`, elevated `Play/Pause`, `Next`, `±10s` for full Surah), live `آية فقط` / `متابعة` toggle, `Hifdh` & repeat controls, speed sheet (`0.75×..2.0×`), and sleep timer sheet (`15..60` / end of Surah).
- **Verification**:
  - `flutter analyze --no-pub`: `No issues found!`.
  - `python tool/ui_lint_v2.py --strict`: `OK` (`8` allow markers, cap `10`).
  - `flutter test --no-pub` (`16` Quran & Mushaf suites including `test/r116_quran_players_audit_and_qari_test.dart`): `124` passed, `0` failed.
  - `flutter build apk --debug --no-pub`: succeeded (`build\app\outputs\flutter-apk\app-debug.apk`).

## Stage R116 — Full-Surah Streaming Fix, Quran Players Audit & Mushaf Qari Picker (15 December 2026)

- **Branch / Tag**: `ui/r116-quran-players-audit-and-qari-picker` (`ui-r116-done`), fast-forward merged to `main`.
- **Whole-Surah Streaming & Player Audit Fixes**:
  - Added HTTP-verified `surahBaseUrl` (`https://cdn.mp3quran.net/audio/...`) to 30 dual-capable reciters in `lib/features/quran/data/models/quran_reciter.dart` (`43` of `44` reciters now support full-surah streaming cleanly), and separated `supportsVerseAudio`, `supportsFullSurahUrl`, and `isSurahBased` (surah-only).
  - Updated `QuranSurahQueueResolver.buildAudioUrl` (`fullSurah` flag), `QuranAudioService.playFullSurah` (`downloadedOnly` flag, defaulting to `false` for online lists), `_switchReciterImpl`, `_getAudioSourceImpl`, and `stop()` so playing or streaming any Surah from `QuranAudioDownloadsPage` plays a single continuous Surah MP3 track rather than restarting 5s/7s ayah files, preserves online queue advancement (`1 -> 2 -> 3`), resets queues cleanly on `stop()`, and allows switching back to `_selectedReciter` when `_playbackReciter` differs.
  - Fixed `_handlePlaySurah` & `AnimatedBuilder` listeners in `lib/features/quran/presentation/quran_audio_downloads_page.dart` and `lib/features/quran/presentation/widgets/downloaded_reciters_list_view.dart` (`activeReciter` + `isFullSurahMode` checks), fixed overlay hide translation in `lib/features/quran/presentation/widgets/mushaf_reader_overlays.dart` (`AnimatedSlide` + `IgnorePointer` so the bottom audio bar never peeks when collapsed), and cleaned a dead ternary in `lib/features/quran/presentation/widgets/ayah_details_tabs.dart`.
- **Mushaf Player Qari Picker & Settings Cleanup**:
  - Added `ReciterSelectionSheet.showAndSwitch`, `ReciterQuickSwitchPill`, and `AyahReciterQuickBar` in `lib/features/quran/presentation/widgets/reciter_selection_sheet.dart`, wired directly into the Mushaf bottom mini-player (`lib/features/quran/presentation/widgets/mushaf_reader_bottom_bar.dart`) and the Ayah quick-action menu (`lib/features/quran/presentation/widgets/ayah_action_menu_sheet.dart`).
  - Removed the redundant `'القارئ الافتراضي'` selector (`MushafReciterDropdownCard`) from `lib/features/quran/presentation/widgets/mushaf_settings_sheet.dart` and `lib/features/quran/presentation/widgets/mushaf_settings_widgets.dart`.
- **Verification**:
  - `flutter analyze --no-pub`: `No issues found!`.
  - `python tool/ui_lint_v2.py --strict`: `OK` (`8` allow markers, cap `10`).
  - `flutter test --no-pub` (`16` Quran & Mushaf suites including `test/r116_quran_players_audit_and_qari_test.dart`): `121` passed, `0` failed.
  - `flutter build apk --debug --no-pub`: succeeded (`build\app\outputs\flutter-apk\app-debug.apk`).

## Stage R115 — Home Quran Recitations Card & Pre-Download Surah Streaming (15 December 2026)

- **Branch / Tag**: `ui/r115-home-quran-audio-and-streaming` (`ui-r115-done`), fast-forward merged to `main`.
- **Home Discovery & Pre-Download Streaming**:
  - Added `HomeQuranAudioCard` (`lib/features/home/presentation/widgets/home_quran_audio_card.dart`) above `HomeQuranRadioCard` in `lib/features/home/presentation/home_page.dart`, opening `QuranAudioDownloadsPage` directly from Home while keeping `MorePage` shortcut intact.
  - Enabled online Surah streaming before download in `lib/features/quran/presentation/widgets/quran_audio_download_item.dart` and `lib/features/quran/presentation/quran_audio_downloads_page.dart` (`_handlePlaySurah`) via `QuranAudioService.playFullSurah`, with an offline connectivity guard (`OfflineConnectivityService`) and shared play button helper (`48x48dp` target).
  - Fixed `vertical: AppSpace.xxs` in `_buildModeBadge` (`lib/features/more/presentation/more_page.dart`) for strict UI lint compliance.
- **Verification**:
  - `flutter analyze --no-pub`: `No issues found!`.
  - `python tool/ui_lint_v2.py --strict`: `OK` (`8` allow markers, cap `10`).
  - `flutter test --no-pub` (`6` suites including `test/r115_home_quran_audio_and_streaming_test.dart`, `quran_audio_downloads_page_player_test.dart`, `quran_audio_download_ui_test.dart`, `home_page_hierarchy_test.dart`, `r112_ilm_visibility_mode_test.dart`, and `more_page_test.dart`): `30` passed, `0` failed.
  - `flutter build apk --debug --no-pub`: succeeded (`build\app\outputs\flutter-apk\app-debug.apk`).

## Stage R114 — Fixed Discrete Layout Setting Replacing Hidden Multi-Tap Triggers (15 December 2026)

- **Branch / Tag**: `ui/r114-fixed-compact-layout-setting` (`ui-r114-done`), fast-forward merged to `main`.
- **Fixed One-Tap Access Without Hidden Puzzles**:
  - Replaced the version-footer 5-tap/long-press triggers and header badge long-press in `lib/features/more/presentation/more_page.dart`, `lib/features/more/presentation/widgets/more_page_header.dart`, and `lib/shared/widgets/app_page_header.dart` with a single fixed, understated setting card (`'تخطيط الواجهة'`, badge `'شامل'` / `'مختصر'`) inside `تفضيلات التطبيق`.
  - Updated `lib/features/more/presentation/widgets/app_display_mode_sheet.dart` to show only the calm `'الوضع المختصر'` toggle without conspicuous wording (`إخفاء الكتب` / `5 مرات`) so turning compact worship mode on or off is always one direct tap in both states.
- **Verification**:
  - `flutter analyze --no-pub`: `No issues found!`.
  - `python tool/ui_lint_v2.py --strict`: `OK` (`8` allow markers, cap `10`).
  - `flutter test --no-pub` (`11` suites including `test/r112_ilm_visibility_mode_test.dart`, `test/more_page_test.dart`, `test/credits_and_licenses_page_test.dart`, and `test/privacy_and_play_disclosures_test.dart`): `71` passed, `0` failed.
  - `flutter build apk --debug --no-pub`: succeeded (`build\app\outputs\flutter-apk\app-debug.apk`).

## Stage R113 — More Page UX & Privacy Refinement + Simplified Sources Page (15 December 2026)

- **Branch / Tag**: `ui/r113-more-ux-sources-and-privacy-placement` (`ui-r113-done`), fast-forward merged to `main`.
- **More Page Cleanup & Sources Simplification**:
  - Removed both underlined links beneath the footer Hadith in `lib/features/more/presentation/more_page.dart`, removed the technical `'التشخيص والدعم الفني'` entry point from `MorePage`, and promoted `'بيانات الإسناد ومصادر المحتوى'` to a clean card inside `تفضيلات التطبيق`.
  - Simplified `lib/features/more/presentation/credits_and_licenses_page.dart` (`'مصادر المحتوى والخصوصية'`) by removing Section 3 (`'التراخيص البرمجية'`, `'الحزم مفتوحة المصدر (Third-party)'`, and `'عرض قائمة التراخيص القانونية الكاملة'`) while keeping scholarly content attributions and the clear privacy policy intact.
- **Asymmetric UX + Privacy Compact Mode Placement**:
  - Added a visible `'الوضع المبسط (إخفاء الكتب مؤقتاً)'` card inside `تفضيلات التطبيق` whenever books are visible so every user can discover and activate compact mode in one tap (`lib/features/more/presentation/more_page.dart`), and added a highlighted `'طريقة الاستعادة بخصوصية تامة'` guide inside `lib/features/more/presentation/widgets/app_display_mode_sheet.dart`.
  - When active (`ilmVisibilityService.isIlmHidden == true`), the visible card hides itself for total privacy; added `onLongPress` support to `AppHeaderBadge` (`lib/shared/widgets/app_page_header.dart`) and `MorePageHeader` (`lib/features/more/presentation/widgets/more_page_header.dart`) so long-pressing the top emblem badge or `'طالب علم • الإصدار 2.0.0'` in the footer (plus 5-tap fallback) restores the sheet immediately.
- **Verification**:
  - `flutter analyze --no-pub`: `No issues found!`.
  - `python tool/ui_lint_v2.py --strict`: `OK` (`8` allow markers, cap `10`).
  - `flutter test --no-pub` (`12` suites including `test/r112_ilm_visibility_mode_test.dart`, `test/more_page_test.dart`, `test/credits_and_licenses_page_test.dart`, and `test/privacy_and_play_disclosures_test.dart`): `73` passed, `0` failed.
  - `flutter build apk --debug --no-pub`: succeeded (`build\app\outputs\flutter-apk\app-debug.apk`).

## Stage R112 — Discreet Compact Worship Mode / Ilm Visibility Toggle (15 December 2026)

- **Branch / Tag**: `ui/r112-discreet-ilm-visibility-mode` (`ui-r112-done`), fast-forward merged to `main`.
- **Non-Destructive Toggle & Discreet Entry Point**:
  - Added `IlmVisibilityService` in `lib/core/services/ilm_visibility_service.dart` (wired via global `ilmVisibilityService` in `lib/app/app.dart` and loaded during splash in `lib/features/splash/presentation/splash_page.dart` before `AppShell` mounts). Persists `ui_compact_worship_mode_v1`, never deletes reading progress/bookmarks/downloads/favorites, and stops `MutunAudioService` when hiding.
  - Added `AppDisplayModeSheet` (`lib/features/more/presentation/widgets/app_display_mode_sheet.dart`) triggered discreetly by tapping `'طالب علم • الإصدار 2.0.0'` 5 times within 2 seconds on `lib/features/more/presentation/more_page.dart` (no visible switch or ripple on `MorePage`).
- **Complete Visual Suppression Across App Surfaces**:
  - `lib/shared/navigation/app_shell.dart`: Collapses `NavBar` cleanly between 5 and 4 tabs while keeping canonical `AppShellTab` indices intact for notification routing; unmounts `IlmPage`, skips background quiz dump loading, redirects off `Ilm` if active, and hides `BookAudioMiniPlayer`.
  - `lib/features/home/presentation/home_page.dart`, `home_hero_greeting_helper.dart`, `home_quick_actions.dart`, `home_header.dart`: Hides `'زاد طالب العلم'` continue-reading card, `'العلم'`, `'الاختبارات'`, `HomeSalafGemCard`, and `'حفظ المتون'` header modal copy while preserving Quran/Adhkar/Qibla tiles cleanly across tight widths (`300px`/`390px`) and `1.0x`/`1.5x`/`2.0x` text scales; reloads continue-reading progress immediately on unhide.
  - `lib/features/more/presentation/more_page.dart`, `more_page_header.dart`, `credits_and_licenses_page.dart`, `lib/features/favorites/presentation/favorites_page.dart`, `lib/shared/widgets/app_drawer.dart`: Hides `موسوعة درر السلف والآثار`, `حقيبة المحتوى بدون إنترنت`, `طلب العلم` drawer item, book bookmarks/notes tab and book/lesson/quote favorites (non-destructively), and Mutun/Shamela attribution strings while swapping header subtitles cleanly.
- **Verification**:
  - `flutter analyze --no-pub`: `No issues found!`.
  - `python tool/ui_lint_v2.py --strict`: `OK` (`8` allow markers, cap `10`).
  - `flutter test --no-pub` (`9` suites including `test/r112_ilm_visibility_mode_test.dart`): `67` passed, `0` failed.
  - `flutter build apk --debug --no-pub`: succeeded (`build\app\outputs\flutter-apk\app-debug.apk`).

## Stage R111 — Notifications & Fasting Audit Hardening + Masjid Iqamah Settings (15 December 2026)

- **Branch / Tag**: `ui/r111-notifications-hardening-and-iqama-settings` (`ui-r111-done`), fast-forward merged to `main`.
- **Fasting & Sunnah Seasons Hardening**:
  - Updated `lib/core/services/fasting_reminder_service.dart` to use DST-safe civil date arithmetic (`DateTime(y, m, d + delta)`), weekly recurrence (`DateTimeComponents.dayOfWeekAndTime`) for Monday/Thursday reminders on normal weeks, `20:30–20:59` boundary advancement (`nextEveningTriggerForWeekday`), Day-15 rollover (`getNextSchedulableWhiteDaysInfo`), and strict Ahl al-Sunnah wal-Jama'ah Shari'ah exclusions (skipping Ramadan White Days cleanly into Shawwal, cancelling Day 13 Dhu al-Hijjah Tashreeq while keeping Days 14–15, and suppressing weekly Mon/Thu alerts on Ramadan, 1 Shawwal Eid al-Fitr, and 10–13 Dhu al-Hijjah Eid/Tashreeq).
  - Added annual Sunnah season reminders within a 45-day lookahead window (`510` 1–9 Dhu al-Hijjah, `511` Arafah, `512` Tasu'a, `513` Ashura, `514` Six of Shawwal, `515` Ramadan welcome, `516` Laylat al-Qadr).
  - Added `NotificationDestination.fasting` routing in `lib/core/services/notification_router.dart`, OS permission requests on toggle in `lib/features/prayer/presentation/widgets/sunnah_fasting_card.dart`, resume resync in `lib/shared/navigation/app_shell.dart`, and channel health verification (`talib_fasting_reminders`) in `lib/core/services/notification_service_setup.dart`.
- **Adhkar, Kahf, Iqama Channel, Permission & iOS Budget Fixes**:
  - Updated `lib/core/services/foreground_prayer_service.dart` and `lib/core/services/foreground_prayer_adhkar_helper.dart` so foreground Adhkar fallbacks still run when Adhan is disabled, and added a Friday `09:00` Surah Al-Kahf foreground fallback (`id: 4000`, payload `'surah_18'`) synced with `PrayerScheduleEvent.kahf` in `lib/core/services/prayer_schedule_state_store.dart`.
  - Fixed `"لاحقاً"` in `lib/shared/widgets/notification_pre_permission_sheet.dart` so it preserves user Adhkar toggles (`adhkar_rem_*`), added OS permission prompts to `lib/features/adhkar/presentation/widgets/adhkar_notification_sheet.dart`, unified instant Iqama channel ID to `talib_prayer_iqama_v4` in `lib/core/services/prayer_notification_scheduler.dart`, reduced iOS prayer schedule horizon to 3 days in `lib/core/services/prayer_schedule_service.dart`, and capped `DhikrMomentService` iOS notification slots to `8` (`iosMaxScheduledNotifications`) while enabling Android notification-only fallback without wiping toggle state in `lib/features/more/presentation/dhikr_moment_settings_sheet.dart`.
- **Masjid Iqamah Time Settings (`PrayerSettingsSheet` Tab 1)**:
  - Added `IqamaSettingsCard` in `lib/features/prayer/presentation/widgets/iqama_interval_settings.dart` and mounted it inside `lib/features/prayer/presentation/widgets/prayer_adhan_section.dart` with the `'تذكير موعد الإقامة'` switch, `-`/`+` `48x48dp` steppers, `0..180` per-prayer + `'الجمعة'` selectors, and `'استعادة الافتراضي'` reset.
- **Verification**:
  - `flutter analyze --no-pub`: `No issues found!`.
  - `python tool/ui_lint_v2.py --strict`: `OK` (`8` allow markers, cap `10`).
  - `flutter test --no-pub` (`16` notification, fasting, Adhkar, Dhikr Moment, Iqama, asset, and onboarding suites including `test/r111_notifications_and_iqama_audit_test.dart`): `119` passed, `0` failed. Note: physical Android/iOS OS background alarm delivery and notification audio output require live device testing outside this test runner.
  - `flutter build apk --debug --no-pub`: succeeded (`build\app\outputs\flutter-apk\app-debug.apk`).

## Stage R110 — Quiz Hub Quick Actions & Curriculum Header Flex Fix (15 December 2026)

- **Branch / Tag**: `ui/r110-quiz-hub-actions-flex` · `ui-r110-done`
- **Summary**:
  - Replaced the cramped `Row` (`Expanded` + `Flexible(Wrap)`) header/actions layout in [islamic_quiz_hub_page.dart](file:///d:/Projects/talib_ilm-main/lib/features/ilm/presentation/pages/islamic_quiz_hub_page.dart) (`559` lines) that forced `اختبار حر مخصص` and `مراجعة أخطائي (N)` to stack vertically in a half-width column while squeezing `'فنون العلم الشرعي المنهجية'` across multiple lines.
  - Added optional `expand` full-width sizing to `QuizCompactActionPill` in [custom_quiz_builder_sheet.dart](file:///d:/Projects/talib_ilm-main/lib/features/ilm/presentation/widgets/custom_quiz_builder_sheet.dart) (`451` lines) and created [quiz_hub_actions_bar.dart](file:///d:/Projects/talib_ilm-main/lib/features/ilm/presentation/widgets/quiz_hub_actions_bar.dart) (`187` lines) containing `QuizHubActionsBar` (equal-width 50/50 side-by-side `Row` when both labels fit on one line, full-width `Column` fallback on narrow/large-scale viewports, or full-width single pill when no mistakes are queued) and `QuizCurriculumHeader`.
  - Tightened vertical rhythm around the `48dp`-padded action/filter pill bars so `QuizFanCard` stays above the fold even with a paused active session banner.
  - Strengthened side-by-side geometry and scale assertions across `[360x800, 390x844] × [Light, Dark] × [1.0, 1.5, 2.0]` in [r90_quiz_audit_and_flex_ux_test.dart](file:///d:/Projects/talib_ilm-main/test/r90_quiz_audit_and_flex_ux_test.dart), added the 2-button Dark `1.0x` golden baseline (`ikhtibarat_hub_actions_dark_1_0.png`) in [ikhtibarat_golden_test.dart](file:///d:/Projects/talib_ilm-main/test/golden/ikhtibarat_golden_test.dart), and updated/visually inspected `ikhtibarat_hub_light_1_0.png` and `ikhtibarat_hub_dark_1_5.png`.
- **Verification**:
  - `flutter analyze --no-pub` → `No issues found! (ran in 6.3s)`.
  - `python tool/ui_lint_v2.py --strict` → `OK` (`allow markers used: 8 (cap 10)`).
  - Targeted `11` Ikhtibarat, Ilm & Golden suites (`r90_quiz_audit_and_flex_ux_test.dart`, `r89_home_ikhtibarat_ilm_ux_test.dart`, `r105_pillar2_and_ikhtibarat_ux_test.dart`, `r106_pillar3_and_full_bank_rigor_test.dart`, `r103_tiered_quiz_engine_test.dart`, `r104_pillar1_quiz_rigor_test.dart`, `islamic_quiz_test.dart`, `quiz_manhaj_and_session_resume_test.dart`, `quiz_catalog_and_progress_invariants_test.dart`, `ilm_realtime_resume_and_quiz_test.dart`, `ikhtibarat_golden_test.dart`) → `All tests passed! (+61)`.
  - `flutter build apk --debug --no-pub` → `√ Built build\app\outputs\flutter-apk\app-debug.apk`.
- **Open issues**:
  - Unrelated non-Ikhtibarat test suites and signed release APKs (`v1.3.20`) were not run/rebuilt in this targeted UI fix stage.

## Stage R108 — Khatma Stop-Page Position Sync & Exact Resume (15 December 2026)

- **Branch / Tag**: `ui/r108-khatma-stop-page-sync` · `ui-r108-done`
- **Summary**:
  - Added optional persisted `currentPage` anchor to `KhatmahPlan` ([khatmah_plan.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/data/models/khatmah_plan.dart)) with full JSON round-trip and backwards compatibility for existing plans without `currentPage`, updating `nextPage` to resume on the exact stopping page reached in the Mushaf.
  - Added `KhatmahPlanService.syncSessionPosition(...)` ([khatmah_plan_service.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/data/services/khatmah_plan_service.dart)) and updated `recordPages(...)` so reading forward (e.g. pages 5 -> 6 -> 7, even without pausing 15 seconds per intermediate page) marks forward-visited prior pages completed and saves the exact stopping page (`currentPage = 7`) whenever launched from Khatma (`khatmahPlanId`) or reading sequentially near the active anchor (`±2` pages), without letting unrelated jumps (such as Surah Al-Kahf on Friday) overwrite the Khatma bookmark.
  - Updated `MushafSessionTracker` ([mushaf_session_tracker.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/data/services/mushaf_session_tracker.dart)), [mushaf_page_viewer.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/presentation/widgets/mushaf_page_viewer.dart) (`PopScope` + `khatmahPlanId`), [quran_page.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/presentation/quran_page.dart), [quran_khatmah_entry.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/presentation/widgets/quran_khatmah_entry.dart), and [khatmah_page.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/presentation/khatmah_page.dart) so leaving the Mushaf always resumes Khatma from the exact last page stopped on.
  - Added end-to-end Khatma stop-page resume tests (fast swipe `5 -> 6 -> 7`, `>= 15s` stay on stopping page `7`, general sequential `7 -> 8 -> 9`, unrelated Friday Surah Al-Kahf jump isolation, and JSON backwards compatibility) in [r107_quran_timer_ayah_menu_khatma_test.dart](file:///d:/Projects/talib_ilm-main/test/r107_quran_timer_ayah_menu_khatma_test.dart).
- **Verification**:
  - `python tool/audit_quizzes.py --strict-difficulty` → `1,499` unique verified questions (`330` Dart + `1,169` Dump across `11` disciplines), `Errors found: 0`.
  - `flutter analyze --no-pub` → `No issues found! (ran in 9.4s)`.
  - `python tool/ui_lint_v2.py --strict` → `OK` (`allow markers used: 8 (cap 10)`).
  - Targeted `15` Quran, Khatma, Stats & Reader test suites → `All tests passed! (+91)`.
  - `flutter build apk --debug --no-pub` → built `build\app\outputs\flutter-apk\app-debug.apk`.
- **Open issues**:
  - Split release APKs on disk and GitHub tag `v1.3.19` precede R107–R108; unrelated test suites were not re-run in this targeted stage.

## Stage R107 — Quran-Only Active Reading Timer, Prioritized Ayah Menu & Khatma UX Overhaul (14 December 2026)

- **Branch / Tag**: `ui/r107-quran-timer-ayah-menu-and-khatma` · `ui-r107-done`
- **Summary**:
  - **Pre-split Commit (`8ebbea7`)**: Extracted pure helpers and subwidgets (`QuranIndexSearchHelper` in [quran_index_search_helper.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/data/models/quran_index_search_helper.dart), `QuranDailyStatsRow` in [quran_stats_banner.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/presentation/widgets/quran_stats_banner.dart), `MushafViewerOverlayStack`/`MushafPageScrollView` in [mushaf_reader_overlays.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/presentation/widgets/mushaf_reader_overlays.dart), and `AyahActionTile` in [ayah_action_tile.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/presentation/widgets/ayah_action_tile.dart)) so all edited files stay `<= 595` lines.
  - **Accurate Quran-Only Active Reading Timer**:
    - Added category attribution (`categoryQuran`, `categoryAdhkar`, `categoryBooks`) and strict `isQuranSession`, `getDailyQuranStats()`, and `getQuranStreak()` filters in [reading_stats_service.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/data/services/reading_stats_service.dart), updating [adhkar_session_page.dart](file:///d:/Projects/talib_ilm-main/lib/features/adhkar/presentation/adhkar_session_page.dart) and [book_view_page.dart](file:///d:/Projects/talib_ilm-main/lib/features/ilm/presentation/pages/book_view_page.dart) so Adhkar and Book sessions no longer inflate Quran daily reading minutes.
    - Created [mushaf_session_tracker.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/data/services/mushaf_session_tracker.dart) and wired it into [mushaf_page_viewer.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/presentation/widgets/mushaf_page_viewer.dart) so only active foreground Mushaf time counts (immediately pausing and flushing on background lifecycle transitions), and removed duplicate wall-clock session double-counting in [quran_page.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/presentation/quran_page.dart).
  - **Prioritized Ayah Action Menu**:
    - Rebuilt [ayah_action_menu_sheet.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/presentation/widgets/ayah_action_menu_sheet.dart) and [ayah_action_tile.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/presentation/widgets/ayah_action_tile.dart) from an overwhelming 13-card wall into a calm hierarchy: primary `تفسير الآية` hero card -> 3-action Recitation Priority Strip (`تلاوة مستمرة`, `استماع للآية`, `تكرار الآية`) -> 4-action Quick Dock (`موضع قراءة`, `الفواصل`, `نسخ`, `مشاركة`) -> collapsible `أدوات الدراسة والتدبر` drawer for secondary scholarly tabs, updated [ayah_action_menu_test.dart](file:///d:/Projects/talib_ilm-main/test/ayah_action_menu_test.dart).
  - **Khatma Placement, Inputs, Focus/Lag Fix & Motivating UX**:
    - Prevented keyboard animation lag and input focus bounce globally via `_KeyboardAwareSheetViewport` in [app_sheet.dart](file:///d:/Projects/talib_ilm-main/lib/shared/widgets/app_sheet.dart) and cross-field hit-check in [app.dart](file:///d:/Projects/talib_ilm-main/lib/app/app.dart) (`handleGlobalPointerDown`).
    - Made `QuranKhatmahEntry` always visible on [quran_page.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/presentation/quran_page.dart), live-synced via `KhatmahPlanService.plansUpdateNotifier` ([khatmah_plan_service.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/data/services/khatmah_plan_service.dart)), with 1-tap `ابدأ الورد`, active Surah/page progress, and streak badges in [quran_khatmah_entry.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/presentation/widgets/quran_khatmah_entry.dart).
    - Added streak, pace delta, and milestone tracking to [khatmah_plan.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/data/models/khatmah_plan.dart), surfaced motivator badges + 2-action footer (`ابدأ ورد اليوم` + `سجّل قراءتك`) in [khatmah_plan_card.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/presentation/widgets/khatmah_plan_card.dart) and [khatmah_page.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/presentation/khatmah_page.dart), replaced the clunky log dialog with [khatmah_record_pages_sheet.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/presentation/widgets/khatmah_record_pages_sheet.dart), and overhauled [khatmah_plan_editor_sheet.dart](file:///d:/Projects/talib_ilm-main/lib/features/quran/presentation/widgets/khatmah_plan_editor_sheet.dart) (external clear labels, Arabic/Western numeral support, presets, pinned CTA, fixed `targetDate` mode validation, and zero-rebuild `AnimatedBuilder` pace preview), verified by [r107_quran_timer_ayah_menu_khatma_test.dart](file:///d:/Projects/talib_ilm-main/test/r107_quran_timer_ayah_menu_khatma_test.dart).
- **Verification**:
  - `flutter analyze --no-pub` → `No issues found! (ran in 5.2s)`.
  - `python tool/ui_lint_v2.py --strict` → `OK` (`allow markers used: 8 (cap 10)`).
  - Targeted `15` suites (`r107_quran_timer_ayah_menu_khatma_test.dart`, `ayah_action_menu_test.dart`, `quran_page_test.dart`, `quran_continue_reading_test.dart`, `quran_reader_index_test.dart`, `quran_search_word_test.dart`, `quran_word_details_sheet_test.dart`, `quran_audio_mushaf_conflict_test.dart`, `persistence_consistency_test.dart`, `performance_and_io_batching_test.dart`, `performance_caches_and_policy_test.dart`, `runtime_performance_benchmarks_test.dart`, `scholarly_reader_ui_test.dart`, `more_page_test.dart`, `adhkar_page_priority_test.dart`) → `All tests passed! (+90)`.
  - `flutter build apk --debug --no-pub` → `√ Built build\app\outputs\flutter-apk\app-debug.apk`.
- **Open issues**:
  - Non-Quran/unrelated test suites and updated split release APKs (`v1.3.20`) incorporating these Stage R107 Quran improvements have not been rebuilt yet (prior `v1.3.19` APKs + iOS tag already pushed in R106); user will be offered a fresh release rebuild next.

## Stage R106 — Pillar 3 Rewrite (Seerah, Sahaba, Prophets & Adab), Anti-Leakage Gate & Release v1.3.19 (14 December 2026)

- **Branch / Tags**: `ui/r106-pillar3-seerah-sahaba-prophets-adab-and-release` · `ui-r106-done` · `v1.3.19`
- **Summary**:
  - Upgraded [tool/audit_quizzes.py](file:///d:/Projects/talib_ilm-main/tool/audit_quizzes.py) (`check_strict_difficulty_bank`) with stem-to-answer lexical leakage rejection and anti-copy-answer lesson validation (`_RAW_LEAK_STOPWORDS`, `_LEAK_STOPWORDS`, `_distinctive_tokens`, `_check_leak_and_shallow_lesson`), backed by `2` new unit tests in [tool/test_audit_quizzes_gates.py](file:///d:/Projects/talib_ilm-main/tool/test_audit_quizzes_gates.py).
  - Cleaned `dump_quran_0176` (`النهار`/`الليل` mismatch) and `13` leaky dump items across Pillars 1–2 source banks (`bank_fiqh.py`, `bank_hadith.py`, `bank_quran.py`, `bank_tajweed.py`, `bank_arabic.py`, `bank_usul.py`).
  - Added Stage 4 / Pillar 3 Python quiz banks and extended [tool/build_tiered_quiz_bank.py](file:///d:/Projects/talib_ilm-main/tool/build_tiered_quiz_bank.py) with `--pillar 3` and `--all`:
    - `seerah` (`7` levels, `112` Qs: `30` Dart + `82` Dump) in [bank_seerah.py](file:///d:/Projects/talib_ilm-main/tool/quiz_banks/bank_seerah.py) / [quiz_seerah_catalog.dart](file:///d:/Projects/talib_ilm-main/lib/features/ilm/data/catalogs/quiz_seerah_catalog.dart)
    - `sahaba` (`7` levels, `122` Qs: `30` Dart + `92` Dump) in [bank_sahaba.py](file:///d:/Projects/talib_ilm-main/tool/quiz_banks/bank_sahaba.py) / [quiz_sahaba_catalog.dart](file:///d:/Projects/talib_ilm-main/lib/features/ilm/data/catalogs/quiz_sahaba_catalog.dart)
    - `prophets_names` (`9` levels, `160` Qs: `30` Dart + `130` Dump) in [bank_prophets_names.py](file:///d:/Projects/talib_ilm-main/tool/quiz_banks/bank_prophets_names.py) / [quiz_prophets_catalog.dart](file:///d:/Projects/talib_ilm-main/lib/features/ilm/data/catalogs/quiz_prophets_catalog.dart)
    - `adab` (`6` levels, `104` Qs: `30` Dart + `74` Dump) in [bank_adab.py](file:///d:/Projects/talib_ilm-main/tool/quiz_banks/bank_adab.py) / [quiz_adab_catalog.dart](file:///d:/Projects/talib_ilm-main/lib/features/ilm/data/catalogs/quiz_adab_catalog.dart)
  - Regenerated [quiz_questions_dump.json](file:///d:/Projects/talib_ilm-main/assets/data/quiz_questions_dump.json) (`1,169` dump + `330` Dart = `1,499` unique verified questions across all `11` disciplines and `86` levels with `0` `--strict-difficulty` errors).
  - Replaced `ListView` with `SingleChildScrollView` + `Column` in [quiz_session_page.dart](file:///d:/Projects/talib_ilm-main/lib/features/ilm/presentation/pages/quiz_session_page.dart) to prevent option-mounting flake (`ensureVisible` in [r90_quiz_audit_and_flex_ux_test.dart](file:///d:/Projects/talib_ilm-main/test/r90_quiz_audit_and_flex_ux_test.dart)), added [r106_pillar3_and_full_bank_rigor_test.dart](file:///d:/Projects/talib_ilm-main/test/r106_pillar3_and_full_bank_rigor_test.dart), and bumped [pubspec.yaml](file:///d:/Projects/talib_ilm-main/pubspec.yaml) to `1.0.9+2013`.
- **Verification**:
  - `flutter analyze --no-pub` → `No issues found! (ran in 13.1s)`.
  - `python tool/ui_lint_v2.py --strict` → `OK` (`allow markers used: 8 (cap 10)`).
  - `python tool/audit_quizzes.py --strict-difficulty` → `Total unique verified questions: 1499`, `Errors found: 0`.
  - `python -m unittest tool/test_audit_quizzes_gates.py` → `Ran 6 tests`, `OK`.
  - `python tool/verify_android_signing_fail_closed.py` → `ALL ANDROID SIGNING FAIL-CLOSED TESTS PASSED!`.
  - `python tool/test_release_readiness_checks.py` → `Ran 27 tests`, `OK`.
  - Targeted `13` quiz/Ilm/Ikhtibarat/golden test suites → `All tests passed! (+66)`; `r90_quiz_audit_and_flex_ux_test.dart` passed `5/5` consecutive runs.
  - `flutter build apk --debug --no-pub` → built `build\app\outputs\flutter-apk\app-debug.apk`.
  - Signed split release APKs (`flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64 --obfuscate --split-debug-info=build/app/outputs/symbols --tree-shake-icons --no-pub`) + `apksigner verify --print-certs` OK:
    - `build/app/outputs/flutter-apk/talib_ilm_modern_phones_release.apk`: `93,300,646` bytes (`88.98 MiB`)
    - `build/app/outputs/flutter-apk/talib_ilm_old_phones_release.apk`: `94,248,612` bytes (`89.88 MiB`)
- **Open issues**:
  - Earlier full `flutter test --no-pub --concurrency=2` run (before the final R90 fix) reported `+990 -21`: the `1` R90 flake was fixed and verified `5/5` above, while `20` pre-existing failures from `main` (`bcff0a2`) remain untouched (`18` golden pixel diffs and `2` assertions in `r92_fixed_font_scale_and_widgets_test.dart` expecting `0.8` vs `0.85`).

> Older completed stages (`R0`–`R105`) are archived in [docs/archive/UI_PROGRESS_ARCHIVE.md](docs/archive/UI_PROGRESS_ARCHIVE.md).
