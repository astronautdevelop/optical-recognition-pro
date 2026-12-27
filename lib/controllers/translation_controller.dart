// lib/controllers/translation_controller.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../document_model.dart';
import '../pipeline.dart';
import 'ui_controller.dart' show LogLevel;
import 'scan_controller.dart' show ProgressStartCb, ProgressUpdateCb, ProgressEndCb, LogCb;

typedef PagesProvider = List<ScanPage> Function();
typedef SummaryFn = Future<void> Function(ScanPage);

class TranslationController extends ChangeNotifier {
  final DocumentPipeline _pipeline;
  final PagesProvider pagesProvider;
  final SummaryFn onGenerateSummary;
  final ProgressStartCb onProgressStart;
  final ProgressUpdateCb onProgressUpdate;
  final ProgressEndCb onProgressEnd;
  final LogCb onLog;

  TranslationController({
    required DocumentPipeline pipeline,
    required this.pagesProvider,
    required this.onGenerateSummary,
    required this.onProgressStart,
    required this.onProgressUpdate,
    required this.onProgressEnd,
    required this.onLog,
  }) : _pipeline = pipeline;

  Future<void> translateDocument(String targetCode) async {
    final pages = pagesProvider();
    if (pages.every((p) => p.lines.isEmpty)) {
      onLog('Nessun testo da tradurre', level: LogLevel.warning);
      return;
    }

    onProgressStart();
    try {
      final pagesToTranslate = pages
          .where((p) => p.lines.isNotEmpty && p.detectedLanguage != targetCode)
          .toList();
      if (pagesToTranslate.isEmpty) {
        onLog('Testo già in $targetCode', level: LogLevel.info);
        onProgressEnd();
        return;
      }

      final totalLines =
          pagesToTranslate.fold<int>(0, (s, p) => s + p.lines.length);
      int processed = 0;

      void onDone() {
        processed++;
        onProgressUpdate(processed / totalLines, 'Traduzione $processed/$totalLines');
      }

      for (final page in pagesToTranslate) {
        final sourceLang = page.detectedLanguage;
        page.spanLines = await _translateListWithProgress(
            page.spanLines, sourceLang, targetCode, onDone);
        page.leftLines = await _translateListWithProgress(
            page.leftLines, sourceLang, targetCode, onDone);
        page.rightLines = await _translateListWithProgress(
            page.rightLines, sourceLang, targetCode, onDone);
        page.detectedLanguage = targetCode;
      }

      onProgressUpdate(1.0, 'Traduzione completata');
      notifyListeners();
      onLog('Tradotto in $targetCode (${pagesToTranslate.length} pagine)',
          level: LogLevel.success);

      onProgressEnd();
      unawaited(_regenerateAllSummaries());
    } catch (e) {
      onLog('Errore traduzione: $e', level: LogLevel.error);
      onProgressEnd();
    }
  }

  Future<void> _regenerateAllSummaries() async {
    final pages = pagesProvider();
    for (final page in pages) {
      if (page.lines.isEmpty) continue;
      await onGenerateSummary(page);
    }
  }

  Future<List<GroupedLine>> _translateListWithProgress(
    List<GroupedLine> lines,
    String fromCode,
    String toCode,
    VoidCallback onLineDone,
  ) async {
    final out = <GroupedLine>[];
    for (final l in lines) {
      final t = await _pipeline.translateLine(
          l.text, fromCode: fromCode, toCode: toCode);
      out.add(GroupedLine(t, l.headingLevel, y: l.y));
      onLineDone();
    }
    return out;
  }
}