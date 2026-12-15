# AGENTS.md — talib_ilm Engineering & UI Guidelines

**talib_ilm**: Arabic-only RTL Islamic knowledge app (Light Warm Ivory & Burnished Gold / Dark AMOLED Obsidian & Radiant Gold).

> **FAST STARTUP (low token budget)**: Read [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md), [ARCHITECTURE.md](ARCHITECTURE.md), and [UI_PROGRESS.md](UI_PROGRESS.md) (only latest stages) before editing. Avoid reading `docs/archive/` unless specifically asked about older history.

## Core Rules
1. **Scope discipline**: Keep changes focused on the user's request. Preserve existing comments/docstrings unrelated to your changes. Never alter verified Arabic strings or religious rulings without explicit instruction. Ensure all Islamic content strictly follows Ahl al-Sunnah wal-Jama'ah.
2. **Forbidden outside `lib/app/theme/`** (`ui_lint_v2.py --strict`): `Color(...)`, `Colors.*` (except `Colors.transparent`), raw `TextStyle(`, `fontSize`/`fontFamily`, `Radius.circular`, `BorderRadius.circular`, numeric `EdgeInsets`, `Duration(...)`, `size:` on `Icon` (use `AppIcon.*`), `brightness`/`isDark` branching, `BoxShadow`, bare `GestureDetector`, `.withOpacity` (use `.withValues(alpha: ...)`). Max **10** `// ui-lint: allow` markers repo-wide.
3. **Tokens & Contrast**: Propose new tokens in `lib/app/theme/` before use. Text contrast ≥ 4.5:1; UI/icons ≥ 3.0:1 (`python tool/contrast.py`).
4. **Accessibility, RTL & Scaling**: Min text 12sp; min tap target 48×48dp with ripple + `Semantics`/tooltip. Always use `EdgeInsetsDirectional`, `AlignmentDirectional`, `PositionedDirectional`, and mirrored directional icons. Layouts must survive `1.0x`, `1.5x`, and `2.0x` text scale with zero overflow (`Flexible`, `Wrap`, `FittedBox`, no fixed text heights).
5. **File Size Limit**: Keep files ≤ 600 lines. Split any file > 600 lines in a separate structural commit before behavior/UI edits.
6. **Platform & Coding Guards**:
   - Shell is **Windows PowerShell 5.1**: chain with `;` and check `$LASTEXITCODE` (never `&&`, `||`, or POSIX flags like `head`/`rm -rf`).
   - Never return a `Future` from `setState(...)` (use block body `{ ... }`, not arrow `=>` on async calls).
   - Never rely on `debugCreator` (stripped in release builds).
   - Normalize numeric user input with `toWesternDigits(...)` (`lib/core/utils/arabic_digits.dart`) so Arabic-Indic (`٠–٩`) and Western (`0–9`) digits both parse.
7. **Git, Safety & Honesty**:
   - Work on branch `ui/r<n>-<name>`, tag `ui-r<n>-done`, fast-forward merge to `main`, and push branch + `main` + `--tags` immediately on completion.
   - Never rewrite history, run `git clean`, or touch pre-existing unstaged files (`.vscode/settings.json`, `android/build/reports/problems/problems-report.html`, `talib_ilm_logo_pack/*`, `test/golden/failures/`).
   - Record honest results and any skips/failures in `UI_PROGRESS.md`. Only report checks actually run after your final edit.
   - **Communication**: Report in clear, plain, natural language (not terse `Stage RXX` summary shorthand).

## Verification Commands
```powershell
flutter analyze --no-pub
python tool/ui_lint_v2.py --strict
flutter test --no-pub <relevant_tests>
flutter build apk --debug --no-pub
```
