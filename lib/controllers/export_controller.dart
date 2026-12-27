// lib/controllers/export_controller.dart
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import '../document_model.dart';
import '../pipeline.dart';
import 'ui_controller.dart' show LogLevel;
import 'scan_controller.dart' show ProgressStartCb, ProgressUpdateCb, ProgressEndCb, LogCb;

typedef PagesProvider = List<ScanPage> Function();
typedef StringProvider = String Function();
typedef DoubleProvider = double Function();
typedef BoolProvider = bool Function();

class ExportController extends ChangeNotifier {
  final DocumentPipeline _pipeline;
  final PagesProvider pagesProvider;
  final StringProvider bookTitleProvider;
  final StringProvider fontFamilyProvider;
  final DoubleProvider marginSizeProvider;
  final BoolProvider pageBorderProvider;
  final StringProvider layoutPresetProvider;
  final ProgressStartCb onProgressStart;
  final ProgressUpdateCb onProgressUpdate;
  final ProgressEndCb onProgressEnd;
  final LogCb onLog;

  String? _lastExportDir;
  String? get lastExportDir => _lastExportDir;

  ExportController({
    required DocumentPipeline pipeline,
    required this.pagesProvider,
    required this.bookTitleProvider,
    required this.fontFamilyProvider,
    required this.marginSizeProvider,
    required this.pageBorderProvider,
    required this.layoutPresetProvider,
    required this.onProgressStart,
    required this.onProgressUpdate,
    required this.onProgressEnd,
    required this.onLog,
  }) : _pipeline = pipeline;

  Future<void> runExport() async {
    final pages = pagesProvider();
    if (pages.every((p) => p.lines.isEmpty)) {
      onLog('Nessun documento da esportare', level: LogLevel.warning);
      return;
    }
    final dir = await FilePicker.platform.getDirectoryPath();
    if (dir == null) return;

    onProgressStart();
    try {
      final outDir = await _pipeline.exportAll(
        pages: List<ScanPage>.from(pages),
        bookTitle: bookTitleProvider(),
        outputDir: dir,
        fontFamily: fontFamilyProvider(),
        marginSize: marginSizeProvider(),
        pageBorder: pageBorderProvider(),
        layoutPreset: layoutPresetProvider(),
        onProgress: (v, m) => onProgressUpdate(v, m),
      );
      _lastExportDir = outDir;
      notifyListeners();
      onLog('Documento esportato in $outDir', level: LogLevel.success);
    } catch (e) {
      onLog('Errore esportazione: $e', level: LogLevel.error);
    } finally {
      onProgressEnd();
    }
  }

  Future<void> openLastExportFolder() async {
    final dir = _lastExportDir;
    if (dir == null) return;
    try {
      if (Platform.isWindows) {
        await Process.run('explorer', [dir]);
      } else if (Platform.isMacOS) {
        await Process.run('open', [dir]);
      } else {
        await Process.run('xdg-open', [dir]);
      }
    } catch (e) {
      onLog('Impossibile aprire la cartella: $e', level: LogLevel.warning);
    }
  }
}