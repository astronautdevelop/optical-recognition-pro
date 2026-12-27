// lib/controllers/scan_controller.dart
import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import '../document_model.dart';
import '../ocr_models.dart';
import '../pipeline.dart';
import '../summarization_service.dart';
import 'ui_controller.dart' show LogLevel;

typedef ProgressStartCb = void Function();
typedef ProgressUpdateCb = void Function(double, String);
typedef ProgressEndCb = void Function();
typedef LogCb = void Function(String, {LogLevel level});

class ScanController extends ChangeNotifier {
  final DocumentPipeline _pipeline;
  final SummarizationService _summarizer;
  final ProgressStartCb onProgressStart;
  final ProgressUpdateCb onProgressUpdate;
  final ProgressEndCb onProgressEnd;
  final LogCb onLog;

  static const int kMaxPages = 50;

  final List<ScanPage> _pages = [ScanPage()];
  int _currentPageIndex = 0;
  String _bookTitle = 'Documento scansionato';
  bool _drawMode = false;
  OcrModel _ocrModel = OcrModel.auto;

  ScanController({
    required DocumentPipeline pipeline,
    required SummarizationService summarizer,
    required this.onProgressStart,
    required this.onProgressUpdate,
    required this.onProgressEnd,
    required this.onLog,
  })  : _pipeline = pipeline,
        _summarizer = summarizer;

  // ===== OCR model =====
  OcrModel get ocrModel => _ocrModel;
  void setOcrModel(OcrModel m) {
    if (_ocrModel == m) return;
    _ocrModel = m;
    notifyListeners();
  }

  // ===== Pagine =====
  List<ScanPage> get pages => List.unmodifiable(_pages);
  int get currentPageIndex => _currentPageIndex;
  ScanPage get currentPage => _pages[_currentPageIndex];
  String get bookTitle => _bookTitle;

  void setBookTitle(String t) {
    _bookTitle = t;
    notifyListeners();
  }

  void selectPage(int i) {
    if (i < 0 || i >= _pages.length) return;
    if (_currentPageIndex == i) return;
    _currentPageIndex = i;
    _drawMode = false;
    notifyListeners();
  }

  Future<void> addPage() async {
    if (_pages.length >= kMaxPages) {
      onLog('Limite massimo di $kMaxPages pagine raggiunto',
          level: LogLevel.warning);
      return;
    }
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result?.files.single.path == null) return;
    _pages.add(ScanPage(imagePath: result!.files.single.path));
    _currentPageIndex = _pages.length - 1;
    _drawMode = false;
    notifyListeners();
    onLog('Pagina aggiunta (${_pages.length} totali)', level: LogLevel.info);
  }

  void removePage(int i) {
    if (_pages.length <= 1) {
      onLog('Deve rimanere almeno una pagina', level: LogLevel.warning);
      return;
    }
    if (i < 0 || i >= _pages.length) return;
    _pages.removeAt(i);
    if (_currentPageIndex >= _pages.length) {
      _currentPageIndex = _pages.length - 1;
    } else if (_currentPageIndex > i) {
      _currentPageIndex--;
    }
    _drawMode = false;
    notifyListeners();
    onLog('Pagina ${i + 1} rimossa', level: LogLevel.info);
  }

  void reorderPages(int from, int to) {
    if (from < 0 || from >= _pages.length) return;
    if (to < 0 || to >= _pages.length) return;
    if (from == to) return;
    final page = _pages.removeAt(from);
    _pages.insert(to, page);
    if (_currentPageIndex == from) {
      _currentPageIndex = to;
    } else if (from < _currentPageIndex && to >= _currentPageIndex) {
      _currentPageIndex--;
    } else if (from > _currentPageIndex && to <= _currentPageIndex) {
      _currentPageIndex++;
    }
    notifyListeners();
  }

  // ===== Getter delegati =====
  String? get imagePath => currentPage.imagePath;
  List<GroupedLine> get spanLines => currentPage.spanLines;
  List<GroupedLine> get leftLines => currentPage.leftLines;
  List<GroupedLine> get rightLines => currentPage.rightLines;
  List<DetectedImage> get detectedImages => currentPage.detectedImages;
  int get detectedColumns => currentPage.detectedColumns;
  double get columnBoundaryX => currentPage.columnBoundaryX;
  String? get summary => currentPage.summary;
  String get currentLanguage => currentPage.detectedLanguage;
  List<GroupedLine> get lines => currentPage.lines;
  List<Rect> get manualImageRects => currentPage.manualImageRects;

  // ===== Draw mode =====
  bool get drawMode => _drawMode;
  void toggleDrawMode() {
    _drawMode = !_drawMode;
    notifyListeners();
  }

  void addManualImageRect(Rect r) {
    currentPage.manualImageRects.add(r);
    _drawMode = false;
    notifyListeners();
  }

  void removeManualImageRect(int idx) {
    if (idx < 0 || idx >= currentPage.manualImageRects.length) return;
    currentPage.manualImageRects.removeAt(idx);
    notifyListeners();
  }

  void clearManualImageRects() {
    currentPage.manualImageRects.clear();
    notifyListeners();
  }

  void toggleImageInclusion(int index) {
    if (index < 0 || index >= currentPage.detectedImages.length) return;
    final list = currentPage.detectedImages;
    list[index] = list[index].copyWith(included: !list[index].included);
    notifyListeners();
  }

  // ===== Azioni =====
  Future<void> pickImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result?.files.single.path != null) {
      final page = currentPage;
      page.imagePath = result!.files.single.path;
      page.spanLines = [];
      page.leftLines = [];
      page.rightLines = [];
      page.detectedImages = [];
      page.manualImageRects.clear();
      page.detectedColumns = 1;
      page.columnBoundaryX = 0;
      page.summary = null;
      page.detectedLanguage = 'it';
      _drawMode = false;
      notifyListeners();
      onLog('Documento caricato (pagina ${_currentPageIndex + 1})',
          level: LogLevel.info);
    }
  }

  Future<void> loadDroppedImages(List<String> paths) async {
    final valid = paths.where(_isImageFile).toList();
    if (valid.isEmpty) {
      onLog('Nessuna immagine valida trascinata', level: LogLevel.warning);
      return;
    }

    if (valid.length == 1 && currentPage.isEmpty) {
      final page = currentPage;
      page.imagePath = valid.first;
      page.spanLines = [];
      page.leftLines = [];
      page.rightLines = [];
      page.detectedImages = [];
      page.manualImageRects.clear();
      page.detectedColumns = 1;
      page.columnBoundaryX = 0;
      page.summary = null;
      page.detectedLanguage = 'it';
      _drawMode = false;
      notifyListeners();
      onLog('Documento caricato da drop', level: LogLevel.info);
      return;
    }

    int added = 0;
    for (final path in valid) {
      if (_pages.length >= kMaxPages) break;
      _pages.add(ScanPage(imagePath: path));
      added++;
    }
    if (added > 0) {
      _currentPageIndex = _pages.length - 1;
      _drawMode = false;
      notifyListeners();
      onLog('$added pagine aggiunte da drop', level: LogLevel.info);
    }
    if (added < valid.length) {
      onLog('Limite massimo $kMaxPages pagine raggiunto',
          level: LogLevel.warning);
    }
  }

  bool _isImageFile(String path) {
    final ext = path.toLowerCase();
    return ext.endsWith('.png') ||
        ext.endsWith('.jpg') ||
        ext.endsWith('.jpeg') ||
        ext.endsWith('.bmp') ||
        ext.endsWith('.webp');
  }

  Future<void> runScan() async {
    final page = currentPage;
    if (page.imagePath == null) {
      onLog('Seleziona prima un documento', level: LogLevel.warning);
      return;
    }
    onProgressStart();
    try {
      final result = await _pipeline.scanOnly(
        page.imagePath!,
        manualImageRects: List<Rect>.from(page.manualImageRects),
        ocrModel: _ocrModel,
        onProgress: (v, m) => onProgressUpdate(v, m),
      );
      page.spanLines = result.spanLines;
      page.leftLines = result.leftLines;
      page.rightLines = result.rightLines;
      page.detectedImages = result.images;
      page.detectedColumns = result.detectedColumns;
      page.columnBoundaryX = result.columnBoundaryX;
      page.summary = result.summary;
      page.detectedLanguage = result.detectedLanguage;
      notifyListeners();
      onLog(
          'Scansione completata (pagina ${_currentPageIndex + 1}, ${result.blocks.length} blocchi)',
          level: LogLevel.success);
      onLog('Modello OCR: ${result.ocrModelUsed ?? "n/d"}', level: LogLevel.info);
      onLog('Lingua rilevata: ${result.detectedLanguage}', level: LogLevel.info);
      if (page.detectedColumns > 1) {
        onLog('Rilevate ${page.detectedColumns} colonne', level: LogLevel.info);
      }
      if (page.detectedImages.isNotEmpty) {
        onLog('Rilevate ${page.detectedImages.length} immagini',
            level: LogLevel.info);
      }
      for (final w in result.warnings) {
        onLog(w, level: LogLevel.warning);
      }

      onProgressEnd();
      unawaited(generateSummaryForPage(page));
    } catch (e) {
      onLog('Errore scansione: $e', level: LogLevel.error);
      onProgressEnd();
    }
  }

  Future<void> generateSummaryForPage(ScanPage page) async {
    if (page.lines.isEmpty) return;
    final fullText = page.lines.map((l) => l.text).join(' ');
    if (fullText.trim().length < 100) return;
    try {
      final summary = await _summarizer.summarize(
        fullText,
        language: page.detectedLanguage,
        sentences: 3,
      );
      if (summary.isNotEmpty) {
        page.summary = summary;
        notifyListeners();
        if (identical(page, currentPage)) {
          onLog('Riassunto generato', level: LogLevel.success);
        }
      }
    } catch (e) {
      if (identical(page, currentPage)) {
        onLog('Riassunto non disponibile: $e', level: LogLevel.warning);
      }
    }
  }

  Future<bool> learnWord(String word) async {
    final w = word.trim().toLowerCase();
    if (w.isEmpty) return false;
    try {
      final ok = await _pipeline.learnWord(w);
      if (ok) {
        onLog('Parola "$w" aggiunta al dizionario', level: LogLevel.success);
      } else {
        onLog('Parola "$w" già presente o non valida', level: LogLevel.warning);
      }
      return ok;
    } catch (e) {
      onLog('Errore salvataggio parola: $e', level: LogLevel.error);
      return false;
    }
  }
}