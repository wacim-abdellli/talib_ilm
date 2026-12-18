<div align="center">

  <a href="https://github.com/wacim-abdellli/talib_ilm">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="assets/branding/symbol_on_dark.png" />
      <source media="(prefers-color-scheme: light)" srcset="assets/branding/symbol_on_light.png" />
      <img src="assets/branding/ios_icon_1024.png" alt="طالب العلم | Talib Ilm" width="180" />
    </picture>
  </a>

  <h1>طالب العلم — Talib Ilm</h1>

  <p>
    <strong>منظومة علمية إسلامية متكاملة لطالب العلم الشرعي والمسلم المعاصر</strong><br />
    <em>An Offline-First, High-Contrast Arabic Islamic Knowledge Suite built with Flutter, SwiftUI WidgetKit &amp; Kotlin</em>
  </p>

  <p>
    <a href="https://github.com/wacim-abdellli/talib_ilm/actions/workflows/verify.yml">
      <img src="https://github.com/wacim-abdellli/talib_ilm/actions/workflows/verify.yml/badge.svg?branch=main" alt="Verify Release Readiness" />
    </a>
    <a href="https://github.com/wacim-abdellli/talib_ilm/actions/workflows/build_ios.yml">
      <img src="https://github.com/wacim-abdellli/talib_ilm/actions/workflows/build_ios.yml/badge.svg?branch=main" alt="Build iOS IPA" />
    </a>
    <a href="https://github.com/wacim-abdellli/talib_ilm/releases">
      <img src="https://img.shields.io/github/v/release/wacim-abdellli/talib_ilm?label=Release&color=B45309&style=flat" alt="Latest Release" />
    </a>
  </p>

  <p>
    <img src="https://img.shields.io/badge/Version-2.0.2%2B2022-8C580B?style=flat" alt="Version 2.0.2+2022" />
    <img src="https://img.shields.io/badge/Flutter-3.38.7%20(Stable)-02569B?logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Dart-%5E3.10.4-0175C2?logo=dart&logoColor=white" alt="Dart" />
    <img src="https://img.shields.io/badge/iOS-SwiftUI%20WidgetKit-F05138?logo=swift&logoColor=white" alt="SwiftUI WidgetKit" />
    <img src="https://img.shields.io/badge/Android-Kotlin%20RemoteViews-7F52FF?logo=kotlin&logoColor=white" alt="Kotlin" />
    <img src="https://img.shields.io/badge/RTL-Arabic--First%20WCAG%20AA-0F766E" alt="Arabic RTL WCAG AA" />
  </p>

  <p>
    <a href="#-وصف-التطبيق--description">الوصف (Description)</a> •
    <a href="#-صور-من-داخل-التطبيق--app-showcase">صور التطبيق</a> •
    <a href="#-القدرات-والميزات-الأساسية--core-capabilities">الميزات</a> •
    <a href="#-المعمارية-التقنية--architecture">المعمارية</a> •
    <a href="#-التحميل-والتثبيت--downloads--installation">التحميل والتثبيت (APK / IPA)</a> •
    <a href="#-بوابة-الجودة-وبناء-الإنتاج--ci-gates--development">بناء المطورين</a>
  </p>

</div>

---

## 📌 وصف التطبيق | Description

### العربية
**تطبيق «طالب العلم»** هو بيئة علمية وعبادية رقمية شاملة ومستقلة تعمل بمنهجية **العمل دون إنترنت أولاً (Offline-First)**، صُمّمت خصيصاً لطالب العلم الشرعي والقارئ المسلم باللغة العربية الكاملة (`RTL-First`). يجمع التطبيق بين التأصيل العلمي المنهجي — عبر سُلّم متون طالب العلم، والمكتبة الشاملة، وموسوعة **12,075+** درة من أقوال السلف وأئمة الإسلام، و**4,608+** أحاديث نبوية مخرّجة، وبنك **1,479** سؤالاً تأصيلياً — وبين مصحف المدينة النبوية المتكامل بالخط العثماني (QCF) وخطط الختمة المرنة، ومنظومة مواقيت الصلاة والأذان الدقيقة المزوّدة بودجات أصلية تفاعلية لنظامي **iOS (`WidgetKit`)** و**Android (`RemoteViews`)** في المظهرين الفاتح والداكن.

تم بناء الواجهة بالكامل فوق نظام التصميم التراثي الهادئ **«Calm Scholar»**، الذي يوازن بين وضوح النصوص وتباينها المعياري الصارم (`WCAG AA ≥ 4.5:1`)، وبين أداء **60 إطاراً في الثانية** في تصفح المصحف والتنقل والبحث الصوتي والنصي دون تعقيد أو إعلانات أو تشتيت.

### English
**Talib Ilm (طالب العلم)** is a production-grade, Arabic-first (`RTL`) Islamic scholarship and daily worship suite engineered with **Flutter**, native **SwiftUI (`WidgetKit`)**, and **Kotlin (`RemoteViews` & `WindowManager`)**. Built around an **Offline-First** architecture and the **Calm Scholar** design system, it unifies a 60fps 604-page Madinah Mushaf with resilient multi-Khatmah tracking (safe jump detection, history & undo), Hifdh repetition tooling, a tiered Islamic curriculum (11 disciplines with 1,479 sourced questions), 12,075+ attributed Salaf scholarly quotes, 4,608+ verified Hadiths, 159 live Quran radio streams, an astrolabe Qibla compass, autonomous native iOS & Android home screen prayer widgets (full Light & Dark mode parity), and a fully customizable, window-aware floating Dhikr overlay engine with zero persistent notification clutter.

> قال رسول الله ﷺ: **«مَنْ سَلَكَ طَرِيقًا يَلْتَمِسُ فِيهِ عِلْمًا سَهَّلَ اللَّهُ لَهُ بِهِ طَرِيقًا إِلَى الْجَنَّةِ»** — *رواه مسلم*

---

## 🖼️ صور من داخل التطبيق | App Showcase

<div align="center">

  <p>
    <img src="docs/images/readme_home_light_dark.png" alt="Talib Ilm Home Dashboard in Light and AMOLED Dark Modes" width="96%" />
  </p>

  <p>
    <img src="docs/images/readme_reader_light_dark.png" alt="Scholarly Book Reader with Pure Arabic Text, 0-9 Numerals, and Expandable Footnotes" width="96%" />
  </p>

  <p>
    <img src="docs/images/readme_library_tools.png" alt="Mutun Curriculum, Tasbeeh Dial, and Astrolabe Qibla Compass" width="96%" />
  </p>

</div>

---

## ✨ القدرات والميزات الأساسية | Core Capabilities

| القسم | الوصف المنهجي والمعماري | أبرز الأرقام |
| :--- | :--- | :--- |
| **📖 القرآن الكريم ومصحف المدينة** | مصحف المدينة الأصيل بخطوط QCF المحمّلة عند الطلب، تلوين أحكام التجويد، التفاسير (الميسر، السعدي، ابن كثير)، تبويب **المتشابهات والضوابط الحفظية**، ومقاصد السور مع حفظ ذكي لآخر قراءة (قاعدة 5 ثوانٍ). | `604` صفحة · `43+` قارئ · `3` ثيمات مصحف |
| **🎯 خطط ختم القرآن المرنة** | متابعة متعددة الخطط مثبّتة على `604` صفحات دائماً، كشف آمن للقفزات داخل المصحف (مثل الانتقال من `500` إلى `200`) دون فقدان التقدم، تسجيل مرن بالسورة أو الجزء، سجل حركات كامل، وتراجع فوري متعدد الخطوات. | `604` صفحة · سجل وتراجع · خطط متعددة |
| **🔁 محرك التحفيظ والتلاوة المستقل** | معمارية صوتية مفصولة بالكامل (`QuranAudioService`): تلاوة السور المحمّلة والمستمرة والبث قبل التحميل دون تشويش أو قطع لقراءة المصحف، تكرار كامل للسورة من البداية (`0:00`)، وتكرار الآيات والمقاطع (`HifdhAudioRangeHelper`). | تلاوة كاملة ومفصلة · `Offline Hub` · حفظ الموضع |
| **📚 المكتبة الشاملة وسُلّم المتون** | مكتبة تراثية تضم **257 كتاباً محققاً** عبر **12 فنّاً شرعياً** (منها كتاب *منهاج المسلم* كاملاً دون إنترنت في 439 صفحة)، بالإضافة إلى سُلّم متون متدرج (**18 متناً** عبر **6 مستويات**) بقارئ رقمي نقيّ بأرقام `0-9`، وحواشٍ قابلة للطي، ومشغّل صوتي مصغّر (`Mini Player`). | `257` كتاباً · `12` فنّاً · `18` متناً منهجياً |
| **💎 موسوعة درر السلف** | قاعدة آثار وأقوال محققة ومعزوة لمصادرها (حلية الأولياء، سير أعلام النبلاء، وغيرها) عبر طبقات الصحابة والتابعين وأئمة السلف وعلماء العصر مع بطاقات مشاركة منسّقة. | `12,075` درة وأثر موثق |
| **📜 واحة الحديث النبوي** | موسوعة أحاديث مصنّفة موضوعياً مع بيان الراوي والحكم والتخريج العلمي الدقيق وإمكانية البحث والنسخ والمشاركة. | `4,608` حديثاً مصنّفاً |
| **🕌 مواقيت الصلاة والأذان والودجات** | حساب فلكي دقيق (`adhan` + `geolocator`) مع تعديل أوقات الإقامة لكل مسجد، **12 صوت أذان مُحسّن هندسياً** وبدء تدريجي ناعم، وودجات **SwiftUI** (`WidgetKit`) و**Kotlin** (`RemoteViews`) متجاوبة لشتى الشاشات. | `12` مؤذناً · ودجات `4×1` و`4×2` |
| **🔔 لحظة ذكر الذكية والقابلة للتخصيص (Android)** | بطاقة ذكر عائمة خارج التطبيق بتخصيص كامل ومباشر (**6** ألوان عالية التباين، **4** خطوط عربية، **4** أحجام، شفافية وموقع ومدة وشريط تقدّم)، التزام دقيق بالعدد اليومي وفترات الهدوء، وتوجيه مباشر لإعداد إذن الظهور. | `210` مواد موثقة · `5` أقسام · حتى `50` مرة/يوم |
| **🏆 بنك الأسئلة والتحدي اليومي** | اختبارات علمية مؤصلة بمستويات متدرجة وتحدٍ يومي، مدعومة بالتعليل العلمي والشرح والدليل من الكتاب والسنة لكل مسألة. | `1,479` سؤالاً شرعياً (`11` فنّاً) |
| **🧭 القبلة والأذكار والإذاعات** | بوصلة قبلة أسطرلابية فورية بالمدينة أو الموقع، أذكار الصباح والمساء وما بعد الصلاة، سبحة رقمية بحفظ التقدم، وبث حي لإذاعات القرآن الكريم. | `159` إذاعة قرآنية مباشرة |

<details>
<summary><strong>🔍 تفاصيل هندسية متقدمة للمطورين (Deep-Dive Engineering Highlights)</strong></summary>

1. **Zero-Jank 60fps Mushaf Navigation (`lib/features/quran/`)**:
   - Pre-warms `QuranRepository` word offsets and `QcfFontLoader` target page glyphs *before* route transitions complete, eliminating frame-0 spinner flicker.
   - Replaces async debounced recognizer allocation inside `QuranLine` with single-pass synchronous recognizer construction paired with `PageView` implicit scrolling and `SchedulerBinding` post-frame callbacks.
   - Decoupled Mushaf reading modes (**Classic White**, **Warm Sepia**, **Warm AMOLED Obsidian `#080706`**) persisted independently of global app appearance.
2. **Cross-Platform Widget Synchronization (`HomeWidgetSnapshot` ↔ `TalibIlmWidgets.appex` & `RemoteViews`)**:
   - Atomically snapshots prayer epoch timestamps, active phase (`preAdhan`, `atAdhan`, `betweenAdhanAndIqama`, `inSalah`, `postSalah`), custom mosque Iqama intervals, Hijri dates, city coordinates, and theme resolution keys into JSON payloads (`prayer_data_json`) + App Group `UserDefaults` (`group.com.talibilm.app` with provisioning-profile discovery for AltStore/Sideloadly).
   - Native SwiftUI widget (`TalibIlmWidgetEntryView`, `MediumPrayerWidgetView`, `LargePrayerWidgetView`) enforces physical LTR-ordered prayer columns for correct Arabic visual reading order, live `.timer` countdowns, dynamic `@Environment(\.colorScheme)` + explicit full-bleed `ZStack` / `.containerBackground(for: .widget)` Light & Dark rendering, plus a full **MEEUS offline astronomical fallback calculator** when App Group snapshots age past midnight.
3. **Resilient Background Notifications & Native Sound Routing**:
   - Dedicated iOS `.caf` audio assets (`ios/Runner/NotificationSounds/`) copied across root, `Library/Sounds/`, and `NotificationSounds/` in CI for Time-Sensitive notifications even with hardware silent toggles evaluated.
   - Android `SafeNotificationBootReceiver`, `DhikrOverlayScheduler`, and transient `DhikrOverlayService` decouple unlock/screen-on broadcasts from permanent notification clutter.
4. **Arabic Diacritic-Insensitive Indexing (`ArabicSearchUtils`)**:
   - Normalizes Tashkeel, Tatweel, Alef/Ya/Ta-Marbuta variants in real time across Quran ayahs, Hadiths, Salaf gems, and Mutun books.
5. **Decoupled Audio & Full-Surah Repetition Engine (`QuranAudioService`)**:
   - Isolates downloaded full-surah audio playback (`isFullSurahMode`) from interactive Mushaf reading so entering reading mode never interrupts ongoing recitations or forces unilateral reciter overrides.
   - Suppresses intrusive page jumping during full-surah listening while providing tap-to-sync on the mini-player.
   - Enforces clean 0:00 full-surah restart cycles under single/infinite repeat modes, eliminating 15-second end-of-track rewind glitches.

</details>

---

## 🏗️ المعمارية التقنية | Architecture

```mermaid
flowchart LR
    UI["Flutter UI Layer\n(Calm Scholar Tokens · RTL)"] --> Core["Domain & Sync Services\nQuranRepository · PrayerTimeService · ThemeService"]
    Core --> Persist["Local Storage\nSQLite · SharedPreferences · Offline MP3/JSON"]
    Core --> Snapshot["HomeWidgetSnapshot\nAtomic JSON + Keys"]
    Snapshot -->|"App Group UserDefaults\n(group.com.talibilm.app)"| iOSW["iOS WidgetKit Extension\nTalibIlmWidgets.swift (SwiftUI)\nOffline Astronomical Fallback"]
    Snapshot -->|"SharedPreferences\n& Broadcasts"| AndW["Android Native Bridge (Kotlin)\nRemoteViews (Medium & Large)\nDhikrOverlayService & Scheduler"]
```

### هيكل المشروع | Directory Layout

```text
talib_ilm/
├── .github/workflows/
│   ├── verify.yml                  # 7-Gate release readiness CI (analyze, strict lint, tests, APK, AAB, signing)
│   └── build_ios.yml               # macOS runner: IPA + embedded TalibIlmWidgets.appex + .caf sounds + Releases
├── android/                        # Kotlin native widgets, BootReceiver, DhikrOverlayService & WindowManager UI
├── ios/
│   ├── Runner/                     # AppDelegate, Info.plist, NotificationSounds (*.caf), entitlements
│   └── TalibIlmWidgets/            # Native SwiftUI WidgetKit extension (TalibIlmWidgets.swift, TalibIlmWidgetViews.swift)
├── assets/
│   ├── branding/                   # Light/dark lockups, monochrome icons, iOS 1024px & adaptive badges
│   ├── data/                       # Hadith, Salaf gems, Quiz bank v2, Adhkar, Radios, Mutun & Quran metadata
│   ├── fonts/                      # Cairo (400-800), Amiri (400/700), ScheherazadeNew (400/700)
│   └── audio/                      # Bundled local audio & Adhan assets
├── lib/
│   ├── app/                        # Design tokens (AppPalette, AppTextTheme, AppSpacing, AppRadius, AppMotion), constants
│   ├── core/                       # Audio, Adhan scheduling, HomeWidget sync, Location, Dhikr Moment, Search utils
│   ├── features/                   # Feature modules (home, quran, ilm, prayer, adhkar, hadith, salaf_gems, radio, favorites...)
│   └── shared/                     # Shared RTL navigation (FadePageRoute + iOS edge-swipe), animations, UI primitives
├── packages/qcf_quran_plus/        # Vendored Madinah Mushaf glyph package tuned for Dart 3.10+
└── tool/                           # ui_lint_v2.py, contrast.py, fail-closed signing & readiness verification scripts
```

---

## 🎨 نظام التصميم وجودة الوصول | Design System ("Calm Scholar")

| المعيار | التطبيق الفعلي في الكود |
| :--- | :--- |
| **لوحة الألوان المزدوجة** | **الوضع الفاتح**: رق عاجي دافئ (`#FAF8F5`) وأسطح نقية (`#FFFFFF` / `#F4EFE6`) مع كهرمان ذهبي عتيق (`#8C580B`).<br>**الوضع الداكن (AMOLED)**: أسود نقي (`#000000`) وأسطح داكنة دافئة (`#141210` / `#26221D`) مع ذهبي متوازن (`#F59E0B`). |
| **التباين القياسي (WCAG AA)** | مُتحقّق آلياً عبر `tool/contrast.py`: تباين النصوص `≥ 4.5:1` والأيقونات/الحدود `≥ 3.0:1`. |
| **انضباط التوكنز (UI Lint v2)** | فحص آلي صارم (`python tool/ui_lint_v2.py --strict`) يمنع الألوان أو الخطوط أو المسافات العشوائية خارج `lib/app/theme/`. |
| **الخطوط والوصول** | خطوط `Cairo` و`Amiri` و`ScheherazadeNew`، حد أدنى للمس `48dp`، حجم خط أدنى `12sp`، واجتياز تكبير الخطوط حتى `2.0x` دون Overflow. |
| **سلاسة السحب والانتقال** | دعم أصلي لإيماءة الرجوع بسحب حافة الشاشة في iOS (`CupertinoRouteTransitionMixin`) وحركات موحدة عبر `AppSectionSwitcher`. |

---

## 📦 التحميل والتثبيت | Downloads & Installation

| المنصة | نوع الحزمة | رابط التحميل المباشر (GitHub Releases · أحدث وسم `v1.3.19`) |
| :--- | :--- | :--- |
| **🤖 Android (هواتف حديثة)** | `APK (arm64-v8a · R8 Compressed)` | 📥 **[تحميل من Releases (latest)](https://github.com/wacim-abdellli/talib_ilm/releases/latest)** |
| **📱 Android (هواتف قديمة 32-bit)** | `APK (armeabi-v7a · R8 Compressed)` | 📥 **[تحميل من Releases (latest)](https://github.com/wacim-abdellli/talib_ilm/releases/latest)** |
| **🍎 iOS (آيفون)** | `IPA (Sideload / AltStore)` | 📥 **[تحميل من Releases (latest)](https://github.com/wacim-abdellli/talib_ilm/releases/latest)** |
| **💻 iOS Simulator** | `Runner.app.zip` | 📥 **[تحميل من Actions](https://github.com/wacim-abdellli/talib_ilm/actions/workflows/build_ios.yml)** |

> **ملاحظة حول الإصدار الحالي (`2.0.2+2022`)**: يتضمن فرع `main` أحدث تحسينات الختمة، وتخصيص «لحظة ذكر»، وسلاسة المصحف؛ تُبنى حزمة iOS `.ipa` تلقائياً عبر GitHub Actions عند كل تحديث على `main`.

### 🍎 تثبيت حزمة iOS (`.ipa` لنظام آيفون — يدعم الودجات والأذان)
تُبنى حزمة iOS تلقائياً عبر **GitHub Actions** (`build_ios.yml`) متضمنةً امتداد الودجت `TalibIlmWidgets.appex` وملفات الصوت `.caf` الجاهزة للإشعارات الحساسة للوقت:
1. حمّل ملف `talib_ilm_ios.ipa` مباشرةً من الجدول أعلاه أو من صفحة **[GitHub Releases](https://github.com/wacim-abdellli/talib_ilm/releases)**.
2. ثبّت التطبيق على جهازك عبر **AltStore** أو **SideStore** أو **Sideloadly** (يدعم التطبيق اكتشاف معرف App Group ديناميكياً من ملف الـ Provisioning لضمان عمل الودجت حتى عند التثبيت الجانبي).

### 🤖 تثبيت وبناء Android (`.apk` و `.aab`)
يمكن تحميل حزمة الهواتف الحديثة مباشرةً من الجدول أعلاه، أو بناء الحزم محلياً:
- **للهواتف الحديثة (`64-bit arm64-v8a`)**: حجم أخف وأداء أمثل (`flutter build apk --release --target-platform android-arm64`).
- **للهواتف القديمة (`32-bit armeabi-v7a`)**: دعم مخصص للمعالجات القديمة عبر `--target-platform android-arm`.
- **الحزمة الشاملة (`Universal APK`) / حزمة المتجر (`AAB`)**: عبر `flutter build apk --release` و `flutter build appbundle --release`.

---

## 🚀 التطوير وبوابة التحقق الآلي | CI Gates & Development

### المتطلبات والتشغيل المحلي
```bash
# 1. استنساخ المستودع
git clone https://github.com/wacim-abdellli/talib_ilm.git
cd talib_ilm

# 2. تثبيت التبعيات
flutter pub get

# 3. التشغيل المحلي
flutter run
```

### بوابات التحقق السبع في CI (`.github/workflows/verify.yml`)
يفرض خط التكامل المستمر سبع بوابات آلية متتالية قبل اعتماد أي إصدار:

| البوابة | الأمر المنفّذ | الغرض الهندسي |
| :--- | :--- | :--- |
| **Gate 1 — Static Analysis** | `flutter analyze --no-pub` | ضمان خلو المشروع من أي أخطاء أو تحذيرات ساكنة |
| **Gate 2 — UI Strict Lint** | `python tool/ui_lint_v2.py --strict` | منع كسر نظام التوكنز واستخدام قيم خام خارج `lib/app/theme/` |
| **Gate 3 — Test Suite** | `flutter test --no-pub` | التحقق من المنطق الصوتي، المصحف، المواقيت، الأسئلة، والودجات |
| **Gate 4 — Tool Regressions** | `python tool/test_release_readiness_checks.py` | اختبارات انحدار لأدوات التحقق والسكربتات |
| **Gate 5 — Debug APK Build** | `flutter build apk --debug --no-pub` | التأكد من سلامة تجميع Android وGradle |
| **Gate 6 — Release AAB Check** | `python tool/run_release_readiness_checks.py --only-bundle` | فحص بناء حزمة الإصدار وتوافق التوقيع |
| **Gate 7 — Fail-Closed Signing** | `python tool/verify_android_signing_fail_closed.py` | منع بناء Release بمفاتيح اختبارية أو إعدادات غير آمنة |

---

## 🤝 المساهمة والترخيص | Contributing & License

- **الخصوصية والشفافية**: راجع [سياسة الخصوصية (`docs/PRIVACY_POLICY.md`)](docs/PRIVACY_POLICY.md) وتوثيق أمان البيانات (`docs/GOOGLE_PLAY_DATA_SAFETY_FACT_SHEET.md`).
- **المساهمة**: نرحب بمساهمات المطورين والمصححين في التحسينات المنهجية أو البصرية مع الالتزام التام بقواعد `AGENTS.md` و`DESIGN_SYSTEM.md` واجتياز البوابات السبع في CI.
- **الترخيص**: متاح كوقفٍ ومشروعٍ مفتوح المصدر لنفع طلاب العلم والمسلمين حول العالم.

<div align="center">
  <br />
  <sub><strong>نسأل الله أن ينفع بهذا العمل وأن يجعله خالصاً لوجهه الكريم</strong></sub><br />
  <sub>Built with care for students of Sacred Knowledge</sub>
</div>
