import 'package:jia/features/food/data/models/food.dart';

/// 配餐中的单个食物条目
class MealFoodEntry {
  MealFoodEntry({
    required this.food,
    required this.stepSize,
    this.servings = 1,
  });

  final Food food;

  /// 最小步进克数（用户可调，默认=food.servingSize）
  final double stepSize;

  /// 几份（stepSize 的整数倍，stepSize=1 时等同于任意克数）
  double servings;

  /// 实际克数
  double get grams => stepSize * servings;

  /// 基于实际克数计算营养素（食物数据基于 servingSize）
  double get calories => (food.energy ?? 0) * grams / food.servingSize;

  double get protein => (food.protein ?? 0) * grams / food.servingSize;

  double get carbs => (food.carbohydrate ?? 0) * grams / food.servingSize;

  double get fat => (food.fat ?? 0) * grams / food.servingSize;

  Map<String, dynamic> toJson() => {
    'name': food.name,
    'step_size': stepSize,
    'servings': servings,
    'grams': _r(grams),
    'calories': _r(calories),
    'protein': _r(protein),
    'carbs': _r(carbs),
    'fat': _r(fat),
  };

  double _r(double v) => double.parse(v.toStringAsFixed(1));
}
