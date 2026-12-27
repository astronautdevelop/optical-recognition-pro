// lib/txt_builder.dart
import 'dart:io';
import 'package:path/path.dart' as p;
import 'document_model.dart';

class TxtBuilder {
  Future<void> writeMultiPageTxt({
    required List<ScanPage> pages,
    required String bookTitle,
    required String baseName,
    required String dir,
  }) async {
    final file = File(p.join(dir, '$baseName.txt'));
    final buf = StringBuffer();
    buf.writeln(bookTitle);
    buf.writeln('=' * bookTitle.length);
    buf.writeln();

    for (int i = 0; i < pages.length; i++) {
      final page = pages[i];
      buf.writeln();
      buf.writeln('--- PAGINA ${i + 1} ---');
      buf.writeln();

      if (page.summary != null && page.summary!.trim().isNotEmpty) {
        buf.writeln('RIASSUNTO');
        buf.writeln('-' * 9);
        buf.writeln(page.summary);
        buf.writeln();
      }

      buf.writeln('TESTO');
      buf.writeln('-' * 6);
      for (final l in page.lines) {
        if (l.headingLevel == 0) {
          buf.writeln(l.text);
          buf.writeln();
        } else {
          buf.writeln('>>> ${l.text}');
          buf.writeln();
        }
      }
    }
    await file.writeAsString(buf.toString());
  }
}