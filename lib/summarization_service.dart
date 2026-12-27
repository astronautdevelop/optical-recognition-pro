// lib/summarization_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class SummarizationService {
  String? _scriptPath;

  Future<String> _ensureScript() async {
    if (_scriptPath != null) return _scriptPath!;
    final tempDir = await getTemporaryDirectory();
    final path = p.join(tempDir.path, 'summarize.py');
    final data = await rootBundle.load('assets/tools/summarize.py');
    await File(path).writeAsBytes(data.buffer.asUint8List());
    _scriptPath = path;
    return path;
  }

  Future<String> summarize(
    String text, {
    String language = 'it',
    int sentences = 3,
  }) async {
    if (text.trim().length < 100) return '';

    final script = await _ensureScript();
    final result = await Process.run(
      'python',
      [
        script,
        '--text', text,
        '--lang', language,
        '--sentences', sentences.toString(),
      ],
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
      environment: {'PYTHONIOENCODING': 'utf-8'},
    );

    if (result.exitCode != 0) {
      final err = (result.stderr as String).trim();
      if (result.exitCode == 2) {
        throw Exception('sumy non installato. Esegui: pip install sumy');
      }
      if (result.exitCode == 3) {
        throw Exception(
          'Tokenizer NLTK mancante. Esegui una volta:\n'
          'python -c "import nltk; nltk.download(\'punkt_tab\')"',
        );
      }
      throw Exception('sumy error: $err');
    }

    return (result.stdout as String).trim();
  }
}