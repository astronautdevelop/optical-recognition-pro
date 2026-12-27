// lib/update_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

class UpdateResult {
  final bool updateAvailable;
  final String currentVersion;
  final String? latestVersion;
  final String? error;
  final String? releaseUrl;

  UpdateResult({
    required this.updateAvailable,
    required this.currentVersion,
    this.latestVersion,
    this.error,
    this.releaseUrl,
  });
}

class UpdateService {
  static const String _repo = 'TUO_USERNAME/optical-recognition-pro';

  Future<UpdateResult> checkForUpdates() async {
    final info = await PackageInfo.fromPlatform();
    final currentVersion = info.version;

    try {
      final response = await http.get(
        Uri.parse('https://api.github.com/repos/$_repo/releases/latest'),
        headers: {'Accept': 'application/vnd.github+json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 404) {
        return UpdateResult(
          updateAvailable: false,
          currentVersion: currentVersion,
          error: 'Nessuna release pubblicata',
        );
      }
      if (response.statusCode != 200) {
        return UpdateResult(
          updateAvailable: false,
          currentVersion: currentVersion,
          error: 'HTTP ${response.statusCode}',
        );
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final tag = (data['tag_name'] as String? ?? '').trim();
      final latestVersion = tag.startsWith('v') ? tag.substring(1) : tag;
      final htmlUrl = data['html_url'] as String?;

      final isNewer = _compareVersions(latestVersion, currentVersion) > 0;
      return UpdateResult(
        updateAvailable: isNewer,
        currentVersion: currentVersion,
        latestVersion: isNewer ? latestVersion : null,
        releaseUrl: htmlUrl,
      );
    } catch (e) {
      return UpdateResult(
        updateAvailable: false,
        currentVersion: currentVersion,
        error: e.toString(),
      );
    }
  }

  /// Confronta due versioni semver-like "x.y.z".
  /// Ritorna >0 se a>b, 0 se uguali, <0 se a<b.
  int _compareVersions(String a, String b) {
    final pa = a.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    final pb = b.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    final n = pa.length > pb.length ? pa.length : pb.length;
    for (int i = 0; i < n; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va - vb;
    }
    return 0;
  }
}