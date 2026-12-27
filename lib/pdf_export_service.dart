// lib/pdf_export_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

class PdfExportService {
  Future<String> exportFromHtml({
    required String htmlFilePath,
    required String pdfOutputPath,
  }) async {
    if (Platform.isWindows) {
      return _exportViaEdge(htmlFilePath, pdfOutputPath);
    }
    return _exportViaWeasyprint(htmlFilePath, pdfOutputPath);
  }

  Future<String> _exportViaEdge(String html, String pdf) async {
    final candidates = <String>[
      'msedge',
      r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
      r'C:\Program Files\Microsoft\Edge\Application\msedge.exe',
    ];
    final fileUrl = 'file:///${html.replaceAll('\\', '/')}';

    for (final exe in candidates) {
      try {
        final result = await Process.run(
          exe,
          [
            '--headless',
            '--disable-gpu',
            '--no-pdf-header-footer',
            '--print-to-pdf=$pdf',
            fileUrl,
          ],
          stdoutEncoding: systemEncoding,
          stderrEncoding: systemEncoding,
        );
        if (result.exitCode == 0 && await File(pdf).exists()) {
          return pdf;
        }
      } catch (_) {}
    }
    throw Exception(
      'PDF export (Edge) fallito: Edge non trovato o errore di stampa.',
    );
  }

  Future<String> _exportViaWeasyprint(String html, String pdf) async {
    try {
      final result = await Process.run(
        'python',
        ['-m', 'weasyprint', html, pdf],
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
        environment: {'PYTHONIOENCODING': 'utf-8'},
      );
      if (result.exitCode != 0) {
        throw Exception('weasyprint: ${result.stderr}');
      }
      if (!await File(pdf).exists()) {
        throw Exception('weasyprint: file PDF non creato');
      }
      return pdf;
    } catch (e) {
      debugPrint('PDF export (weasyprint) errore: $e');
      throw Exception(
        'PDF export fallito. Su Linux/Pi installa weasyprint: '
        'pip install weasyprint',
      );
    }
  }
}