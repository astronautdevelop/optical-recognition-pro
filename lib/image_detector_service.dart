// lib/image_detector_service.dart
import 'dart:ui';
import 'package:flutter/services.dart';

class ImageDetectorResult {
  final List<DetectedImageRect> rects;
  final String? error;
  const ImageDetectorResult(this.rects, {this.error});
}

class ImageDetectorService {
  static const _channel = MethodChannel('kiwix_scanner/image_detector');

  Future<ImageDetectorResult> detectAndCrop({
    required String imagePath,
    required List<Rect> textBoxes,
    required String tempDir,
    List<Rect>? manualRects,
  }) async {
    try {
      final args = <String, dynamic>{
        'imagePath': imagePath,
        'tempDir': tempDir,
        'textBoxes': textBoxes
            .map((r) => {
                  'x': r.left,
                  'y': r.top,
                  'width': r.width,
                  'height': r.height,
                })
            .toList(),
      };
      if (manualRects != null && manualRects.isNotEmpty) {
        args['manualRects'] = manualRects
            .map((r) => {
                  'x': r.left,
                  'y': r.top,
                  'width': r.width,
                  'height': r.height,
                })
            .toList();
      }
      final result = await _channel.invokeMethod<List<dynamic>>(
          'detectAndCropImages', args);
      if (result == null) {
        return const ImageDetectorResult([]);
      }
      final rects = result.map((e) {
        final m = e as Map<dynamic, dynamic>;
        return DetectedImageRect(
          x: (m['x'] as num).toDouble(),
          y: (m['y'] as num).toDouble(),
          width: (m['width'] as num).toDouble(),
          height: (m['height'] as num).toDouble(),
          cropPath: m['cropPath'] as String,
        );
      }).toList();
      return ImageDetectorResult(rects);
    } on MissingPluginException {
      return const ImageDetectorResult(
        [],
        error: 'Canale nativo image_detector non disponibile',
      );
    } catch (e) {
      return ImageDetectorResult(
        [],
        error: 'Rilevamento immagini fallito: $e',
      );
    }
  }
}

class DetectedImageRect {
  final double x, y, width, height;
  final String cropPath;
  DetectedImageRect({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.cropPath,
  });
}