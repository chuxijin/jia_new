import 'package:flutter/material.dart';

/// 间距常量
class AppSpacing {
  const AppSpacing._();

  // ===== 垂直间距 =====
  static const SizedBox v4 = SizedBox(height: 4);
  static const SizedBox v8 = SizedBox(height: 8);
  static const SizedBox v12 = SizedBox(height: 12);
  static const SizedBox v16 = SizedBox(height: 16);
  static const SizedBox v20 = SizedBox(height: 20);
  static const SizedBox v24 = SizedBox(height: 24);
  static const SizedBox v32 = SizedBox(height: 32);
  static const SizedBox v40 = SizedBox(height: 40);

  // ===== 水平间距 =====
  static const SizedBox h4 = SizedBox(width: 4);
  static const SizedBox h8 = SizedBox(width: 8);
  static const SizedBox h12 = SizedBox(width: 12);
  static const SizedBox h16 = SizedBox(width: 16);
  static const SizedBox h20 = SizedBox(width: 20);
  static const SizedBox h24 = SizedBox(width: 24);

  // ===== 内边距 =====
  static const EdgeInsets paddingAll4 = EdgeInsets.all(4);
  static const EdgeInsets paddingAll8 = EdgeInsets.all(8);
  static const EdgeInsets paddingAll12 = EdgeInsets.all(12);
  static const EdgeInsets paddingAll16 = EdgeInsets.all(16);
  static const EdgeInsets paddingAll20 = EdgeInsets.all(20);
  static const EdgeInsets paddingAll24 = EdgeInsets.all(24);

  static const EdgeInsets paddingH16 = EdgeInsets.symmetric(horizontal: 16);
  static const EdgeInsets paddingH20 = EdgeInsets.symmetric(horizontal: 20);
  static const EdgeInsets paddingV8 = EdgeInsets.symmetric(vertical: 8);
  static const EdgeInsets paddingV16 = EdgeInsets.symmetric(vertical: 16);

  // ===== 页面边距 =====
  static const EdgeInsets page = EdgeInsets.symmetric(horizontal: 20);
  static const EdgeInsets pageWithTop = EdgeInsets.symmetric(
    horizontal: 20,
    vertical: 16,
  );
}
