import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quran/quran.dart' as quran;

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../../../core/utils/arabic_digits.dart';
import '../../../../shared/widgets/app_sheet.dart';
import 'khatmah_record_pages_sheet.dart';

/// Compact searchable Surah picker returning the Mushaf start page (1..604).
class KhatmahSurahPickerSheet extends StatefulWidget {
  const KhatmahSurahPickerSheet({super.key});

  static Future<int?> show(BuildContext context) {
    return AppSheet.show<int>(
      context: context,
      builder: (_) => const KhatmahSurahPickerSheet(),
    );
  }

  @override
  State<KhatmahSurahPickerSheet> createState() =>
      _KhatmahSurahPickerSheetState();
}

class _KhatmahSurahPickerSheetState extends State<KhatmahSurahPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  late final List<({int number, String name, int page})> _allSurahs;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _allSurahs = List.generate(quran.totalSurahCount, (index) {
      final number = index + 1;
      return (
        number: number,
        name: quran.getSurahNameArabic(number),
        page: quran.getPageNumber(number, 1),
      );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _normalize(String value) {
    return toWesternDigits(value)
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .trim()
        .toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final normalizedQuery = _normalize(_query);
    final filtered = normalizedQuery.isEmpty
        ? _allSurahs
        : _allSurahs.where((s) {
            return _normalize(s.name).contains(normalizedQuery) ||
                '${s.number}' == normalizedQuery ||
                '${s.page}' == normalizedQuery;
          }).toList();

    return AppSheet(
      titleText: 'اختر سورة',
      icon: Icons.menu_book_rounded,
      showCloseButton: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _searchController,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            style: text.body.copyWith(color: palette.text),
            onChanged: (value) => setState(() => _query = value),
            decoration: buildKhatmahInputDecoration(
              context,
              hintText: 'ابحث باسم السورة أو رقمها...',
              suffixIcon: _query.isEmpty
                  ? Icon(
                      Icons.search_rounded,
                      size: AppIcon.sm,
                      color: palette.textMuted,
                    )
                  : IconButton(
                      tooltip: 'مسح البحث',
                      icon: Icon(
                        Icons.close_rounded,
                        size: AppIcon.sm,
                        color: palette.textMuted,
                      ),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Flexible(
            child: filtered.isEmpty
                ? Padding(
                    padding: const EdgeInsetsDirectional.all(AppSpace.xl),
                    child: Text(
                      'لا توجد سورة مطابقة للبحث.',
                      textAlign: TextAlign.center,
                      style: text.bodySmall.copyWith(color: palette.textMuted),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: palette.border),
                    itemBuilder: (context, index) {
                      final surah = filtered[index];
                      return InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          Navigator.of(context).pop(surah.page);
                        },
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: AppSize.tap,
                          ),
                          child: Padding(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpace.sm,
                              vertical: AppSpace.sm,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: AppSize.headerPill,
                                  height: AppSize.headerPill,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: palette.surfaceMuted,
                                    borderRadius: AppRadius.smRadius,
                                  ),
                                  child: Text(
                                    '${surah.number}',
                                    style: text.captionBold.copyWith(
                                      color: palette.textMuted,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpace.md),
                                Expanded(
                                  child: Text(
                                    'سورة ${surah.name}',
                                    style: text.body.copyWith(
                                      color: palette.text,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Text(
                                  'ص ${surah.page}',
                                  style: text.captionBold.copyWith(
                                    color: palette.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Compact 30-Juz picker grid returning the starting Mushaf page for that Juz.
class KhatmahJuzPickerSheet extends StatelessWidget {
  const KhatmahJuzPickerSheet({super.key});

  static Future<int?> show(BuildContext context) {
    return AppSheet.show<int>(
      context: context,
      builder: (_) => const KhatmahJuzPickerSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final starts = KhatmahPageMetadata.juzStartPages();

    return AppSheet(
      titleText: 'اختر جزءًا',
      icon: Icons.grid_view_rounded,
      showCloseButton: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: GridView.builder(
              shrinkWrap: true,
              itemCount: starts.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: AppSpace.sm,
                crossAxisSpacing: AppSpace.sm,
                childAspectRatio: 1.55,
              ),
              itemBuilder: (context, index) {
                final juz = index + 1;
                final startPage = starts[index];
                return Semantics(
                  button: true,
                  label: 'الجزء $juz، يبدأ من صفحة $startPage',
                  child: Material(
                    color: palette.surfaceMuted,
                    borderRadius: AppRadius.mdRadius,
                    child: InkWell(
                      borderRadius: AppRadius.mdRadius,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(context).pop(startPage);
                      },
                      child: Container(
                        padding: const EdgeInsetsDirectional.all(AppSpace.xs),
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.mdRadius,
                          border: Border.all(color: palette.border),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'الجزء $juz',
                                  style: text.label.copyWith(
                                    color: palette.text,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpace.xxs),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'ص $startPage',
                                  style: text.caption.copyWith(
                                    color: palette.primary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
