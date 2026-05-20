import 'package:flutter/material.dart';

import 'package:jia/core/constants/status_constants.dart';

/// 筛选栏组件
class FilterBar extends StatelessWidget {
  /// 创建筛选栏
  const FilterBar({
    required this.categories,
    required this.onCategoryChanged,
    required this.onStatusChanged,
    required this.sortBy,
    required this.sortAsc,
    required this.onSortChanged,
    required this.onSearchTap,
    required this.hasSearch,
    required this.itemCount,
    super.key,
    this.selectedCategory,
    this.selectedStatus,
  });

  /// 可选分类列表
  final List<String> categories;

  /// 选中的分类
  final String? selectedCategory;

  /// 选中的状态
  final String? selectedStatus;

  /// 当前排序字段
  final String sortBy;

  /// 是否升序
  final bool sortAsc;

  /// 是否有搜索内容
  final bool hasSearch;

  /// 物品数量
  final int itemCount;

  /// 分类变更回调
  final ValueChanged<String?> onCategoryChanged;

  /// 状态变更回调
  final ValueChanged<String?> onStatusChanged;

  /// 排序变更回调
  final void Function(String sortBy) onSortChanged;

  /// 搜索点击回调
  final VoidCallback onSearchTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Row(
        children: [
          // 物品数量
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$itemCount',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(width: 8),
          // 分类筛选
          Expanded(
            child: _buildChipDropdown(
              context: context,
              label: selectedCategory ?? '分类',
              isSelected: selectedCategory != null,
              items: ['全部', ...categories],
              onSelected: (value) =>
                  onCategoryChanged(value == '全部' ? null : value),
            ),
          ),
          const SizedBox(width: 8),
          // 状态筛选
          Expanded(
            child: _buildChipDropdown(
              context: context,
              label: selectedStatus ?? '状态',
              isSelected: selectedStatus != null,
              items: ['全部', '即将过期', ...StatusConstants.all],
              onSelected: (value) =>
                  onStatusChanged(value == '全部' ? null : value),
            ),
          ),
          const SizedBox(width: 4),
          // 搜索按钮
          _buildIconButton(
            context: context,
            icon: hasSearch ? Icons.search_off : Icons.search,
            isActive: hasSearch,
            onTap: onSearchTap,
          ),
          // 排序按钮
          _buildSortButton(context),
        ],
      ),
    );
  }

  Widget _buildChipDropdown({
    required BuildContext context,
    required String label,
    required bool isSelected,
    required List<String> items,
    required ValueChanged<String> onSelected,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return PopupMenuButton<String>(
      onSelected: onSelected,
      offset: const Offset(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      itemBuilder: (context) => items
          .map(
            (item) => PopupMenuItem(
              value: item,
              height: 40,
              child: Text(item, style: const TextStyle(fontSize: 14)),
            ),
          )
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? colorScheme.secondaryContainer
              : colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: isSelected
                      ? colorScheme.onSecondaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.arrow_drop_down,
              size: 18,
              color: isSelected
                  ? colorScheme.onSecondaryContainer
                  : colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconButton({
    required BuildContext context,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isActive ? colorScheme.primaryContainer : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 20,
          color: isActive
              ? colorScheme.onPrimaryContainer
              : colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildSortButton(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return PopupMenuButton<String>(
      onSelected: onSortChanged,
      offset: const Offset(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      itemBuilder: (context) => [
        _buildSortItem('name', '名称'),
        _buildSortItem('quantity', '数量'),
        _buildSortItem('status', '状态'),
        _buildSortItem('updatedAt', '更新时间'),
      ],
      child: Container(
        padding: const EdgeInsets.all(8),
        child: Icon(
          Icons.sort,
          size: 20,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  PopupMenuItem<String> _buildSortItem(String value, String label) {
    final isSelected = sortBy == value;
    return PopupMenuItem(
      value: value,
      height: 40,
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          const Spacer(),
          if (isSelected)
            Icon(
              sortAsc ? Icons.arrow_upward : Icons.arrow_downward,
              size: 16,
            ),
        ],
      ),
    );
  }
}
