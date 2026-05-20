import 'package:flutter/material.dart';

/// 排序菜单组件
class SortMenu extends StatelessWidget {
  /// 创建排序菜单
  const SortMenu({
    required this.sortBy,
    required this.sortAsc,
    required this.onSortChanged,
    super.key,
  });

  /// 当前排序字段
  final String sortBy;

  /// 是否升序
  final bool sortAsc;

  /// 排序变更回调
  final ValueChanged<String> onSortChanged;

  PopupMenuItem<String> _buildSortMenuItem(
    BuildContext context,
    String value,
    String label,
  ) {
    final isSelected = sortBy == value;
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Expanded(child: Text(label)),
          if (isSelected)
            Icon(
              sortAsc ? Icons.arrow_upward : Icons.arrow_downward,
              size: 16,
              color: Theme.of(context).primaryColor,
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.sort),
      tooltip: '排序',
      onSelected: onSortChanged,
      itemBuilder: (context) => [
        _buildSortMenuItem(context, 'name', '按名称'),
        _buildSortMenuItem(context, 'category', '按分类'),
        _buildSortMenuItem(context, 'status', '按状态'),
        _buildSortMenuItem(context, 'quantity', '按数量'),
        _buildSortMenuItem(context, 'created_at', '按添加时间'),
      ],
    );
  }
}
