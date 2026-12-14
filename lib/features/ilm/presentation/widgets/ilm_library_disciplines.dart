/// Discipline and Sullam-level filter definitions for the Heritage Library pillar.
class IlmLibraryDiscipline {
  final String key;
  final String label;
  final List<int> categoryIds;
  final String? fanId;
  final List<({int id, String label})> subFilters;

  const IlmLibraryDiscipline({
    required this.key,
    required this.label,
    required this.categoryIds,
    this.fanId,
    this.subFilters = const [],
  });
}

const List<IlmLibraryDiscipline> kIlmLibraryDisciplines = [
  IlmLibraryDiscipline(key: 'all', label: 'الكل', categoryIds: []),
  IlmLibraryDiscipline(
    key: 'aqidah',
    label: 'العقيدة',
    categoryIds: [1],
    fanId: 'aqidah',
  ),
  IlmLibraryDiscipline(
    key: 'hadith',
    label: 'الحديث',
    categoryIds: [6, 10],
    fanId: 'hadith',
    subFilters: [
      (id: 0, label: 'الكل'),
      (id: 6, label: 'كتب السنة'),
      (id: 10, label: 'علوم الحديث'),
    ],
  ),
  IlmLibraryDiscipline(
    key: 'fiqh',
    label: 'الفقه وأصوله',
    categoryIds: [17, 16, 15, 14, 11],
    fanId: 'fiqh',
    subFilters: [
      (id: 0, label: 'الكل'),
      (id: 17, label: 'حنبلي'),
      (id: 16, label: 'شافعي'),
      (id: 15, label: 'مالكي'),
      (id: 14, label: 'حنفي'),
      (id: 11, label: 'أصول الفقه'),
    ],
  ),
  IlmLibraryDiscipline(
    key: 'tafsir',
    label: 'التفسير',
    categoryIds: [3],
    fanId: 'quran',
  ),
  IlmLibraryDiscipline(
    key: 'seerah',
    label: 'السيرة والتاريخ',
    categoryIds: [24],
    fanId: 'seerah',
  ),
  IlmLibraryDiscipline(
    key: 'adab',
    label: 'الآداب والرقائق',
    categoryIds: [23],
    fanId: 'adab',
  ),
  IlmLibraryDiscipline(
    key: 'arabic',
    label: 'اللغة العربية',
    categoryIds: [31],
    fanId: 'arabic',
  ),
];

const List<({int id, String label})> kIlmLibraryLevels = [
  (id: 0, label: 'جميع المستويات'),
  (id: 1, label: 'تمهيدي'),
  (id: 2, label: 'تأصيلي'),
  (id: 3, label: 'مطولات'),
];
