// lib/document_model.dart
import 'dart:ui';

class DocumentBlock {
  final String type;
  final String text;
  final double x, y, width, height;
  DocumentBlock({
    required this.type,
    required this.text,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });
  Map<String, dynamic> toJson() => {
        'type': type,
        'text': text,
        'x': x,
        'y': y,
        'width': width,
        'height': height,
      };
}

class GroupedLine {
  final String text;
  final int headingLevel; // 0 = paragrafo, 2 = h2, 3 = h3
  final double y;
  final bool isBullet;
  GroupedLine(this.text, this.headingLevel,
      {this.y = 0, this.isBullet = false});
}

class DetectedImage {
  final String? cropPath;
  final double x, y, width, height;
  bool included;
  DetectedImage({
    required this.cropPath,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.included = true,
  });
  DetectedImage copyWith({bool? included}) => DetectedImage(
        cropPath: cropPath,
        x: x,
        y: y,
        width: width,
        height: height,
        included: included ?? this.included,
      );
}

class ScanPage {
  String? imagePath;
  List<GroupedLine> spanLines;
  List<GroupedLine> leftLines;
  List<GroupedLine> rightLines;
  List<DetectedImage> detectedImages;
  int detectedColumns;
  double columnBoundaryX;
  String? summary;
  String detectedLanguage;
  final List<Rect> manualImageRects;

  ScanPage({
    this.imagePath,
    List<GroupedLine>? spanLines,
    List<GroupedLine>? leftLines,
    List<GroupedLine>? rightLines,
    List<DetectedImage>? detectedImages,
    this.detectedColumns = 1,
    this.columnBoundaryX = 0,
    this.summary,
    this.detectedLanguage = 'it',
    List<Rect>? manualImageRects,
  })  : spanLines = spanLines ?? [],
        leftLines = leftLines ?? [],
        rightLines = rightLines ?? [],
        detectedImages = detectedImages ?? [],
        manualImageRects = manualImageRects ?? [];

  bool get isEmpty =>
      imagePath == null &&
      spanLines.isEmpty &&
      leftLines.isEmpty &&
      rightLines.isEmpty;

  List<GroupedLine> get lines =>
      [...spanLines, ...leftLines, ...rightLines];
}