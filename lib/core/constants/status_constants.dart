import 'package:flutter/material.dart';

/// 物品状态相关常量和工具方法
class StatusConstants {
  const StatusConstants._();

  /// 所有可用状态（按优先级排序）
  static const List<String> all = [
    '已过期',
    '即将过期',
    '缺失',
    '即将用完',
    '待补货',
    '充足',
  ];

  /// 根据状态获取对应颜色
  static Color getColor(String status) {
    switch (status) {
      case '充足':
        return Colors.green;
      case '待补货':
        return Colors.blue;
      case '即将用完':
        return Colors.orange;
      case '缺失':
        return Colors.red;
      case '即将过期':
        return Colors.deepOrange;
      case '已过期':
        return Colors.red.shade900;
      default:
        return Colors.grey;
    }
  }

  /// 根据数量计算状态（本地计算，后端有更准确的计算）
  static String calculate(int quantity, int standardQuantity) {
    if (standardQuantity <= 0) return '充足';
    if (quantity <= 0) return '缺失';
    if (quantity < standardQuantity) return '待补货';
    return '充足';
  }

  /// 状态排序权重（数字越小越紧急）
  static Map<String, int> get sortOrder => {
    '已过期': 0,
    '即将过期': 1,
    '缺失': 2,
    '即将用完': 3,
    '待补货': 4,
    '充足': 5,
  };
}
