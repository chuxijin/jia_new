import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:jia/core/theme/app_colors.dart';

/// 搜索框
class AppSearchBox extends StatelessWidget {
  /// 创建搜索框
  const AppSearchBox({
    this.placeholder = '搜索...',
    this.controller,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  /// 占位文字
  final String placeholder;

  /// 控制器
  final TextEditingController? controller;

  /// 输入变化回调
  final ValueChanged<String>? onChanged;

  /// 提交回调
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      style: GoogleFonts.notoSansSc(fontSize: 16, color: Colors.white),
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      decoration: InputDecoration(
        border: OutlineInputBorder(
          borderSide: BorderSide.none,
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        prefixIcon: Icon(Icons.search, color: AppColors.textGrey),
        suffixIcon: controller != null
            ? IconButton(
                onPressed: () => controller!.clear(),
                icon: const Icon(
                  Icons.close,
                  color: AppColors.textHint,
                  size: 20,
                ),
              )
            : null,
        hintText: placeholder,
        hintStyle: GoogleFonts.notoSansSc(
          fontSize: 16,
          color: AppColors.textHint,
        ),
        filled: true,
        fillColor: AppColors.cardBackground,
      ),
    );
  }
}

/// 带标签的输入框
class AppLabelledInput extends StatelessWidget {
  /// 创建输入框
  const AppLabelledInput({
    required this.label,
    required this.controller,
    this.placeholder,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.maxLines = 1,
    this.onChanged,
    super.key,
  });

  /// 标签
  final String label;

  /// 控制器
  final TextEditingController controller;

  /// 占位文字
  final String? placeholder;

  /// 键盘类型
  final TextInputType keyboardType;

  /// 是否隐藏文字
  final bool obscureText;

  /// 最大行数
  final int maxLines;

  /// 变化回调
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: GoogleFonts.notoSansSc(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textHint,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          style: GoogleFonts.notoSansSc(
            fontWeight: FontWeight.w500,
            fontSize: 16,
            color: Colors.white,
          ),
          keyboardType: keyboardType,
          obscureText: obscureText,
          maxLines: maxLines,
          onChanged: onChanged,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            hintText: placeholder,
            hintStyle: GoogleFonts.notoSansSc(
              fontSize: 16,
              color: AppColors.textHint,
            ),
            filled: true,
            fillColor: AppColors.surfaceBackground,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColors.textHint.withValues(alpha: 0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.primaryAccent),
            ),
          ),
        ),
      ],
    );
  }
}
