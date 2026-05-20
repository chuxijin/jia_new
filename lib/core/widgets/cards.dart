import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:jia/core/theme/app_colors.dart';
import 'package:jia/core/theme/app_spacing.dart';

/// 进度卡片
class ProgressCard extends StatelessWidget {
  /// 创建进度卡片
  const ProgressCard({
    required this.title,
    required this.subtitle,
    required this.progress,
    this.gradient,
    this.onTap,
    this.onClose,
    super.key,
  });

  /// 标题
  final String title;

  /// 副标题
  final String subtitle;

  /// 进度 (0.0 - 1.0)
  final double progress;

  /// 渐变色
  final List<Color>? gradient;

  /// 点击回调
  final VoidCallback? onTap;

  /// 关闭回调
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final colors = gradient ?? AppColors.getGradient(0);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 150,
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: colors[0].withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
        ),
        child: Stack(
          children: [
            if (onClose != null)
              Positioned(
                top: 10,
                right: 10,
                child: GestureDetector(
                  onTap: onClose,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.notoSansSc(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      color: Colors.white,
                    ),
                  ),
                  AppSpacing.v8,
                  Text(
                    subtitle,
                    style: GoogleFonts.notoSansSc(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 8,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: progress.clamp(0.0, 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      AppSpacing.h12,
                      Text(
                        '${(progress * 100).toInt()}%',
                        style: GoogleFonts.notoSansSc(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.white,
                        ),
                      ),
                    ],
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

/// 统计卡片
class StatCard extends StatelessWidget {
  /// 创建统计卡片
  const StatCard({
    required this.icon,
    required this.value,
    required this.label,
    this.gradient,
    this.onTap,
    super.key,
  });

  /// 图标
  final IconData icon;

  /// 数值
  final String value;

  /// 标签
  final String label;

  /// 渐变色
  final List<Color>? gradient;

  /// 点击回调
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = gradient ?? AppColors.getGradient(0);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: colors[0].withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.white, size: 28),
            AppSpacing.v12,
            Text(
              value,
              style: GoogleFonts.notoSansSc(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            AppSpacing.v4,
            Text(
              label,
              style: GoogleFonts.notoSansSc(
                fontSize: 14,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 暗色信息卡片
class DarkInfoCard extends StatelessWidget {
  /// 创建卡片
  const DarkInfoCard({
    required this.child,
    this.padding,
    this.onTap,
    super.key,
  });

  /// 子组件
  final Widget child;

  /// 内边距
  final EdgeInsets? padding;

  /// 点击回调
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
        ),
        child: child,
      ),
    );
  }
}
