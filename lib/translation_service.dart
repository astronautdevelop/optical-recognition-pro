// lib/translation_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class TranslationServiceWrapper {
  String? _scriptPath;

  Future<String> _ensureScriptExtracted() async {
    if (_scriptPath != null) return _scriptPath!;
    final tempDir = await getTemporaryDirectory();
    final scriptPath = p.join(tempDir.path, 'translate.py');
    final data = await rootBundle.load('assets/tools/translate.py');
    await File(scriptPath).writeAsBytes(data.buffer.asUint8List());
    _scriptPath = scriptPath;
    return scriptPath;
  }

  Future<String> translate(
    String text, {
    required String fromCode,
    required String toCode,
  }) async {
    if (text.trim().isEmpty) return text;
    final from = _normalizeLangCode(fromCode);
    final to = _normalizeLangCode(toCode);
    if (from == to) return text;

    final script = await _ensureScriptExtracted();
    final result = await Process.run(
      'python',
      [script, '--text', text, '--from', from, '--to', to],
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
      environment: {'PYTHONIOENCODING': 'utf-8'},
    );

    if (result.exitCode != 0) {
      throw Exception('Errore traduzione: ${result.stderr}');
    }
    return result.stdout.toString().trim();
  }

  String _normalizeLangCode(String code) {
    final c = code.toLowerCase();
    const map = {
      'ita': 'it', 'eng': 'en', 'zho': 'zh', 'chi': 'zh',
      'fra': 'fr', 'deu': 'de', 'spa': 'es', 'por': 'pt',
      'rus': 'ru', 'jpn': 'ja', 'kor': 'ko', 'ara': 'ar',
      'nld': 'nl', 'pol': 'pl', 'swe': 'sv', 'tur': 'tr',
    };
    return map[c] ?? c;
  }
}