import '../../../core/services/asset_service.dart';
import '../../../core/services/last_activity_service.dart';
import '../../../core/services/last_sharh_service.dart';
import '../../../core/services/progress_service.dart';
import '../../ilm/data/catalogs/mutun_digital_catalog.dart';
import '../../ilm/data/models/mutun_models.dart';
import '../../ilm/data/models/sharh_model.dart';
import '../presentation/widgets/continue_learning_card.dart';

/// Loads continue-learning progress for the Home screen hero card.
class HomeContinueLoader {
  HomeContinueLoader._();

  static Future<ContinueData?> load({
    required LastActivityService lastActivityService,
    required LastSharhService lastSharhService,
    required ProgressService progressService,
  }) async {
    try {
      final lastActivity = await lastActivityService.getLastActivity();
      if (lastActivity == null) return null;
      final program = await AssetService.loadMutunProgram();
      final book = _findBook(program, lastActivity.bookId);
      if (book == null) return null;
      var tab = lastActivity.tab;
      if (tab == LastActivityService.tabLessons && book.playlistId == null) {
        tab = LastActivityService.tabMutn;
      }
      if (tab == LastActivityService.tabSharh && book.shuruh.isEmpty) {
        tab = LastActivityService.tabMutn;
      }
      String? sharhFile = lastActivity.sharhFile;
      if (tab == LastActivityService.tabSharh && sharhFile == null) {
        sharhFile = await lastSharhService.get(book.id);
      }
      Sharh? sharh;
      if (tab == LastActivityService.tabSharh && sharhFile != null) {
        sharh = _findSharhByFile(book, sharhFile);
      }
      int? progressPercent;
      int? safePage = lastActivity.page;
      final digitalEntry = MutunDigitalCatalog.getEntry(book.id);
      int? safeTotal = digitalEntry?.totalPages ??
          (book.totalPages > 0 ? book.totalPages : lastActivity.total);
      if (safePage != null && safeTotal != null && safeTotal > 0) {
        final normalizedTotal = safeTotal < safePage ? safePage : safeTotal;
        final normalizedPage = safePage.clamp(1, normalizedTotal);
        safePage = normalizedPage;
        safeTotal = normalizedTotal;
        final value = (normalizedPage / normalizedTotal) * 100;
        progressPercent = value.clamp(0, 100).round();
      } else {
        final progress = await progressService.getProgress(book.id);
        if (progress != null && progress.totalLessons > 0) {
          progressPercent = progress.percent.clamp(0, 100).round();
        }
      }
      progressPercent ??=
          (safePage != null && safeTotal != null && safeTotal > 0)
              ? ((safePage / safeTotal) * 100).round().clamp(0, 100)
              : 0;
      return ContinueData(
        book: book,
        tab: tab,
        sharhFile: sharhFile,
        sharh: sharh,
        page: safePage,
        total: safeTotal,
        progressPercent: progressPercent,
      );
    } catch (_) {
      return null;
    }
  }

  static IlmBook? _findBook(MutunProgram program, String bookId) {
    for (final level in program.levels) {
      for (final book in level.books) {
        if (book.id == bookId) return book;
      }
    }
    return null;
  }

  static Sharh? _findSharhByFile(IlmBook book, String file) {
    for (final sharh in book.shuruh) {
      if (sharh.file == file) return sharh;
    }
    return null;
  }
}
