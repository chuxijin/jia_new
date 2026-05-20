import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:jia/app/router/app_router.dart';
import 'package:jia/core/config/app_config.dart';
import 'package:jia/core/widgets/user_avatar_button.dart';
import 'package:url_launcher/url_launcher.dart';

/// 服务列表页面
class ServicesPage extends StatelessWidget {
  /// 创建页面
  const ServicesPage({super.key});

  /// 打开服务
  Future<void> _openService(BuildContext context, ServiceItem service) async {
    // Windows/Linux/macOS 用外部浏览器
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      final uri = Uri.parse(service.url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } else {
      // Android/iOS 用内置 WebView
      if (context.mounted) {
        await context.push(
          AppRoutes.webview,
          extra: {
            'url': service.url,
            'title': service.name,
          },
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    const services = AppConfig.services;

    return Scaffold(
      appBar: AppBar(
        title: const Text('工作'),
        actions: const [
          UserAvatarButton(),
        ],
      ),
      body: services.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.cloud_off_outlined,
                    size: 64,
                    color: colorScheme.outline,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '暂无服务',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '在 app_config.dart 中添加服务',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.outline,
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: services.length,
              itemBuilder: (context, index) {
                final service = services[index];
                return _ServiceCard(
                  service: service,
                  onTap: () => unawaited(_openService(context, service)),
                );
              },
            ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.service,
    required this.onTap,
  });
  final ServiceItem service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // 图标
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  service.iconData,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 16),
              // 文字
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (service.description != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        service.description!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.outline,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // 箭头/外链图标
              Icon(
                Platform.isWindows || Platform.isLinux || Platform.isMacOS
                    ? Icons.open_in_new
                    : Icons.chevron_right,
                color: colorScheme.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
