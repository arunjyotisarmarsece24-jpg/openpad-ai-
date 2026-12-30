import 'dart:convert';
import 'dart:io';

/// Checks GitHub Releases for a newer OpenPad AI build.
class UpdateInfo {
  UpdateInfo({
    required this.releaseName,
    required this.publishedAt,
    required this.downloadUrl,
  });

  final String releaseName;
  final String publishedAt;
  final String downloadUrl;
}

class UpdateService {
  static const String currentVersion = '0.1.0';
  static const String _latestReleaseApi =
      'https://api.github.com/repos/arunjyotisarmarsece24-jpg/openpad-ai-/releases/latest';
  static const String fallbackApkUrl =
      'https://github.com/arunjyotisarmarsece24-jpg/openpad-ai-/releases/latest/download/openpad-ai-android.apk';

  /// Fetches latest release metadata. Returns null if offline or unreachable.
  Future<UpdateInfo?> fetchLatestRelease() async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 6);
    try {
      final request = await client.getUrl(Uri.parse(_latestReleaseApi));
      request.headers.set('Accept', 'application/vnd.github+json');
      request.headers.set('User-Agent', 'OpenPad-AI-App');
      final response = await request.close();
      if (response.statusCode != 200) return null;

      final body = await response.transform(utf8.decoder).join();
      final jsonMap = json.decode(body) as Map<String, dynamic>;

      String downloadUrl = fallbackApkUrl;
      final assets = jsonMap['assets'];
      if (assets is List) {
        for (final asset in assets) {
          if (asset is Map<String, dynamic> &&
              (asset['name'] as String? ?? '').endsWith('.apk')) {
            downloadUrl =
                (asset['browser_download_url'] as String?) ?? fallbackApkUrl;
            break;
          }
        }
      }

      return UpdateInfo(
        releaseName: (jsonMap['name'] as String?) ?? 'OpenPad AI Latest',
        publishedAt: (jsonMap['published_at'] as String?) ?? '',
        downloadUrl: downloadUrl,
      );
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
