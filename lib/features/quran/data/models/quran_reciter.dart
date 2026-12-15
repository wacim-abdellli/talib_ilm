class QuranReciter {
  final String id;
  final String name;
  final String subfolder;
  final String? surahBaseUrl;
  final int? timingReadId;
  final Set<int>? availableSurahs;

  const QuranReciter({
    required this.id,
    required this.name,
    this.subfolder = '',
    this.surahBaseUrl,
    this.timingReadId,
    this.availableSurahs,
  });

  bool get supportsVerseAudio => subfolder.isNotEmpty;
  bool get supportsFullSurahUrl =>
      surahBaseUrl != null && surahBaseUrl!.isNotEmpty;
  bool get isSurahBased => supportsFullSurahUrl && !supportsVerseAudio;
  bool get isCompleteMushaf => availableSurahs == null;
  bool hasSurah(int surah) =>
      availableSurahs == null || availableSurahs!.contains(surah);
  int get surahCount => availableSurahs?.length ?? 114;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QuranReciter && other.id == id);

  @override
  int get hashCode => id.hashCode;

  static const List<QuranReciter> defaultReciters = [
    QuranReciter(
      id: 'alafasy',
      name: 'مشاري راشد العفاسي',
      subfolder: 'Alafasy_128kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/mishary-alafasy/r1/',
      timingReadId: 123,
    ),
    QuranReciter(
      id: 'ahmad_talib',
      name: 'أحمد طالب بن حميد',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/ahmad-humaid/r1/',
      timingReadId: 137,
    ),
    QuranReciter(
      id: 'omar_diaa',
      name: 'عمر بن ضياء الدين',
      surahBaseUrl: 'https://archive.org/download/omar-ben-diya-al-din/',
      availableSurahs: {
        2, 3, 4, 5, 6, 9, 10, 15, 17, 18, 19, 20, 23, 25, 35, 40, 44, 47, 49,
        50, 55, 56, 57, 67, 76,
      },
    ),
    QuranReciter(
      id: 'badr_turki',
      name: 'بدر بن محمد التركي',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/badr-turki/r1/',
      timingReadId: 254,
    ),
    QuranReciter(
      id: 'khalid_jalil',
      name: 'خالد الجليل',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/khalid-jalil/r1/',
      timingReadId: 20,
    ),
    QuranReciter(
      id: 'haitham_dukhain',
      name: 'هيثم الدخين',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/haitham-dukhain/r1/',
      timingReadId: 273,
    ),
    QuranReciter(
      id: 'wadee_yamani',
      name: 'وديع اليمني',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/wadee-yamani/r1/',
      timingReadId: 219,
    ),
    QuranReciter(
      id: 'idrees_abkar',
      name: 'إدريس أبكر',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/idrees-abkar/r1/',
      timingReadId: 12,
    ),
    QuranReciter(
      id: 'mansour_salimi',
      name: 'منصور السالمي',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/mansour-salimi/r1/',
      timingReadId: 245,
    ),
    QuranReciter(
      id: 'islam_sobhi',
      name: 'إسلام صبحي',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/islam-sobhi/r1/',
      timingReadId: 253,
    ),
    QuranReciter(
      id: 'abdulrasheed_sufi',
      name: 'عبد الرشيد صوفي (حفص)',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/abdulrasheed-sufi/r3/',
      timingReadId: 258,
    ),
    QuranReciter(
      id: 'abdulaziz_zahrani',
      name: 'عبد العزيز الزهراني',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/abdulaziz-zahrani/r1/',
      timingReadId: 56,
    ),
    QuranReciter(
      id: 'muhammad_muhaisni',
      name: 'محمد المحيسني',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/muhammad-muhaisni/r1/',
      timingReadId: 108,
    ),
    QuranReciter(
      id: 'luhaidan',
      name: 'محمد اللحيدان',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/muhammad-luhaidan/r1/',
      timingReadId: 107,
    ),
    QuranReciter(
      id: 'qatami',
      name: 'ناصر القطامي',
      subfolder: 'Nasser_Alqatami_128kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/nasser-qatami/r1/',
      timingReadId: 86,
    ),
    QuranReciter(
      id: 'dossari',
      name: 'ياسر الدوسري',
      subfolder: 'Yasser_Ad-Dussary_128kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/yasser-dosari/r1/',
      timingReadId: 92,
    ),
    QuranReciter(
      id: 'muaiqly',
      name: 'ماهر المعيقلي',
      subfolder: 'MaherAlMuaiqly128kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/maher-muaiqly/r1/',
      timingReadId: 102,
    ),
    QuranReciter(
      id: 'sudais',
      name: 'عبد الرحمن السديس',
      subfolder: 'Abdurrahmaan_As-Sudais_192kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/abdulrahman-sudais/r1/',
      timingReadId: 54,
    ),
    QuranReciter(
      id: 'shuraym',
      name: 'سعود الشريم',
      subfolder: 'Saood_ash-Shuraym_128kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/saud-shuraim/r1/',
      timingReadId: 31,
    ),
    QuranReciter(
      id: 'ajamy',
      name: 'أحمد بن علي العجمي',
      subfolder: 'Ahmed_ibn_Ali_al-Ajamy_128kbps_ketaballah.net',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/ahmad-ajmi/r1/',
      timingReadId: 5,
    ),
    QuranReciter(
      id: 'abbad',
      name: 'فارس عباد',
      subfolder: 'Fares_Abbad_64kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/fares-abbad/r1/',
      timingReadId: 81,
    ),
    QuranReciter(
      id: 'ali_jaber',
      name: 'علي جابر',
      subfolder: 'Ali_Jaber_64kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/ali-jaber/r1/',
      timingReadId: 76,
    ),
    QuranReciter(
      id: 'juhaynee',
      name: 'عبد الله عواد الجهني',
      subfolder: 'Abdullaah_3awwaad_Al-Juhaynee_128kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/abdullah-juhani/r1/',
      timingReadId: 62,
    ),
    QuranReciter(
      id: 'ayyoub',
      name: 'محمد أيوب',
      subfolder: 'Muhammad_Ayyoub_128kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/muhammad-ayyub/r1/',
      timingReadId: 109,
    ),
    QuranReciter(
      id: 'ghamadi',
      name: 'سعد الغامدي',
      subfolder: 'Ghamadi_40kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/saad-ghamdi/r1/',
      timingReadId: 30,
    ),
    QuranReciter(
      id: 'shatri',
      name: 'أبو بكر الشاطري',
      subfolder: 'Abu_Bakr_Ash-Shaatree_128kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/abubakr-shatri/r1/',
      timingReadId: 4,
    ),
    QuranReciter(
      id: 'hudhaify',
      name: 'علي بن عبد الرحمن الحذيفي',
      subfolder: 'Hudhaify_128kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/ali-hudhaifi/r1/',
      timingReadId: 74,
    ),
    QuranReciter(
      id: 'budair',
      name: 'صلاح البدير',
      subfolder: 'Salah_Al_Budair_128kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/salah-budair/r1/',
      timingReadId: 43,
    ),
    QuranReciter(
      id: 'qasim',
      name: 'عبد المحسن القاسم',
      subfolder: 'Muhsin_Al_Qasim_192kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/abdulmohsen-qasim/r1/',
      timingReadId: 67,
    ),
    QuranReciter(
      id: 'rifai',
      name: 'هاني الرفاعي',
      subfolder: 'Hani_Rifai_192kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/hani-rifai/r1/',
      timingReadId: 89,
    ),
    QuranReciter(
      id: 'jibreel',
      name: 'محمد جبريل',
      subfolder: 'Muhammad_Jibreel_128kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/muhammad-jibreel/r1/',
      timingReadId: 111,
    ),
    QuranReciter(
      id: 'basfar',
      name: 'عبد الله بصفر',
      subfolder: 'Abdullah_Basfar_192kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/abdullah-basfar/r1/',
      timingReadId: 60,
    ),
    QuranReciter(
      id: 'matroud',
      name: 'عبد الله مطرود',
      subfolder: 'Abdullah_Matroud_128kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/abdullah-matrood/r1/',
      timingReadId: 59,
    ),
    QuranReciter(
      id: 'tunaiji',
      name: 'خليفة الطنيجي',
      subfolder: 'khalefa_al_tunaiji_64kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/khalifa-tunaiji/r1/',
      timingReadId: 24,
    ),
    QuranReciter(
      id: 'minshawi',
      name: 'محمد صديق المنشاوي',
      subfolder: 'Minshawy_Murattal_128kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/muhammad-minshawi/r1/',
      timingReadId: 112,
    ),
    QuranReciter(
      id: 'minshawi_mujawwad',
      name: 'محمد صديق المنشاوي (المجود)',
      subfolder: 'Minshawy_Mujawwad_192kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/muhammad-minshawi/r2/',
      timingReadId: 113,
    ),
    QuranReciter(
      id: 'husary',
      name: 'محمود خليل الحصري',
      subfolder: 'Husary_128kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/mahmoud-husary/r1/',
      timingReadId: 118,
    ),
    QuranReciter(
      id: 'husary_mujawwad',
      name: 'محمود خليل الحصري (المجود)',
      subfolder: 'Husary_128kbps_Mujawwad',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/mahmoud-husary/r2/',
      timingReadId: 119,
    ),
    QuranReciter(
      id: 'husary_muallim',
      name: 'محمود خليل الحصري (المعلم)',
      subfolder: 'Husary_Muallim_128kbps',
    ),
    QuranReciter(
      id: 'abdulbasit',
      name: 'عبد الباسط عبد الصمد',
      subfolder: 'AbdulSamad_64kbps_QuranExplorer.Com',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/abdulbasit-abdulsamad/r3/',
      timingReadId: 53,
    ),
    QuranReciter(
      id: 'abdulbasit_mujawwad',
      name: 'عبد الباسط عبد الصمد (المجود)',
      subfolder: 'Abdul_Basit_Mujawwad_128kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/abdulbasit-abdulsamad/r1/',
      timingReadId: 51,
    ),
    QuranReciter(
      id: 'tablaway',
      name: 'محمد محمود الطبلاوي',
      subfolder: 'Mohammad_al_Tablaway_128kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/muhammad-tablawi/r1/',
      timingReadId: 106,
    ),
    QuranReciter(
      id: 'banna',
      name: 'محمود علي البنا',
      subfolder: 'mahmoud_ali_al_banna_32kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/mahmoud-banna/r1/',
      timingReadId: 121,
    ),
    QuranReciter(
      id: 'mustafa_ismail',
      name: 'مصطفى إسماعيل',
      subfolder: 'Mustafa_Ismail_48kbps',
      surahBaseUrl: 'https://cdn.mp3quran.net/audio/mustafa-ismail/r1/',
      timingReadId: 125,
    ),
  ];
}
