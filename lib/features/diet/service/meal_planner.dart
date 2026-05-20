import 'dart:math';

import 'package:jia/features/diet/data/models/meal.dart';
import 'package:jia/features/diet/data/models/meal_food_entry.dart';
import 'package:jia/features/diet/data/models/meal_plan.dart';

/// 智能配餐算法
class MealPlanner {
  /// 根据目标和各餐配置，计算每种食物的份数
  static void calculate(MealPlan plan) {
    for (final meal in plan.meals) {
      _calculateMeal(meal, plan);
    }
  }

  static void _calculateMeal(Meal meal, MealPlan plan) {
    if (meal.entries.isEmpty) return;

    // 1. 按比例计算本餐子目标
    var mealProtein = plan.target.protein * meal.ratio;
    var mealCarbs = plan.target.carbs * meal.ratio;
    var mealFat = plan.target.fat * meal.ratio;

    // 2. 根据多选标签叠加调整
    for (final tag in meal.tags) {
      switch (tag) {
        case DietTag.lowFat:
          final reduction = mealFat * 0.4;
          mealFat -= reduction;
          mealCarbs += reduction * 9 / 4;
        case DietTag.highFat:
          final boost = mealFat * 0.4;
          mealFat += boost;
          mealCarbs -= boost * 9 / 4;
        case DietTag.lowCarb:
          final reduction = mealCarbs * 0.4;
          mealCarbs -= reduction;
          mealFat += reduction * 4 / 9;
        case DietTag.highCarb:
          final boost = mealCarbs * 0.4;
          mealCarbs += boost;
          mealFat -= boost * 4 / 9;
        case DietTag.lowProtein:
          final reduction = mealProtein * 0.3;
          mealProtein -= reduction;
          final cal = reduction * 4;
          mealCarbs += cal / 2 / 4;
          mealFat += cal / 2 / 9;
        case DietTag.highProtein:
          final boost = mealProtein * 0.3;
          mealProtein += boost;
          final cal = boost * 4;
          mealCarbs -= cal / 2 / 4;
          mealFat -= cal / 2 / 9;
      }
    }

    mealProtein = max(0, mealProtein);
    mealCarbs = max(0, mealCarbs);
    mealFat = max(0, mealFat);

    // 3. 按营养角色分类食物
    final proteinSources = <MealFoodEntry>[];
    final carbSources = <MealFoodEntry>[];
    final fatSources = <MealFoodEntry>[];
    final others = <MealFoodEntry>[];

    for (final entry in meal.entries) {
      final role = _classifyFood(entry);
      switch (role) {
        case _FoodRole.protein:
          proteinSources.add(entry);
        case _FoodRole.carb:
          carbSources.add(entry);
        case _FoodRole.fat:
          fatSources.add(entry);
        case _FoodRole.other:
          others.add(entry);
      }
    }

    // 4. 分步贪心分配
    // 4a. 蛋白质源
    _allocate(
      proteinSources,
      mealProtein,
      (e) => (e.food.protein ?? 0) * e.stepSize / e.food.servingSize,
    );
    mealCarbs -= proteinSources.fold(0.0, (s, e) => s + e.carbs);
    mealFat -= proteinSources.fold(0.0, (s, e) => s + e.fat);
    mealCarbs = max(0, mealCarbs);
    mealFat = max(0, mealFat);

    // 4b. 碳水源
    _allocate(
      carbSources,
      mealCarbs,
      (e) => (e.food.carbohydrate ?? 0) * e.stepSize / e.food.servingSize,
    );
    mealFat -= carbSources.fold(0.0, (s, e) => s + e.fat);
    mealFat = max(0, mealFat);

    // 4c. 脂肪源
    _allocate(
      fatSources,
      mealFat,
      (e) => (e.food.fat ?? 0) * e.stepSize / e.food.servingSize,
    );

    // 4d. 其他食物（蔬菜等）：默认 1 份
    for (final entry in others) {
      entry.servings = 1;
    }
  }

  /// 在同类食物中均分目标营养素，计算份数并取整
  static void _allocate(
    List<MealFoodEntry> sources,
    double targetGrams,
    double Function(MealFoodEntry) nutrientPerServing,
  ) {
    if (sources.isEmpty || targetGrams <= 0) {
      for (final e in sources) {
        e.servings = 0;
      }
      return;
    }

    final perSource = targetGrams / sources.length;
    for (final entry in sources) {
      final nps = nutrientPerServing(entry);
      if (nps <= 0) {
        entry.servings = 0;
        continue;
      }
      final exact = perSource / nps;
      entry.servings = max(0, exact.roundToDouble());
    }
  }

  /// 根据每 100g 营养素密度判定食物角色
  static _FoodRole _classifyFood(MealFoodEntry entry) {
    final f = entry.food;
    final base = f.servingSize;
    final p100 = (f.protein ?? 0) / base * 100;
    final c100 = (f.carbohydrate ?? 0) / base * 100;
    final f100 = (f.fat ?? 0) / base * 100;

    if (p100 >= 15 && p100 >= c100 && p100 >= f100) return _FoodRole.protein;
    if (c100 >= 30 && c100 >= p100 && c100 >= f100) return _FoodRole.carb;
    if (f100 >= 15 && f100 >= p100 && f100 >= c100) return _FoodRole.fat;

    if (p100 >= c100 && p100 >= f100) return _FoodRole.protein;
    if (c100 >= p100 && c100 >= f100) return _FoodRole.carb;
    if (f100 >= p100 && f100 >= c100) return _FoodRole.fat;

    return _FoodRole.other;
  }
}

enum _FoodRole { protein, carb, fat, other }
