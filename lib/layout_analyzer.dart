// lib/layout_analyzer.dart
import 'dart:math' as math;
import 'document_model.dart';

class LayoutAnalysisResult {
  final List<GroupedLine> spanLines;
  final List<GroupedLine> leftLines;
  final List<GroupedLine> rightLines;
  final int detectedColumns;

  LayoutAnalysisResult({
    required this.spanLines,
    required this.leftLines,
    required this.rightLines,
    required this.detectedColumns,
  });
}

class LayoutAnalyzer {
  static const _bulletChars = ['•', '·', '▪', '◦', '▫', '‣', '⁃'];
  static const _bulletWithSpace = ['-', '*', '–', '—'];

  LayoutAnalysisResult analyze(List<DocumentBlock> blocks) {
    if (blocks.isEmpty) {
      return LayoutAnalysisResult(
        spanLines: [],
        leftLines: [],
        rightLines: [],
        detectedColumns: 1,
      );
    }
    final minX = blocks.map((b) => b.x).reduce(math.min);
    final maxX = blocks.map((b) => b.x + b.width).reduce(math.max);
    final pageWidth = maxX - minX;

    final left = <DocumentBlock>[];
    final right = <DocumentBlock>[];
    final span = <DocumentBlock>[];
    for (final b in blocks) {
      final cx = b.x + b.width / 2;
      if (cx < minX + pageWidth * 0.45) {
        left.add(b);
      } else if (cx > minX + pageWidth * 0.55) {
        right.add(b);
      } else {
        span.add(b);
      }
    }
    final isTwoColumn = left.isNotEmpty && right.isNotEmpty;
    if (!isTwoColumn) {
      return LayoutAnalysisResult(
        spanLines: groupLines(blocks),
        leftLines: [],
        rightLines: [],
        detectedColumns: 1,
      );
    }
    return LayoutAnalysisResult(
      spanLines: groupLines(span),
      leftLines: groupLines(left),
      rightLines: groupLines(right),
      detectedColumns: 2,
    );
  }

  List<GroupedLine> groupLines(List<DocumentBlock> blocks) {
    if (blocks.isEmpty) return [];
    final sorted = List<DocumentBlock>.from(blocks)
      ..sort((a, b) {
        final dy = a.y.compareTo(b.y);
        if (dy.abs() > 5) return dy;
        return a.x.compareTo(b.x);
      });
    final heights =
        sorted.map((b) => b.height).where((h) => h > 0).toList()..sort();
    final medianHeight = heights.isEmpty ? 12.0 : heights[heights.length ~/ 2];
    final headingThreshold = medianHeight * 1.35;
    final lineTolerance = math.max(medianHeight * 0.5, 6.0);

    final rawLines = <List<DocumentBlock>>[];
    for (final b in sorted) {
      if (rawLines.isEmpty) {
        rawLines.add([b]);
        continue;
      }
      final refY = rawLines.last.first.y;
      if ((b.y - refY).abs() <= lineTolerance) {
        rawLines.last.add(b);
      } else {
        rawLines.add([b]);
      }
    }
    final result = <GroupedLine>[];
    for (final line in rawLines) {
      line.sort((a, b) => a.x.compareTo(b.x));
      final text = line
          .map((b) => _normalizeWhitespace(b.text))
          .where((t) => t.isNotEmpty)
          .join(' ');
      if (text.isEmpty) continue;
      final maxHeight = line.map((b) => b.height).reduce(math.max);
      int level = 0;
      if (maxHeight >= headingThreshold * 1.5) {
        level = 2;
      } else if (maxHeight >= headingThreshold) {
        level = 3;
      }
      // FASE 5.2.2: rileva bullet
      final isBullet = _isBulletLine(text);
      if (isBullet) level = 0;

      final meanY =
          line.map((b) => b.y).reduce((a, b) => a + b) / line.length;
      result.add(GroupedLine(text, level, y: meanY, isBullet: isBullet));
    }
    return result;
  }

  bool _isBulletLine(String text) {
    if (text.isEmpty) return false;
    final first = text[0];
    if (_bulletChars.contains(first)) return true;
    if (_bulletWithSpace.contains(first) &&
        text.length > 1 &&
        text[1] == ' ') {
      return true;
    }
    return false;
  }

  List<GroupedLine> mergeIntoParagraphs(List<GroupedLine> lines) {
    if (lines.isEmpty) return [];
    final result = <GroupedLine>[];
    String current = '';
    double totalY = 0;
    int count = 0;
    bool hasContent = false;

    void flush() {
      if (hasContent) {
        result.add(GroupedLine(current.trim(), 0, y: totalY / count));
        current = '';
        totalY = 0;
        count = 0;
        hasContent = false;
      }
    }

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];

      if (line.headingLevel > 0) {
        flush();
        result.add(line);
        continue;
      }

      // FASE 5.2.2: bullet sempre item separato
      if (line.isBullet) {
        flush();
        result.add(line);
        continue;
      }

      // FASE 5.2.2: continuazione di bullet (non-bullet dopo bullet non terminato)
      if (result.isNotEmpty &&
          result.last.isBullet &&
          !hasContent &&
          !_endsWithSentenceTerminator(result.last.text)) {
        result[result.length - 1] = GroupedLine(
          '${result.last.text} ${line.text}',
          0,
          y: result.last.y,
          isBullet: true,
        );
        continue;
      }

      // FASE 5.2.3: break dopo punto (rimosso _startsWithCapital)
      bool breakBefore = false;
      if (i > 0 && hasContent) {
        final prev = lines[i - 1];
        if (prev.headingLevel > 0) {
          breakBefore = true;
        } else if (_endsWithSentenceTerminator(prev.text)) {
          breakBefore = true;
        }
      }
      if (breakBefore) flush();

      if (hasContent) {
        if (current.endsWith('-')) {
          current = current.substring(0, current.length - 1) + line.text;
        } else {
          current = '$current ${line.text}';
        }
        totalY += line.y;
        count++;
      } else {
        current = line.text;
        totalY = line.y;
        count = 1;
        hasContent = true;
      }
    }
    flush();
    return result;
  }

  bool _endsWithSentenceTerminator(String text) {
    final t = text.trimRight();
    if (t.isEmpty) return false;
    final c = t[t.length - 1];
    return c == '.' || c == '!' || c == '?' || c == '؟' || c == '۔';
  }

  String _normalizeWhitespace(String s) {
    var out = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    out = out.replaceAllMapped(
        RegExp(r'([.,;:!?])(?=[^\s])'), (m) => '${m[1]} ');
    return out;
  }
}