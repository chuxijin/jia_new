/// 每日营养目标
class NutritionTarget {
  const NutritionTarget({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  Map<String, dynamic> toJson() => {
    'calories': _round(calories),
    'protein': _round(protein),
    'carbs': _round(carbs),
    'fat': _round(fat),
  };

  double _round(double v) => double.parse(v.toStringAsFixed(1));
}
