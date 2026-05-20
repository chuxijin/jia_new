import 'package:flutter/material.dart';

import 'package:jia/core/theme/app_colors.dart';

/// 渐变色球
class GradientBall extends StatelessWidget {
  /// 创建渐变球
  const GradientBall({
    required this.colors,
    this.size = 40,
    this.isSelected = false,
    this.onTap,
    super.key,
  });

  /// 渐变色
  final List<Color> colors;

  /// 大小
  final double size;

  /// 是否选中
  final bool isSelected;

  /// 点击回调
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.3),
          border: isSelected
              ? Border.all(color: AppColors.primaryAccent, width: 2)
              : Border.all(color: Colors.transparent, width: 2),
        ),
        child: Center(
          child: Container(
            width: size * 0.5,
            height: size * 0.5,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors,
              ),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

/// 渐变色球选择器
class GradientBallSelector extends StatelessWidget {
  /// 创建选择器
  const GradientBallSelector({
    required this.selectedIndex,
    required this.onSelected,
    this.ballSize = 50,
    super.key,
  });

  /// 选中索引
  final int selectedIndex;

  /// 选择回调
  final ValueChanged<int> onSelected;

  /// 球大小
  final double ballSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(
        AppColors.gradients.length,
        (index) => GradientBall(
          colors: AppColors.gradients[index],
          size: ballSize,
          isSelected: index == selectedIndex,
          onTap: () => onSelected(index),
        ),
      ),
    );
  }
}

/// 堆叠头像组件
class StackedAvatars extends StatelessWidget {
  /// 创建堆叠头像
  const StackedAvatars({
    required this.count,
    this.size = 40,
    this.overlap = 15,
    this.showMore = false,
    this.moreCount,
    this.onAddTap,
    super.key,
  });

  /// 头像数量
  final int count;

  /// 头像大小
  final double size;

  /// 重叠距离
  final double overlap;

  /// 是否显示更多
  final bool showMore;

  /// 更多数量
  final int? moreCount;

  /// 添加点击回调
  final VoidCallback? onAddTap;

  @override
  Widget build(BuildContext context) {
    final displayCount = count > 4 ? 4 : count;

    return SizedBox(
      width: (size - overlap) * (displayCount + (showMore ? 1 : 0)) + overlap,
      height: size,
      child: Stack(
        children: [
          ...List.generate(displayCount, (index) {
            return Positioned(
              left: (size - overlap) * index,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: AppColors.getGradient(index),
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primaryBackground,
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.person,
                  color: Colors.white,
                  size: size * 0.5,
                ),
              ),
            );
          }),
          if (showMore && moreCount != null)
            Positioned(
              left: (size - overlap) * displayCount,
              child: Container(
                width: size,
                height: size,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '+$moreCount',
                    style: TextStyle(
                      color: AppColors.primaryAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: size * 0.35,
                    ),
                  ),
                ),
              ),
            ),
          if (onAddTap != null)
            Positioned(
              left: (size - overlap) * (displayCount + (showMore ? 1 : 0)),
              child: GestureDetector(
                onTap: onAddTap,
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.add,
                    color: Colors.white,
                    size: size * 0.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 圆形进度指示器
class CircularProgressWidget extends StatelessWidget {
  /// 创建进度指示器
  const CircularProgressWidget({
    required this.progress,
    this.size = 100,
    this.strokeWidth = 8,
    this.backgroundColor,
    this.progressColor,
    this.child,
    super.key,
  });

  /// 进度 (0.0 - 1.0)
  final double progress;

  /// 大小
  final double size;

  /// 描边宽度
  final double strokeWidth;

  /// 背景颜色
  final Color? backgroundColor;

  /// 进度颜色
  final Color? progressColor;

  /// 中心子组件
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          // 背景圆
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                width: strokeWidth,
                color: backgroundColor ?? AppColors.cardBackground,
              ),
            ),
          ),
          // 进度圆
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 800),
              builder: (context, value, _) {
                return CircularProgressIndicator(
                  value: value,
                  strokeWidth: strokeWidth,
                  backgroundColor: Colors.transparent,
                  valueColor: AlwaysStoppedAnimation(
                    progressColor ?? AppColors.success,
                  ),
                );
              },
            ),
          ),
          // 中心内容
          if (child != null) Center(child: child),
        ],
      ),
    );
  }
}
