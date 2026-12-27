// lib/export_service.dart
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ZimExportService {
  /// Estrae lo script Python dagli asset in una cartella temporanea (una sola volta).
Future<String> _ensureScriptExtracted() async {
  final tempDir = await getTemporaryDirectory();
  final scriptPath = p.join(tempDir.path, 'zim_creator.py');
  final file = File(scriptPath);
  // Sovrascrive sempre: così eventuali modifiche allo script negli asset
  // vengono recepite senza dover cancellare manualmente i file in Temp.
  final data = await rootBundle.load('assets/tools/zim_creator.py');
  await file.writeAsBytes(data.buffer.asUint8List());
  return scriptPath;
 }

  Future<void> exportToZim({
    required String htmlFolderPath,
    required String outputZimPath,
    required String title,
    String language = 'ita',
  }) async {
    final pythonScript = await _ensureScriptExtracted();
    final result = await Process.run('python', [
      pythonScript,
      '--input', htmlFolderPath,
      '--output', outputZimPath,
      '--title', title,
      '--lang', language,
    ]);

    if (result.exitCode != 0) {
      throw Exception('Errore nella creazione dello ZIM: ${result.stderr}');
    }
    print(result.stdout);
  }
}