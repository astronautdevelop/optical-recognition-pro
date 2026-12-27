// lib/script_detector.dart
enum OcrScript { latin, cjk, cyrillic, arabic, unknown }

/// Rileva lo script dominante da un testo (euristica su range Unicode).
class ScriptDetector {
  static OcrScript detect(String text) {
    if (text.isEmpty) return OcrScript.unknown;
    int latin = 0, cjk = 0, cyrillic = 0, arabic = 0;

    for (final rune in text.runes) {
      if ((rune >= 0x0041 && rune <= 0x005A) || // A-Z
          (rune >= 0x0061 && rune <= 0x007A) || // a-z
          (rune >= 0x00C0 && rune <= 0x024F)) { // Latin-1 supplement + Extended
        latin++;
      } else if ((rune >= 0x4E00 && rune <= 0x9FFF) || // CJK Unified
          (rune >= 0x3040 && rune <= 0x30FF) || // Hiragana+Katakana
          (rune >= 0xAC00 && rune <= 0xD7AF)) { // Hangul
        cjk++;
      } else if (rune >= 0x0400 && rune <= 0x04FF) { // Cyrillic
        cyrillic++;
      } else if (rune >= 0x0600 && rune <= 0x06FF) { // Arabic
        arabic++;
      }
    }

    final counts = <OcrScript, int>{
      OcrScript.latin: latin,
      OcrScript.cjk: cjk,
      OcrScript.cyrillic: cyrillic,
      OcrScript.arabic: arabic,
    };
    final dominant =
        counts.entries.reduce((a, b) => a.value >= b.value ? a : b);
    if (dominant.value == 0) return OcrScript.unknown;
    return dominant.key;
  }

  /// Cirillico e arabo beneficiano del modello server (+5%).
  static bool needsServerModel(OcrScript script) {
    return script == OcrScript.cyrillic || script == OcrScript.arabic;
  }
}