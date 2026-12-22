import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class AppUpdateInfo {
  final String version;
  final String changelog;
  final String downloadUrl;
  final String releaseUrl;

  const AppUpdateInfo({
    required this.version,
    required this.changelog,
    required this.downloadUrl,
    required this.releaseUrl,
  });
}

class UpdateService {
  static const String currentVersion = '0.02';
  static const String _latestReleaseUrl =
      'https://api.github.com/repos/Abinanthankv/MyCookBook/releases/latest';

  static Future<AppUpdateInfo?> checkForUpdate() async {
    try {
      final response = await http.get(
        Uri.parse(_latestReleaseUrl),
        headers: const {'Accept': 'application/vnd.github+json'},
      );
      if (response.statusCode != 200) return null;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final rawTag = (data['tag_name'] as String? ?? '').trim();
      final latestVersion = rawTag.replaceFirst(RegExp(r'^v', caseSensitive: false), '');
      if (latestVersion.isEmpty || !_isNewerVersion(latestVersion, currentVersion)) {
        return null;
      }

      final changelog = (data['body'] as String? ?? '').trim();
      final releaseUrl = data['html_url'] as String? ??
          'https://github.com/Abinanthankv/MyCookBook/releases/latest';

      String downloadUrl = releaseUrl;
      final assets = data['assets'] as List<dynamic>? ?? const [];
      for (final asset in assets) {
        final map = asset as Map<String, dynamic>;
        final name = (map['name'] as String? ?? '').toLowerCase();
        final url = map['browser_download_url'] as String?;
        if (url != null && name.endsWith('.apk') && name.contains('arm64-v8a')) {
          downloadUrl = url;
          break;
        }
        if (url != null && name.endsWith('.apk') && downloadUrl == releaseUrl) {
          downloadUrl = url;
        }
      }

      return AppUpdateInfo(
        version: latestVersion,
        changelog: changelog.isEmpty ? 'Bug fixes and improvements.' : changelog,
        downloadUrl: downloadUrl,
        releaseUrl: releaseUrl,
      );
    } catch (_) {
      return null;
    }
  }

  static bool _isNewerVersion(String latest, String current) {
    final latestParts = latest.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final currentParts = current.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final maxLen = latestParts.length > currentParts.length
        ? latestParts.length
        : currentParts.length;
    for (int i = 0; i < maxLen; i++) {
      final l = i < latestParts.length ? latestParts[i] : 0;
      final c = i < currentParts.length ? currentParts[i] : 0;
      if (l > c) return true;
      if (l < c) return false;
    }
    return false;
  }

  static Future<void> showUpdateDialog(
    BuildContext context,
    AppUpdateInfo info,
  ) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.system_update_alt),
        title: Text('Update Available (v${info.version})'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 280),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'A new version of Mycookbook is available (current: v$currentVersion).',
                  style: Theme.of(ctx).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  'Changelog',
                  style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  info.changelog,
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Later'),
          ),
          FilledButton.icon(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final uri = Uri.tryParse(info.downloadUrl);
              if (uri != null) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
            icon: const Icon(Icons.download),
            label: const Text('Update'),
          ),
        ],
      ),
    );
  }
}
