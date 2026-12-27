// lib/word_splitter.dart
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class WordSplitter {
  Set<String>? _italianWords;
  Set<String>? _englishWords;
  Set<String>? _customWords;
  File? _customWordsFile;
  bool _initialized = false;

  static const double _costItalian = 1.0;
  static const double _costEnglish = 1.5;
  static const double _costUnknown = 10.0;

  // FASE 5.2.1: separa numeri da lettere (Latin + Cyrillic)
  // Arabo e CJK non sono toccati (nessun match).
  static final _letterDigitRe =
      RegExp(r'([A-Za-z\u00C0-\u024F\u0400-\u04FF])(\d)');
  static final _digitLetterRe =
      RegExp(r'(\d)([A-Za-z\u00C0-\u024F\u0400-\u04FF])');

  Future<void> initialize() async {
    if (_initialized) return;

    _italianWords = await _loadSet('assets/dictionaries/italian_words.txt');
    _englishWords = await _loadSet('assets/dictionaries/english_words.txt');

    final bundledCustom = await _loadSet('assets/dictionaries/custom_words.txt');
    _customWordsFile = await _resolveCustomWordsFile();
    final userCustom = await _loadUserCustomWords(_customWordsFile!);
    _customWords = {...bundledCustom, ...userCustom};

    _initialized = true;
  }

  Future<File> _resolveCustomWordsFile() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'kiwix_scanner'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return File(p.join(dir.path, 'custom_words.txt'));
  }

  Future<Set<String>> _loadUserCustomWords(File file) async {
    if (!await file.exists()) return {};
    try {
      final data = await file.readAsString();
      return data
          .split('\n')
          .map((w) => w.trim().toLowerCase())
          .where((w) => w.isNotEmpty && !w.startsWith('#'))
          .toSet();
    } catch (_) {
      return {};
    }
  }

  Future<bool> addCustomWord(String word) async {
    final w = word.trim().toLowerCase();
    if (w.isEmpty) return false;
    await initialize();
    if (_italianWords!.contains(w)) return false;
    if (_englishWords!.contains(w)) return false;
    if (_customWords!.contains(w)) return false;

    try {
      await _customWordsFile!.writeAsString(
        '$w\n',
        mode: FileMode.append,
        flush: true,
      );
      _customWords!.add(w);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Set<String>> _loadSet(String assetPath) async {
    try {
      final data = await rootBundle.loadString(assetPath);
      return data
          .split('\n')
          .map((w) => w.trim().toLowerCase())
          .where((w) => w.isNotEmpty && !w.startsWith('#'))
          .toSet();
    } catch (_) {
      return {};
    }
  }

  bool isWordInDictionary(String word) {
    final w = word.toLowerCase();
    return (_italianWords?.contains(w) ?? false) ||
        (_englishWords?.contains(w) ?? false) ||
        (_customWords?.contains(w) ?? false);
  }

  String _separateDigitsAndLetters(String input) {
    var out =
        input.replaceAllMapped(_letterDigitRe, (m) => '${m[1]} ${m[2]}');
    out = out.replaceAllMapped(_digitLetterRe, (m) => '${m[1]} ${m[2]}');
    return out;
  }

  String split(String input) {
    if (input.isEmpty) return input;

    // FASE 5.2.1: separa numeri da lettere (vale anche per cirillico)
    input = _separateDigitsAndLetters(input);

    // Skip se il testo non contiene lettere latine (arabo, cirillico, CJK):
    // il DP è tarato solo su IT/EN e distruggerebbe il testo.
    if (!_containsLatinLetters(input)) return input;

    if (_italianWords == null ||
        (_italianWords!.isEmpty &&
            _englishWords!.isEmpty &&
            _customWords!.isEmpty)) {
      return input;
    }

    final segments = <String>[];
    final separators = <String>[];
    final buffer = StringBuffer();
    int i = 0;

    while (i < input.length) {
      final ch = input[i];
      if (_isLetter(ch)) {
        buffer.write(ch);
        i++;
      } else {
        if (buffer.isNotEmpty) {
          segments.add(buffer.toString());
          buffer.clear();
        }
        final sepBuf = StringBuffer();
        while (i < input.length && !_isLetter(input[i])) {
          sepBuf.write(input[i]);
          i++;
        }
        separators.add(sepBuf.toString());
      }
    }
    if (buffer.isNotEmpty) segments.add(buffer.toString());

    final result = StringBuffer();
    for (int s = 0; s < segments.length; s++) {
      final seg = segments[s];
      final splitSeg = _dpSplit(seg);
      result.write(splitSeg);
      if (s < separators.length) {
        result.write(separators[s]);
      }
    }

    return result.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  bool _containsLatinLetters(String s) {
    for (final c in s.runes) {
      if ((c >= 0x0041 && c <= 0x005A) ||
          (c >= 0x0061 && c <= 0x007A) ||
          (c >= 0x00C0 && c <= 0x024F)) {
        return true;
      }
    }
    return false;
  }

  String _dpSplit(String segment) {
    final n = segment.length;
    if (n == 0) return '';

    final dp = List<double>.filled(n + 1, double.infinity);
    final choice = List<int>.filled(n + 1, -1);
    dp[0] = 0;

    for (int i = 1; i <= n; i++) {
      for (int j = 0; j < i; j++) {
        if (dp[j] == double.infinity) continue;
        final word = segment.substring(j, i).toLowerCase();
        final cost = _wordCost(word);
        final total = dp[j] + cost;
        if (total < dp[i]) {
          dp[i] = total;
          choice[i] = j;
        }
      }
    }

    final words = <String>[];
    int pos = n;
    while (pos > 0) {
      final start = choice[pos];
      if (start < 0) return segment;
      words.add(segment.substring(start, pos));
      pos = start;
    }

    final result = <String>[];
    for (int k = words.length - 1; k >= 0; k--) {
      result.add(words[k]);
    }
    return result.join(' ');
  }

  double _wordCost(String word) {
    if (_italianWords?.contains(word) ?? false) return _costItalian;
    if (_customWords?.contains(word) ?? false) return _costItalian;
    if (_englishWords?.contains(word) ?? false) return _costEnglish;
    return _costUnknown + word.length * 0.1;
  }

  bool _isLetter(String c) {
    final code = c.codeUnitAt(0);
    return (code >= 65 && code <= 90) ||
        (code >= 97 && code <= 122) ||
        code == 0x00C0 ||
        code == 0x00C8 ||
        code == 0x00CC ||
        code == 0x00D2 ||
        code == 0x00D9 ||
        code == 0x00E0 ||
        code == 0x00E8 ||
        code == 0x00EC ||
        code == 0x00F2 ||
        code == 0x00F9;
  }
}