import 'dart:convert';

import 'package:jia/features/diet/data/models/meal.dart';
import 'package:jia/features/diet/data/models/nutrition_target.dart';

/// 完整配餐方案
class MealPlan {
  MealPlan({
    required this.target,
    required this.meals,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final NutritionTarget target;
  final List<Meal> meals;
  final DateTime createdAt;

  double get actualCalories => meals.fold(0, (s, m) => s + m.totalCalories);

  double get actualProtein => meals.fold(0, (s, m) => s + m.totalProtein);

  double get actualCarbs => meals.fold(0, (s, m) => s + m.totalCarbs);

  double get actualFat => meals.fold(0, (s, m) => s + m.totalFat);

  Map<String, dynamic> toJson() {
    final date = createdAt;
    final dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return {
      'date': dateStr,
      'target': target.toJson(),
      'actual': {
        'calories': _r(actualCalories),
        'protein': _r(actualProtein),
        'carbs': _r(actualCarbs),
        'fat': _r(actualFat),
      },
      'meals': meals.map((m) => m.toJson()).toList(),
    };
  }

  /// 格式化的 JSON 字符串
  String toJsonString() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(toJson());
  }

  double _r(double v) => double.parse(v.toStringAsFixed(1));
}
