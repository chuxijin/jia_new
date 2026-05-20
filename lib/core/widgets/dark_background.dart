import 'package:flutter/material.dart';

import 'package:jia/core/theme/app_colors.dart';

/// 暗色径向渐变背景
class DarkRadialBackground extends StatelessWidget {
  /// 创建背景
  const DarkRadialBackground({
    required this.color,
    this.position = 'bottomRight',
    super.key,
  });

  /// 渐变色
  final Color color;

  /// 位置: 'bottomRight' 或 'topLeft'
  final String position;

  @override
  Widget build(BuildContext context) {
    final baseColor = HexColor.fromHex('1D192D');
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          colors: [baseColor, baseColor, baseColor, color],
          center: position == 'bottomRight'
              ? Alignment.bottomRight
              : Alignment.topLeft,
          radius: 1.5,
        ),
      ),
    );
  }
}

/// 分屏暗色背景
class DarkSplitBackground extends StatelessWidget {
  /// 创建背景
  const DarkSplitBackground({
    this.topColor,
    this.bottomColor,
    super.key,
  });

  /// 顶部颜色
  final Color? topColor;

  /// 底部颜色
  final Color? bottomColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            topColor ?? AppColors.primaryBackground,
            bottomColor ?? AppColors.secondaryBackground,
          ],
        ),
      ),
    );
  }
}
