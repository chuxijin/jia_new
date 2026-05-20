import 'package:flutter/material.dart';

import 'package:jia/core/constants/status_constants.dart';

/// 状态标签组件
class StatusBadge extends StatelessWidget {
  /// 创建状态标签
  const StatusBadge({
    required this.status,
    super.key,
    this.fontSize = 11,
  });

  /// 状态文本
  final String status;

  /// 字体大小
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final color = StatusConstants.getColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
        ),
      ),
    );
  }
}
