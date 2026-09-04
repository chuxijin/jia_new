import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/core/theme/app_colors.dart';
import 'package:jia/features/wellness/model/diet_models.dart';
import 'package:jia/features/wellness/model/micro_rdi_preset.dart';
import 'package:jia/features/wellness/view/healthy_tab.dart';
import 'package:jia/features/wellness/widgets/diet/add_food_search_dialog.dart';
import 'package:jia/features/wellness/widgets/diet/daily_cost_dialog.dart';
import 'package:jia/features/wellness/widgets/diet/meal_template_sheet.dart';
import 'package:jia/features/wellness/widgets/diet/micro_contributions_dialog.dart';
import 'package:jia/features/wellness/widgets/diet/nutrient_distribution_dialog.dart';
import 'package:jia/features/wellness/widgets/diet/weekly_budget_dialog.dart';
import 'package:jia/core/widgets/micro_interactions/micro_interactions.dart';

/// 今日饮食详情专注页 (类似于原 fitness 营养方案)
class HealthyDietPage extends StatefulWidget {
  final TrainingPhaseModel? initialPhase;
  final DailyLogModel? initialLog;

  const HealthyDietPage({
    super.key,
    this.initialPhase,
    this.initialLog,
  });

  @override
  State<HealthyDietPage> createState() => _HealthyDietPageState();
}

class _HealthyDietPageState extends State<HealthyDietPage> {
  final ApiClient _apiClient = ApiClient();

  List<TrainingPlanDetail> _plans = [];
  List<MealTemplateDetail> _mealTemplates = [];
  final Map<int, FoodDetail> _foodCache = {};
  TrainingPhaseModel? _currentPhase;
  int _activeDay = 1; // 1-7 (周一至周日)
  String _selectedVariant = 'A'; // 当前周计划 A/B 方案切换

  DailyLogDetail? _currentDateLog;
  bool _isSavingLog = false;
  bool _isSavingTemplate = false;
  bool _isLoading = true;

  final Set<int> _expandedMeals = {1, 2, 3, 4};

  @override
  void initState() {
    super.initState();
    _activeDay = DateTime.now().weekday;
    _currentPhase = widget.initialPhase;
    _initData();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _initData() async {
    setState(() => _isLoading = true);
    try {
      if (_currentPhase == null) {
        final phaseRes = await _apiClient.get<Map<String, dynamic>>(
          ApiEndpoints.healthyPhasesCurrent,
        );
        if (phaseRes.data != null && phaseRes.data!['code'] == 200) {
          final data = phaseRes.data!['data'];
          if (data != null) {
            _currentPhase = TrainingPhaseModel.fromJson(
              data as Map<String, dynamic>,
            );
          }
        }
      }

      if (_currentPhase != null) {
        await _loadPlans();
      }

      await Future.wait([
        _loadMealTemplates(),
        _loadDailyLogForActiveDay(),
      ]);
    } catch (e) {
      debugPrint('Init data error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 1. 获取餐模板列表
  Future<void> _loadMealTemplates() async {
    try {
      final res = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.healthyMeals,
      );
      if (res.data != null && res.data!['code'] == 200) {
        final data = res.data!['data'];
        List<dynamic> items = [];
        if (data is List) {
          items = data;
        } else if (data is Map && data['items'] is List) {
          items = data['items'] as List;
        }
        final list = items
            .map(
              (json) =>
                  MealTemplateDetail.fromJson(json as Map<String, dynamic>),
            )
            .toList();

        final Set<int> foodIds = {};
        for (final tmpl in list) {
          for (final it in tmpl.items) {
            foodIds.add(it.foodId);
          }
        }
        await _preloadFoods(foodIds.toList());

        if (mounted) {
          setState(() {
            _mealTemplates = list;
          });
        }
      }
    } catch (e) {
      debugPrint('Load meal templates error: $e');
    }
  }

  // 2. 将选中的餐模板应用并覆盖到今日实录快照中
  Future<void> _applyMealTemplateToToday(MealTemplateDetail template) async {
    setState(() => _isSavingLog = true);
    try {
      final dateStr = _getDateStringForDay(_activeDay);
      final url =
          '${ApiEndpoints.healthyDailyLogs}/date/$dateStr/apply-template/${template.id}';
      final res = await _apiClient.post<Map<String, dynamic>>(url);
      if (res.data != null && res.data!['code'] == 200) {
        await _loadDailyLogForActiveDay();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('已将【${template.name}】载入今日饮食快照')),
          );
        }
      }
    } catch (e) {
      debugPrint('Apply template failed: $e');
    } finally {
      if (mounted) setState(() => _isSavingLog = false);
    }
  }

  // 3. 将当前餐的实录食材一键保存为新的餐模板
  Future<void> _saveCurrentMealAsTemplate(
    int mealIndex,
    String mealType,
    String defaultName,
  ) async {
    final nameCtrl = TextEditingController(text: defaultName);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          '💾 另存为常用餐模板',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '将当前餐次中已配置的所有食材保存为模板，方便日后一键载入。',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: '餐模板名称',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('保存'),
          ),
        ],
      ),
    );

    if (confirmed == true && nameCtrl.text.trim().isNotEmpty) {
      setState(() => _isSavingTemplate = true);
      try {
        final mealLog = _currentDateLog?.meals.firstWhere(
          (m) => m.mealIndex == mealIndex,
          orElse: () => DailyMealDetail(
            mealIndex: mealIndex,
            name: defaultName,
            items: [],
          ),
        );

        final items = (mealLog != null && mealLog.items.isNotEmpty)
            ? mealLog.items
                  .map((it) => {'food_id': it.foodId, 'qty': it.qty})
                  .toList()
            : _mealTemplates
                  .firstWhere(
                    (t) => t.sortOrder == mealIndex || t.mealType == mealType,
                    orElse: () => MealTemplateDetail(
                      id: 0,
                      sortOrder: mealIndex,
                      mealType: mealType,
                      name: '',
                      items: [],
                    ),
                  )
                  .items
                  .map((it) => {'food_id': it.foodId, 'qty': it.qty})
                  .toList();

        if (items.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('当前餐次暂无食材，无法保存为空模板')));
          }
          return;
        }

        final body = {
          'name': nameCtrl.text.trim(),
          'meal_type': mealType,
          'sort_order': mealIndex,
          'items': items,
        };

        final res = await _apiClient.post<Map<String, dynamic>>(
          ApiEndpoints.healthyMeals,
          data: body,
        );

        if (res.data != null && res.data!['code'] == 200) {
          await _loadMealTemplates();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('已成功保存餐模板【${nameCtrl.text.trim()}】')),
            );
          }
        }
      } catch (e) {
        debugPrint('Save meal as template error: $e');
      } finally {
        if (mounted) setState(() => _isSavingTemplate = false);
      }
    }
  }

  // 4. 删除餐模板
  Future<void> _deleteMealTemplate(MealTemplateDetail tmpl) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除餐模板【${tmpl.name}】吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _apiClient.delete<Map<String, dynamic>>(
          '${ApiEndpoints.healthyMeals}/${tmpl.id}',
        );
        await _loadMealTemplates();
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('已删除餐模板')));
        }
      } catch (e) {
        debugPrint('Delete template failed: $e');
      }
    }
  }

  // 5. 打开餐模板库管理底栏
  void _openMealTemplatesSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => MealTemplatesSheet(
        apiClient: _apiClient,
        mealTemplates: _mealTemplates,
        foodCache: _foodCache,
        loadSingleFood: _loadSingleFood,
        onRefreshTemplates: _loadMealTemplates,
        onApplyTemplate: _applyMealTemplateToToday,
        onDeleteTemplate: _deleteMealTemplate,
      ),
    );
  }

  // 6. 预加载食物详情数据到缓存中
  Future<void> _preloadFoods(List<int> foodIds) async {
    final missingIds = foodIds
        .where((id) => !_foodCache.containsKey(id))
        .toList();
    if (missingIds.isEmpty) return;

    try {
      final res = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.healthyFoods,
        queryParameters: {'ids': missingIds.join(',')},
      );
      if (res.data != null && res.data!['code'] == 200) {
        final data = res.data!['data'];
        List<dynamic> items = [];
        if (data is List) {
          items = data;
        } else if (data is Map && data['items'] is List) {
          items = data['items'] as List;
        }
        for (final item in items) {
          final food = FoodDetail.fromJson(item as Map<String, dynamic>);
          _foodCache[food.id] = food;
        }
      }
    } catch (e) {
      debugPrint('Preload foods error: $e');
    }
  }

  // 7. 单独加载单只食物详情
  Future<void> _loadSingleFood(int foodId) async {
    if (_foodCache.containsKey(foodId)) return;
    try {
      final res = await _apiClient.get<Map<String, dynamic>>(
        '${ApiEndpoints.healthyFoods}/$foodId',
      );
      if (res.data != null && res.data!['code'] == 200) {
        final data = res.data!['data'];
        if (data != null) {
          final food = FoodDetail.fromJson(data as Map<String, dynamic>);
          _foodCache[food.id] = food;
        }
      }
    } catch (e) {
      debugPrint('Load single food error: $e');
    }
  }

  Future<void> _loadPlans() async {
    if (_currentPhase == null) return;
    try {
      final plansRes = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.healthyPlansByPhase(_currentPhase!.id),
      );
      if (plansRes.data != null && plansRes.data!['code'] == 200) {
        final rawPlans = plansRes.data!['data'] as List<dynamic>?;
        if (rawPlans != null) {
          _plans = rawPlans
              .map(
                (json) =>
                    TrainingPlanDetail.fromJson(json as Map<String, dynamic>),
              )
              .toList();
        }
      }
    } catch (e) {
      debugPrint('Load diet page plans error: $e');
    }
  }

  bool _isDayRest(String? dayType) {
    if (dayType == null) return false;
    return dayType == 'rest' || dayType.contains('休');
  }

  String _getDateStringForDay(int dayOfWeek) {
    final now = DateTime.now();
    final diff = dayOfWeek - now.weekday;
    final targetDate = now.add(Duration(days: diff));
    return DateFormat('yyyy-MM-dd').format(targetDate);
  }

  String _getActiveDayType() {
    final currentDayPlan = _plans
        .where((p) => p.dayOfWeek == _activeDay)
        .firstOrNull;
    if (currentDayPlan != null) {
      return _isDayRest(currentDayPlan.dayType) ? 'rest' : 'train';
    }
    return (_activeDay == 6 || _activeDay == 7) ? 'rest' : 'train';
  }

  Future<void> _loadDailyLogForActiveDay() async {
    try {
      final dateStr = _getDateStringForDay(_activeDay);
      final res = await _apiClient.get<Map<String, dynamic>>(
        '${ApiEndpoints.healthyDailyLogs}/date/$dateStr',
      );
      if (res.data != null && res.data!['code'] == 200) {
        final data = res.data!['data'];
        if (data != null) {
          final logDetail = DailyLogDetail.fromJson(
            data as Map<String, dynamic>,
          );
          _preloadLogFoods(logDetail);
          if (mounted) setState(() => _currentDateLog = logDetail);
        } else {
          if (mounted) setState(() => _currentDateLog = null);
        }
      } else {
        if (mounted) setState(() => _currentDateLog = null);
      }
    } catch (e) {
      debugPrint('Load daily log error: $e');
      if (mounted) setState(() => _currentDateLog = null);
    }
  }

  void _preloadLogFoods(DailyLogDetail log) {
    final Set<int> foodIds = {};
    for (final meal in log.meals) {
      for (final item in meal.items) {
        foodIds.add(item.foodId);
      }
    }
    if (foodIds.isNotEmpty) {
      _preloadFoods(foodIds.toList());
    }
  }

  double _calculateNutrient(FoodDetail food, double qty, String type) {
    if (type == 'cost') {
      final costRatio = food.servingSize > 0
          ? (qty / food.servingSize)
          : (qty / 100.0);
      return (food.servingPrice ?? 0.0) * costRatio;
    }
    // 宏量营养素 (kcal, protein, carbs, fat) 字段值均基于 100g / 100ml 基准
    final nutrientRatio = qty / 100.0;
    return switch (type) {
      'kcal' => (food.energy ?? 0.0) * nutrientRatio,
      'p' => (food.protein ?? 0.0) * nutrientRatio,
      'c' => (food.carbohydrate ?? 0.0) * nutrientRatio,
      'f' => (food.fat ?? 0.0) * nutrientRatio,
      _ => 0.0,
    };
  }

  double _calculateMicro(FoodDetail food, double qty, MicroRDIPreset preset) {
    // 微量营养素含量均基于 100g / 100ml 基准
    final ratio = qty / 100.0;
    final cat = preset.category;
    final key = preset.apiKey;

    Map<String, dynamic>? targetMap;
    if (cat == 'vitamin') {
      targetMap = food.vitamins;
    } else if (cat == 'mineral') {
      targetMap = food.minerals;
    } else if (cat == 'fatty_acid') {
      targetMap = food.fattyAcids;
    } else if (cat == 'other' && key == 'fiber') {
      return (food.fiber ?? 0.0) * ratio;
    }

    if (targetMap != null && targetMap.containsKey(key)) {
      final val = targetMap[key];
      if (val is num) return val.toDouble() * ratio;
      if (val is String) return (double.tryParse(val) ?? 0.0) * ratio;
    }
    return 0.0;
  }

  Map<String, double> _calculatePlannedDaySum() {
    double p = 0, c = 0, f = 0, kcal = 0, cost = 0;
    for (final tmpl in _mealTemplates) {
      for (final item in tmpl.items) {
        final food = _foodCache[item.foodId];
        if (food != null) {
          p += _calculateNutrient(food, item.qty, 'p');
          c += _calculateNutrient(food, item.qty, 'c');
          f += _calculateNutrient(food, item.qty, 'f');
          kcal += _calculateNutrient(food, item.qty, 'kcal');
          cost += _calculateNutrient(food, item.qty, 'cost');
        }
      }
    }
    return {'p': p, 'c': c, 'f': f, 'kcal': kcal, 'cost': cost};
  }

  Map<String, double> _calculateActualIntakeSum() {
    double p = 0, c = 0, f = 0, kcal = 0, cost = 0;
    if (_currentDateLog != null) {
      for (final meal in _currentDateLog!.meals) {
        for (final item in meal.items) {
          if (item.isEaten) {
            p += item.protein;
            c += item.carbs;
            f += item.fat;
            kcal += item.kcal.toDouble();
            final food = _foodCache[item.foodId];
            if (food != null) {
              cost += _calculateNutrient(food, item.qty, 'cost');
            }
          }
        }
      }
    }
    return {'p': p, 'c': c, 'f': f, 'kcal': kcal, 'cost': cost};
  }

  /// 统一原子保存今日各餐数据到后端日记
  Future<bool> _saveDailyMeals(List<DailyMealDetail> currentMeals) async {
    final dateStr = _getDateStringForDay(_activeDay);
    setState(() {
      _currentDateLog = DailyLogDetail(
        id: _currentDateLog?.id,
        logDate: dateStr,
        phaseId: _currentPhase?.id,
        dayType: _getActiveDayType(),
        meals: currentMeals,
      );
    });

    final body = {
      'log_date': dateStr,
      'phase_id': _currentPhase?.id,
      'day_type': _getActiveDayType(),
      'meals': currentMeals.map((m) => m.toJson()).toList(),
    };

    try {
      if (_currentDateLog?.id == null) {
        final res = await _apiClient.post<Map<String, dynamic>>(
          ApiEndpoints.healthyDailyLogs,
          data: body,
        );
        if (res.data != null && res.data!['code'] == 200) {
          final data = res.data!['data'];
          if (data != null) {
            final savedLog = DailyLogDetail.fromJson(
              data as Map<String, dynamic>,
            );
            if (mounted) setState(() => _currentDateLog = savedLog);
          }
        }
      } else {
        await _apiClient.put<Map<String, dynamic>>(
          '${ApiEndpoints.healthyDailyLogs}/${_currentDateLog!.id}',
          data: body,
        );
      }
      return true;
    } catch (e) {
      debugPrint('Save daily meals API error: $e');
      await _loadDailyLogForActiveDay();
      return false;
    }
  }

  Future<void> _toggleEaten(
    int mealIndex,
    String mealName,
    int foodId,
    double qty,
    bool currentEaten,
  ) async {
    final food = _foodCache[foodId];
    if (food == null) return;

    final foodP = _calculateNutrient(food, qty, 'p');
    final foodC = _calculateNutrient(food, qty, 'c');
    final foodF = _calculateNutrient(food, qty, 'f');
    final foodKcal = _calculateNutrient(food, qty, 'kcal').round();

    final currentMeals = _currentDateLog?.meals != null
        ? List<DailyMealDetail>.from(_currentDateLog!.meals)
        : <DailyMealDetail>[];

    final mealIdx = currentMeals.indexWhere((m) => m.mealIndex == mealIndex);
    DailyMealDetail targetMeal;
    if (mealIdx != -1) {
      targetMeal = currentMeals[mealIdx];
    } else {
      targetMeal = DailyMealDetail(
        mealIndex: mealIndex,
        name: mealName,
        items: [],
      );
      currentMeals.add(targetMeal);
    }

    final newItems = List<DailyMealItem>.from(targetMeal.items);
    if (currentEaten) {
      newItems.removeWhere((it) => it.foodId == foodId);
    } else {
      newItems.removeWhere((it) => it.foodId == foodId);
      newItems.add(
        DailyMealItem(
          foodId: foodId,
          foodName: food.name,
          qty: qty,
          protein: foodP,
          carbs: foodC,
          fat: foodF,
          kcal: foodKcal,
        ),
      );
    }

    final updatedMeal = DailyMealDetail(
      mealIndex: targetMeal.mealIndex,
      name: targetMeal.name,
      items: newItems,
    );

    if (mealIdx != -1) {
      currentMeals[mealIdx] = updatedMeal;
    } else {
      currentMeals[currentMeals.length - 1] = updatedMeal;
    }

    await _saveDailyMeals(currentMeals);
  }

  /// 快速直接修改单项食物份量（点击数字胶囊或步进数字触发）
  void _showQuickEditItemQtyDialog(
    int mealIndex,
    String mealTitle,
    DailyMealItem item,
    FoodDetail? food,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unit = food?.servingUnit ?? 'g';
    final controller = TextEditingController(text: item.qty.toStringAsFixed(0));

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final currentVal = double.tryParse(controller.text) ?? item.qty;
            final previewKcal = food != null
                ? _calculateNutrient(food, currentVal, 'kcal')
                : (item.kcal / (item.qty > 0 ? item.qty : 1) * currentVal);
            final previewP = food != null
                ? _calculateNutrient(food, currentVal, 'p')
                : (item.protein / (item.qty > 0 ? item.qty : 1) * currentVal);

            return AlertDialog(
              backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                '修改「${food?.name ?? item.foodName}」份量',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 营养实时换算预览条
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Text(
                          '🔥 ${previewKcal.round()} kcal',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange.shade800,
                          ),
                        ),
                        Text(
                          '🥩 蛋白质: ${previewP.toStringAsFixed(1)}g',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 数字输入框 + 步进
                  Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          final val =
                              (double.tryParse(controller.text) ?? item.qty) -
                              10;
                          final clamped = val.clamp(1.0, 9999.0);
                          controller.text = clamped.toStringAsFixed(0);
                          setDialogState(() {});
                        },
                        icon: const Icon(
                          Icons.remove_circle_outline,
                          size: 28,
                        ),
                        color: Colors.teal,
                      ),
                      Expanded(
                        child: TextField(
                          controller: controller,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          autofocus: true,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                          decoration: InputDecoration(
                            suffixText: unit,
                            suffixStyle: TextStyle(
                              fontSize: 14,
                              color: isDark
                                  ? Colors.white54
                                  : Colors.grey.shade600,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: Colors.teal,
                                width: 2,
                              ),
                            ),
                          ),
                          onChanged: (_) => setDialogState(() {}),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          final val =
                              (double.tryParse(controller.text) ?? item.qty) +
                              10;
                          final clamped = val.clamp(1.0, 9999.0);
                          controller.text = clamped.toStringAsFixed(0);
                          setDialogState(() {});
                        },
                        icon: const Icon(
                          Icons.add_circle_outline,
                          size: 28,
                        ),
                        color: Colors.teal,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // 常用快捷份量调节芯片
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _buildQuickAdjustChip(
                        '+10$unit',
                        10,
                        controller,
                        setDialogState,
                      ),
                      _buildQuickAdjustChip(
                        '+50$unit',
                        50,
                        controller,
                        setDialogState,
                      ),
                      _buildQuickAdjustChip(
                        '+100$unit',
                        100,
                        controller,
                        setDialogState,
                      ),
                      _buildQuickAdjustChip(
                        '-50$unit',
                        -50,
                        controller,
                        setDialogState,
                      ),
                      _buildSetExactChip(
                        '50$unit',
                        50,
                        controller,
                        setDialogState,
                      ),
                      _buildSetExactChip(
                        '100$unit',
                        100,
                        controller,
                        setDialogState,
                      ),
                      _buildSetExactChip(
                        '200$unit',
                        200,
                        controller,
                        setDialogState,
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('取消'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final newQty = double.tryParse(controller.text);
                    if (newQty != null && newQty > 0) {
                      Navigator.pop(ctx);
                      _updateDailyMealItemQty(
                        mealIndex,
                        mealTitle,
                        item.foodId,
                        newQty,
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('确认修改'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildQuickAdjustChip(
    String label,
    double delta,
    TextEditingController controller,
    StateSetter setDialogState,
  ) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 11)),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      onPressed: () {
        final current = double.tryParse(controller.text) ?? 0;
        final next = (current + delta).clamp(1.0, 9999.0);
        controller.text = next.toStringAsFixed(0);
        setDialogState(() {});
      },
    );
  }

  Widget _buildSetExactChip(
    String label,
    double exact,
    TextEditingController controller,
    StateSetter setDialogState,
  ) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 11)),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      onPressed: () {
        controller.text = exact.toStringAsFixed(0);
        setDialogState(() {});
      },
    );
  }

  /// 打开餐模板选择与预览底栏（供用户自由挑选任意模板并预览营养）
  void _openApplyMealTemplatePicker(
    int mealIndex,
    String mealType,
    String mealTitle,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.75,
          ),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 顶部指示条与标题
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
                child: Column(
                  children: [
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white24 : Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '📋 选择「$mealTitle」预设模板',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _openMealTemplatesSheet();
                          },
                          icon: const Icon(Icons.settings_outlined, size: 14),
                          label: const Text(
                            '管理模板库',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // 模板列表或空状态
              if (_mealTemplates.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 40,
                    horizontal: 20,
                  ),
                  child: Column(
                    children: [
                      const Text(
                        '🥣 模板库中暂无任何餐模板',
                        style: TextStyle(fontSize: 14, color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openMealTemplatesSheet();
                        },
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('去创建常用餐模板'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal.shade700,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(16),
                    itemCount: _mealTemplates.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (c, idx) {
                      final tmpl = _mealTemplates[idx];
                      final isMatched =
                          tmpl.sortOrder == mealIndex ||
                          tmpl.mealType == mealType ||
                          tmpl.name.contains(mealTitle);

                      // 计算模板宏量摘要
                      double tmplKcal = 0, tmplP = 0, tmplC = 0, tmplF = 0;
                      final List<String> foodNames = [];
                      for (final it in tmpl.items) {
                        final food = _foodCache[it.foodId];
                        if (food != null) {
                          foodNames.add(
                            '${food.name} ${it.qty.toStringAsFixed(0)}g',
                          );
                          tmplKcal += _calculateNutrient(food, it.qty, 'kcal');
                          tmplP += _calculateNutrient(food, it.qty, 'p');
                          tmplC += _calculateNutrient(food, it.qty, 'c');
                          tmplF += _calculateNutrient(food, it.qty, 'f');
                        }
                      }

                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.grey.shade900.withValues(alpha: 0.4)
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isMatched
                                ? Colors.teal.shade400.withValues(alpha: 0.6)
                                : (isDark
                                      ? Colors.grey.shade800
                                      : Colors.grey.shade200),
                            width: isMatched ? 1.2 : 0.8,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (isMatched) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.teal.shade700,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      '推荐',
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Expanded(
                                  child: Text(
                                    tmpl.name.isNotEmpty ? tmpl.name : '未命名模板',
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                SpringTouch(
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    _executeApplyTemplate(
                                      mealIndex,
                                      mealTitle,
                                      tmpl,
                                    );
                                  },
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      _executeApplyTemplate(
                                        mealIndex,
                                        mealTitle,
                                        tmpl,
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.bolt_rounded,
                                      size: 14,
                                    ),
                                    label: const Text(
                                      '载入',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.teal.shade700,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      minimumSize: const Size(60, 32),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                _buildMiniTag(
                                  '${tmpl.items.length} 种食材',
                                  Colors.grey.shade600,
                                  isDark,
                                ),
                                _buildMiniTag(
                                  '${tmplKcal.round()} kcal',
                                  Colors.orange.shade800,
                                  isDark,
                                ),
                                _buildMiniTag(
                                  'P: ${tmplP.toStringAsFixed(1)}g',
                                  Colors.blue.shade700,
                                  isDark,
                                ),
                                _buildMiniTag(
                                  'C: ${tmplC.toStringAsFixed(1)}g',
                                  Colors.green.shade700,
                                  isDark,
                                ),
                                _buildMiniTag(
                                  'F: ${tmplF.toStringAsFixed(1)}g',
                                  Colors.purple.shade700,
                                  isDark,
                                ),
                              ],
                            ),
                            if (foodNames.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                foodNames.join(' · '),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? Colors.white54
                                      : Colors.grey.shade600,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// 执行将选中的餐模板原子载入到今日日记
  Future<void> _executeApplyTemplate(
    int mealIndex,
    String mealTitle,
    MealTemplateDetail selectedTmpl,
  ) async {
    if (selectedTmpl.items.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('该模板内暂无食材项')));
      }
      return;
    }

    // 预加载所有模板食物详情
    final missingFoodIds = selectedTmpl.items
        .map((it) => it.foodId)
        .where((id) => !_foodCache.containsKey(id))
        .toList();
    if (missingFoodIds.isNotEmpty) {
      await _preloadFoods(missingFoodIds);
    }

    // 一次性原子合并到当前餐
    final currentMeals = _currentDateLog?.meals != null
        ? List<DailyMealDetail>.from(_currentDateLog!.meals)
        : <DailyMealDetail>[];

    final mealIdx = currentMeals.indexWhere((m) => m.mealIndex == mealIndex);
    DailyMealDetail targetMeal;
    if (mealIdx != -1) {
      targetMeal = currentMeals[mealIdx];
    } else {
      targetMeal = DailyMealDetail(
        mealIndex: mealIndex,
        name: mealTitle,
        items: [],
      );
      currentMeals.add(targetMeal);
    }

    String applyMode = 'replace';
    if (targetMeal.items.isNotEmpty && mounted) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final eatenCount = targetMeal.items.where((it) => it.isEaten).length;
      final unEatenCount = targetMeal.items.where((it) => !it.isEaten).length;

      final pickedMode = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text('载入「${selectedTmpl.name}」'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '当前「$mealTitle」已有 ${targetMeal.items.length} 项食材'
                '${eatenCount > 0 ? "（已打卡 $eatenCount 项，未打卡 $unEatenCount 项）" : ""}，请选择载入方式：',
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.teal.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.swap_horiz_rounded,
                    color: Colors.teal,
                  ),
                ),
                title: const Text(
                  '🔄 替换待吃预设',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  eatenCount > 0
                      ? '保留已打卡的 $eatenCount 项，仅替换未打卡的待吃食材'
                      : '清空当前待吃项，替换为新模板食材',
                  style: const TextStyle(fontSize: 11),
                ),
                onTap: () => Navigator.pop(ctx, 'replace'),
              ),
              const Divider(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.add_circle_outline_rounded,
                    color: Colors.orange,
                  ),
                ),
                title: const Text(
                  '➕ 追加合并',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  '保留当前所有食材，将新模板食材追加合并',
                  style: TextStyle(fontSize: 11),
                ),
                onTap: () => Navigator.pop(ctx, 'append'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, null),
              child: const Text('取消'),
            ),
          ],
        ),
      );

      if (pickedMode == null) return;
      applyMode = pickedMode;
    }

    final List<DailyMealItem> newItems = applyMode == 'replace'
        ? targetMeal.items.where((it) => it.isEaten).toList()
        : List<DailyMealItem>.from(targetMeal.items);

    for (final it in selectedTmpl.items) {
      final food = _foodCache[it.foodId];
      final foodP = food != null ? _calculateNutrient(food, it.qty, 'p') : 0.0;
      final foodC = food != null ? _calculateNutrient(food, it.qty, 'c') : 0.0;
      final foodF = food != null ? _calculateNutrient(food, it.qty, 'f') : 0.0;
      final foodKcal = food != null
          ? _calculateNutrient(food, it.qty, 'kcal').round()
          : 0;

      final existingIdx = newItems.indexWhere(
        (existing) => existing.foodId == it.foodId,
      );

      if (existingIdx != -1 && applyMode == 'append') {
        final old = newItems[existingIdx];
        final newQty = old.qty + it.qty;
        newItems[existingIdx] = DailyMealItem(
          foodId: old.foodId,
          foodName: old.foodName,
          qty: newQty,
          protein: food != null
              ? _calculateNutrient(food, newQty, 'p')
              : old.protein,
          carbs: food != null
              ? _calculateNutrient(food, newQty, 'c')
              : old.carbs,
          fat: food != null ? _calculateNutrient(food, newQty, 'f') : old.fat,
          kcal: food != null
              ? _calculateNutrient(food, newQty, 'kcal').round()
              : old.kcal,
          isEaten: old.isEaten,
        );
      } else {
        newItems.removeWhere((existing) => existing.foodId == it.foodId);
        newItems.add(
          DailyMealItem(
            foodId: it.foodId,
            foodName: food?.name ?? '食物',
            qty: it.qty,
            protein: foodP,
            carbs: foodC,
            fat: foodF,
            kcal: foodKcal,
            isEaten: false, // 模板载入默认为待吃预设（未打卡）
          ),
        );
      }
    }

    final updatedMeal = DailyMealDetail(
      mealIndex: targetMeal.mealIndex,
      name: targetMeal.name,
      items: newItems,
    );

    if (mealIdx != -1) {
      currentMeals[mealIdx] = updatedMeal;
    } else {
      currentMeals[currentMeals.length - 1] = updatedMeal;
    }

    final ok = await _saveDailyMeals(currentMeals);
    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✨ 已成功载入「${selectedTmpl.name}」(${selectedTmpl.items.length} 项食材待吃)！',
          ),
          backgroundColor: Colors.cyan.shade700,
        ),
      );
    }
  }

  /// 向今日日记当前餐次添加食物（不修改全局模板库）
  Future<void> _addFoodToDailyLog(
    int mealIndex,
    String mealName,
    int foodId,
  ) async {
    if (!_foodCache.containsKey(foodId)) {
      await _loadSingleFood(foodId);
    }
    final food = _foodCache[foodId];
    if (food == null) return;

    final defaultQty = food.servingSize > 0 ? food.servingSize : 100.0;
    await _toggleEaten(mealIndex, mealName, foodId, defaultQty, false);
  }

  /// 切换单项食物的食用打卡状态 (已吃 vs 待吃预设)
  Future<void> _toggleMealItemEatenStatus(
    int mealIndex,
    String mealName,
    int foodId,
    bool newStatus,
  ) async {
    final currentMeals = _currentDateLog?.meals != null
        ? List<DailyMealDetail>.from(_currentDateLog!.meals)
        : <DailyMealDetail>[];

    final mealIdx = currentMeals.indexWhere((m) => m.mealIndex == mealIndex);
    if (mealIdx == -1) return;

    final targetMeal = currentMeals[mealIdx];
    final newItems = List<DailyMealItem>.from(targetMeal.items);
    final itemIdx = newItems.indexWhere((it) => it.foodId == foodId);
    if (itemIdx == -1) return;

    final oldItem = newItems[itemIdx];
    newItems[itemIdx] = DailyMealItem(
      foodId: oldItem.foodId,
      foodName: oldItem.foodName,
      qty: oldItem.qty,
      protein: oldItem.protein,
      carbs: oldItem.carbs,
      fat: oldItem.fat,
      kcal: oldItem.kcal,
      isEaten: newStatus,
    );

    currentMeals[mealIdx] = DailyMealDetail(
      mealIndex: targetMeal.mealIndex,
      name: targetMeal.name,
      items: newItems,
    );

    await _saveDailyMeals(currentMeals);
  }

  /// 更新今日日记中单项食物的食用克数
  Future<void> _updateDailyMealItemQty(
    int mealIndex,
    String mealName,
    int foodId,
    double newQty,
  ) async {
    await _toggleEaten(mealIndex, mealName, foodId, newQty, false);
  }

  /// 从今日日记中删除某项打卡食物
  Future<void> _deleteDailyMealItem(
    int mealIndex,
    String mealName,
    int foodId,
  ) async {
    await _toggleEaten(mealIndex, mealName, foodId, 0, true);
  }

  void _showAddFoodDialog(int mealIndex, String mealType, String mealTitle) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AddFoodSearchDialog(
        apiClient: _apiClient,
        onFoodSelected: (foodId) async {
          Navigator.pop(ctx);
          await _addFoodToDailyLog(mealIndex, mealTitle, foodId);
        },
      ),
    );
  }

  void _showEditQtyDialog(
    int mealIndex,
    String mealType,
    int foodId,
    String foodName,
    double currentQty,
    String unit,
  ) {
    final qtyCtrl = TextEditingController(text: currentQty.toStringAsFixed(0));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          '修改 $foodName 份量',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: qtyCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: InputDecoration(
            suffixText: unit,
            border: const OutlineInputBorder(),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              final val = double.tryParse(qtyCtrl.text);
              if (val != null && val > 0) {
                _updateDailyMealItemQty(mealIndex, mealType, foodId, val);
              }
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  void _showMicroContributionsDialog(
    MicroRDIPreset preset,
    double actualVal,
    double plannedVal,
  ) {
    final List<MicroContribution> contribs = [];

    if (_currentDateLog != null) {
      for (final meal in _currentDateLog!.meals) {
        for (final item in meal.items) {
          final food = _foodCache[item.foodId];
          if (food != null) {
            final amt = _calculateMicro(food, item.qty, preset);
            if (amt > 0.0) {
              final idx = contribs.indexWhere(
                (c) => c.foodId == item.foodId && c.isEaten == item.isEaten,
              );
              if (idx != -1) {
                contribs[idx].amount += amt;
                contribs[idx].qty += item.qty;
              } else {
                contribs.add(
                  MicroContribution(
                    foodId: item.foodId,
                    name: food.name,
                    qty: item.qty,
                    unit: food.servingUnit,
                    amount: amt,
                    isEaten: item.isEaten,
                  ),
                );
              }
            }
          }
        }
      }
    }

    contribs.sort((a, b) {
      if (a.isEaten != b.isEaten) {
        return a.isEaten ? -1 : 1; // 已打卡吃下的优先排在前面
      }
      return b.amount.compareTo(a.amount);
    });

    showDialog<void>(
      context: context,
      builder: (ctx) => MicroContributionsDialog(
        preset: preset,
        actualVal: actualVal,
        plannedVal: plannedVal,
        contribs: contribs,
      ),
    );
  }

  void _showDailyCostDialog() {
    final Map<int, String> mealTitles = {1: '早餐', 2: '午餐', 3: '晚餐', 4: '加餐'};
    final Map<String, double> mealCosts = {
      '早餐': 0.0,
      '午餐': 0.0,
      '晚餐': 0.0,
      '加餐': 0.0,
    };

    double totalPlannedCost = 0.0;
    double totalEatenCost = 0.0;
    final Map<int, DailyCostItem> costItemsMap = {};

    if (_currentDateLog != null) {
      for (final meal in _currentDateLog!.meals) {
        final mealTitle = mealTitles[meal.mealIndex] ?? meal.name;
        for (final item in meal.items) {
          final food = _foodCache[item.foodId];
          if (food != null) {
            final c = _calculateNutrient(food, item.qty, 'cost');
            totalPlannedCost += c;
            mealCosts[mealTitle] = (mealCosts[mealTitle] ?? 0.0) + c;
            if (item.isEaten) {
              totalEatenCost += c;
            }

            if (costItemsMap.containsKey(item.foodId)) {
              final old = costItemsMap[item.foodId]!;
              costItemsMap[item.foodId] = DailyCostItem(
                foodId: item.foodId,
                name: food.name,
                qty: old.qty + item.qty,
                unit: food.servingUnit,
                cost: old.cost + c,
                percentage: 0.0,
                isEaten: old.isEaten || item.isEaten,
              );
            } else {
              costItemsMap[item.foodId] = DailyCostItem(
                foodId: item.foodId,
                name: food.name,
                qty: item.qty,
                unit: food.servingUnit,
                cost: c,
                percentage: 0.0,
                isEaten: item.isEaten,
              );
            }
          }
        }
      }
    }

    final List<DailyCostItem> sortedItems = costItemsMap.values.map((item) {
      final pct = totalPlannedCost > 0 ? (item.cost / totalPlannedCost) : 0.0;
      return DailyCostItem(
        foodId: item.foodId,
        name: item.name,
        qty: item.qty,
        unit: item.unit,
        cost: item.cost,
        percentage: pct,
        isEaten: item.isEaten,
      );
    }).toList();

    sortedItems.sort((a, b) => b.cost.compareTo(a.cost));

    showDialog<void>(
      context: context,
      builder: (ctx) => DailyCostBreakdownDialog(
        totalPlannedCost: totalPlannedCost,
        totalEatenCost: totalEatenCost,
        mealCosts: mealCosts,
        items: sortedItems,
        onViewWeeklyBudget: () {
          Navigator.pop(ctx);
          _showWeeklyBudgetDialog();
        },
      ),
    );
  }

  void _showWeeklyBudgetDialog() {
    if (_currentPhase == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('未获取到当前阶段信息')));
      return;
    }
    showDialog<void>(
      context: context,
      builder: (ctx) => WeeklyBudgetDialog(
        apiClient: _apiClient,
        phaseId: _currentPhase!.id,
        variant: _selectedVariant,
      ),
    );
  }

  void _showNutrientDistributionDialog({
    required String nutrientType,
    required String title,
    required String unit,
    required double actualValue,
    required double targetValue,
    required Color themeColor,
  }) {
    final Map<int, String> mealTitles = {1: '早餐', 2: '午餐', 3: '晚餐', 4: '加餐'};
    final Map<String, double> mealActuals = {
      '早餐': 0.0,
      '午餐': 0.0,
      '晚餐': 0.0,
      '加餐': 0.0,
    };
    final Map<String, double> mealPlans = {
      '早餐': 0.0,
      '午餐': 0.0,
      '晚餐': 0.0,
      '加餐': 0.0,
    };
    final Map<int, NutrientSourceItem> foodSourcesMap = {};

    if (_currentDateLog != null) {
      for (final meal in _currentDateLog!.meals) {
        final mealTitle = mealTitles[meal.mealIndex] ?? meal.name;
        for (final it in meal.items) {
          final food = _foodCache[it.foodId];
          if (food != null) {
            final val = _calculateNutrient(food, it.qty, nutrientType);
            mealPlans[mealTitle] = (mealPlans[mealTitle] ?? 0.0) + val;
            if (it.isEaten) {
              mealActuals[mealTitle] = (mealActuals[mealTitle] ?? 0.0) + val;
            }

            if (foodSourcesMap.containsKey(it.foodId)) {
              final old = foodSourcesMap[it.foodId]!;
              foodSourcesMap[it.foodId] = NutrientSourceItem(
                foodId: it.foodId,
                foodName: food.name,
                qty: old.qty + it.qty,
                unit: food.servingUnit,
                amount: old.amount + val,
              );
            } else {
              foodSourcesMap[it.foodId] = NutrientSourceItem(
                foodId: it.foodId,
                foodName: food.name,
                qty: it.qty,
                unit: food.servingUnit,
                amount: val,
              );
            }
          }
        }
      }
    }

    final List<NutrientSourceItem> sortedSources = foodSourcesMap.values
        .toList();
    sortedSources.sort((a, b) => b.amount.compareTo(a.amount));

    showDialog<void>(
      context: context,
      builder: (ctx) => NutrientDistributionDialog(
        nutrientType: nutrientType,
        title: title,
        unit: unit,
        actualValue: actualValue,
        targetValue: targetValue,
        themeColor: themeColor,
        mealActuals: mealActuals,
        mealPlans: mealPlans,
        sources: sortedSources,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('营养食谱与每日打卡'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.restaurant_menu_rounded),
            tooltip: '餐模板库',
            onPressed: _openMealTemplatesSheet,
          ),
          if (_isSavingLog || _isSavingTemplate)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Column(
                children: [
                  // 1. 周切换 Grid 滑块
                  _buildWeekGrid(),

                  // 2. 页面主内容区
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async {
                        await _initData();
                      },
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 营养素与卡路里目标与已吃进度对比
                            _buildDietSummaryCard(isDark),
                            const SizedBox(height: 16),

                            // 全天四餐瀑布流纵览 (早餐 / 午餐 / 晚餐 / 加餐)
                            _buildAllMealsWaterfall(isDark),
                            const SizedBox(height: 16),

                            // 微量元素概览
                            _buildMicroNutritionCard(isDark),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildWeekGrid() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const primaryColor = Colors.orange;
    final weekdayNames = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        border: Border(
          bottom: BorderSide(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(7, (index) {
          final int dayNum = index + 1;
          final isSelected = _activeDay == dayNum;

          // 查找该天的计划类型
          final plan = _plans.firstWhere(
            (p) => p.dayOfWeek == dayNum,
            orElse: () => TrainingPlanDetail(
              id: 0,
              phaseId: _currentPhase?.id ?? 0,
              venue: 'gym',
              dayOfWeek: dayNum,
              dayType: 'train',
            ),
          );

          final isRest = _isDayRest(plan.dayType);
          final today = DateTime.now().weekday;
          final isRealToday = today == dayNum;

          return InkWell(
            onTap: () async {
              setState(() {
                _activeDay = dayNum;
              });
              await _loadDailyLogForActiveDay();
              await _loadMealTemplates();
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 48,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? primaryColor
                    : isRealToday
                    ? (isDark
                          ? Colors.blue.shade900.withValues(alpha: 0.3)
                          : Colors.blue.shade50)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: isRealToday && !isSelected
                    ? Border.all(
                        color: primaryColor.withValues(alpha: 0.5),
                        width: 1.5,
                      )
                    : null,
              ),
              child: Column(
                children: [
                  Text(
                    weekdayNames[index],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isSelected
                          ? Colors.white
                          : isRealToday
                          ? primaryColor
                          : (isDark ? Colors.white60 : Colors.grey.shade600),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.2)
                          : isRest
                          ? (isDark
                                ? Colors.grey.shade800
                                : Colors.grey.shade100)
                          : (isDark
                                ? Colors.amber.shade900.withValues(alpha: 0.2)
                                : Colors.amber.shade50),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        isRest ? '休' : '练',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? Colors.white
                              : isRest
                              ? (isDark ? Colors.white38 : Colors.grey.shade400)
                              : Colors.amber.shade800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  // 2. 膳食摄入与全天预测融合看板
  Widget _buildDietSummaryCard(bool isDark) {
    final planned = _calculatePlannedDaySum();
    final actual = _calculateActualIntakeSum();

    int targetKcal = planned['kcal']?.round() ?? 2000;
    double targetP = planned['p'] ?? 150.0;
    double targetC = planned['c'] ?? 200.0;
    double targetF = planned['f'] ?? 60.0;

    if (_currentPhase != null) {
      final dayType = _getActiveDayType();
      if (dayType == 'rest') {
        targetKcal = _currentPhase!.restKcal ?? targetKcal;
        targetP = _currentPhase!.restProtein ?? targetP;
        targetC = _currentPhase!.restCarbs ?? targetC;
        targetF = _currentPhase!.restFat ?? targetF;
      } else {
        targetKcal = _currentPhase!.trainKcal ?? targetKcal;
        targetP = _currentPhase!.trainProtein ?? targetP;
        targetC = _currentPhase!.trainCarbs ?? targetC;
        targetF = _currentPhase!.trainFat ?? targetF;
      }
    }

    double eatenKcal = 0, eatenP = 0, eatenC = 0, eatenF = 0;
    double forecastRemainingKcal = 0,
        forecastRemainingP = 0,
        forecastRemainingC = 0,
        forecastRemainingF = 0;
    int loggedFoodsCount = 0;
    int remainingPlanFoodsCount = 0;

    const mealConfigs = [
      {'order': 1, 'type': 'breakfast', 'title': '早餐'},
      {'order': 2, 'type': 'lunch', 'title': '午餐'},
      {'order': 3, 'type': 'dinner', 'title': '晚餐'},
      {'order': 4, 'type': 'snack', 'title': '加餐'},
    ];

    for (final cfg in mealConfigs) {
      final int order = cfg['order'] as int;
      final String mType = cfg['type'] as String;

      final mealLog = _currentDateLog?.meals.firstWhere(
        (m) => m.mealIndex == order,
        orElse: () => DailyMealDetail(mealIndex: order, name: '', items: []),
      );

      if (mealLog != null && mealLog.items.isNotEmpty) {
        for (final it in mealLog.items) {
          if (it.isEaten) {
            loggedFoodsCount++;
            eatenKcal += it.kcal.toDouble();
            eatenP += it.protein;
            eatenC += it.carbs;
            eatenF += it.fat;
          } else {
            remainingPlanFoodsCount++;
            forecastRemainingKcal += it.kcal.toDouble();
            forecastRemainingP += it.protein;
            forecastRemainingC += it.carbs;
            forecastRemainingF += it.fat;
          }
        }
      }
    }

    final double totalForecastKcal = eatenKcal + forecastRemainingKcal;
    final double totalForecastP = eatenP + forecastRemainingP;
    final double totalForecastC = eatenC + forecastRemainingC;
    final double totalForecastF = eatenF + forecastRemainingF;

    final double diffKcal = targetKcal - totalForecastKcal;
    final double diffP = targetP - totalForecastP;
    final double diffC = targetC - totalForecastC;
    final double diffF = targetF - totalForecastF;

    final double currentDeficitKcal = (targetKcal - eatenKcal).clamp(
      0.0,
      99999.0,
    );
    final bool isDeficit = diffKcal >= 0;

    final double kcalMax = targetKcal > 0 ? targetKcal.toDouble() : 1.0;
    final double eatenKcalRatio = (eatenKcal / kcalMax).clamp(0.0, 1.0);
    final double remainKcalRatio = (forecastRemainingKcal / kcalMax).clamp(
      0.0,
      1.0 - eatenKcalRatio,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. 头部标题与操作区 (标题 + 日花费 + 预测差值胶囊)
          Row(
            children: [
              Expanded(
                child: Text(
                  '📊 膳食摄入与目标预测',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: _showDailyCostDialog,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6.5,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.green.shade900.withValues(alpha: 0.25)
                        : Colors.green.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark
                          ? Colors.green.shade800
                          : Colors.green.shade200,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.payments_outlined,
                        size: 11.5,
                        color: isDark
                            ? Colors.green.shade300
                            : Colors.green.shade700,
                      ),
                      const SizedBox(width: 2.5),
                      Text(
                        '¥${actual['cost']!.toStringAsFixed(1)}',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? Colors.green.shade300
                              : Colors.green.shade700,
                        ),
                      ),
                      const SizedBox(width: 1),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 12,
                        color: isDark
                            ? Colors.green.shade300
                            : Colors.green.shade700,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6.5,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: isDeficit
                      ? (isDark
                            ? Colors.green.shade900.withValues(alpha: 0.3)
                            : Colors.green.shade50)
                      : (isDark
                            ? Colors.orange.shade900.withValues(alpha: 0.3)
                            : Colors.orange.shade50),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDeficit
                        ? (isDark
                              ? Colors.green.shade700
                              : Colors.green.shade200)
                        : (isDark
                              ? Colors.orange.shade700
                              : Colors.orange.shade200),
                  ),
                ),
                child: Text(
                  isDeficit
                      ? '还差 ${diffKcal.round()} kcal'
                      : '超标 +${(-diffKcal).round()} kcal',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isDeficit
                        ? (isDark
                              ? Colors.green.shade300
                              : Colors.green.shade700)
                        : (isDark
                              ? Colors.orange.shade300
                              : Colors.orange.shade700),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 2. 核心热量环形与预测仪表区
          InkWell(
            onTap: () => _showNutrientDistributionDialog(
              nutrientType: 'kcal',
              title: '🔥 今日热量摄入分布与来源',
              unit: 'kcal',
              actualValue: eatenKcal,
              targetValue: targetKcal.toDouble(),
              themeColor: Colors.green.shade500,
            ),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 72,
                        height: 72,
                        child: CircularProgressIndicator(
                          value: (eatenKcalRatio + remainKcalRatio).clamp(
                            0.0,
                            1.0,
                          ),
                          strokeWidth: 7,
                          backgroundColor: isDark
                              ? Colors.grey.shade800
                              : Colors.grey.shade100,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.green.shade400.withValues(
                              alpha: isDark ? 0.35 : 0.4,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 72,
                        height: 72,
                        child: CircularProgressIndicator(
                          value: eatenKcalRatio,
                          strokeWidth: 7,
                          backgroundColor: Colors.transparent,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.green.shade500,
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          RollingCount(
                            value: eatenKcal,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '已吃 kcal',
                            style: TextStyle(
                              fontSize: 8.5,
                              color: isDark
                                  ? Colors.white38
                                  : Colors.grey.shade400,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  '总预计 ',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                RollingCount(
                                  value: totalForecastKcal,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.green,
                                  ),
                                ),
                                Text(
                                  ' / $targetKcal kcal',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark
                                        ? Colors.white54
                                        : Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                            Icon(
                              Icons.pie_chart_outline_rounded,
                              size: 14,
                              color: isDark
                                  ? Colors.white38
                                  : Colors.grey.shade400,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        // 鲜明实录与预设对比标签 (带平滑数字滚动)
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.shade600,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: RollingCount(
                                value: eatenKcal,
                                prefix: '● 实录 ',
                                suffix: ' kcal',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            if (forecastRemainingKcal > 0) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.cyan.shade900.withValues(
                                          alpha: 0.3,
                                        )
                                      : Colors.cyan.shade50,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: isDark
                                        ? Colors.cyan.shade700
                                        : Colors.cyan.shade300,
                                    width: 0.8,
                                  ),
                                ),
                                child: RollingCount(
                                  value: forecastRemainingKcal,
                                  prefix: '◌ 预设 ',
                                  suffix: ' kcal',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: isDark
                                        ? Colors.cyan.shade300
                                        : Colors.cyan.shade800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 7),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Container(
                            height: 6,
                            color: isDark
                                ? Colors.grey.shade800
                                : Colors.grey.shade200,
                            child: Row(
                              children: [
                                if (eatenKcalRatio > 0)
                                  Flexible(
                                    flex: (eatenKcalRatio * 1000).round(),
                                    child: Container(
                                      color: Colors.green.shade500,
                                    ),
                                  ),
                                if (eatenKcalRatio > 0 && remainKcalRatio > 0)
                                  Container(
                                    width: 1.5,
                                    color: isDark
                                        ? Colors.black87
                                        : Colors.white,
                                  ),
                                if (remainKcalRatio > 0)
                                  Flexible(
                                    flex: (remainKcalRatio * 1000).round(),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? Colors.cyan.shade900.withValues(
                                                alpha: 0.5,
                                              )
                                            : Colors.cyan.shade200,
                                        border: Border.all(
                                          color: isDark
                                              ? Colors.cyan.shade700
                                              : Colors.cyan.shade400,
                                          width: 0.6,
                                        ),
                                      ),
                                    ),
                                  ),
                                if ((1.0 - eatenKcalRatio - remainKcalRatio) >
                                    0)
                                  Flexible(
                                    flex:
                                        (((1.0 -
                                                        eatenKcalRatio -
                                                        remainKcalRatio)
                                                    .clamp(0.0, 1.0)) *
                                                1000)
                                            .round(),
                                    child: const SizedBox.shrink(),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '已打卡 $loggedFoodsCount 项 · 待吃预设 $remainingPlanFoodsCount 项 · 距目标差 ${currentDeficitKcal.round()} kcal',
                          style: TextStyle(
                            fontSize: 9.5,
                            color: isDark
                                ? Colors.white38
                                : Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // 3. 三大宏量营养素预测与分布卡片 (蛋白质/碳水/脂肪)
          Row(
            children: [
              _buildMacroForecastCard(
                name: '蛋白质',
                icon: '🥩',
                eatenVal: eatenP,
                remainPlanVal: forecastRemainingP,
                totalVal: totalForecastP,
                targetVal: targetP,
                diffVal: diffP,
                color: Colors.red.shade400,
                isDark: isDark,
                onTap: () => _showNutrientDistributionDialog(
                  nutrientType: 'p',
                  title: '🥩 蛋白质摄入分布与来源',
                  unit: 'g',
                  actualValue: eatenP,
                  targetValue: targetP,
                  themeColor: Colors.red.shade400,
                ),
              ),
              const SizedBox(width: 8),
              _buildMacroForecastCard(
                name: '碳水',
                icon: '🍚',
                eatenVal: eatenC,
                remainPlanVal: forecastRemainingC,
                totalVal: totalForecastC,
                targetVal: targetC,
                diffVal: diffC,
                color: Colors.amber.shade600,
                isDark: isDark,
                onTap: () => _showNutrientDistributionDialog(
                  nutrientType: 'c',
                  title: '🍚 碳水化合物分布与来源',
                  unit: 'g',
                  actualValue: eatenC,
                  targetValue: targetC,
                  themeColor: Colors.amber.shade600,
                ),
              ),
              const SizedBox(width: 8),
              _buildMacroForecastCard(
                name: '脂肪',
                icon: '🥑',
                eatenVal: eatenF,
                remainPlanVal: forecastRemainingF,
                totalVal: totalForecastF,
                targetVal: targetF,
                diffVal: diffF,
                color: Colors.orange.shade500,
                isDark: isDark,
                onTap: () => _showNutrientDistributionDialog(
                  nutrientType: 'f',
                  title: '🥑 脂肪摄入分布与来源',
                  unit: 'g',
                  actualValue: eatenF,
                  targetValue: targetF,
                  themeColor: Colors.orange.shade500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMacroForecastCard({
    required String name,
    required String icon,
    required double eatenVal,
    required double remainPlanVal,
    required double totalVal,
    required double targetVal,
    required double diffVal,
    required Color color,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final double maxVal = targetVal > 0
        ? targetVal
        : (totalVal > 0 ? totalVal : 1.0);
    final double eatenRatio = (eatenVal / maxVal).clamp(0.0, 1.0);
    final double remainRatio = (remainPlanVal / maxVal).clamp(
      0.0,
      1.0 - eatenRatio,
    );
    final bool isDef = diffVal >= 0;

    return Expanded(
      child: SpringTouch(
        onTap: onTap,
        pressedScale: 0.93,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.grey.shade900.withValues(alpha: 0.5)
                : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark
                  ? Colors.grey.shade800.withValues(alpha: 0.6)
                  : Colors.grey.shade200.withValues(alpha: 0.8),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(icon, style: const TextStyle(fontSize: 11)),
                      const SizedBox(width: 2),
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white70 : Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: isDef
                          ? (isDark
                                ? Colors.green.shade900.withValues(alpha: 0.3)
                                : Colors.green.shade50)
                          : (isDark
                                ? Colors.orange.shade900.withValues(
                                    alpha: 0.3,
                                  )
                                : Colors.orange.shade50),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      isDef
                          ? '差${diffVal.round()}g'
                          : '超+${(-diffVal).round()}g',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.bold,
                        color: isDef
                            ? (isDark
                                  ? Colors.green.shade300
                                  : Colors.green.shade700)
                            : (isDark
                                  ? Colors.orange.shade300
                                  : Colors.orange.shade700),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                textBaseline: TextBaseline.alphabetic,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                children: [
                  RollingCount(
                    value: totalVal,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '/${targetVal.round()}g',
                    style: TextStyle(
                      fontSize: 9,
                      color: isDark ? Colors.white38 : Colors.grey.shade400,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              // 实录 vs 预设强对比小标签 (带滚动数值)
              Row(
                children: [
                  RollingCount(
                    value: eatenVal,
                    prefix: '● ',
                    suffix: 'g',
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  const SizedBox(width: 4),
                  RollingCount(
                    value: remainPlanVal,
                    prefix: '◌ ',
                    suffix: 'g',
                    style: TextStyle(
                      fontSize: 8.5,
                      color: isDark
                          ? Colors.cyan.shade300
                          : Colors.cyan.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: Container(
                  height: 4.5,
                  color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                  child: Row(
                    children: [
                      if (eatenRatio > 0)
                        Flexible(
                          flex: (eatenRatio * 1000).round(),
                          child: Container(color: color),
                        ),
                      if (eatenRatio > 0 && remainRatio > 0)
                        Container(
                          width: 1,
                          color: isDark ? Colors.black87 : Colors.white,
                        ),
                      if (remainRatio > 0)
                        Flexible(
                          flex: (remainRatio * 1000).round(),
                          child: Container(
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.cyan.shade900.withValues(
                                      alpha: 0.5,
                                    )
                                  : Colors.cyan.shade200,
                              border: Border.all(
                                color: isDark
                                    ? Colors.cyan.shade700
                                    : Colors.cyan.shade400,
                                width: 0.6,
                              ),
                            ),
                          ),
                        ),
                      if ((1.0 - eatenRatio - remainRatio) > 0)
                        Flexible(
                          flex:
                              (((1.0 - eatenRatio - remainRatio).clamp(
                                        0.0,
                                        1.0,
                                      )) *
                                      1000)
                                  .round(),
                          child: const SizedBox.shrink(),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 4. 全天四餐瀑布流纵览组件 (早/午/晚/加)
  Widget _buildAllMealsWaterfall(bool isDark) {
    const mealConfigs = [
      {'order': 1, 'type': 'breakfast', 'title': '早餐', 'emoji': '🍳'},
      {'order': 2, 'type': 'lunch', 'title': '午餐', 'emoji': '🥩'},
      {'order': 3, 'type': 'dinner', 'title': '晚餐', 'emoji': '🥗'},
      {'order': 4, 'type': 'snack', 'title': '加餐 / 补剂', 'emoji': '🍎'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '🍱 全天四餐明细',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      if (_expandedMeals.length == 4) {
                        _expandedMeals.clear();
                      } else {
                        _expandedMeals.addAll([1, 2, 3, 4]);
                      }
                    });
                  },
                  icon: Icon(
                    _expandedMeals.length == 4
                        ? Icons.unfold_less_rounded
                        : Icons.unfold_more_rounded,
                    size: 14,
                  ),
                  label: Text(
                    _expandedMeals.length == 4 ? '全部折叠' : '全部展开',
                    style: const TextStyle(fontSize: 11),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(40, 24),
                  ),
                ),
                const SizedBox(width: 4),
                OutlinedButton.icon(
                  onPressed: _openMealTemplatesSheet,
                  icon: const Icon(Icons.menu_book_rounded, size: 13),
                  label: const Text('餐模板库', style: TextStyle(fontSize: 11)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: const Size(40, 26),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...mealConfigs.map((cfg) {
          final int order = cfg['order'] as int;
          final String mType = cfg['type'] as String;
          final String title = cfg['title'] as String;
          final String emoji = cfg['emoji'] as String;

          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _buildWaterfallMealCard(order, mType, title, emoji, isDark),
          );
        }),
      ],
    );
  }

  // 单餐手风琴卡片 (纯净以今日实录驱动，解耦全局模板，每天0点天然清空)
  Widget _buildWaterfallMealCard(
    int sortOrder,
    String mealType,
    String title,
    String emoji,
    bool isDark,
  ) {
    final isExpanded = _expandedMeals.contains(sortOrder);

    // 查找今日实录数据
    final mealLog =
        _currentDateLog?.meals
            .where((m) => m.mealIndex == sortOrder)
            .firstOrNull ??
        DailyMealDetail(mealIndex: sortOrder, name: title, items: []);

    final displayItems = mealLog.items;
    final bool hasLogItems = displayItems.isNotEmpty;

    // 统计本餐实录热量与营养素
    double mealKcal = 0;
    double mealP = 0;
    double mealC = 0;
    double mealF = 0;
    for (final it in displayItems) {
      final food = _foodCache[it.foodId];
      if (food != null) {
        mealKcal += _calculateNutrient(food, it.qty, 'kcal');
        mealP += _calculateNutrient(food, it.qty, 'p');
        mealC += _calculateNutrient(food, it.qty, 'c');
        mealF += _calculateNutrient(food, it.qty, 'f');
      } else {
        mealKcal += it.kcal;
        mealP += it.protein;
        mealC += it.carbs;
        mealF += it.fat;
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 卡片 Header 栏 (点击展开/折叠)
          InkWell(
            onTap: () {
              setState(() {
                if (isExpanded) {
                  _expandedMeals.remove(sortOrder);
                } else {
                  _expandedMeals.add(sortOrder);
                }
              });
            },
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (hasLogItems)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '今日已打卡 ${displayItems.length} 项',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '今日未打卡',
                        style: TextStyle(
                          fontSize: 10,
                          color: isDark ? Colors.white38 : Colors.grey.shade500,
                        ),
                      ),
                    ),
                  const Spacer(),
                  // 营养汇总小胶囊
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${mealKcal.round()} kcal',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                      Text(
                        'P:${mealP.round()}g · C:${mealC.round()}g · F:${mealF.round()}g',
                        style: TextStyle(
                          fontSize: 10,
                          color: isDark ? Colors.white38 : Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: isDark ? Colors.white38 : Colors.grey.shade400,
                  ),
                ],
              ),
            ),
          ),

          // 展开内容区域
          if (isExpanded) ...[
            const Divider(height: 1),
            if (displayItems.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 24,
                  horizontal: 16,
                ),
                child: Center(
                  child: Column(
                    children: [
                      Text(
                        '🥣 今日暂未记录食物',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: isDark ? Colors.white38 : Colors.grey.shade500,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SpringTouch(
                            onTap: () =>
                                _showAddFoodDialog(sortOrder, mealType, title),
                            child: ElevatedButton.icon(
                              onPressed: () => _showAddFoodDialog(
                                sortOrder,
                                mealType,
                                title,
                              ),
                              icon: const Icon(Icons.add, size: 15),
                              label: const Text(
                                '记录今日食物',
                                style: TextStyle(fontSize: 12),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.teal.shade700,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SpringTouch(
                            onTap: () => _openApplyMealTemplatePicker(
                              sortOrder,
                              mealType,
                              title,
                            ),
                            child: OutlinedButton.icon(
                              onPressed: () => _openApplyMealTemplatePicker(
                                sortOrder,
                                mealType,
                                title,
                              ),
                              icon: const Icon(Icons.bolt_rounded, size: 15),
                              label: const Text(
                                '从模板库载入',
                                style: TextStyle(fontSize: 12),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                itemCount: displayItems.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, idx) {
                  final item = displayItems[idx];
                  final food = _foodCache[item.foodId];

                  final double itemKcal = food != null
                      ? _calculateNutrient(food, item.qty, 'kcal')
                      : item.kcal.toDouble();
                  final double itemP = food != null
                      ? _calculateNutrient(food, item.qty, 'p')
                      : item.protein;
                  final double itemC = food != null
                      ? _calculateNutrient(food, item.qty, 'c')
                      : item.carbs;
                  final double itemF = food != null
                      ? _calculateNutrient(food, item.qty, 'f')
                      : item.fat;

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        // 实录笔触打卡标识 (带平滑钢笔笔触绘制感与爆散动效)
                        Padding(
                          padding: const EdgeInsets.all(3),
                          child: DrawCheck(
                            isChecked: item.isEaten,
                            size: 21,
                            activeColor: Colors.green.shade500,
                            inactiveColor: isDark
                                ? Colors.cyan.shade600
                                : Colors.cyan.shade400,
                            strokeWidth: 2.2,
                            onChanged: (val) => _toggleMealItemEatenStatus(
                              sortOrder,
                              title,
                              item.foodId,
                              val,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),

                        // 食物名称与三大宏量单行纯净展示区
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      food?.name ?? item.foodName,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        color: item.isEaten
                                            ? (isDark
                                                  ? Colors.white
                                                  : Colors.black87)
                                            : (isDark
                                                  ? Colors.white70
                                                  : Colors.grey.shade700),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (!item.isEaten) ...[
                                    const SizedBox(width: 5),
                                    _buildMiniTag(
                                      '◌ 待吃',
                                      isDark
                                          ? Colors.cyan.shade300
                                          : Colors.cyan.shade700,
                                      isDark,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 3),
                              // 四大宏量全景单行标签 (热量、蛋白质、碳水、脂肪)
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                physics: const NeverScrollableScrollPhysics(),
                                child: Row(
                                  children: [
                                    _buildMiniTag(
                                      '${itemKcal.round()}kcal',
                                      Colors.orange.shade800,
                                      isDark,
                                    ),
                                    const SizedBox(width: 3),
                                    _buildMiniTag(
                                      'P:${itemP.toStringAsFixed(1)}',
                                      Colors.blue.shade700,
                                      isDark,
                                    ),
                                    const SizedBox(width: 3),
                                    _buildMiniTag(
                                      'C:${itemC.toStringAsFixed(1)}',
                                      Colors.green.shade700,
                                      isDark,
                                    ),
                                    const SizedBox(width: 3),
                                    _buildMiniTag(
                                      'F:${itemF.toStringAsFixed(1)}',
                                      Colors.purple.shade700,
                                      isDark,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 6),

                        // 右侧一体化紧凑步进胶囊 [ - | 80g | + ]
                        Container(
                          height: 28,
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.06)
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isDark
                                  ? Colors.white12
                                  : Colors.grey.shade300,
                              width: 0.6,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // 减量按钮
                              InkWell(
                                onTap: () => _updateDailyMealItemQty(
                                  sortOrder,
                                  title,
                                  item.foodId,
                                  (item.qty - 10).clamp(1.0, 9999.0),
                                ),
                                borderRadius: const BorderRadius.horizontal(
                                  left: Radius.circular(14),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  child: Icon(
                                    Icons.remove,
                                    size: 13,
                                    color: isDark
                                        ? Colors.white54
                                        : Colors.grey.shade600,
                                  ),
                                ),
                              ),

                              // 中间直接点击修改份量
                              InkWell(
                                onTap: () => _showQuickEditItemQtyDialog(
                                  sortOrder,
                                  title,
                                  item,
                                  food,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Text(
                                    '${item.qty.toStringAsFixed(0)}${food?.servingUnit ?? "g"}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? Colors.teal.shade300
                                          : Colors.teal.shade800,
                                    ),
                                  ),
                                ),
                              ),

                              // 加量按钮
                              InkWell(
                                onTap: () => _updateDailyMealItemQty(
                                  sortOrder,
                                  title,
                                  item.foodId,
                                  (item.qty + 10).clamp(1.0, 9999.0),
                                ),
                                borderRadius: const BorderRadius.horizontal(
                                  right: Radius.circular(14),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  child: Icon(
                                    Icons.add,
                                    size: 13,
                                    color: isDark
                                        ? Colors.white54
                                        : Colors.grey.shade600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 4),

                        // 删除小按钮
                        IconButton(
                          onPressed: () => _deleteDailyMealItem(
                            sortOrder,
                            title,
                            item.foodId,
                          ),
                          icon: const Icon(Icons.delete_outline, size: 16),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 26,
                            minHeight: 26,
                          ),
                          color: Colors.red.shade300,
                        ),
                      ],
                    ),
                  );
                },
              ),

              // 底部辅助操作区 (仅在已有食物时展示)
              Container(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.02)
                      : Colors.grey.shade50,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(20),
                  ),
                ),
                child: Row(
                  children: [
                    TextButton.icon(
                      onPressed: () =>
                          _showAddFoodDialog(sortOrder, mealType, title),
                      icon: const Icon(Icons.add_rounded, size: 15),
                      label: const Text('加食物', style: TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: const Size(60, 30),
                      ),
                    ),
                    const Spacer(),
                    OutlinedButton.icon(
                      onPressed: () {
                        if (mealLog != null && mealLog.items.isNotEmpty) {
                          _saveCurrentMealAsTemplate(
                            sortOrder,
                            mealType,
                            title,
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('今日该餐暂无打卡数据，无法另存')),
                          );
                        }
                      },
                      icon: const Icon(Icons.bookmark_add_outlined, size: 13),
                      label: const Text(
                        '实录存为模板',
                        style: TextStyle(fontSize: 11),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: const Size(50, 28),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    ElevatedButton.icon(
                      onPressed: () => _openApplyMealTemplatePicker(
                        sortOrder,
                        mealType,
                        title,
                      ),
                      icon: const Icon(Icons.bolt_rounded, size: 13),
                      label: const Text('载入模板', style: TextStyle(fontSize: 11)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal.shade700,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        minimumSize: const Size(50, 28),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildMiniTag(String text, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: isDark
            ? color.withValues(alpha: 0.15)
            : color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }

  // 6. 微量元素分析板 (今日实录已吃 + 待吃预设 vs RDI 推荐标准)
  Widget _buildMicroNutritionCard(bool isDark) {
    // 1. 分别累加今日实录中已打卡吃下 (isEaten == true) 与待吃预设 (isEaten == false) 的微量元素
    final Map<String, double> actualMicroSum = {};
    final Map<String, double> remainingPlanMicroSum = {};

    if (_currentDateLog != null) {
      for (final meal in _currentDateLog!.meals) {
        for (final item in meal.items) {
          final food = _foodCache[item.foodId];
          if (food != null) {
            for (final preset in rdiPresets) {
              final amt = _calculateMicro(food, item.qty, preset);
              if (item.isEaten) {
                actualMicroSum[preset.apiKey] =
                    (actualMicroSum[preset.apiKey] ?? 0.0) + amt;
              } else {
                remainingPlanMicroSum[preset.apiKey] =
                    (remainingPlanMicroSum[preset.apiKey] ?? 0.0) + amt;
              }
            }
          }
        }
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '🧬 微量元素摄入进度',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: Colors.green.shade500,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '已吃',
                    style: TextStyle(
                      fontSize: 10,
                      color: isDark ? Colors.white60 : Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.cyan.shade400
                          : Colors.cyan.shade600,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '待吃',
                    style: TextStyle(
                      fontSize: 10,
                      color: isDark ? Colors.white60 : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: rdiPresets.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 12,
              childAspectRatio: 2.5,
            ),
            itemBuilder: (context, index) {
              final preset = rdiPresets[index];
              final double actualVal = actualMicroSum[preset.apiKey] ?? 0.0;
              final double remainPlanVal =
                  remainingPlanMicroSum[preset.apiKey] ?? 0.0;
              final double totalVal = actualVal + remainPlanVal;

              final double actualRatio = (actualVal / preset.rdi).clamp(
                0.0,
                1.0,
              );
              final double remainRatio = (remainPlanVal / preset.rdi).clamp(
                0.0,
                1.0 - actualRatio,
              );
              final int actualPct = (actualVal / preset.rdi * 100).round();
              final int totalPct = (totalVal / preset.rdi * 100).round();

              final String actualDisplay = actualVal < 10
                  ? actualVal.toStringAsFixed(1)
                  : actualVal.round().toString();
              final String rdiDisplay = preset.rdi < 10
                  ? preset.rdi.toStringAsFixed(1)
                  : preset.rdi.round().toString();

              return SpringTouch(
                onTap: () => _showMicroContributionsDialog(
                  preset,
                  actualVal,
                  totalVal,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.grey.shade900.withValues(alpha: 0.35)
                        : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.grey.shade200,
                      width: 0.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            preset.label,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          Text(
                            remainPlanVal > 0
                                ? '$actualPct% (预 $totalPct%)'
                                : '$actualPct%',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              color: actualPct >= 100
                                  ? Colors.green.shade600
                                  : (actualPct > 0
                                        ? Colors.green.shade500
                                        : (remainPlanVal > 0
                                              ? (isDark
                                                    ? Colors.cyan.shade300
                                                    : Colors.cyan.shade700)
                                              : (isDark
                                                    ? Colors.white30
                                                    : Colors.grey.shade400))),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$actualDisplay/$rdiDisplay ${preset.unit}',
                            style: TextStyle(
                              fontSize: 9,
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w600,
                              color: actualPct > 0
                                  ? (isDark
                                        ? Colors.green.shade300
                                        : Colors.green.shade700)
                                  : (isDark
                                        ? Colors.white54
                                        : Colors.grey.shade600),
                            ),
                          ),
                          if (remainPlanVal > 0)
                            Text(
                              '+${remainPlanVal < 10 ? remainPlanVal.toStringAsFixed(1) : remainPlanVal.round().toString()}',
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? Colors.cyan.shade300
                                    : Colors.cyan.shade700,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      // 双段对比微量元素进度条 [ 实录已吃 (绿) | 待吃预设 (青) ]
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2.5),
                        child: Container(
                          height: 5,
                          color: isDark
                              ? Colors.grey.shade800
                              : Colors.grey.shade200,
                          child: Row(
                            children: [
                              if (actualRatio > 0)
                                Flexible(
                                  flex: (actualRatio * 1000).round(),
                                  child: Container(
                                    color: Colors.green.shade500,
                                  ),
                                ),
                              if (actualRatio > 0 && remainRatio > 0)
                                Container(
                                  width: 1,
                                  color: isDark ? Colors.black : Colors.white,
                                ),
                              if (remainRatio > 0)
                                Flexible(
                                  flex: (remainRatio * 1000).round(),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.cyan.shade800.withValues(
                                              alpha: 0.6,
                                            )
                                          : Colors.cyan.shade200,
                                      border: Border.all(
                                        color: isDark
                                            ? Colors.cyan.shade600
                                            : Colors.cyan.shade400,
                                        width: 0.5,
                                      ),
                                    ),
                                  ),
                                ),
                              if ((1.0 - actualRatio - remainRatio) > 0)
                                Flexible(
                                  flex:
                                      (((1.0 - actualRatio - remainRatio).clamp(
                                                0.0,
                                                1.0,
                                              )) *
                                              1000)
                                          .round(),
                                  child: const SizedBox.shrink(),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
