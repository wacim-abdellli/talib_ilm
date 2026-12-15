# DESIGN_SYSTEM.md — talib_ilm Tokens & Shared Components

Single source of truth: `lib/app/theme/` (`AppPalette`, `AppTextTheme`, `AppSpace`, `AppRadius`, `AppIcon`, `AppMotion`, `AppSize`). Access via `context.palette` and `context.text`.

## 1. Design Direction
Calm Scholar: neutral warm/obsidian surfaces, restrained gold/amber accent (~10% visual weight), high-readability Arabic typography, zero glow shadows, and soft 1px borders in Dark mode. App chrome is clamped via `AppSize.fixedAppTextScale` (`0.85`) in `TalibIlmApp.resolveAppTextScaler` so device font settings do not truncate chrome labels, while reading content scales freely.

## 2. Colour Tokens (`AppPalette` in `lib/app/theme/app_palette.dart`)

| Token | Light (Warm Ivory) | Dark (AMOLED Obsidian) | Usage |
|---|---|---|---|
| `bg` | `#FAF8F5` | `#000000` | Scaffold background |
| `surface` | `#FFFFFF` | `#070707` | Cards, list tiles |
| `surfaceRaised` | `#FFFFFF` | `#0F0F0F` | Bottom sheets, dialogs, nav bar |
| `surfaceMuted` | `#F4EFE6` | `#090909` | Inputs, recessed pills, chips |
| `border` | `#E5DDD0` | `#1C1A17` | 1px borders, dividers |
| `text` / `textMuted` / `textSubtle` | `#1C1917` / `#5E574E` / `#716A62` | `#FAF8F5` / `#A8A096` / `#8A8278` | Primary / secondary / caption text |
| `primary` / `onPrimary` | `#8C580B` / `#FFFFFF` | `#F59E0B` / `#171203` | Primary CTAs, active indicators |
| `primarySoft` / `onPrimarySoft` | `#FEF3C7` / `#713F08` | `#1E170A` / `#FDE68A` | Tonal buttons, selected chips, badges |
| `gold` / `goldSoft` | `#B45309` / `#FEF3C7` | `#FBBF24` / `#1E170A` | Milestones, streaks, bookmarks |
| `success` / `error` / `errorSoft` | `#047857` / `#B91C1C` / `#FEE2E2` | `#34D399` / `#F87171` / `#3B1414` | Completion & validation states |
| `shadow` | `0 2 8 @4% black` | `[]` | Light-only subtle elevation |

Also on `AppPalette`: `category(subject)` (subject pill `fg`/`bg`), `prayer(name)`, `defaultMushafTheme`, `logoSymbol`, `logoLockup`, `progressTrack`, `progressTrackBorder`.
Reader surface palettes (`MushafColors`, `ReaderSurfaceColors`): dedicated Light / Parchment (Sepia) / Night (AMOLED) palettes in `lib/app/theme/`.

## 3. Typography (`context.text` — `AppTextTheme`)
UI font: **Cairo**. Sacred/Quran/Hadith/Dhikr text: **Amiri** (and `qcf_quran_plus` Mushaf glyphs).
Styles: `display`, `title`, `titleSmall`, `body`, `bodySmall`, `label`, `caption`, plus derived helpers (`captionBold`, `captionHeavy`, etc.) and sacred styles (`sacred`, `sacredLarge`, `sacredSmall`, `mushafChrome`, `surahHeaderTitle`, `surahCalligraphy`, `basmallahCalligraphy`).

## 4. Spacing, Radii, Icons, Motion & Sizes
- **`AppSpace`**: `xxs 2`, `xs 4`, `sm 8`, `md 12`, `lg 16`, `xl 20` (screen side padding), `xxl 24`, `xxxl 32`.
- **`AppRadius`**: `sm 8`, `md 12` (buttons/inputs), `lg 16` (cards), `xl 24` (sheets/nav), `pill 999`; helpers `smRadius`..`pillRadius`, `sheetTopRadius`.
- **`AppIcon`**: `xs 8`, `sm 16`, `md 20`, `lg 24`, `xl 28`, `hero 40`.
- **`AppMotion`**: `zero`, `fast 140ms`, `sectionSwitch 180ms`, `base 220ms`, `slow 300ms`, `splash 650ms`, `toast 2500ms`, `toastShort 1600ms`, `debounce 500ms`, `searchDebounce`, `oneSecond`.
- **`AppSize`**: `tap 48`, `buttonH 48`, `buttonSmallMinHeight 40`, `headerBadge 40`, `headerPill 36`, `tagMinHeight 28`, `navH`, `navClearance(context)`.

## 5. Shared Components (`lib/shared/widgets/`)
Reuse existing widgets instead of building custom containers:
- **Actions**: `AppButton` (`primary` / `tonal` / `outline` / `text`, sizes `sm`/`md`, built-in `48dp` hit target), `AppIconButton` (`tooltip` required), `AppOverflowMenu`.
- **Containers & Lists**: `AppCard`, `AppListTile`, `SectionHeader`, `AppTag`, `IconBadge`, `AppProgress`.
- **Chrome & Overlays**: `PrimaryAppBar`, `NavBar` (`lib/shared/navigation/app_shell.dart`), `AppSheet` (isolates keyboard `viewInsetsOf`), `AppDialog`, `AppSnackbar`, `AppSkeleton`, `EmptyState`.
