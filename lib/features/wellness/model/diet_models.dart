// ================== 安全类型转换 Helper ==================
int _toInt(dynamic val, [int defaultVal = 0]) {
  if (val == null) return defaultVal;
  if (val is int) return val;
  if (val is num) return val.toInt();
  if (val is String) return int.tryParse(val) ?? defaultVal;
  return defaultVal;
}

int? _toIntOrNull(dynamic val) {
  if (val == null) return null;
  if (val is int) return val;
  if (val is num) return val.toInt();
  if (val is String) return int.tryParse(val);
  return null;
}

double _toDouble(dynamic val, [double defaultVal = 0.0]) {
  if (val == null) return defaultVal;
  if (val is double) return val;
  if (val is num) return val.toDouble();
  if (val is String) return double.tryParse(val) ?? defaultVal;
  return defaultVal;
}

double? _toDoubleOrNull(dynamic val) {
  if (val == null) return null;
  if (val is double) return val;
  if (val is num) return val.toDouble();
  if (val is String) return double.tryParse(val);
  return null;
}

// ================== 数据传输辅助模型 ==================

/// 阶段训练计划模型
class TrainingPlanDetail {
  final int id;
  final int phaseId;
  final String venue;
  final int dayOfWeek;
  final String? dayLabel;
  final String dayType;
  final List<int> exerciseIds;

  TrainingPlanDetail({
    required this.id,
    required this.phaseId,
    required this.venue,
    required this.dayOfWeek,
    this.dayLabel,
    required this.dayType,
    this.exerciseIds = const [],
  });

  factory TrainingPlanDetail.fromJson(Map<String, dynamic> json) {
    final rawEx = json['exercise_ids'];
    List<int> exIds = [];
    if (rawEx is List) {
      exIds = rawEx.map((v) => _toInt(v)).toList();
    }
    return TrainingPlanDetail(
      id: _toInt(json['id']),
      phaseId: _toInt(json['phase_id']),
      venue: json['venue'] as String? ?? 'gym',
      dayOfWeek: _toInt(json['day_of_week'], 1),
      dayLabel: json['day_label'] as String?,
      dayType: json['day_type'] as String? ?? 'train',
      exerciseIds: exIds,
    );
  }
}

/// 纯净餐模板模型
class MealTemplateDetail {
  final int id;
  final int? userId;
  final String name;
  final String? mealType;
  final String? description;
  final int sortOrder;
  List<MealTemplateItem> items;
  final double? totalKcal;
  final double? totalProtein;
  final double? totalFat;
  final double? totalCarbs;
  final String? notes;

  // 兼容旧属性 getter
  String get mealName => name;
  String get dayType => 'train';
  int get phaseId => 0;

  MealTemplateDetail({
    required this.id,
    this.userId,
    required this.name,
    this.mealType,
    this.description,
    this.sortOrder = 0,
    required this.items,
    this.totalKcal,
    this.totalProtein,
    this.totalFat,
    this.totalCarbs,
    this.notes,
  });

  factory MealTemplateDetail.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    List<MealTemplateItem> parsedItems = [];
    if (rawItems is List) {
      parsedItems = rawItems
          .map((v) => MealTemplateItem.fromJson(v as Map<String, dynamic>))
          .toList();
    }
    return MealTemplateDetail(
      id: _toInt(json['id']),
      userId: _toIntOrNull(json['user_id']),
      name: (json['name'] ?? json['meal_name']) as String? ?? '未命名餐模板',
      mealType: json['meal_type'] as String?,
      description: json['description'] as String?,
      sortOrder: _toInt(json['sort_order']),
      items: parsedItems,
      totalKcal: _toDoubleOrNull(json['total_kcal']),
      totalProtein: _toDoubleOrNull(json['total_protein']),
      totalFat: _toDoubleOrNull(json['total_fat']),
      totalCarbs: _toDoubleOrNull(json['total_carbs']),
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'meal_type': mealType,
      'description': description,
      'sort_order': sortOrder,
      'items': items
          .map((it) => {'food_id': it.foodId, 'qty': it.qty})
          .toList(),
      'notes': notes,
    };
  }
}

class MealTemplateItem {
  final int foodId;
  double qty;
  final FoodDetail? food;

  MealTemplateItem({
    required this.foodId,
    required this.qty,
    this.food,
  });

  factory MealTemplateItem.fromJson(Map<String, dynamic> json) {
    final foodJson = json['food'];
    return MealTemplateItem(
      foodId: _toInt(json['food_id'] ?? json['foodId']),
      qty: _toDouble(json['qty'], 100.0),
      food: foodJson != null
          ? FoodDetail.fromJson(foodJson as Map<String, dynamic>)
          : null,
    );
  }
}

/// 每日打卡日志模型
class DailyLogDetail {
  final int? id;
  final String logDate;
  final int? phaseId;
  final String? dayType;
  final List<DailyMealDetail> meals;

  DailyLogDetail({
    this.id,
    required this.logDate,
    this.phaseId,
    this.dayType,
    required this.meals,
  });

  factory DailyLogDetail.fromJson(Map<String, dynamic> json) {
    final rawMeals = json['meals'];
    List<DailyMealDetail> parsedMeals = [];
    if (rawMeals is List) {
      parsedMeals = rawMeals
          .map((v) => DailyMealDetail.fromJson(v as Map<String, dynamic>))
          .toList();
    }
    return DailyLogDetail(
      id: _toIntOrNull(json['id']),
      logDate: json['log_date'] as String? ?? '',
      phaseId: _toIntOrNull(json['phase_id']),
      dayType: json['day_type'] as String?,
      meals: parsedMeals,
    );
  }
}

class DailyMealDetail {
  final int mealIndex;
  final String name;
  final List<DailyMealItem> items;

  DailyMealDetail({
    required this.mealIndex,
    required this.name,
    required this.items,
  });

  factory DailyMealDetail.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    List<DailyMealItem> parsedItems = [];
    if (rawItems is List) {
      parsedItems = rawItems
          .map((v) => DailyMealItem.fromJson(v as Map<String, dynamic>))
          .toList();
    }
    return DailyMealDetail(
      mealIndex: _toInt(json['mealIndex'] ?? json['meal_index']),
      name: json['name'] as String? ?? '',
      items: parsedItems,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'mealIndex': mealIndex,
      'name': name,
      'items': items.map((it) => it.toJson()).toList(),
    };
  }
}

class DailyMealItem {
  final int foodId;
  final String foodName;
  final double qty;
  final double protein;
  final double carbs;
  final double fat;
  final int kcal;
  final bool isEaten;

  DailyMealItem({
    required this.foodId,
    required this.foodName,
    required this.qty,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.kcal,
    this.isEaten = true,
  });

  factory DailyMealItem.fromJson(Map<String, dynamic> json) {
    return DailyMealItem(
      foodId: _toInt(json['foodId'] ?? json['food_id']),
      foodName: json['foodName'] as String? ?? '未知食物',
      qty: _toDouble(json['qty']),
      protein: _toDouble(json['protein']),
      carbs: _toDouble(json['carbs']),
      fat: _toDouble(json['fat']),
      kcal: _toInt(json['kcal']),
      isEaten: json['isEaten'] as bool? ?? json['is_eaten'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'foodId': foodId,
      'foodName': foodName,
      'qty': qty,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'kcal': kcal,
      'isEaten': isEaten,
      'is_eaten': isEaten,
    };
  }
}

/// 食物详情模型 (用于缓存与详细计算)
class FoodDetail {
  final int id;
  final String name;
  final double servingSize;
  final String servingUnit;
  final double? servingPrice;
  final double stepSize;
  final double? energy;
  final double? protein;
  final double? carbohydrate;
  final double? fat;
  final double? fiber;
  final Map<String, dynamic>? vitamins;
  final Map<String, dynamic>? minerals;
  final Map<String, dynamic>? fattyAcids;

  FoodDetail({
    required this.id,
    required this.name,
    required this.servingSize,
    required this.servingUnit,
    this.servingPrice,
    required this.stepSize,
    this.energy,
    this.protein,
    this.carbohydrate,
    this.fat,
    this.fiber,
    this.vitamins,
    this.minerals,
    this.fattyAcids,
  });

  factory FoodDetail.fromJson(Map<String, dynamic> json) {
    return FoodDetail(
      id: _toInt(json['id']),
      name: json['name'] as String? ?? '',
      servingSize: _toDouble(json['serving_size'], 100.0),
      servingUnit: json['serving_unit'] as String? ?? 'g',
      servingPrice: _toDoubleOrNull(json['serving_price']),
      stepSize: _toDouble(json['step_size'], 1.0),
      energy: _toDoubleOrNull(json['energy']),
      protein: _toDoubleOrNull(json['protein']),
      carbohydrate: _toDoubleOrNull(json['carbohydrate']),
      fat: _toDoubleOrNull(json['fat']),
      fiber: _toDoubleOrNull(json['fiber']),
      vitamins: json['vitamins'] is Map
          ? Map<String, dynamic>.from(json['vitamins'] as Map)
          : null,
      minerals: json['minerals'] is Map
          ? Map<String, dynamic>.from(json['minerals'] as Map)
          : null,
      fattyAcids: json['fatty_acids'] is Map
          ? Map<String, dynamic>.from(json['fatty_acids'] as Map)
          : null,
    );
  }
}

/// 快速搜索食物结果条目
class FoodSearchResult {
  final int id;
  final String name;
  final double energy;
  final double protein;
  final double carbohydrate;
  final double fat;
  final String servingUnit;

  FoodSearchResult({
    required this.id,
    required this.name,
    required this.energy,
    required this.protein,
    required this.carbohydrate,
    required this.fat,
    required this.servingUnit,
  });

  factory FoodSearchResult.fromJson(Map<String, dynamic> json) {
    return FoodSearchResult(
      id: _toInt(json['id']),
      name: json['name'] as String? ?? '',
      energy: _toDouble(json['energy']),
      protein: _toDouble(json['protein']),
      carbohydrate: _toDouble(json['carbohydrate']),
      fat: _toDouble(json['fat']),
      servingUnit: json['serving_unit'] as String? ?? 'g',
    );
  }
}

/// 微量元素贡献计算条目
class MicroContribution {
  final int foodId;
  final String name;
  double qty;
  final String unit;
  double amount;
  final bool isEaten;

  MicroContribution({
    required this.foodId,
    required this.name,
    required this.qty,
    required this.unit,
    required this.amount,
    this.isEaten = true,
  });
}
