import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:jia/core/theme/app_colors.dart';
import 'package:jia/core/theme/app_spacing.dart';

/// 列表项卡片
class ListItemCard extends StatelessWidget {

  /// 创建列表项卡片
  const ListItemCard({
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.gradientIndex,
    this.onTap,
    this.onLongPress,
    super.key,
  });
  /// 标题
  final String title;

  /// 副标题
  final String? subtitle;

  /// 左侧组件
  final Widget? leading;

  /// 右侧组件
  final Widget? trailing;

  /// 渐变色索引
  final int? gradientIndex;

  /// 点击回调
  final VoidCallback? onTap;

  /// 长按回调
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              AppSpacing.h16,
            ] else if (gradientIndex != null) ...[
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: AppColors.getGradient(gradientIndex!),
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.inventory_2,
                  color: Colors.white,
                ),
              ),
              AppSpacing.h16,
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.notoSansSc(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle != null) ...[
                    AppSpacing.v4,
                    Text(
                      subtitle!,
                      style: GoogleFonts.notoSansSc(
                        fontSize: 14,
                        color: AppColors.textGrey,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// 任务项卡片（带复选框）
class TaskItemCard extends StatelessWidget {

  /// 创建任务项卡片
  const TaskItemCard({
    required this.title,
    required this.isCompleted,
    required this.onToggle,
    this.subtitle,
    this.date,
    this.gradientIndex,
    this.onTap,
    super.key,
  });
  /// 标题
  final String title;

  /// 是否完成
  final bool isCompleted;

  /// 切换回调
  final VoidCallback onToggle;

  /// 副标题
  final String? subtitle;

  /// 日期
  final String? date;

  /// 渐变色索引
  final int? gradientIndex;

  /// 点击回调
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = gradientIndex != null
        ? AppColors.getGradient(gradientIndex!)
        : null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: isCompleted
              ? Border.all(
                  color: AppColors.success.withValues(alpha: 0.3),
                )
              : null,
        ),
        child: Row(
          children: [
            // 复选框
            GestureDetector(
              onTap: onToggle,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  gradient: isCompleted && colors != null
                      ? LinearGradient(colors: colors)
                      : null,
                  color: isCompleted && colors == null
                      ? AppColors.success
                      : null,
                  borderRadius: BorderRadius.circular(8),
                  border: !isCompleted
                      ? Border.all(color: AppColors.textHint, width: 2)
                      : null,
                ),
                child: isCompleted
                    ? const Icon(Icons.check, color: Colors.white, size: 18)
                    : null,
              ),
            ),
            AppSpacing.h16,
            // 内容
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.notoSansSc(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isCompleted ? AppColors.textGrey : Colors.white,
                      decoration: isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  if (subtitle != null) ...[
                    AppSpacing.v4,
                    Text(
                      subtitle!,
                      style: GoogleFonts.notoSansSc(
                        fontSize: 14,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // 日期
            if (date != null)
              Text(
                date!,
                style: GoogleFonts.notoSansSc(
                  fontSize: 12,
                  color: isCompleted
                      ? AppColors.textHint
                      : AppColors.secondaryAccent,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 状态标签
class StatusBadge extends StatelessWidget {

  /// 创建状态标签
  const StatusBadge({
    required this.status,
    this.size = StatusBadgeSize.medium,
    super.key,
  });
  /// 状态文字
  final String status;

  /// 大小
  final StatusBadgeSize size;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.getStatusColor(status);
    final fontSize = size == StatusBadgeSize.small ? 10.0 : 12.0;
    final padding = size == StatusBadgeSize.small
        ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
        : const EdgeInsets.symmetric(horizontal: 12, vertical: 6);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        status,
        style: GoogleFonts.notoSansSc(
          fontSize: fontSize,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }
}

/// 状态标签大小
enum StatusBadgeSize { small, medium }
