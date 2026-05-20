import 'package:flutter/material.dart';

import 'package:jia/core/theme/app_colors.dart';

/// 盒子装饰样式
class AppDecorations {
  const AppDecorations._();

  /// 渐变卡片装饰
  static BoxDecoration gradientCard(int index) => BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: AppColors.getGradient(index),
    ),
    borderRadius: BorderRadius.circular(16),
    boxShadow: [
      BoxShadow(
        color: AppColors.getGradient(index)[0].withValues(alpha: 0.3),
        blurRadius: 12,
        offset: const Offset(0, 6),
      ),
    ],
  );

  /// 暗色卡片装饰
  static BoxDecoration get darkCard => BoxDecoration(
    color: AppColors.cardBackground,
    borderRadius: BorderRadius.circular(16),
  );

  /// 表面卡片装饰
  static BoxDecoration get surfaceCard => BoxDecoration(
    color: AppColors.surfaceBackground,
    borderRadius: BorderRadius.circular(16),
  );

  /// 渐变边框卡片
  static BoxDecoration get gradientBorderCard => BoxDecoration(
    color: AppColors.cardBackground,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(
      color: AppColors.primaryAccent.withValues(alpha: 0.3),
    ),
  );

  /// 底部弹窗顶部装饰
  static BoxDecoration get bottomSheetTop => BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        HexColor.fromHex('625B8B'),
        const Color.fromRGBO(98, 99, 102, 1),
        HexColor.fromHex('181a1f'),
        HexColor.fromHex('181a1f'),
      ],
    ),
    borderRadius: const BorderRadius.only(
      topLeft: Radius.circular(20),
      topRight: Radius.circular(20),
    ),
  );

  /// 底部弹窗内部装饰
  static BoxDecoration get bottomSheetInner => BoxDecoration(
    color: AppColors.surfaceBackground,
    borderRadius: BorderRadius.circular(20),
  );

  /// 圆形头像装饰
  static BoxDecoration avatarDecoration(List<Color> colors) => BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: colors,
    ),
    shape: BoxShape.circle,
  );

  /// 状态标签装饰
  static BoxDecoration statusBadge(Color color) => BoxDecoration(
    color: color.withValues(alpha: 0.15),
    borderRadius: BorderRadius.circular(20),
    border: Border.all(
      color: color.withValues(alpha: 0.3),
    ),
  );
}

/// 按钮样式
class AppButtonStyles {
  const AppButtonStyles._();

  /// 主要按钮样式（蓝色圆角）
  static ButtonStyle get primary => ButtonStyle(
    backgroundColor: WidgetStateProperty.all(AppColors.primaryAccent),
    foregroundColor: WidgetStateProperty.all(Colors.white),
    shape: WidgetStateProperty.all(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(50),
      ),
    ),
    padding: WidgetStateProperty.all(
      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
    ),
  );

  /// 次要按钮样式（边框）
  static ButtonStyle get secondary => ButtonStyle(
    backgroundColor: WidgetStateProperty.all(AppColors.surfaceBackground),
    foregroundColor: WidgetStateProperty.all(Colors.white),
    shape: WidgetStateProperty.all(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(50),
        side: const BorderSide(color: AppColors.textHint),
      ),
    ),
    padding: WidgetStateProperty.all(
      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
    ),
  );

  /// 文字按钮样式
  static ButtonStyle get text => ButtonStyle(
    foregroundColor: WidgetStateProperty.all(AppColors.primaryAccent),
    padding: WidgetStateProperty.all(
      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    ),
  );
}
