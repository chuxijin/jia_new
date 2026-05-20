import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:jia/core/theme/app_colors.dart';

/// 主要按钮
class AppPrimaryButton extends StatelessWidget {
  /// 创建按钮
  const AppPrimaryButton({
    required this.text,
    this.onPressed,
    this.width,
    this.height = 50,
    this.gradient,
    super.key,
  });

  /// 按钮文字
  final String text;

  /// 点击回调
  final VoidCallback? onPressed;

  /// 按钮宽度
  final double? width;

  /// 按钮高度
  final double height;

  /// 渐变色（可选）
  final List<Color>? gradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: gradient != null
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradient!,
              )
            : null,
        color: gradient == null ? AppColors.primaryAccent : null,
        borderRadius: BorderRadius.circular(50),
        boxShadow: [
          BoxShadow(
            color: (gradient?.first ?? AppColors.primaryAccent).withValues(
              alpha: 0.3,
            ),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(50),
          child: Center(
            child: Text(
              text,
              style: GoogleFonts.notoSansSc(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 次要按钮（边框样式）
class AppSecondaryButton extends StatelessWidget {
  /// 创建按钮
  const AppSecondaryButton({
    required this.text,
    this.onPressed,
    this.width,
    this.height = 50,
    super.key,
  });

  /// 按钮文字
  final String text;

  /// 点击回调
  final VoidCallback? onPressed;

  /// 按钮宽度
  final double? width;

  /// 按钮高度
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceBackground,
        borderRadius: BorderRadius.circular(50),
        border: Border.all(color: AppColors.textHint),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(50),
          child: Center(
            child: Text(
              text,
              style: GoogleFonts.notoSansSc(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 图标按钮（圆形边框）
class AppIconButton extends StatelessWidget {
  /// 创建按钮
  const AppIconButton({
    required this.icon,
    this.onTap,
    this.size = 40,
    super.key,
  });

  /// 图标
  final IconData icon;

  /// 点击回调
  final VoidCallback? onTap;

  /// 按钮大小
  final double size;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.textHint.withValues(alpha: 0.3),
          ),
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: size * 0.5,
        ),
      ),
    );
  }
}
