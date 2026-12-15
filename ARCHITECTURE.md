# ARCHITECTURE.md — talib_ilm Codebase Map

Quick index to avoid unnecessary file searches. Read only the files in your active task scope.

## 1. App Entry, Theme & Policy (`lib/app/`)
- `lib/app/app.dart`: `TalibIlmApp`, global `themeService`, `rootNavigatorKey`, `resolveAppTextScaler` (clamped `0.85`), `handleGlobalPointerDown` (outside-tap unfocus preserving `SelectionArea` & cross-`TextField` focus).
- `lib/app/theme/app_palette.dart`: `AppPalette`, `AppTextTheme`, `AppSpace`, `AppRadius`, `AppIcon`, `AppMotion`, `AppSize`, `MushafColors`.
- `lib/app/theme/app_theme.dart`: `AppTheme.light()` / `AppTheme.dark()` + `ThemeData` component defaults.
- `lib/app/theme/app_policy.dart`: `AppPolicy` timeouts, polling intervals, retention limits (`maxStoredReadingSessions = 500`, `khatmahPageReadThreshold = 15s`).

## 2. Core Services & Utilities (`lib/core/`)
- **Prayer & Adhan (`lib/core/services/`)**: `prayer_time_service.dart`, `prayer_schedule_service.dart`, `adhan_service.dart`, `foreground_prayer_service.dart`, `notification_service.dart`, `notification_router.dart`, `flip_to_stop_service.dart` (Adhan-only flip-to-silence).
- **Audio & Moments**: `audio_coordinator.dart`, `dhikr_moment_service.dart`, `theme_service.dart`, `location_service.dart`.
- **Utilities (`lib/core/utils/`)**: `arabic_digits.dart` (`toWesternDigits`, `getArabicJuzName`, `getVocalizedSurahName`), `arabic_search_utils.dart`, `async_lock.dart`, `app_share.dart`.

## 3. Feature Modules (`lib/features/`)
- **`home/`**: Daily dashboard (`home_page.dart`, `home_continue_loader.dart`, `home_quick_actions.dart`, `home_header.dart`).
- **`prayer/`**: Prayer timetable, Qibla, Adhan settings (`prayer_adhan_section.dart`), Android/iOS Home Widgets (`widget_large.dart`, `prayer_widget_standard_view.dart`, `prayer_widget_tall_view.dart`, native Android/iOS widget code).
- **`quran/`**:
  - Hub & Search: `quran_page.dart`, `data/models/quran_index_search_helper.dart`, `presentation/widgets/quran_stats_banner.dart`.
  - Mushaf Reader: `mushaf_page_viewer.dart`, `mushaf_single_page.dart`, `mushaf_reader_overlays.dart`, `ayah_action_menu_sheet.dart`, `ayah_action_tile.dart`, `ayah_details_sheet.dart` (Tafsir, Words, Mutashabihat, Waqf, Audio, Tadabbur).
  - Khatma (`R107`–`R108`): `data/models/khatmah_plan.dart` (`currentPage` stop anchor, streak/pace/milestone), `data/services/khatmah_plan_service.dart` (`plansUpdateNotifier`, `syncSessionPosition`), `presentation/khatmah_page.dart`, `quran_khatmah_entry.dart`, `khatmah_plan_card.dart`, `khatmah_plan_editor_sheet.dart`, `khatmah_record_pages_sheet.dart`.
  - Stats: `reading_stats_service.dart` (`getDailyQuranStats()`, `getQuranStreak()` strictly filter Quran sessions), `mushaf_session_tracker.dart`.
- **`ilm/`**:
  - 3-Pillar Hub: `ilm_page.dart` (`المتون` · `المكتبة` · `الاختبارات`).
  - Library & Readers: `منهاج المسلم` (`assets/data/minhaj_al_muslim.json`, `bookId: 50001`), 256 remote Shamela books (`ShamelaService`, `shamela_html_parser.dart`, `shamela_reader_page.dart`), 15 local Mutun (`MutunCurriculumReaderView`).
  - Ikhtibarat (`11` disciplines, `86` levels, `1,499` Qs): `islamic_quiz_catalog.dart`, `quiz_manhaj_syllabus.dart`, `quiz_progress_service.dart`, `islamic_quiz_hub_page.dart`, `fan_quiz_levels_page.dart`, `quiz_session_page.dart`, `assets/data/quiz_questions_dump.json`.
- **`adhkar/`**: Categorized Adhkar (`adhkar_page.dart`, `adhkar_session_page.dart`, default scale `55%`, presets `60/80/100/130`).
- **`more/`, `hadith/`, `favorites/`, `library/`, `radio/`, `salaf_gems/`, `onboarding/`, `splash/`**: Settings, Hadith collections, Bookmarks, Audio radio, Onboarding, Splash.

## 4. Tools, Audits & Release Pipeline (`tool/`, `.github/workflows/`)
- `tool/ui_lint_v2.py --strict`: Token, RTL, accessibility, and allow-marker enforcement.
- `tool/audit_quizzes.py --strict-difficulty`: Verifies all 1,499 Ikhtibarat Qs (5-tier difficulty, Ahl al-Sunnah safety, balanced answers, anti-leakage).
- `tool/build_tiered_quiz_bank.py --all`: Rebuilds quiz catalogs & dump JSON from `tool/quiz_banks/`.
- `tool/audit_all_books.py --live`: Verifies bundled, Mutun, and remote Shamela books.
- `tool/verify_android_signing_fail_closed.py` & `tool/test_release_readiness_checks.py`: Android signing & release checks.
- **Release Builds**: Split APKs (`--split-per-abi --target-platform android-arm,android-arm64 --obfuscate --split-debug-info=build/app/outputs/symbols --tree-shake-icons`) -> `talib_ilm_modern_phones_release.apk` (`arm64-v8a`) & `talib_ilm_old_phones_release.apk` (`armeabi-v7a`). Pushing a `v*` tag triggers `.github/workflows/build_ios.yml` for the iOS `.ipa`.
