// lib/pipeline.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';
import 'package:path/path.dart' as p;
import 'package:flutter_langdetect/flutter_langdetect.dart' as langdetect;
import 'ocr_service.dart';
import 'ocr_models.dart';
import 'translation_service.dart';
import 'export_service.dart';
import 'pdf_export_service.dart';
import 'document_model.dart';
import 'word_splitter.dart';
import 'image_detector_service.dart';
import 'html_builder.dart';
import 'txt_builder.dart';
import 'layout_analyzer.dart';

typedef ProgressCallback = void Function(double value, String message);

class ScanResult {
  final List<DocumentBlock> blocks;
  final List<GroupedLine> spanLines;
  final List<GroupedLine> leftLines;
  final List<GroupedLine> rightLines;
  final List<DetectedImage> images;
  final int detectedColumns;
  final double columnBoundaryX;
  final String? summary;
  final String detectedLanguage;
  final List<String> warnings;
  final String? ocrModelUsed;

  ScanResult({
    required this.blocks,
    required this.spanLines,
    required this.leftLines,
    required this.rightLines,
    required this.images,
    required this.detectedColumns,
    required this.columnBoundaryX,
    required this.summary,
    required this.detectedLanguage,
    this.warnings = const [],
    this.ocrModelUsed,
  });

  List<GroupedLine> get lines => [...spanLines, ...leftLines, ...rightLines];
}

class DocumentPipeline {
  final OcrService _ocr = OcrService();
  final TranslationServiceWrapper _translator = TranslationServiceWrapper();
  final ZimExportService _zimExporter = ZimExportService();
  final PdfExportService _pdfExporter = PdfExportService();
  final WordSplitter _splitter = WordSplitter();
  final ImageDetectorService _imageDetector = ImageDetectorService();
  final HtmlBuilder _htmlBuilder = HtmlBuilder();
  final TxtBuilder _txtBuilder = TxtBuilder();
  final LayoutAnalyzer _layoutAnalyzer = LayoutAnalyzer();

  Future<ScanResult> scanOnly(
    String imagePath, {
    ProgressCallback? onProgress,
    List<Rect> manualImageRects = const [],
    OcrModel ocrModel = OcrModel.auto,
  }) async {
    final warnings = <String>[];

    onProgress?.call(0.05, 'Riconoscimento testo (OCR ${ocrModel.name})...');
    final ocrResults = await _ocr.recognize(imagePath, model: ocrModel);

    // ========== DEBUG OCR (STEP 0 — rimuovere dopo diagnosi) ==========
    print('========== OCR DEBUG ===========');
    print('Modello richiesto: ${ocrModel.name}');
    print('Modello usato:     ${_ocr.lastModelUsed}');
    print('Risultati OCR:     ${ocrResults.length}');
    for (int i = 0; i < ocrResults.length; i++) {
      final r = ocrResults[i];
      print('OCR [$i] testo: "${r.text}"');
      print('OCR [$i] lunghezza: ${r.text.length}');
      print('OCR [$i] coordinate: ${r.box}');
    }
    print('================================');
    // ========== FINE DEBUG OCR ==========

    onProgress?.call(0.30, 'OCR completato (${ocrResults.length} riquadri)');

    await _splitter.initialize();
    onProgress?.call(0.35, 'Separazione parole...');
    final blocks = ocrResults
        .map((r) {
          String text = r.text;
          // FIX RTL: applica reorder arabo PRIMA di WordSplitter
          if (ocrModel == OcrModel.arabic) {
            text = _fixArabicRtl(text);
          }
          return DocumentBlock(
            type: 'paragraph',
            text: _splitter.split(text),
            x: r.box.first.dx,
            y: r.box.first.dy,
            width: r.box.last.dx - r.box.first.dx,
            height: r.box.last.dy - r.box.first.dy,
          );
        })
        .toList();

    double columnBoundaryX = 0;
    if (blocks.isNotEmpty) {
      final minX = blocks.map((b) => b.x).reduce(math.min);
      final maxX = blocks.map((b) => b.x + b.width).reduce(math.max);
      columnBoundaryX = minX + (maxX - minX) * 0.5;
    }

    onProgress?.call(0.50, 'Rilevamento immagini...');
    final tempDir = await Directory.systemTemp.createTemp('kiwix_img_');
    final textBoxes = blocks
        .map((b) => Rect.fromLTWH(b.x, b.y, b.width, b.height))
        .toList();
    List<DetectedImage> detectedImages = [];
    try {
      final result = await _imageDetector.detectAndCrop(
        imagePath: imagePath,
        textBoxes: textBoxes,
        tempDir: tempDir.path,
        manualRects: manualImageRects.isNotEmpty ? manualImageRects : null,
      );
      if (result.error != null) {
        warnings.add(result.error!);
      }
      detectedImages = result.rects
          .map((r) => DetectedImage(
                cropPath: r.cropPath,
                x: r.x,
                y: r.y,
                width: r.width,
                height: r.height,
              ))
          .toList();
    } catch (e) {
      warnings.add('Rilevamento immagini fallito: $e');
    }

    onProgress?.call(0.65, 'Rilevamento lingua...');
    // FIX LINGUA: override con range Unicode (risolve zh/ru/ar mancati da langdetect)
    final detectedLanguage = _detectLanguage(blocks, ocrModel);

    onProgress?.call(0.80, 'Composizione pagina...');
    final layout = _layoutAnalyzer.analyze(blocks);

    final mergedSpan = _layoutAnalyzer.mergeIntoParagraphs(layout.spanLines);
    final mergedLeft = _layoutAnalyzer.mergeIntoParagraphs(layout.leftLines);
    final mergedRight = _layoutAnalyzer.mergeIntoParagraphs(layout.rightLines);

    onProgress?.call(1.0, 'Scansione completata');

    return ScanResult(
      blocks: blocks,
      spanLines: mergedSpan,
      leftLines: mergedLeft,
      rightLines: mergedRight,
      images: detectedImages,
      detectedColumns: layout.detectedColumns,
      columnBoundaryX: columnBoundaryX,
      summary: null,
      detectedLanguage: detectedLanguage,
      warnings: warnings,
      ocrModelUsed: _ocr.lastModelUsed,
    );
  }

  /// Rileva la lingua con override basato sui range Unicode.
  /// Priorità: modello OCR esplicito → range Unicode → langdetect.
  String _detectLanguage(List<DocumentBlock> blocks, OcrModel ocrModel) {
    // 1) Modello OCR esplicito → affidati alla selezione utente
    if (ocrModel == OcrModel.arabic) return 'ar';
    if (ocrModel == OcrModel.cyrillic) return 'ru';

    // 2) Auto/Medium → rileva dai range Unicode
    final fullText = blocks.map((b) => b.text).join(' ');
    if (fullText.trim().isEmpty) return 'it';

    final hanRe = RegExp(r'[\u4E00-\u9FFF\u3400-\u4DBF]');
    if (hanRe.hasMatch(fullText)) return 'zh';

    final cyrillicRe = RegExp(r'[\u0400-\u04FF]');
    if (cyrillicRe.hasMatch(fullText)) return 'ru';

    final arabicRe = RegExp(
      r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]',
    );
    if (arabicRe.hasMatch(fullText)) return 'ar';

    // 3) Fallback langdetect
    try {
      final code = langdetect.detect(fullText);
      if (code.isNotEmpty) return code;
    } catch (_) {}
    return 'it';
  }

  /// Converte il testo arabo da ordine visivo (PaddleOCR) a ordine logico.
  /// PaddleOCR restituisce le parole arabe in ordine "visivo" (LTR);
  /// l'arabo è RTL quindi serve invertire caratteri + parole.
  String _fixArabicRtl(String text) {
    if (text.trim().isEmpty) return text;

    final arabicRe = RegExp(
      r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]',
    );
    if (!arabicRe.hasMatch(text)) return text;

    // Punteggiatura in coda alla parola (resta a destra dopo l'inversione)
    final trailingPunct = RegExp(r'([،؟؛!,.:?()\x27\x22]+)$');
    final words = text.split(RegExp(r'\s+'));
    final fixedWords = <String>[];

    for (final w in words) {
      if (w.isEmpty) continue;
      if (arabicRe.hasMatch(w)) {
        final m = trailingPunct.firstMatch(w);
        final punct = m?.group(1) ?? '';
        final core =
            punct.isEmpty ? w : w.substring(0, w.length - punct.length);
        final reversedCore = core.split('').reversed.join();
        fixedWords.add('$reversedCore$punct');
      } else {
        fixedWords.add(w);
      }
    }
    return fixedWords.reversed.join(' ');
  }

  Future<String> translateLine(
    String text, {
    required String fromCode,
    required String toCode,
  }) {
    return _translator.translate(text, fromCode: fromCode, toCode: toCode);
  }

  Future<bool> learnWord(String word) async {
    await _splitter.initialize();
    return _splitter.addCustomWord(word);
  }

  // ===== EXPORT MULTI-PAGINA =====

  Future<String> exportAll({
    required List<ScanPage> pages,
    required String bookTitle,
    required String outputDir,
    required String fontFamily,
    required double marginSize,
    required bool pageBorder,
    required String layoutPreset,
    bool exportPdf = true,
    ProgressCallback? onProgress,
  }) async {
    final nonEmpty = pages.where((p) => !p.isEmpty).toList();
    if (nonEmpty.isEmpty) {
      throw Exception('Nessuna pagina con contenuto da esportare');
    }

    final language = nonEmpty
        .firstWhere((p) => p.lines.isNotEmpty, orElse: () => nonEmpty.first)
        .detectedLanguage;

    final baseName = _computeBaseName(bookTitle, language);

    String finalBase = baseName;
    int suffix = 1;
    while (await Directory(p.join(outputDir, finalBase)).exists()) {
      suffix++;
      finalBase = '${baseName}_$suffix';
    }

    final subDir = Directory(p.join(outputDir, finalBase));
    await subDir.create(recursive: true);

    onProgress?.call(0.10, 'Preparazione immagini...');
    final imageNames = await _copyImages(nonEmpty, subDir.path);

    onProgress?.call(0.20, 'Generazione HTML...');
    await _htmlBuilder.writePages(
      pages: nonEmpty,
      bookTitle: bookTitle,
      baseName: finalBase,
      language: language,
      imageNames: imageNames,
      fontFamily: fontFamily,
      marginSize: marginSize,
      pageBorder: pageBorder,
      layoutPreset: layoutPreset,
      dir: subDir.path,
    );

    onProgress?.call(0.45, 'Generazione TXT...');
    await _txtBuilder.writeMultiPageTxt(
      pages: nonEmpty,
      bookTitle: bookTitle,
      baseName: finalBase,
      dir: subDir.path,
    );

    if (exportPdf) {
      onProgress?.call(0.55, 'Generazione PDF...');
      try {
        await _pdfExporter.exportFromHtml(
          htmlFilePath: p.join(subDir.path, '${finalBase}_print.html'),
          pdfOutputPath: p.join(subDir.path, '$finalBase.pdf'),
        );
        try {
          final f = File(p.join(subDir.path, '${finalBase}_print.html'));
          if (await f.exists()) await f.delete();
        } catch (_) {}
      } catch (_) {}
    }

    onProgress?.call(0.70, 'Creazione ZIM...');
    await _zimExporter.exportToZim(
      htmlFolderPath: subDir.path,
      outputZimPath: p.join(subDir.path, '$finalBase.zim'),
      title: bookTitle,
      language: _toIso639_2(language),
    );

    onProgress?.call(1.0, 'Esportazione completata');
    return subDir.path;
  }

  String _computeBaseName(String bookTitle, String language) {
    final now = DateTime.now();
    final dateStr = '${now.year}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    final safe = bookTitle
        .replaceAll(RegExp(r'[<>:"/\\|?*]'), '')
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .trim();
    final trimmed = safe.replaceAll(RegExp(r'^[._]+|[._]+$'), '');
    final capped = trimmed.length > 80 ? trimmed.substring(0, 80) : trimmed;
    final titlePart = capped.isEmpty ? 'Documento' : capped;
    final langPart = language.isEmpty ? 'und' : language.toLowerCase();
    return '${titlePart}_${dateStr}_$langPart';
  }

  Future<Map<DetectedImage, String>> _copyImages(
    List<ScanPage> pages,
    String dir,
  ) async {
    final result = <DetectedImage, String>{};
    final imagesDir = Directory(p.join(dir, 'images'));
    await imagesDir.create(recursive: true);
    int counter = 0;
    for (final page in pages) {
      for (final img in page.detectedImages) {
        if (!img.included) continue;
        if (img.cropPath == null) continue;
        if (!File(img.cropPath!).existsSync()) continue;
        final ext = p.extension(img.cropPath!);
        final name = 'img_$counter$ext';
        await File(img.cropPath!).copy(p.join(imagesDir.path, name));
        result[img] = 'images/$name';
        counter++;
      }
    }
    return result;
  }

  String _toIso639_2(String code) {
    const map = <String, String>{
      'it': 'ita', 'en': 'eng', 'zh': 'zho',
      'zh-cn': 'zho', 'zh-tw': 'zho', 'ru': 'rus',
      'ar': 'ara', 'fr': 'fra', 'de': 'deu',
      'es': 'spa', 'pt': 'por', 'ja': 'jpn', 'ko': 'kor',
    };
    return map[code.toLowerCase()] ?? 'ita';
  }
}