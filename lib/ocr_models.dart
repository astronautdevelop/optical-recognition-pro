// lib/ocr_models.dart
enum OcrModel { auto, medium, arabic, cyrillic }

extension OcrModelLabel on OcrModel {
  String get label {
    switch (this) {
      case OcrModel.auto:
        return 'Auto (Medium)';
      case OcrModel.medium:
        return 'Italiano / Inglese';
      case OcrModel.arabic:
        return 'Arabo';
      case OcrModel.cyrillic:
        return 'Russo / Cirillico';
    }
  }
}