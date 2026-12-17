import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

class ReleaseInfo {
  final String version;
  final String tagName;
  final String title;
  final String body;
  final String releaseUrl;
  final String? apkDownloadUrl;

  const ReleaseInfo({
    required this.version,
    required this.tagName,
    required this.title,
    required this.body,
    required this.releaseUrl,
    this.apkDownloadUrl,
  });
}

class UpdateService {
  static const String currentVersion = '1.4.1';
  static const String codename = 'Rare Swallow';
  static const String _repo = 'akiffurkan/hwt-lister-mobile';

  static const String _dismissedVersionKey = 'dismissed_update_version';
  static const String _lastSeenVersionKey = 'last_seen_app_version';
  static const String _quickSetupDoneKey = 'quick_setup_completed';

  static Future<bool> isQuickSetupCompleted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_quickSetupDoneKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> markQuickSetupCompleted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_quickSetupDoneKey, true);
    } catch (_) {}
  }

  static Future<bool> shouldShowChangelog() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastSeen = prefs.getString(_lastSeenVersionKey);
      return lastSeen != currentVersion;
    } catch (_) {
      return false;
    }
  }

  static Future<void> markChangelogSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastSeenVersionKey, currentVersion);
    } catch (_) {}
  }

  static Future<bool> isUpdateDismissed(String version) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_dismissedVersionKey) == version;
    } catch (_) {
      return false;
    }
  }

  static Future<void> dismissUpdateVersion(String version) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_dismissedVersionKey, version);
    } catch (_) {}
  }

  static int compareVersions(String v1, String v2) {
    final p1 = v1.replaceAll(RegExp(r'^v', caseSensitive: false), '').split('.').map((s) => int.tryParse(s) ?? 0).toList();
    final p2 = v2.replaceAll(RegExp(r'^v', caseSensitive: false), '').split('.').map((s) => int.tryParse(s) ?? 0).toList();
    final maxLen = p1.length > p2.length ? p1.length : p2.length;
    for (int i = 0; i < maxLen; i++) {
      final a = i < p1.length ? p1[i] : 0;
      final b = i < p2.length ? p2[i] : 0;
      if (a != b) return a.compareTo(b);
    }
    return 0;
  }

  /// GitHub Releases'ten en son sürümü kontrol eder
  static Future<ReleaseInfo?> checkForUpdate() async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 6);
    try {
      final uri = Uri.parse('https://api.github.com/repos/$_repo/releases/latest');
      final request = await client.getUrl(uri);
      request.headers.set('Accept', 'application/vnd.github.v3+json');
      request.headers.set('User-Agent', 'HWT-Lister-Mobile/$currentVersion');

      final response = await request.close().timeout(const Duration(seconds: 7));
      if (response.statusCode != 200) return null;

      final bodyText = await response.transform(utf8.decoder).join();
      final data = jsonDecode(bodyText) as Map<String, dynamic>;

      final tagName = (data['tag_name'] as String? ?? '').trim();
      if (tagName.isEmpty) return null;

      final cleanVersion = tagName.replaceAll(RegExp(r'^v', caseSensitive: false), '');
      if (compareVersions(cleanVersion, currentVersion) <= 0) {
        return null;
      }

      String? apkUrl;
      final assets = data['assets'] as List<dynamic>? ?? const [];
      for (final asset in assets) {
        if (asset is Map<String, dynamic>) {
          final name = (asset['name'] as String? ?? '').toLowerCase();
          if (name.endsWith('.apk')) {
            apkUrl = asset['browser_download_url'] as String?;
            break;
          }
        }
      }

      return ReleaseInfo(
        version: cleanVersion,
        tagName: tagName,
        title: (data['name'] as String? ?? tagName).trim(),
        body: (data['body'] as String? ?? '').trim(),
        releaseUrl: (data['html_url'] as String? ?? 'https://github.com/$_repo/releases/latest').trim(),
        apkDownloadUrl: apkUrl,
      );
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
