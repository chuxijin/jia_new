import 'package:flutter/material.dart';

/// 应用配置
class AppConfig {
  const AppConfig._();

  /// 内网服务列表
  static const List<ServiceItem> services = [
    ServiceItem(
      name: 'Alist',
      url: 'https://alist.yzxj.vip',
      icon: 'folder',
      description: '文件管理',
    ),
    ServiceItem(
      name: 'MinIO',
      url: 'https://minio.yzxj.vip',
      icon: 'cloud',
      description: '对象存储',
    ),
    ServiceItem(
      name: 'Portainer',
      url: 'https://portainer.yzxj.vip',
      icon: 'dns',
      description: '容器管理',
    ),
    // 添加更多服务...
  ];
}

/// 服务项
class ServiceItem {

  const ServiceItem({
    required this.name,
    required this.url,
    required this.icon,
    this.description,
  });
  final String name;
  final String url;
  final String icon;
  final String? description;

  /// 获取图标
  IconData get iconData {
    switch (icon) {
      case 'folder':
        return Icons.folder_outlined;
      case 'cloud':
        return Icons.cloud_outlined;
      case 'dns':
        return Icons.dns_outlined;
      case 'storage':
        return Icons.storage_outlined;
      case 'web':
        return Icons.language;
      case 'code':
        return Icons.code;
      case 'dashboard':
        return Icons.dashboard_outlined;
      case 'settings':
        return Icons.settings_outlined;
      default:
        return Icons.link;
    }
  }
}
