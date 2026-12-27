// lib/model_download_service.dart
import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;

class ModelDownloadService {
  /// Scarica un file da [url] in [destPath] con callback di progresso.
  /// Throttling a 100ms per non saturare la UI.
  Future<void> download({
    required String url,
    required String destPath,
    void Function(double progress, String message)? onProgress,
  }) async {
    final tmp = File('$destPath.part');
    final client = http.Client();

    try {
      final request = http.Request('GET', Uri.parse(url));
      final response = await client.send(request);

      if (response.statusCode != 200) {
        throw HttpException('HTTP ${response.statusCode} per $url');
      }

      final total = response.contentLength ?? 0;
      int received = 0;
      var lastUpdate = DateTime.now();

      if (await tmp.exists()) await tmp.delete();
      final sink = tmp.openWrite();

      try {
        await for (final chunk
            in response.stream.timeout(const Duration(seconds: 60))) {
          sink.add(chunk);
          received += chunk.length;
          final now = DateTime.now();
          if (now.difference(lastUpdate).inMilliseconds >= 100) {
            lastUpdate = now;
            if (total > 0) {
              onProgress?.call(
                  received / total,
                  '${(received / 1024 / 1024).toStringAsFixed(1)} / '
                      '${(total / 1024 / 1024).toStringAsFixed(1)} MB');
            } else {
              onProgress?.call(
                  -1, '${(received / 1024 / 1024).toStringAsFixed(1)} MB');
            }
          }
        }
      } finally {
        await sink.flush();
        await sink.close();
      }

      if (await File(destPath).exists()) await File(destPath).delete();
      await tmp.rename(destPath);
    } catch (e) {
      if (await tmp.exists()) await tmp.delete();
      rethrow;
    } finally {
      client.close();
    }
  }
}