import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

/// 应用更新服务
class UpdateService {
  UpdateService._();

  /// 检查更新（静默失败，不影响正常使用）
  static Future<void> checkForUpdate(BuildContext context) async {
    try {
      final result = await _fetchUpdateInfo();
      if (result == null || !result.hasUpdate || !context.mounted) return;

      final shouldUpdate = await _showUpdateDialog(
        context,
        version: result.latestVersion,
        changelog: result.changelog,
        forceUpdate: result.forceUpdate,
      );

      if (shouldUpdate != true || !context.mounted) return;

      await _downloadAndInstall(context, result.downloadUrl);
    } on Exception catch (_) {
      // 静默失败
    }
  }

  /// 手动检查更新（带用户反馈）
  static Future<void> manualCheckForUpdate(BuildContext context) async {
    try {
      final result = await _fetchUpdateInfo();

      if (!context.mounted) return;

      if (result == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('检查更新失败，请稍后重试')),
        );
        return;
      }

      if (!result.hasUpdate) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('当前已是最新版本')),
        );
        return;
      }

      final shouldUpdate = await _showUpdateDialog(
        context,
        version: result.latestVersion,
        changelog: result.changelog,
        forceUpdate: result.forceUpdate,
      );

      if (shouldUpdate != true || !context.mounted) return;

      await _downloadAndInstall(context, result.downloadUrl);
    } on Exception catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('检查更新失败，请稍后重试')),
        );
      }
    }
  }

  /// 获取更新信息
  static Future<_UpdateInfo?> _fetchUpdateInfo() async {
    if (!Platform.isAndroid) return null;

    final info = await PackageInfo.fromPlatform();
    final currentBuild = int.tryParse(info.buildNumber) ?? 0;
    final currentVersion = info.version;

    final resp = await ApiClient().get<Map<String, dynamic>>(
      '${ApiEndpoints.appVersion}?platform=android',
    );

    final respData = resp.data;
    if (respData == null) return null;

    final data = respData['data'];
    if (data == null) return null;

    final latestBuild = data['build_number'] as int? ?? 0;
    final latestVersion = data['version'] as String? ?? '';
    final changelog = data['changelog'] as String? ?? '';
    final downloadUrl = data['download_url'] as String? ?? '';
    final forceUpdate = data['force_update'] as bool? ?? false;

    return _UpdateInfo(
      currentVersion: currentVersion,
      currentBuild: currentBuild,
      latestVersion: latestVersion,
      latestBuild: latestBuild,
      changelog: changelog,
      downloadUrl: downloadUrl,
      forceUpdate: forceUpdate,
    );
  }

  /// 显示更新对话框
  static Future<bool?> _showUpdateDialog(
    BuildContext context, {
    required String version,
    required String changelog,
    required bool forceUpdate,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: !forceUpdate,
      builder: (context) => PopScope(
        canPop: !forceUpdate,
        child: AlertDialog(
          title: Text('发现新版本 v$version'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (changelog.isNotEmpty) ...[
                const Text(
                  '更新内容：',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  changelog,
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),
              ],
            ],
          ),
          actions: [
            if (!forceUpdate)
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('稍后再说'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('立即更新'),
            ),
          ],
        ),
      ),
    );
  }

  /// 下载 APK 并触发安装
  static Future<void> _downloadAndInstall(
    BuildContext context,
    String downloadUrl,
  ) async {
    final fullUrl = downloadUrl.startsWith('http')
        ? downloadUrl
        : '${ApiEndpoints.baseUrl}$downloadUrl';

    // 显示下载进度对话框
    var progress = -1.0; // -1 表示未知进度
    var receivedMB = 0.0;
    late StateSetter dialogSetState;

    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => StatefulBuilder(
          builder: (context, setState) {
            dialogSetState = setState;
            final hasProgress = progress >= 0;
            return AlertDialog(
              title: const Text('正在下载更新'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LinearProgressIndicator(
                    value: hasProgress ? progress : null,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    hasProgress
                        ? '${(progress * 100).toStringAsFixed(0)}%'
                        : '${receivedMB.toStringAsFixed(1)} MB',
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );

    try {
      final dir = await getTemporaryDirectory();
      final filePath = '${dir.path}/jia_update.apk';

      await Dio().download(
        fullUrl,
        filePath,
        onReceiveProgress: (received, total) {
          try {
            dialogSetState(() {
              if (total > 0) {
                progress = received / total;
              }
              receivedMB = received / (1024 * 1024);
            });
          } on Object catch (_) {}
        },
      );

      if (context.mounted) {
        Navigator.of(context).pop(); // 关闭进度对话框
      }

      // 触发系统安装
      await OpenFilex.open(filePath);
    } on Exception catch (e) {
      if (context.mounted) {
        Navigator.of(context).pop(); // 关闭进度对话框
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('下载失败: $e')),
        );
      }
    }
  }
}

class _UpdateInfo {
  const _UpdateInfo({
    required this.currentVersion,
    required this.currentBuild,
    required this.latestVersion,
    required this.latestBuild,
    required this.changelog,
    required this.downloadUrl,
    required this.forceUpdate,
  });

  final String currentVersion;
  final int currentBuild;
  final String latestVersion;
  final int latestBuild;
  final String changelog;
  final String downloadUrl;
  final bool forceUpdate;

  bool get hasUpdate => latestBuild > currentBuild && downloadUrl.isNotEmpty;
}
