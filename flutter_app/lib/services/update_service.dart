import 'dart:convert';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

class AppUpdateInfo {
  final String version;
  final String changelog;
  final String downloadUrl;
  final String? assetName;
  final String? abi;
  final String releaseUrl;

  const AppUpdateInfo({
    required this.version,
    required this.changelog,
    required this.downloadUrl,
    this.assetName,
    this.abi,
    required this.releaseUrl,
  });
}

class UpdateService {
  static const String currentVersion = '0.03';
  static const String _latestReleaseUrl =
      'https://api.github.com/repos/Abinanthankv/MyCookBook/releases/latest';

  static Future<List<String>> _getDeviceAbis() async {
    if (kIsWeb || !Platform.isAndroid) return const [];
    try {
      final info = await DeviceInfoPlugin().androidInfo;
      return info.supportedAbis;
    } catch (_) {
      return const ['arm64-v8a', 'armeabi-v7a', 'x86_64'];
    }
  }

  static Future<AppUpdateInfo?> checkForUpdate() async {
    try {
      final response = await http.get(
        Uri.parse(_latestReleaseUrl),
        headers: const {'Accept': 'application/vnd.github+json'},
      );
      if (response.statusCode != 200) return null;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final rawTag = (data['tag_name'] as String? ?? '').trim();
      final latestVersion =
          rawTag.replaceFirst(RegExp(r'^v', caseSensitive: false), '');
      if (latestVersion.isEmpty ||
          !_isNewerVersion(latestVersion, currentVersion)) {
        return null;
      }

      final changelog = (data['body'] as String? ?? '').trim();
      final releaseUrl = data['html_url'] as String? ??
          'https://github.com/Abinanthankv/MyCookBook/releases/latest';

      final assets = (data['assets'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .where((a) {
            final name = (a['name'] as String? ?? '').toLowerCase();
            return name.endsWith('.apk') && a['browser_download_url'] != null;
          })
          .toList();

      String downloadUrl = releaseUrl;
      String? assetName;
      String? matchedAbi;

      final deviceAbis = await _getDeviceAbis();
      for (final abi in deviceAbis) {
        final match = assets.cast<Map<String, dynamic>?>().firstWhere(
              (a) => (a?['name'] as String? ?? '')
                  .toLowerCase()
                  .contains(abi.toLowerCase()),
              orElse: () => null,
            );
        if (match != null) {
          downloadUrl = match['browser_download_url'] as String;
          assetName = match['name'] as String?;
          matchedAbi = abi;
          break;
        }
      }

      // Fallback if no exact ABI match was found.
      if (assetName == null && assets.isNotEmpty) {
        final preferred = assets.firstWhere(
          (a) =>
              (a['name'] as String? ?? '').toLowerCase().contains('arm64-v8a'),
          orElse: () => assets.first,
        );
        downloadUrl = preferred['browser_download_url'] as String;
        assetName = preferred['name'] as String?;
      }

      return AppUpdateInfo(
        version: latestVersion,
        changelog: changelog.isEmpty ? 'Bug fixes and improvements.' : changelog,
        downloadUrl: downloadUrl,
        assetName: assetName,
        abi: matchedAbi,
        releaseUrl: releaseUrl,
      );
    } catch (_) {
      return null;
    }
  }

  static bool _isNewerVersion(String latest, String current) {
    final latestParts =
        latest.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final currentParts =
        current.split('.').map((e) => int.tryParse(e) ?? 0).toList();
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

  static Future<String?> _downloadAndInstall(
    AppUpdateInfo info,
    void Function(double progress, String status) onProgress,
  ) async {
    if (kIsWeb || !Platform.isAndroid) {
      final uri = Uri.tryParse(info.downloadUrl);
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return null;
    }

    // 1. Check / request "Install unknown apps" permission on Android 8+.
    onProgress(0.0, 'Checking install permission...');
    final status = await Permission.requestInstallPackages.status;
    if (!status.isGranted) {
      final requested = await Permission.requestInstallPackages.request();
      if (!requested.isGranted) {
        return 'Please allow "Install unknown apps" permission for Mycookbook and tap Retry.';
      }
    }

    // 2. Stream APK directly from GitHub Releases.
    onProgress(0.0, 'Starting download...');
    final client = http.Client();
    IOSink? sink;
    try {
      final request = http.Request('GET', Uri.parse(info.downloadUrl));
      final streamed = await client.send(request);
      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        return 'Download failed (HTTP ${streamed.statusCode}).';
      }

      final totalBytes = streamed.contentLength ?? 0;
      final tempDir = await getTemporaryDirectory();
      final fileName = info.assetName ?? 'Mycookbook-${info.version}.apk';
      final file = File('${tempDir.path}/$fileName');
      if (await file.exists()) {
        await file.delete();
      }

      sink = file.openWrite();
      int received = 0;
      await for (final chunk in streamed.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (totalBytes > 0) {
          final pct = (received / totalBytes).clamp(0.0, 1.0);
          onProgress(
            pct,
            'Downloading ${(pct * 100).toStringAsFixed(0)}%...',
          );
        } else {
          final mb = (received / (1024 * 1024)).toStringAsFixed(1);
          onProgress(0.0, 'Downloading $mb MB...');
        }
      }
      await sink.flush();
      await sink.close();
      sink = null;

      // 3. Launch the Android package installer directly.
      onProgress(1.0, 'Opening installer...');
      final result = await OpenFilex.open(
        file.path,
        type: 'application/vnd.android.package-archive',
      );
      if (result.type != ResultType.done) {
        return 'Could not open installer: ${result.message}';
      }
      return null;
    } catch (e) {
      return 'Update failed: $e';
    } finally {
      await sink?.close();
      client.close();
    }
  }

  static Future<void> showUpdateDialog(
    BuildContext context,
    AppUpdateInfo info,
  ) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _UpdateDialog(info: info),
    );
  }
}

class _UpdateDialog extends StatefulWidget {
  final AppUpdateInfo info;

  const _UpdateDialog({required this.info});

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  bool _isUpdating = false;
  double _progress = 0.0;
  String _statusText = '';
  String? _error;

  Future<void> _startUpdate() async {
    setState(() {
      _isUpdating = true;
      _progress = 0.0;
      _statusText = 'Preparing update...';
      _error = null;
    });

    final error = await UpdateService._downloadAndInstall(
      widget.info,
      (progress, status) {
        if (!mounted) return;
        setState(() {
          _progress = progress;
          _statusText = status;
        });
      },
    );

    if (!mounted) return;
    if (error != null) {
      setState(() {
        _isUpdating = false;
        _error = error;
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = widget.info;

    return AlertDialog(
      icon: const Icon(Icons.system_update_alt),
      title: Text('Update Available (v${info.version})'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 320),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'A new version of Mycookbook is available (current: v${UpdateService.currentVersion}).',
                style: theme.textTheme.bodyMedium,
              ),
              if (info.abi != null) ...[
                const SizedBox(height: 6),
                Chip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.memory, size: 16),
                  label: Text('Device ABI: ${info.abi}'),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                'Changelog',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                info.changelog,
                style: theme.textTheme.bodySmall,
              ),
              if (_isUpdating) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: _progress > 0 ? _progress : null,
                ),
                const SizedBox(height: 8),
                Text(
                  _statusText,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        if (!_isUpdating)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Later'),
          ),
        FilledButton.icon(
          onPressed: _isUpdating ? null : _startUpdate,
          icon: Icon(_error != null ? Icons.refresh : Icons.download),
          label: Text(
            _isUpdating
                ? 'Downloading...'
                : (_error != null ? 'Retry' : 'Update'),
          ),
        ),
      ],
    );
  }
}
