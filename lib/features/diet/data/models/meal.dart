import 'package:jia/features/diet/data/models/meal_food_entry.dart';

/// 餐别类型
enum MealType { breakfast, lunch, dinner, snack }

/// 饮食标签（可多选）
enum DietTag { lowCarb, highCarb, lowFat, highFat, lowProtein, highProtein }

/// 标签显示名称
const dietTagLabels = {
  DietTag.lowCarb: '低碳',
  DietTag.highCarb: '高碳',
  DietTag.lowFat: '低脂',
  DietTag.highFat: '高脂',
  DietTag.lowProtein: '低蛋白',
  DietTag.highProtein: '高蛋白',
};

/// 互斥标签对（同一营养素的高低不能同时选）
const dietTagConflicts = {
  DietTag.lowCarb: DietTag.highCarb,
  DietTag.highCarb: DietTag.lowCarb,
  DietTag.lowFat: DietTag.highFat,
  DietTag.highFat: DietTag.lowFat,
  DietTag.lowProtein: DietTag.highProtein,
  DietTag.highProtein: DietTag.lowProtein,
};

/// 单餐模型
class Meal {
  Meal({
    required this.type,
    required this.ratio,
    Set<DietTag>? tags,
    List<MealFoodEntry>? entries,
  }) : tags = tags ?? {},
       entries = entries ?? [];

  final MealType type;

  /// 饮食标签（多选，空集 = 均衡）
  Set<DietTag> tags;

  /// 占全天比例（如 0.3 = 30%）
  double ratio;

  /// 该餐的食物列表
  List<MealFoodEntry> entries;

  double get totalCalories => entries.fold(0.0, (s, e) => s + e.calories);

  double get totalProtein => entries.fold(0.0, (s, e) => s + e.protein);

  double get totalCarbs => entries.fold(0.0, (s, e) => s + e.carbs);

  double get totalFat => entries.fold(0.0, (s, e) => s + e.fat);

  String get typeName => switch (type) {
    MealType.breakfast => '早餐',
    MealType.lunch => '午餐',
    MealType.dinner => '晚餐',
    MealType.snack => '加餐',
  };

  String get tagsName =>
      tags.isEmpty ? '均衡' : tags.map((t) => dietTagLabels[t]).join(' + ');

  Map<String, dynamic> toJson() => {
    'type': typeName,
    'tags': tagsName,
    'ratio': ratio,
    'foods': entries.map((e) => e.toJson()).toList(),
    'subtotal': {
      'calories': _r(totalCalories),
      'protein': _r(totalProtein),
      'carbs': _r(totalCarbs),
      'fat': _r(totalFat),
    },
  };

  double _r(double v) => double.parse(v.toStringAsFixed(1));
}
