import '../../../../core/utils/arabic_digits.dart';
import '../models/shamela_models.dart';

/// Specialized parser for Maktaba Shamela web pages and HTML sanitization.
class ShamelaHtmlParser {
  const ShamelaHtmlParser._();

  /// Parse raw Shamela HTML into clean structured Arabic text.
  static ShamelaPage parsePageHtml(int bookId, int pageNumber, String html) {
    final extracted = _extractNassContainer(html);
    if (extracted == null && _looksLikeFullHtmlDocument(html)) {
      throw const FormatException('تعذر استخراج نص الصفحة من المكتبة الشاملة');
    }
    String rawBody = extracted ?? html;

    // Check for printed page and volume
    int? partNum;
    final partMatch = RegExp(r'الجزء\s*:?\s*([٠-٩0-9]+)').firstMatch(html);
    if (partMatch != null) {
      partNum = int.tryParse(toWesternDigits(partMatch.group(1)!));
    }

    // Extract active chapter title if available
    String? chapterTitle;
    final chapterMatch = RegExp(
      r'<h6>مسار الصفحة الحالية:</h6>.*?<a[^>]*>(.*?)</a>',
      dotAll: true,
    ).firstMatch(html);
    if (chapterMatch != null) {
      final cleanedChapter = cleanHtml(chapterMatch.group(1)!);
      chapterTitle = cleanedChapter.isNotEmpty ? cleanedChapter : null;
    }

    // Extract footnotes (hamesh)
    String? hamesh;
    final hameshRegex = RegExp(r'<hr\s*/?>\s*<p class="hamesh">(.*?)</p>', dotAll: true);
    final hameshMatch = hameshRegex.firstMatch(rawBody);
    if (hameshMatch != null) {
      final cleanedHamesh = cleanHtml(hameshMatch.group(1)!);
      hamesh = cleanedHamesh.isNotEmpty ? cleanedHamesh : null;
      rawBody = rawBody.replaceRange(hameshMatch.start, hameshMatch.end, '');
    } else {
      // Split on separator line _________
      final sepIndex = rawBody.indexOf('_________');
      if (sepIndex != -1) {
        final cleanedHamesh = cleanHtml(rawBody.substring(sepIndex + 9));
        hamesh = cleanedHamesh.isNotEmpty ? cleanedHamesh : null;
        rawBody = rawBody.substring(0, sepIndex);
      }
    }

    final cleanContent = cleanHtml(rawBody);
    final detectedTotal = extractTotalPagesFromHtml(bookId, html);

    return ShamelaPage(
      bookId: bookId,
      pageNumber: pageNumber,
      partNumber: partNum,
      chapterTitle: chapterTitle,
      content: cleanContent,
      hamesh: hamesh,
      detectedTotalPages: detectedTotal,
    );
  }

  /// Extracts the `<div class="...nass...">...</div>` block tracking nested `<div>` tags.
  static String? _extractNassContainer(String html) {
    final openMatch = RegExp(
      r"""<div[^>]*class=["'][^"']*\bnass\b[^"']*["'][^>]*>""",
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(html);
    if (openMatch == null) return null;

    final contentStart = openMatch.end;
    final tagRegex = RegExp(r'<(/?)div\b[^>]*>', caseSensitive: false);
    int depth = 1;
    for (final m in tagRegex.allMatches(html, contentStart)) {
      if (m.group(1) == '/') {
        depth--;
        if (depth == 0) {
          return html.substring(contentStart, m.start);
        }
      } else {
        depth++;
      }
    }
    return html.substring(contentStart);
  }

  static bool _looksLikeFullHtmlDocument(String html) {
    final lower = html.toLowerCase();
    return lower.contains('<html') || lower.contains('<body');
  }

  /// True if text contains ABBYY / Internet Archive OCR failure banners.
  static bool isCorruptedOcrText(String text) {
    final lower = text.toLowerCase();
    return lower.contains('the text on this page is estimated to be only') ||
        lower.contains('abbyy finereader');
  }

  /// Extract total pages dynamically from Maktaba Shamela page navigation HTML
  static int? extractTotalPagesFromHtml(int bookId, String html) {
    if (html.isEmpty) return null;

    final idStr = bookId.toString();

    // Direct regex for pagination links:
    // Matches: <a ... href=".../book/11126/12..." ...>...>>...</a>
    final lastLinkRegex = RegExp(
      r'''<a\s+[^>]*href=["'](?:https?://shamela\.ws)?/book/''' +
          idStr +
          r'''/(\d+)(?:#[^"']*)?["'][^>]*>(.*?)</a>''',
      caseSensitive: false,
      dotAll: true,
    );

    int? candidate;
    for (final m in lastLinkRegex.allMatches(html)) {
      final page = int.tryParse(m.group(1)!);
      if (page == null) continue;
      final fullTag = m.group(0) ?? '';
      final inner = m.group(2) ?? '';

      // High confidence: this link has >>, &gt;&gt;, », or says 'أخيرة' / 'last'
      if (inner.contains('>>') ||
          inner.contains('&gt;&gt;') ||
          inner.contains('»') ||
          fullTag.contains('أخيرة') ||
          fullTag.contains('last') ||
          fullTag.contains('الصفحة الأخيرة')) {
        return page;
      }

      // Track max page number linked
      if (candidate == null || page > candidate) {
        candidate = page;
      }
    }

    // Also check if there's any button/input with data-page or data-last
    final dataLastRegex = RegExp(
      r'''data-(?:last|total|max-page)=["'](\d+)["']''',
      caseSensitive: false,
    );
    final dataMatch = dataLastRegex.firstMatch(html);
    if (dataMatch != null) {
      final val = int.tryParse(dataMatch.group(1)!);
      if (val != null && val > 0) return val;
    }

    return candidate;
  }

  static String _stripHtmlChrome(String html) {
    if (html.isEmpty) return html;
    return html
        .replaceAll(
          RegExp(
            r'<script\b[^<]*(?:(?!<\/script>)<[^<]*)*<\/script>',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r'<style\b[^<]*(?:(?!<\/style>)<[^<]*)*<\/style>',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r'<button\b[^<]*(?:(?!<\/button>)<[^<]*)*<\/button>',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r'<noscript\b[^<]*(?:(?!<\/noscript>)<[^<]*)*<\/noscript>',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r'<svg\b[^<]*(?:(?!<\/svg>)<[^<]*)*<\/svg>',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r"""<a[^>]*class=["'][^"']*__cf_email__[^"']*["'][^>]*>.*?</a>""",
            caseSensitive: false,
            dotAll: true,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r"""<a[^>]*href=["'][^"']*/cdn-cgi/l/email-protection[^"']*["'][^>]*>.*?</a>""",
            caseSensitive: false,
            dotAll: true,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r'//<!\[CDATA\[\s*\(function\(.*?\)\(\);\s*//\]\]>',
            caseSensitive: false,
            dotAll: true,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r'/\* <\!\[CDATA\[ \*/.*?/\* \]\]> \*/',
            caseSensitive: false,
            dotAll: true,
          ),
          '',
        );
  }

  /// Clean HTML tags, entities, brackets, and extra spaces into pure Arabic text.
  static String cleanHtml(String html) {
    var text = _stripHtmlChrome(html)
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</(?:p|div|li|h[1-6])>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<[^>]*>'), '');
    text = _decodeHtmlEntities(text);
    return sanitizeBookText(text);
  }

  static String _decodeHtmlEntities(String text) {
    var out = text
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&#39;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&times;', '×')
        .replaceAll('&laquo;', '«')
        .replaceAll('&raquo;', '»')
        .replaceAll('&ndash;', '–')
        .replaceAll('&mdash;', '—')
        .replaceAll('&rlm;', '')
        .replaceAll('&lrm;', '')
        .replaceAll('&amp;', '&');
    out = out.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
      final code = int.tryParse(m.group(1)!);
      if (code == null || code <= 0 || code > 0x10FFFF) return '';
      if (code == 160) return ' ';
      if (code == 8206 || code == 8207) return '';
      return String.fromCharCode(code);
    });
    out = out.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (m) {
      final code = int.tryParse(m.group(1)!, radix: 16);
      if (code == null || code <= 0 || code > 0x10FFFF) return '';
      if (code == 0xA0) return ' ';
      if (code == 0x200E || code == 0x200F) return '';
      return String.fromCharCode(code);
    });
    return out;
  }

  /// Sanitize book content and footnotes: strips web/OCR/Latin/weird-symbol artifacts
  /// and normalizes all numerals to standard Arabic digits (0-9).
  static String sanitizeBookText(String text) {
    if (text.isEmpty) return text;
    var out = _stripHtmlChrome(text)
        .replaceAll(
          RegExp(
            r'/cdn-cgi/l/email-protection#?[a-f0-9]*',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r'\[\s*email(?:\s*|&#\d+;|&nbsp;)*protected\s*\]',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(r'\[\s*email[^\]]*\]', caseSensitive: false),
          '',
        )
        .replaceAll(
          RegExp(r'https?://\S+|www\.\S+', caseSensitive: false),
          '',
        )
        .replaceAll(
          RegExp(r'\b\S+@\S+\.\S+\b'),
          '',
        );

    final fillerLineRegex = RegExp(
      r'^(?:[ـ\-_=]{2,}|(?:\.\s*){4,}|[\s.\-_ـ•·]{4,})$',
    );
    out = toWesternDigits(out)
        .replaceAll(RegExp(r'تحميل الصفحة التالية|نسخ الفقرة ورابطها'), '')
        .replaceAll(RegExp(r'(?:(?<=\s)|^)ممم(?=\s|$|[.,:؛،])'), '')
        .replaceAll(RegExp(r'[A-Za-z\u00C0-\u00D6\u00D8-\u00F6\u00F8-\u024F\u1E00-\u1EFF]+'), '')
        .replaceAll(
          RegExp(r'[♣©™®§¶†‡■□▪▫●○◆◇★☆@#\$%\^&~|\\<>_=+`]+'),
          '',
        )
        .replaceAll(RegExp(r'\(\s*\)|\[\s*\]'), '');

    final lines = out
        .split('\n')
        .map((l) => l
            .replaceAll(RegExp(r'[ \t]+'), ' ')
            .replaceAllMapped(
              RegExp(r'[ \t]+([,،؛:!؟]|\.(?!\.))'),
              (m) => m.group(1)!,
            )
            .trim())
        .map((l) => fillerLineRegex.hasMatch(l) ? '' : l)
        .toList();
    return lines.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }
}
