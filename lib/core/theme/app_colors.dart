import 'package:flutter/material.dart';

/// 应用颜色常量 - 基于 Taskez 风格
class AppColors {
  const AppColors._();

  // ===== 渐变色球组合 =====
  static final List<List<Color>> gradients = [
    [HexColor.fromHex('87D3DF'), HexColor.fromHex('DEABEF')], // 青紫
    [HexColor.fromHex('FC946E'), HexColor.fromHex('FFD996')], // 橙黄
    [HexColor.fromHex('87C76F'), HexColor.fromHex('A8E063')], // 绿色
    [HexColor.fromHex('E7B2EF'), HexColor.fromHex('EEFCCF')], // 粉绿
    [HexColor.fromHex('8CE0DF'), HexColor.fromHex('B8F0EF')], // 青色
    [HexColor.fromHex('899FFE'), HexColor.fromHex('A1C4FD')], // 蓝紫
    [HexColor.fromHex('FDA7FF'), HexColor.fromHex('F5CBFF')], // 粉色
  ];

  // ===== 小米风格核心色彩 (MIUI/HyperOS Style) =====

  // 主色调 - 小米蓝/清爽蓝
  static const Color primaryBlue = Color(0xFF3482F6);
  static const Color primaryOrange = Color(0xFFFF6900); // 用于警告或特殊强调

  // 背景色 - 极致简洁
  static const Color lightBackground = Color(0xFFF5f5F7); // 浅灰背景
  static const Color lightSurface = Colors.white; // 纯白表面

  // 暗色模式背景 (虽然主要优化浅色，但也保持暗色一致性)
  static const Color darkBackground = Color(0xFF000000);
  static const Color darkSurface = Color(0xFF1C1C1E);

  // ===== 文字颜色 =====
  static const Color textPrimary = Color(0xFF1A1A1A); // 近乎纯黑
  static const Color textSecondary = Color(0xFF757575); // 次要文字
  static const Color textHint = Color(0xFFBDBDBD); // 占位提示
  static const Color textOnPrimary = Colors.white;

  // ===== 状态颜色 (柔和版) =====
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFFB74D);
  static const Color error = Color(0xFFE53935);
  static const Color info = Color(0xFF2196F3);

  // ===== 旧渐变色保留并优化 (可选使用) =====
  static final List<List<Color>> gradientsAlt = [
    [const Color(0xFF3482F6), const Color(0xFF64B5F6)], // 蓝色渐变
    [const Color(0xFFFF6900), const Color(0xFFFF9E80)], // 橙色渐变
  ];

  /// Get gradient by index
  static List<Color> getGradient(int index) {
    return gradients[index % gradients.length];
  }

  /// Primary Accent
  static Color get primaryAccent => primaryBlue;

  /// Card Background (Dark)
  static Color get cardBackground => darkSurface;

  /// Grey Text
  static Color get textGrey => textSecondary;

  /// Secondary Accent
  static Color get secondaryAccent => primaryOrange;

  /// Surface Background (Light)
  static Color get surfaceBackground => lightSurface;

  /// Primary Background (Dark)
  static Color get primaryBackground => darkBackground;

  /// Secondary Background (Dark Surface)
  static Color get secondaryBackground => darkSurface;

  /// 根据状态获取颜色
  static Color getStatusColor(String status) {
    switch (status) {
      case '充足':
        return success;
      case '不足':
        return warning;
      case '待补货':
        return info;
      case '缺失':
        return error;
      default:
        return textSecondary;
    }
  }
}

/// HexColor 扩展
extension HexColor on Color {
  static Color fromHex(String hexString) {
    final buffer = StringBuffer();
    if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
    buffer.write(hexString.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }

  String toHex({bool leadingHashSign = true}) =>
      '${leadingHashSign ? '#' : ''}'
      '${(a * 255.0).round().clamp(0, 255).toRadixString(16).padLeft(2, '0')}'
      '${(r * 255.0).round().clamp(0, 255).toRadixString(16).padLeft(2, '0')}'
      '${(g * 255.0).round().clamp(0, 255).toRadixString(16).padLeft(2, '0')}'
      '${(b * 255.0).round().clamp(0, 255).toRadixString(16).padLeft(2, '0')}';
}

/// 颜色工具函数
Color darken(Color color, [double amount = .1]) {
  assert(amount >= 0 && amount <= 1, 'Amount must be between 0 and 1');
  final hsl = HSLColor.fromColor(color);
  final hslDark = hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0));
  return hslDark.toColor();
}

Color lighten(Color color, [double amount = .1]) {
  assert(amount >= 0 && amount <= 1, 'Amount must be between 0 and 1');
  final hsl = HSLColor.fromColor(color);
  final hslLight = hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0));
  return hslLight.toColor();
}
