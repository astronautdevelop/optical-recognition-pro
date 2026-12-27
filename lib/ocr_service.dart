// lib/ocr_service.dart
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:pp_ocr/pp_ocr.dart';
import 'ocr_models.dart';
import 'model_manager.dart';

class _ModelSpec {
  final String key;
  final String recFile;
  final String dictFile;
  const _ModelSpec(this.key, this.recFile, this.dictFile);
}

class OcrService {
  final PaddleOcr _ocr = PaddleOcr();
  final ModelManager _models = ModelManager();

  bool _initialized = false;
  String? _modelDir;
  String? _loadedKey;
  String? _lastModelUsed;
  String? get lastModelUsed => _lastModelUsed;

  static const _specMedium = _ModelSpec(
      'medium', 'ppocrv6_medium_rec.onnx', 'ppocr_v6_dict.txt');
  static const _specArabic = _ModelSpec(
      'arabic', 'arabic_mobile_rec.onnx', 'ppocrv5_arabic_dict.txt');
  static const _specCyrillic = _ModelSpec(
      'cyrillic', 'cyrillic_mobile_rec.onnx', 'ppocrv5_cyrillic_dict.txt');

  static const _dicts = [
    'ppocr_v6_dict.txt',
    'ppocrv5_arabic_dict.txt',
    'ppocrv5_cyrillic_dict.txt',
  ];

  Future<void> initialize() async {
    if (_initialized) return;
    _modelDir = (await _models.modelsDir()).path;
    await _ensureDictsInModelDir();
    _initialized = true;
    print('[OCR] modelDir: $_modelDir');
  }

  Future<void> _ensureDictsInModelDir() async {
    for (final dict in _dicts) {
      final dest = File(p.join(_modelDir!, dict));
      if (await dest.exists()) continue;
      try {
        final data = await rootBundle.load('assets/models/$dict');
        await dest.writeAsBytes(data.buffer.asUint8List());
      } catch (_) {
        // dict mancante nell'asset: silenzioso
      }
    }
  }

  Future<bool> _ensureModelLoaded(_ModelSpec spec) async {
    if (_loadedKey == spec.key) return true;

    final detPath = p.join(_modelDir!, 'det.onnx');
    final recPath = p.join(_modelDir!, spec.recFile);
    final dictPath = p.join(_modelDir!, spec.dictFile);

    if (!await File(detPath).exists()) {
      print('[OCR] det.onnx mancante');
      return false;
    }
    if (!await File(recPath).exists()) {
      print('[OCR] ${spec.key}: ${spec.recFile} mancante');
      return false;
    }
    if (!await File(dictPath).exists()) {
      print('[OCR] ${spec.key}: ${spec.dictFile} mancante');
      return false;
    }

    if (_loadedKey != null) {
      try {
        _ocr.dispose();
        print('[OCR] engine disposed (era $_loadedKey)');
      } catch (e) {
        print('[OCR] dispose failed: $e');
      }
      _loadedKey = null;
    }

    try {
      final ok = await _ocr.initialize(
        detModelPath: detPath,
        recModelPath: recPath,
        dictPath: dictPath,
      );
      if (!ok) {
        print('[OCR] ${spec.key}: initialize() → false');
        return false;
      }
      _loadedKey = spec.key;
      print('[OCR] ${spec.key} caricato (engine re-init)');
      return true;
    } catch (e) {
      print('[OCR] ${spec.key} init failed: $e');
      return false;
    }
  }

  Future<List<OcrResult>> recognize(
    String imagePath, {
    OcrModel model = OcrModel.auto,
  }) async {
    await initialize();

    _ModelSpec target;
    String labelUsed;
    switch (model) {
      case OcrModel.auto:
      case OcrModel.medium:
        target = _specMedium;
        labelUsed = 'medium';
        break;
      case OcrModel.arabic:
        target = _specArabic;
        labelUsed = 'arabic';
        break;
      case OcrModel.cyrillic:
        target = _specCyrillic;
        labelUsed = 'cyrillic';
        break;
    }

    var loaded = await _ensureModelLoaded(target);
    if (!loaded && target.key != 'medium') {
      print('[OCR] ${target.key} non caricabile → fallback medium');
      final prev = labelUsed;
      target = _specMedium;
      labelUsed = 'medium ($prev fallback)';
      loaded = await _ensureModelLoaded(target);
    }
    if (!loaded) {
      throw StateError(
          'OCR: nessun modello caricabile (anche medium fallito). '
          'Verifica i file in $_modelDir');
    }

    _lastModelUsed = labelUsed;
    return await _ocr.recognizeImage(imagePath);
  }
}