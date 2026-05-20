import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jia/core/theme/app_colors.dart';

/// 应用文字样式
class AppTextStyles {
  const AppTextStyles._();

  // ===== 标题样式 =====
  static TextStyle get displayLarge => GoogleFonts.notoSansSc(
    fontSize: 32,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  static TextStyle get headlineLarge => GoogleFonts.notoSansSc(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  static TextStyle get headlineMedium => GoogleFonts.notoSansSc(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle get headlineSmall => GoogleFonts.notoSansSc(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  // ===== 正文样式 =====
  static TextStyle get bodyLarge => GoogleFonts.notoSansSc(
    fontSize: 16,
    fontWeight: FontWeight.normal,
    color: AppColors.textPrimary,
  );

  static TextStyle get bodyMedium => GoogleFonts.notoSansSc(
    fontSize: 14,
    fontWeight: FontWeight.normal,
    color: AppColors.textSecondary,
  );

  static TextStyle get bodySmall => GoogleFonts.notoSansSc(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    color: AppColors.textHint,
  );

  // ===== 标签样式 =====
  static TextStyle get labelLarge => GoogleFonts.notoSansSc(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle get labelMedium => GoogleFonts.notoSansSc(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );

  static TextStyle get labelSmall => GoogleFonts.notoSansSc(
    fontSize: 10,
    fontWeight: FontWeight.w500,
    color: AppColors.textHint,
  );

  // ===== 品牌样式 =====
  static TextStyle get brand => GoogleFonts.notoSansSc(
    fontSize: 35,
    fontWeight: FontWeight.bold,
    color: AppColors.primaryBlue,
  );
}
