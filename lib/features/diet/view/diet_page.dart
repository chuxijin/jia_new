import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:jia/features/diet/data/models/meal.dart';
import 'package:jia/features/diet/data/models/meal_food_entry.dart';
import 'package:jia/features/diet/data/models/meal_plan.dart';
import 'package:jia/features/diet/data/models/nutrition_target.dart';
import 'package:jia/features/diet/service/meal_planner.dart';
import 'package:jia/features/diet/view/food_picker_sheet.dart';

/// 智能配餐页面
class DietPage extends StatefulWidget {
  const DietPage({super.key});

  @override
  State<DietPage> createState() => _DietPageState();
}

class _DietPageState extends State<DietPage> {
  // === 营养目标控制器 ===
  final _caloriesCtrl = TextEditingController(text: '2000');
  final _proteinCtrl = TextEditingController(text: '150');
  final _carbsCtrl = TextEditingController(text: '200');
  final _fatCtrl = TextEditingController(text: '67');

  // === 餐食配置 ===
  final List<Meal> _meals = [
    Meal(type: MealType.breakfast, ratio: 0.25),
    Meal(type: MealType.lunch, ratio: 0.35),
    Meal(type: MealType.dinner, ratio: 0.30),
  ];

  // === 配餐结果 ===
  MealPlan? _plan;
  bool _showResult = false;

  @override
  void dispose() {
    _caloriesCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    super.dispose();
  }

  NutritionTarget _buildTarget() {
    return NutritionTarget(
      calories: double.tryParse(_caloriesCtrl.text) ?? 0,
      protein: double.tryParse(_proteinCtrl.text) ?? 0,
      carbs: double.tryParse(_carbsCtrl.text) ?? 0,
      fat: double.tryParse(_fatCtrl.text) ?? 0,
    );
  }

  void _calculate() {
    // 校验比例总和
    final totalRatio = _meals.fold(0.0, (sum, m) => sum + m.ratio);
    if ((totalRatio - 1.0).abs() > 0.01) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '各餐比例之和需要等于 100%，当前为 ${(totalRatio * 100).toStringAsFixed(0)}%',
          ),
        ),
      );
      return;
    }

    // 检查是否有食物
    final hasFood = _meals.any((m) => m.entries.isNotEmpty);
    if (!hasFood) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请至少为一餐添加食物')),
      );
      return;
    }

    final plan = MealPlan(target: _buildTarget(), meals: _meals);
    MealPlanner.calculate(plan);
    setState(() {
      _plan = plan;
      _showResult = true;
    });
  }

  void _addSnackMeal() {
    setState(() {
      _meals.add(Meal(type: MealType.snack, ratio: 0.10));
    });
  }

  void _removeMeal(int index) {
    setState(() {
      _meals.removeAt(index);
      _showResult = false;
    });
  }

  Future<void> _addFoodToMeal(int mealIndex) async {
    final result = await FoodPickerSheet.show(context);
    if (result != null && mounted) {
      setState(() {
        _meals[mealIndex].entries.add(
          MealFoodEntry(food: result.food, stepSize: result.stepSize),
        );
        _showResult = false;
      });
    }
  }

  void _removeFoodFromMeal(int mealIndex, int entryIndex) {
    setState(() {
      _meals[mealIndex].entries.removeAt(entryIndex);
      _showResult = false;
    });
  }

  void _adjustServings(int mealIndex, int entryIndex, double delta) {
    setState(() {
      final entry = _meals[mealIndex].entries[entryIndex];
      entry.servings = (entry.servings + delta).clamp(0, 99);
      // 重新计算汇总
      if (_plan != null) {
        _plan = MealPlan(target: _buildTarget(), meals: _meals);
      }
    });
  }

  void _copyJson() {
    if (_plan == null) return;
    final json = _plan!.toJsonString();
    unawaited(Clipboard.setData(ClipboardData(text: json)));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('JSON 已复制到剪贴板')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('智能配餐'),
        actions: [
          if (_showResult)
            IconButton(
              icon: const Icon(Icons.copy),
              tooltip: '复制 JSON',
              onPressed: _copyJson,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // === 营养目标 ===
            _sectionTitle('🎯 营养目标', cs),
            const SizedBox(height: 8),
            _buildTargetCard(cs),
            const SizedBox(height: 24),

            // === 餐食配置 ===
            _sectionTitle('🍽️ 餐食配置', cs),
            const SizedBox(height: 8),
            ..._meals.asMap().entries.map(
              (e) => _buildMealCard(e.key, e.value, cs),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _addSnackMeal,
              icon: const Icon(Icons.add),
              label: const Text('添加加餐'),
            ),
            const SizedBox(height: 24),

            // === 计算按钮 ===
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                onPressed: _calculate,
                icon: const Icon(Icons.auto_fix_high),
                label: const Text(
                  '智能计算',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),

            // === 结果展示 ===
            if (_showResult && _plan != null) ...[
              const SizedBox(height: 32),
              _sectionTitle('📊 配餐结果', cs),
              const SizedBox(height: 12),
              _buildResultSummary(cs),
              const SizedBox(height: 16),
              ...List.generate(
                _meals.length,
                (i) => _buildMealResultCard(i, _meals[i], cs),
              ),
              const SizedBox(height: 16),
              // JSON 预览
              _buildJsonPreview(cs),
            ],

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ==================== 组件 ====================

  Widget _sectionTitle(String text, ColorScheme cs) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: cs.primary,
      ),
    );
  }

  // --- 目标卡片 ---
  Widget _buildTargetCard(ColorScheme cs) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _targetField(
              _caloriesCtrl,
              '热量 (kcal)',
              Icons.local_fire_department,
              Colors.orange,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _targetField(
                    _proteinCtrl,
                    '蛋白质 (g)',
                    Icons.egg,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _targetField(
                    _carbsCtrl,
                    '碳水 (g)',
                    Icons.grain,
                    Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _targetField(
                    _fatCtrl,
                    '脂肪 (g)',
                    Icons.water_drop,
                    Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _targetField(
    TextEditingController ctrl,
    String label,
    IconData icon,
    Color color,
  ) {
    return TextField(
      controller: ctrl,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: color, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
      onChanged: (_) => setState(() => _showResult = false),
    );
  }

  // --- 餐食配置卡片 ---
  Widget _buildMealCard(int index, Meal meal, ColorScheme cs) {
    final ratioCtrl = TextEditingController(
      text: (meal.ratio * 100).toStringAsFixed(0),
    );
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 头部：名称 + 比例 + 删除
            Row(
              children: [
                Text(
                  meal.typeName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 60,
                  child: TextField(
                    controller: ratioCtrl,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(
                      suffixText: '%',
                      isDense: true,
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                    ),
                    onChanged: (v) {
                      meal.ratio = (double.tryParse(v) ?? 0) / 100;
                      _showResult = false;
                    },
                  ),
                ),
                const Spacer(),
                if (meal.type == MealType.snack || index >= 3)
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => _removeMeal(index),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            // 偏好标签多选
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: DietTag.values.map((tag) {
                final selected = meal.tags.contains(tag);
                return FilterChip(
                  label: Text(
                    dietTagLabels[tag]!,
                    style: TextStyle(fontSize: 12, height: 1),
                  ),
                  selected: selected,
                  onSelected: (on) {
                    setState(() {
                      if (on) {
                        // 添加标签，自动移除矛盾标签
                        final conflict = dietTagConflicts[tag];
                        if (conflict != null) meal.tags.remove(conflict);
                        meal.tags.add(tag);
                      } else {
                        meal.tags.remove(tag);
                      }
                      _showResult = false;
                    });
                  },
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            // 食物列表
            ...meal.entries.asMap().entries.map(
              (e) => _buildFoodEntryRow(index, e.key, e.value),
            ),
            // 添加食物按钮
            TextButton.icon(
              onPressed: () => unawaited(_addFoodToMeal(index)),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('添加食物', style: TextStyle(fontSize: 13)),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFoodEntryRow(int mealIdx, int entryIdx, MealFoodEntry entry) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.food.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '步进 ${entry.stepSize.toStringAsFixed(0)}${entry.food.servingUnit}',
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
              ],
            ),
          ),
          if (_showResult) ...[
            // 显示份数和克数
            IconButton(
              icon: const Icon(Icons.remove_circle_outline, size: 18),
              onPressed: () => _adjustServings(mealIdx, entryIdx, -1),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            ),
            Text(
              '${entry.servings.toStringAsFixed(0)}份 (${entry.grams.toStringAsFixed(0)}g)',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline, size: 18),
              onPressed: () => _adjustServings(mealIdx, entryIdx, 1),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            ),
          ],
          IconButton(
            icon: Icon(Icons.delete_outline, size: 16, color: Colors.red[300]),
            onPressed: () => _removeFoodFromMeal(mealIdx, entryIdx),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          ),
        ],
      ),
    );
  }

  // --- 结果汇总 ---
  Widget _buildResultSummary(ColorScheme cs) {
    final p = _plan!;
    return Card(
      color: cs.primaryContainer.withValues(alpha: 0.3),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _progressRow(
              '热量',
              p.actualCalories,
              p.target.calories,
              'kcal',
              Colors.orange,
            ),
            const SizedBox(height: 10),
            _progressRow(
              '蛋白质',
              p.actualProtein,
              p.target.protein,
              'g',
              Colors.blue,
            ),
            const SizedBox(height: 10),
            _progressRow(
              '碳水',
              p.actualCarbs,
              p.target.carbs,
              'g',
              Colors.green,
            ),
            const SizedBox(height: 10),
            _progressRow('脂肪', p.actualFat, p.target.fat, 'g', Colors.red),
          ],
        ),
      ),
    );
  }

  Widget _progressRow(
    String label,
    double actual,
    double target,
    String unit,
    Color color,
  ) {
    final ratio = target > 0 ? (actual / target).clamp(0.0, 1.5) : 0.0;
    final pct = (ratio * 100).toStringAsFixed(0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${actual.toStringAsFixed(1)} / ${target.toStringAsFixed(0)} $unit ($pct%)',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            backgroundColor: color.withValues(alpha: 0.15),
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  // --- 每餐结果卡片 ---
  Widget _buildMealResultCard(int index, Meal meal, ColorScheme cs) {
    if (meal.entries.isEmpty) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${meal.typeName} (${(meal.ratio * 100).toStringAsFixed(0)}%)',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${meal.totalCalories.toStringAsFixed(0)} kcal',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: cs.primary,
                  ),
                ),
              ],
            ),
            const Divider(height: 16),
            // 食物明细
            ...meal.entries.asMap().entries.map((e) {
              final entry = e.value;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        entry.food.name,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    SizedBox(
                      width: 80,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          InkWell(
                            onTap: () => _adjustServings(index, e.key, -1),
                            child: const Icon(Icons.remove, size: 16),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${entry.grams.toStringAsFixed(0)}g',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: () => _adjustServings(index, e.key, 1),
                            child: const Icon(Icons.add, size: 16),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 55,
                      child: Text(
                        '${entry.calories.toStringAsFixed(0)}kcal',
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
            // 营养素小标签
            Row(
              children: [
                _macroTag('P', meal.totalProtein, Colors.blue),
                const SizedBox(width: 6),
                _macroTag('C', meal.totalCarbs, Colors.green),
                const SizedBox(width: 6),
                _macroTag('F', meal.totalFat, Colors.red),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _macroTag(String label, double value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '$label ${value.toStringAsFixed(1)}g',
        style: TextStyle(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // --- JSON 预览 ---
  Widget _buildJsonPreview(ColorScheme cs) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'JSON 数据',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: _copyJson,
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('复制'),
                ),
              ],
            ),
            const Divider(height: 8),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 300),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                child: Text(
                  _plan!.toJsonString(),
                  style: const TextStyle(
                    fontSize: 11,
                    fontFamily: 'monospace',
                    height: 1.4,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
