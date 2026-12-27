// lib/model_urls.dart
/// URL per il download dei modelli OCR.
///
/// NOTA LEGALE: i modelli PaddleOCR sono distribuiti con licenza
/// Apache 2.0 (https://github.com/PaddlePaddle/PaddleOCR/blob/main/LICENSE).
/// La ridistribuzione è consentita con attribuzione.
///
/// Hosting consigliato: HuggingFace (CDN dedicato, no limiti).
/// Alternative: GitHub Releases (file <100 MB ciascuno) o CDN ufficiale.
class ModelUrls {
  // Detection model (obbligatorio, ~5 MB)
  static const String det =
      'https://huggingface.co/Astronautdesk/optical-recognition-pro-models/resolve/main/det.onnx';

  // Medium IT/EN/ZH/cyr recognition (obbligatorio, ~76 MB)
  // Già su HuggingFace pubblico (nile-academy)
  static const String medium =
      'https://huggingface.co/nile-academy/pp-ocrv6-medium-onnx/resolve/main/rec/inference.onnx';

  // Arabo v5 mobile recognition (opzionale, ~8 MB)
  static const String arabic =
      'https://huggingface.co/Astronautdesk/optical-recognition-pro-models/resolve/main/arabic_mobile_rec.onnx';

  // Cirillico v5 mobile recognition (opzionale, ~8 MB)
  static const String cyrillic =
      'https://huggingface.co/Astronautdesk/optical-recognition-pro-models/resolve/main/cyrillic_mobile_rec.onnx';
}