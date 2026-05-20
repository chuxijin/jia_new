import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/core/constants/status_constants.dart';
import 'package:jia/features/items/data/models/item.dart';

/// 物品详情页面
class ItemDetailPage extends StatelessWidget {
  /// 创建详情页面
  const ItemDetailPage({
    required this.item,
    required this.onDeleted,
    required this.onUpdated,
    super.key,
  });

  /// 物品数据
  final Item item;

  /// 删除回调
  final VoidCallback onDeleted;

  /// 更新回调
  final VoidCallback onUpdated;

  /// 获取图片完整 URL
  String _getImageUrl(String path) {
    if (path.startsWith('http')) return path;
    return '${ApiEndpoints.baseUrl}/static/upload/$path';
  }

  void _showFullImage(BuildContext context) {
    if (item.imagePath == null) return;

    unawaited(
      Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (context) => Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              iconTheme: const IconThemeData(color: Colors.white),
            ),
            extendBodyBehindAppBar: true,
            body: Center(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 4,
                child: CachedNetworkImage(
                  imageUrl: _getImageUrl(item.imagePath!),
                  fit: BoxFit.contain,
                  errorWidget: (context, url, error) => const Icon(
                    Icons.image_not_supported,
                    color: Colors.white54,
                    size: 64,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editItem(BuildContext context) async {
    final result = await context.push<bool>(
      '/item/${item.id}/edit',
      extra: item,
    );
    if (result ?? false) {
      onUpdated();
      if (context.mounted) context.pop();
    }
  }

  Widget _buildInfoRow(
    String label,
    String? value, {
    IconData? icon,
    Color? valueColor,
  }) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: Colors.grey[600]),
            const SizedBox(width: 12),
          ],
          SizedBox(
            width: 70,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontSize: 14, color: valueColor),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = StatusConstants.getColor(item.status);

    return Scaffold(
      appBar: AppBar(
        title: Text(item.name),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: '编辑',
            onPressed: () => unawaited(_editItem(context)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => _showFullImage(context),
              child: Container(
                width: double.infinity,
                height: 280,
                color: Colors.grey[100],
                child: item.imagePath != null
                    ? Hero(
                        tag: 'item_image_${item.id}',
                        child: CachedNetworkImage(
                          imageUrl: _getImageUrl(item.imagePath!),
                          fit: BoxFit.contain,
                          errorWidget: (context, url, error) => Icon(
                            Icons.image_not_supported,
                            color: Colors.grey[400],
                            size: 64,
                          ),
                        ),
                      )
                    : Center(
                        child: Icon(
                          Icons.inventory_2_outlined,
                          color: Colors.grey[400],
                          size: 64,
                        ),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.isExpired)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning, color: Colors.red),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '此物品已过期',
                              style: TextStyle(
                                color: Colors.red.shade900,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (item.isExpiringSoon)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.access_time, color: Colors.orange),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '此物品即将过期',
                              style: TextStyle(
                                color: Colors.orange.shade900,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: statusColor.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          item.status,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '${item.quantity} / ${item.standardQuantity}',
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                      ),
                      if (item.price != null)
                        Text(
                          '¥${item.price!.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                  const Divider(height: 32),
                  _buildInfoRow(
                    '分类',
                    item.category,
                    icon: Icons.category_outlined,
                  ),
                  _buildInfoRow(
                    '位置',
                    item.location,
                    icon: Icons.location_on_outlined,
                  ),
                  _buildInfoRow(
                    '消耗周期',
                    item.consumeDays != null ? '${item.consumeDays} 天' : null,
                    icon: Icons.loop_outlined,
                  ),
                  _buildInfoRow(
                    '保质期',
                    item.expireDate,
                    icon: Icons.event_outlined,
                    valueColor: item.isExpired
                        ? Colors.red
                        : (item.isExpiringSoon ? Colors.orange : null),
                  ),
                  _buildInfoRow(
                    '购入时间',
                    item.acquiredDate,
                    icon: Icons.calendar_today_outlined,
                  ),
                  _buildInfoRow(
                    '处置方式',
                    item.disposalMethod,
                    icon: Icons.delete_outline,
                  ),
                  _buildInfoRow(
                    '描述',
                    item.description,
                    icon: Icons.description_outlined,
                  ),
                  _buildInfoRow(
                    '备注',
                    item.notes,
                    icon: Icons.notes_outlined,
                  ),
                  const Divider(height: 32),
                  Text(
                    '创建于 ${item.createdAt.toString().substring(0, 16)}',
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '更新于 ${item.updatedAt.toString().substring(0, 16)}',
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
