// lib/app_state.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'document_model.dart';
import 'ocr_models.dart';
import 'pipeline.dart';
import 'summarization_service.dart';
import 'controllers/scan_controller.dart';
import 'controllers/export_controller.dart';
import 'controllers/translation_controller.dart';
import 'controllers/ui_controller.dart';

export 'controllers/ui_controller.dart' show LogLevel, LogEntry;
export 'ocr_models.dart' show OcrModel, OcrModelLabel;

class AppState extends ChangeNotifier {
  final DocumentPipeline _pipeline = DocumentPipeline();
  final SummarizationService _summarizer = SummarizationService();

  static const int kMaxPages = 50;

  // ===== Stato processo =====
  bool _isProcessing = false;
  double _progress = 0;
  String _progressMessage = '';
  DateTime? _processStartTime;

  bool get isProcessing => _isProcessing;
  double get progress => _progress;
  String get progressMessage => _progressMessage;
  DateTime? get processStartTime => _processStartTime;

  int? get etaSeconds {
    if (_processStartTime == null || _progress <= 0.05 || !_isProcessing) {
      return null;
    }
    final elapsed = DateTime.now().difference(_processStartTime!).inSeconds;
    if (elapsed < 1) return null;
    final remaining = (elapsed * (1 - _progress) / _progress).round();
    if (remaining < 0) return 0;
    if (remaining > 3600) return null;
    return remaining;
  }

  // ===== Controller =====
  late final UiController ui;
  late final ScanController scan;
  late final ExportController exporter;
  late final TranslationController translator;

  AppState() {
    ui = UiController();

    scan = ScanController(
      pipeline: _pipeline,
      summarizer: _summarizer,
      onProgressStart: _startProcessing,
      onProgressUpdate: _updateProgress,
      onProgressEnd: _endProcessing,
      onLog: _log,
    );

    exporter = ExportController(
      pipeline: _pipeline,
      pagesProvider: () => scan.pages,
      bookTitleProvider: () => scan.bookTitle,
      fontFamilyProvider: () => ui.fontFamily,
      marginSizeProvider: () => ui.marginSize,
      pageBorderProvider: () => ui.pageBorder,
      layoutPresetProvider: () => ui.layoutPreset,
      onProgressStart: _startProcessing,
      onProgressUpdate: _updateProgress,
      onProgressEnd: _endProcessing,
      onLog: _log,
    );

    translator = TranslationController(
      pipeline: _pipeline,
      pagesProvider: () => scan.pages,
      onGenerateSummary: scan.generateSummaryForPage,
      onProgressStart: _startProcessing,
      onProgressUpdate: _updateProgress,
      onProgressEnd: _endProcessing,
      onLog: _log,
    );

    ui.addListener(notifyListeners);
    scan.addListener(notifyListeners);
    exporter.addListener(notifyListeners);
    translator.addListener(notifyListeners);
  }

  void _log(String msg, {LogLevel level = LogLevel.info}) =>
      ui.addLog(msg, level: level);

  void _startProcessing() {
    _isProcessing = true;
    _processStartTime = DateTime.now();
    _progress = 0;
    _progressMessage = 'Avvio...';
    notifyListeners();
  }

  void _updateProgress(double v, String m) {
    _progress = v;
    _progressMessage = m;
    notifyListeners();
  }

  void _endProcessing() {
    _isProcessing = false;
    _processStartTime = null;
    notifyListeners();
  }

  // ===== Getter delegati =====

  // Scan
  List<ScanPage> get pages => scan.pages;
  int get currentPageIndex => scan.currentPageIndex;
  ScanPage get currentPage => scan.currentPage;
  String get bookTitle => scan.bookTitle;
  String? get imagePath => scan.imagePath;
  List<GroupedLine> get spanLines => scan.spanLines;
  List<GroupedLine> get leftLines => scan.leftLines;
  List<GroupedLine> get rightLines => scan.rightLines;
  List<DetectedImage> get detectedImages => scan.detectedImages;
  int get detectedColumns => scan.detectedColumns;
  double get columnBoundaryX => scan.columnBoundaryX;
  String? get summary => scan.summary;
  String get currentLanguage => scan.currentLanguage;
  List<GroupedLine> get lines => scan.lines;
  List<Rect> get manualImageRects => scan.manualImageRects;
  bool get drawMode => scan.drawMode;
  OcrModel get ocrModel => scan.ocrModel;

  // Export
  String? get lastExportDir => exporter.lastExportDir;

  // UI
  ThemeMode get themeMode => ui.themeMode;
  String get fontFamily => ui.fontFamily;
  double get marginSize => ui.marginSize;
  bool get pageBorder => ui.pageBorder;
  String get layoutPreset => ui.layoutPreset;
  bool get logExpanded => ui.logExpanded;
  LogLevel? get logFilter => ui.logFilter;
  List<LogEntry> get logs => ui.logs;
  List<LogEntry> get filteredLogs => ui.filteredLogs;
  bool get summaryExpanded => ui.summaryExpanded;

  // ===== Metodi delegati =====

  // Scan
  void setBookTitle(String t) => scan.setBookTitle(t);
  void selectPage(int i) => scan.selectPage(i);
  Future<void> addPage() => scan.addPage();
  void removePage(int i) => scan.removePage(i);
  void reorderPages(int from, int to) => scan.reorderPages(from, to);
  void toggleDrawMode() => scan.toggleDrawMode();
  void addManualImageRect(Rect r) => scan.addManualImageRect(r);
  void removeManualImageRect(int idx) => scan.removeManualImageRect(idx);
  void clearManualImageRects() => scan.clearManualImageRects();
  void toggleImageInclusion(int index) => scan.toggleImageInclusion(index);
  Future<void> pickImage() => scan.pickImage();
  Future<void> loadDroppedImages(List<String> paths) =>
      scan.loadDroppedImages(paths);
  Future<void> runScan() => scan.runScan();
  Future<bool> learnWord(String word) => scan.learnWord(word);
  void setOcrModel(OcrModel m) => scan.setOcrModel(m);

  // Export
  Future<void> runExport() => exporter.runExport();
  Future<void> openLastExportFolder() => exporter.openLastExportFolder();

  // Translation
  Future<void> translateDocument(String targetCode) =>
      translator.translateDocument(targetCode);

  // UI
  void toggleTheme() => ui.toggleTheme();
  void setFontFamily(String f) => ui.setFontFamily(f);
  void setMarginSize(double m) => ui.setMarginSize(m);
  void setPageBorder(bool v) => ui.setPageBorder(v);
  void setLayoutPreset(String v) => ui.setLayoutPreset(v);
  void toggleLogExpanded() => ui.toggleLogExpanded();
  void setLogFilter(LogLevel? l) => ui.setLogFilter(l);
  void addLog(String message, {LogLevel level = LogLevel.info}) =>
      ui.addLog(message, level: level);
  void clearLogs() => ui.clearLogs();
  void toggleSummaryExpanded() => ui.toggleSummaryExpanded();
}