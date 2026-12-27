// lib/model_manager.dart
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'model_download_service.dart';
import 'model_urls.dart';
import 'ocr_models.dart';

typedef DownloadProgress = void Function(double value, String message);

class ModelManager {
  static final ModelManager _instance = ModelManager._();
  factory ModelManager() => _instance;
  ModelManager._();

  final ModelDownloadService _service = ModelDownloadService();
  Directory? _cachedDir;

  static const List<_ModelSpec> _baseSpecs = [
    _ModelSpec('det.onnx', ModelUrls.det, 5 * 1024 * 1024),
    _ModelSpec('ppocrv6_medium_rec.onnx', ModelUrls.medium, 76 * 1024 * 1024),
  ];

  static const Map<String, _ModelSpec> _optionalSpecs = {
    'arabic': _ModelSpec(
        'arabic_mobile_rec.onnx', ModelUrls.arabic, 8 * 1024 * 1024),
    'cyrillic': _ModelSpec(
        'cyrillic_mobile_rec.onnx', ModelUrls.cyrillic, 8 * 1024 * 1024),
  };

  Future<Directory> modelsDir() async {
    if (_cachedDir != null) return _cachedDir!;
    final support = await getApplicationSupportDirectory();
    final dir = Directory(p.join(support.path, 'models'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _cachedDir = dir;
    return dir;
  }

  Future<bool> isPresent(String fileName) async {
    final dir = await modelsDir();
    return File(p.join(dir.path, fileName)).exists();
  }

  Future<bool> hasAllBase() async {
    for (final s in _baseSpecs) {
      if (!await isPresent(s.fileName)) return false;
    }
    return true;
  }

  /// FIX: ritorna true se il file è in `models/` OPPURE negli asset.
  /// Se presente solo negli asset, lo copia silenziosamente in `models/`.
  Future<bool> hasOptional(String key) async {
    final spec = _optionalSpecs[key];
    if (spec == null) return false;
    if (await isPresent(spec.fileName)) return true;
    final dir = await modelsDir();
    final dest = p.join(dir.path, spec.fileName);
    return _tryCopyFromAssets(spec.fileName, dest);
  }

  Future<Set<String>> availableOptionalModels() async {
    final result = <String>{};
    for (final key in _optionalSpecs.keys) {
      if (await hasOptional(key)) {
        result.add(key);
      }
    }
    return result;
  }

  String? optionalKeyForModel(OcrModel model) {
    switch (model) {
      case OcrModel.arabic:
        return 'arabic';
      case OcrModel.cyrillic:
        return 'cyrillic';
      default:
        return null;
    }
  }

  Future<void> ensureBaseModels({DownloadProgress? onProgress}) async {
    final dir = await modelsDir();
    final totalBytes = _baseSpecs.fold<int>(0, (a, s) => a + s.approxBytes);
    int doneBytes = 0;

    print('[ModelManager] modelsDir: ${dir.path}');

    for (final spec in _baseSpecs) {
      final dest = p.join(dir.path, spec.fileName);

      if (await File(dest).exists()) {
        doneBytes += spec.approxBytes;
        onProgress?.call(doneBytes / totalBytes, '${spec.fileName} ✓');
        continue;
      }

      if (await _tryCopyFromAssets(spec.fileName, dest)) {
        doneBytes += spec.approxBytes;
        onProgress?.call(doneBytes / totalBytes, '${spec.fileName} ✓');
        print('[ModelManager] ${spec.fileName} copiato da assets');
        continue;
      }

      if (spec.url.isEmpty || spec.url.contains('TUO_USERNAME')) {
        throw StateError(
          'URL non configurato per ${spec.fileName}.\n'
          'Configura lib/model_urls.dart oppure carica il file in:\n${dir.path}',
        );
      }

      print('[ModelManager] Download ${spec.fileName} da ${spec.url}');
      await _service.download(
        url: spec.url,
        destPath: dest,
        onProgress: (v, _) {
          final current = doneBytes + spec.approxBytes * (v < 0 ? 0 : v);
          onProgress?.call(
              current / totalBytes, 'Download ${spec.fileName}...');
        },
      );
      doneBytes += spec.approxBytes;
      onProgress?.call(doneBytes / totalBytes, '${spec.fileName} ✓');
    }
  }

  Future<void> ensureOptional(String key,
      {DownloadProgress? onProgress}) async {
    final spec = _optionalSpecs[key];
    if (spec == null) {
      throw ArgumentError('Modello opzionale sconosciuto: $key');
    }
    final dir = await modelsDir();
    final dest = p.join(dir.path, spec.fileName);

    if (await File(dest).exists()) return;

    if (await _tryCopyFromAssets(spec.fileName, dest)) {
      print('[ModelManager] ${spec.fileName} copiato da assets');
      return;
    }

    if (spec.url.isEmpty || spec.url.contains('TUO_USERNAME')) {
      throw StateError(
          'URL non configurato per ${spec.fileName}.\nVedi lib/model_urls.dart');
    }

    await _service.download(
      url: spec.url,
      destPath: dest,
      onProgress: (v, _) =>
          onProgress?.call(v < 0 ? 0 : v, 'Download ${spec.fileName}...'),
    );
  }

  Future<bool> _tryCopyFromAssets(String fileName, String destPath) async {
    try {
      final data = await rootBundle.load('assets/models/$fileName');
      await File(destPath).writeAsBytes(data.buffer.asUint8List());
      return true;
    } catch (_) {
      return false;
    }
  }
}

class _ModelSpec {
  final String fileName;
  final String url;
  final int approxBytes;
  const _ModelSpec(this.fileName, this.url, this.approxBytes);
}