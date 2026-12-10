import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/turath_catalog.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/aqidah_catalog.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/seerah_tarikh_catalog.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/raqaeq_adab_catalog.dart';
import 'package:talib_ilm/features/ilm/data/catalogs/fiqh_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Maktaba 5 New Books Verification Tests', () {
    test('All 5 requested books are present in TurathCatalog.books with correct IDs', () {
      final bookIds = TurathCatalog.books.map((b) => b.id).toSet();

      expect(bookIds.contains(14132), isTrue, reason: '100 من عظماء الإسلام must be present');
      expect(bookIds.contains(22726), isTrue, reason: 'الفقه الميسر must be present');
      expect(bookIds.contains(30847), isTrue, reason: 'أصول الإيمان must be present');
      expect(bookIds.contains(13136), isTrue, reason: 'فضائل الصحابة must be present');
      expect(bookIds.contains(50001), isTrue, reason: 'منهاج المسلم must be present');
    });

    test('100 من عظماء الإسلام metadata and classification', () {
      final book = TurathCatalog.books.firstWhere((b) => b.id == 14132);
      expect(book.author, 'جهاد الترباني');
      expect(book.categoryId, 24);
      expect(book.totalPages, 458);
      expect(SeerahTarikhCatalog.books.any((b) => b.id == 14132), isTrue);
    });

    test('الفقه الميسر metadata and classification', () {
      final book = TurathCatalog.books.firstWhere((b) => b.id == 22726);
      expect(book.title, contains('الفقه الميسر'));
      expect(book.categoryId, 17);
      expect(book.totalPages, 439);
      expect(FiqhCatalog.hanbaliBooks.any((b) => b.id == 22726), isTrue);
    });

    test('أصول الإيمان metadata and classification', () {
      final book = TurathCatalog.books.firstWhere((b) => b.id == 30847);
      expect(book.title, contains('أصول الإيمان'));
      expect(book.categoryId, 1);
      expect(book.totalPages, 272);
      expect(AqidahCatalog.books.any((b) => b.id == 30847), isTrue);
    });

    test('فضائل الصحابة metadata and classification', () {
      final book = TurathCatalog.books.firstWhere((b) => b.id == 13136);
      expect(book.title, contains('فضائل الصحابة'));
      expect(book.author, contains('بن حنبل'));
      expect(book.categoryId, 24);
      expect(book.totalPages, 1947);
      expect(SeerahTarikhCatalog.books.any((b) => b.id == 13136), isTrue);
    });

    test('منهاج المسلم metadata and classification', () {
      final book = TurathCatalog.books.firstWhere((b) => b.id == 50001);
      expect(book.title, contains('منهاج المسلم'));
      expect(book.author, contains('أبو بكر جابر الجزائري'));
      expect(book.categoryId, 23);
      expect(book.totalPages, 439);
      expect(RaqaeqAdabCatalog.books.any((b) => b.id == 50001), isTrue);
    });

    test('Search catalog finds all 5 books by requested Arabic query variations', () {
      // 1. 100من عظماء الاسلام (attached and eastern numerals)
      final res1 = TurathCatalog.search(query: '100من عظماء الاسلام');
      expect(res1.any((b) => b.id == 14132), isTrue);

      final res1Eastern = TurathCatalog.search(query: '١٠٠');
      expect(res1Eastern.any((b) => b.id == 14132), isTrue);

      // 2. الفقه الميسر
      final res2 = TurathCatalog.search(query: 'الفقه الميسر');
      expect(res2.any((b) => b.id == 22726), isTrue);

      // 3. اصول الايمان (without hamza)
      final res3 = TurathCatalog.search(query: 'اصول الايمان');
      expect(res3.any((b) => b.id == 30847), isTrue);

      // 4. فضائل الصحابة
      final res4 = TurathCatalog.search(query: 'فضائل الصحابة');
      expect(res4.any((b) => b.id == 13136), isTrue);

      // 5. منهاج المسلم
      final res5 = TurathCatalog.search(query: 'منهاج المسلم');
      expect(res5.any((b) => b.id == 50001), isTrue);
    });

    test('Bundled assets/data/minhaj_al_muslim.json is valid and 100% clean across all pages', () {
      final file = File('assets/data/minhaj_al_muslim.json');
      expect(file.existsSync(), isTrue);

      final raw = file.readAsStringSync();
      expect(raw.toLowerCase().contains('the text on this page is estimated'), isFalse);

      final jsonMap = json.decode(raw) as Map<String, dynamic>;
      expect(jsonMap['bookId'], 50001);
      expect(jsonMap['title'], contains('منهاج المسلم'));
      expect(jsonMap['author'], contains('أبو بكر جابر الجزائري'));
      expect(jsonMap['totalPages'], 439);

      final hindiOrPersian = RegExp(r'[\u0660-\u0669\u06F0-\u06F9]');
      final latinOrFrench = RegExp(r'[A-Za-z\u00C0-\u00D6\u00D8-\u00F6\u00F8-\u024F\u1E00-\u1EFF]');
      final weirdSymbols = RegExp(r'[♣©™®§¶†‡■□▪▫●○◆◇★☆@#\$%\^&~|\\<>_=+`]');

      final pages = jsonMap['pages'] as List<dynamic>;
      expect(pages.length, 439);
      for (final p in pages) {
        final content = (p['content'] as String?) ?? '';
        final hamesh = (p['hamesh'] as String?) ?? '';
        final ch = (p['chapterTitle'] as String?) ?? '';
        final combined = '$content\n$hamesh\n$ch';
        expect(content.trim().isNotEmpty, isTrue, reason: 'Page ${p['pageNumber']} must not be empty');
        expect(content.length, greaterThanOrEqualTo(100), reason: 'Page ${p['pageNumber']} must not be truncated');
        expect(content.contains('ممم'), isFalse);
        expect(content.contains('سسس'), isFalse);
        expect(content.contains('قارئ آلي'), isFalse);
        expect(content.contains('لم أحول'), isFalse);
        expect(hindiOrPersian.hasMatch(combined), isFalse, reason: 'Page ${p['pageNumber']} must use 0-9 numerals only');
        expect(latinOrFrench.hasMatch(combined), isFalse, reason: 'Page ${p['pageNumber']} must contain Arabic only');
        expect(weirdSymbols.hasMatch(combined), isFalse, reason: 'Page ${p['pageNumber']} must have no weird symbols');
      }

      // Page 7 starts Iman bil-Lah (replaces corrupted OCR page 6)
      final page7Content = (pages[6]['content'] as String).replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '');
      expect(page7Content, contains('الإيمان بالله تعالى'));
      expect(page7Content, contains('السماوات والأرض'));

      // Pages 19 & 20 contain restored verbatim Dar Al-Salam text
      final page19Content = (pages[18]['content'] as String).replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '');
      expect(page19Content, contains('الأدلة العقلية'));
      expect(page19Content, contains('أثر الشيء يدل على وجوده'));

      final page20Content = (pages[19]['content'] as String).replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '');
      expect(page20Content, contains('الإيمان بكتب الله تعالى'));
      expect(page20Content, contains('الأدلة النقلية'));

      final chapters = jsonMap['chapters'] as List<dynamic>;
      expect(chapters.length, greaterThanOrEqualTo(20));
    });
  });
}
