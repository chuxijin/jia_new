import 'package:flutter/material.dart';
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/core/theme/app_colors.dart';
import 'package:jia/features/wellness/model/diet_models.dart';
import 'package:jia/features/wellness/widgets/diet/add_food_search_dialog.dart';

/// 餐模板库管理 BottomSheet
class MealTemplatesSheet extends StatefulWidget {
  final ApiClient apiClient;
  final List<MealTemplateDetail> mealTemplates;
  final Map<int, FoodDetail> foodCache;
  final Future<void> Function(int) loadSingleFood;
  final Future<void> Function() onRefreshTemplates;
  final Function(MealTemplateDetail) onApplyTemplate;
  final Function(MealTemplateDetail) onDeleteTemplate;

  const MealTemplatesSheet({
    super.key,
    required this.apiClient,
    required this.mealTemplates,
    required this.foodCache,
    required this.loadSingleFood,
    required this.onRefreshTemplates,
    required this.onApplyTemplate,
    required this.onDeleteTemplate,
  });

  @override
  State<MealTemplatesSheet> createState() => _MealTemplatesSheetState();
}

class _MealTemplatesSheetState extends State<MealTemplatesSheet> {
  String _filterType = 'all';

  String _getMealTypeLabel(String type) {
    return switch (type) {
      'breakfast' => '早餐',
      'lunch' => '午餐',
      'dinner' => '晚餐',
      'snack' => '加餐',
      _ => type,
    };
  }

  double _calcTemplateNutrient(MealTemplateDetail tmpl, String type) {
    double sum = 0.0;
    for (final it in tmpl.items) {
      final food = it.food ?? widget.foodCache[it.foodId];
      if (food != null) {
        final ratio = it.qty / 100.0;
        switch (type) {
          case 'kcal':
            sum += (food.energy ?? 0.0) * ratio;
            break;
          case 'p':
            sum += (food.protein ?? 0.0) * ratio;
            break;
          case 'c':
            sum += (food.carbohydrate ?? 0.0) * ratio;
            break;
          case 'f':
            sum += (food.fat ?? 0.0) * ratio;
            break;
        }
      }
    }
    return sum;
  }

  void _openEditDialog([MealTemplateDetail? editingTemplate]) {
    showDialog<void>(
      context: context,
      builder: (ctx) => MealTemplateEditDialog(
        apiClient: widget.apiClient,
        editingTemplate: editingTemplate,
        foodCache: widget.foodCache,
        loadSingleFood: widget.loadSingleFood,
        onSaved: () async {
          await widget.onRefreshTemplates();
          if (mounted) setState(() {});
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = _filterType == 'all'
        ? widget.mealTemplates
        : widget.mealTemplates.where((t) => t.mealType == _filterType).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      child: Column(
        children: [
          // 顶部拖拽条与标题
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.restaurant_menu_rounded,
                        color: Colors.orange,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      '🥗 营养套餐 / 餐模板库',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // 分类筛选 Chip
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            child: Row(
              children: [
                _buildFilterChip('全部', 'all'),
                const SizedBox(width: 8),
                _buildFilterChip('早餐', 'breakfast'),
                const SizedBox(width: 8),
                _buildFilterChip('午餐', 'lunch'),
                const SizedBox(width: 8),
                _buildFilterChip('晚餐', 'dinner'),
                const SizedBox(width: 8),
                _buildFilterChip('加餐', 'snack'),
              ],
            ),
          ),

          // 模板列表
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.fastfood_outlined,
                          size: 48,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '暂无此类餐模板',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade500,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => _openEditDialog(),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('新建第一个餐模板'),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final tmpl = filtered[index];
                      final kcal =
                          tmpl.totalKcal?.round() ??
                          _calcTemplateNutrient(tmpl, 'kcal').round();
                      final protein =
                          (tmpl.totalProtein ??
                                  _calcTemplateNutrient(tmpl, 'p'))
                              .toStringAsFixed(1);
                      final carbs =
                          (tmpl.totalCarbs ?? _calcTemplateNutrient(tmpl, 'c'))
                              .toStringAsFixed(1);
                      final fat =
                          (tmpl.totalFat ?? _calcTemplateNutrient(tmpl, 'f'))
                              .toStringAsFixed(1);

                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isDark
                                ? Colors.white10
                                : Colors.grey.shade200,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Text(
                                        tmpl.name,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      if (tmpl.mealType != null) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.orange.withValues(
                                              alpha: 0.1,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Text(
                                            _getMealTypeLabel(tmpl.mealType!),
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.orange,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  icon: const Icon(
                                    Icons.more_vert_rounded,
                                    size: 20,
                                  ),
                                  onSelected: (val) {
                                    if (val == 'edit') {
                                      _openEditDialog(tmpl);
                                    } else if (val == 'delete') {
                                      widget.onDeleteTemplate(tmpl);
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(
                                      value: 'edit',
                                      child: Text('编辑模板'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Text(
                                        '删除模板',
                                        style: TextStyle(color: Colors.red),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 12,
                              runSpacing: 4,
                              children: [
                                Text(
                                  '🔥 $kcal kcal',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.deepOrange,
                                  ),
                                ),
                                Text(
                                  '🥩 蛋白 $protein g',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue,
                                  ),
                                ),
                                Text(
                                  '🍚 碳水 $carbs g',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.amber.shade700,
                                  ),
                                ),
                                Text(
                                  '🥑 脂肪 $fat g',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.teal.shade600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '食材 (${tmpl.items.length}): ${tmpl.items.map((it) {
                                final foodName = it.food?.name ?? widget.foodCache[it.foodId]?.name ?? '食物#${it.foodId}';
                                final foodUnit = it.food?.servingUnit ?? widget.foodCache[it.foodId]?.servingUnit ?? 'g';
                                return '$foodName ${it.qty.toStringAsFixed(0)}$foodUnit';
                              }).join('、')}',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? Colors.white70
                                    : Colors.grey.shade700,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.pop(context);
                                  widget.onApplyTemplate(tmpl);
                                },
                                icon: const Icon(
                                  Icons.bolt_rounded,
                                  size: 16,
                                ),
                                label: const Text('载入到今日饮食快照'),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),

          // 底部新建按钮
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _openEditDialog(),
                icon: const Icon(Icons.add_rounded),
                label: const Text('新建餐模板'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _filterType == value;
    return InkWell(
      onTap: () => setState(() => _filterType = value),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.orange
              : Colors.grey.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.white : null,
          ),
        ),
      ),
    );
  }
}

/// 统一的新建 / 编辑餐模板对话框 (合并增改逻辑，消除重复代码)
class MealTemplateEditDialog extends StatefulWidget {
  final ApiClient apiClient;
  final MealTemplateDetail? editingTemplate;
  final Map<int, FoodDetail> foodCache;
  final Future<void> Function(int) loadSingleFood;
  final VoidCallback? onSaved;

  const MealTemplateEditDialog({
    super.key,
    required this.apiClient,
    this.editingTemplate,
    required this.foodCache,
    required this.loadSingleFood,
    this.onSaved,
  });

  @override
  State<MealTemplateEditDialog> createState() => _MealTemplateEditDialogState();
}

class _MealTemplateEditDialogState extends State<MealTemplateEditDialog> {
  late TextEditingController _nameCtrl;
  late String _selectedMealType;
  late List<MealTemplateItem> _tempItems;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.editingTemplate?.name ?? '');
    _selectedMealType = widget.editingTemplate?.mealType ?? 'breakfast';
    _tempItems = widget.editingTemplate?.items != null
        ? List.from(widget.editingTemplate!.items)
        : [];
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  double _calculateNutrient(FoodDetail food, double qty, String type) {
    final ratio = qty / 100.0;
    return switch (type) {
      'kcal' => (food.energy ?? 0.0) * ratio,
      'p' => (food.protein ?? 0.0) * ratio,
      'c' => (food.carbohydrate ?? 0.0) * ratio,
      'f' => (food.fat ?? 0.0) * ratio,
      _ => 0.0,
    };
  }

  Widget _buildMiniTag(String text, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.08),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    double totalKcal = 0;
    double totalP = 0;
    double totalC = 0;
    double totalF = 0;

    for (final it in _tempItems) {
      final food = it.food ?? widget.foodCache[it.foodId];
      if (food != null) {
        totalKcal += _calculateNutrient(food, it.qty, 'kcal');
        totalP += _calculateNutrient(food, it.qty, 'p');
        totalC += _calculateNutrient(food, it.qty, 'c');
        totalF += _calculateNutrient(food, it.qty, 'f');
      }
    }

    return AlertDialog(
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      title: Text(
        widget.editingTemplate == null ? '🥗 新建餐模板' : '✏️ 编辑餐模板',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: MediaQuery.of(context).size.width * 0.9,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: '餐模板名称 (如: 减脂高蛋白燕麦早餐)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _selectedMealType,
                decoration: const InputDecoration(
                  labelText: '餐次类型',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'breakfast', child: Text('早餐')),
                  DropdownMenuItem(value: 'lunch', child: Text('午餐')),
                  DropdownMenuItem(value: 'dinner', child: Text('晚餐')),
                  DropdownMenuItem(value: 'snack', child: Text('加餐')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _selectedMealType = v);
                  }
                },
              ),
              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '食材配置 (${_tempItems.length})',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (ctx) => AddFoodSearchDialog(
                          apiClient: widget.apiClient,
                          onFoodSelected: (foodId) async {
                            Navigator.pop(ctx);
                            if (!widget.foodCache.containsKey(foodId)) {
                              await widget.loadSingleFood(foodId);
                            }
                            final foodObj = widget.foodCache[foodId];
                            setState(() {
                              _tempItems.add(
                                MealTemplateItem(
                                  foodId: foodId,
                                  qty: foodObj?.servingSize ?? 100.0,
                                  food: foodObj,
                                ),
                              );
                            });
                          },
                        ),
                      );
                    },
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('添加食材'),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              if (_tempItems.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      '暂无食材，点击上方「添加食材」',
                      style: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 12,
                      ),
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _tempItems.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (ctx, i) {
                    final it = _tempItems[i];
                    final food = it.food ?? widget.foodCache[it.foodId];

                    final double itemKcal = food != null
                        ? _calculateNutrient(food, it.qty, 'kcal')
                        : 0.0;
                    final double itemP = food != null
                        ? _calculateNutrient(food, it.qty, 'p')
                        : 0.0;
                    final double itemC = food != null
                        ? _calculateNutrient(food, it.qty, 'c')
                        : 0.0;
                    final double itemF = food != null
                        ? _calculateNutrient(food, it.qty, 'f')
                        : 0.0;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  food?.name ?? '食物 #${it.foodId}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    onPressed: () {
                                      setState(() {
                                        final newQty = (it.qty - 10).clamp(
                                          10.0,
                                          2000.0,
                                        );
                                        _tempItems[i] = MealTemplateItem(
                                          foodId: it.foodId,
                                          qty: newQty,
                                          food: food,
                                        );
                                      });
                                    },
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                      size: 18,
                                    ),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    color: isDark
                                        ? Colors.white38
                                        : Colors.grey.shade500,
                                  ),
                                  InkWell(
                                    onTap: () {
                                      final qtyCtrl = TextEditingController(
                                        text: it.qty.toStringAsFixed(0),
                                      );
                                      showDialog<void>(
                                        context: context,
                                        builder: (qCtx) => AlertDialog(
                                          title: Text(
                                            '修改 ${food?.name ?? "食材"} 份量',
                                          ),
                                          content: TextField(
                                            controller: qtyCtrl,
                                            keyboardType:
                                                const TextInputType.numberWithOptions(
                                                  decimal: true,
                                                ),
                                            autofocus: true,
                                            decoration: InputDecoration(
                                              suffixText:
                                                  food?.servingUnit ?? 'g',
                                            ),
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(qCtx),
                                              child: const Text('取消'),
                                            ),
                                            ElevatedButton(
                                              onPressed: () {
                                                final val = double.tryParse(
                                                  qtyCtrl.text,
                                                );
                                                if (val != null && val > 0) {
                                                  setState(() {
                                                    _tempItems[i] =
                                                        MealTemplateItem(
                                                          foodId: it.foodId,
                                                          qty: val,
                                                          food: food,
                                                        );
                                                  });
                                                }
                                                Navigator.pop(qCtx);
                                              },
                                              child: const Text('确定'),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                      child: Text(
                                        '${it.qty.toStringAsFixed(0)}${food?.servingUnit ?? "g"}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          decoration: TextDecoration.underline,
                                          decorationStyle:
                                              TextDecorationStyle.dotted,
                                        ),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () {
                                      setState(() {
                                        final newQty = it.qty + 10;
                                        _tempItems[i] = MealTemplateItem(
                                          foodId: it.foodId,
                                          qty: newQty,
                                          food: food,
                                        );
                                      });
                                    },
                                    icon: const Icon(
                                      Icons.add_circle_outline,
                                      size: 18,
                                    ),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    color: isDark
                                        ? Colors.white38
                                        : Colors.grey.shade500,
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.redAccent,
                                      size: 18,
                                    ),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () {
                                      setState(() {
                                        _tempItems.removeAt(i);
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              _buildMiniTag(
                                '${itemKcal.round()} kcal',
                                Colors.green.shade600,
                                isDark,
                              ),
                              _buildMiniTag(
                                'P:${itemP.toStringAsFixed(1)}g',
                                Colors.red.shade400,
                                isDark,
                              ),
                              _buildMiniTag(
                                'C:${itemC.toStringAsFixed(1)}g',
                                Colors.amber.shade600,
                                isDark,
                              ),
                              _buildMiniTag(
                                'F:${itemF.toStringAsFixed(1)}g',
                                Colors.orange.shade500,
                                isDark,
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),

              if (_tempItems.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.04)
                        : Colors.orange.shade50.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark ? Colors.white10 : Colors.orange.shade100,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '📊 模板营养预估总计',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${totalKcal.round()} kcal',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.deepOrange.shade600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Text(
                            '蛋白质: ${totalP.toStringAsFixed(1)}g',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.red.shade400,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '碳水: ${totalC.toStringAsFixed(1)}g',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.amber.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '脂肪: ${totalF.toStringAsFixed(1)}g',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.orange.shade600,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        ElevatedButton(
          onPressed: () async {
            if (_nameCtrl.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('请输入模板名称')),
              );
              return;
            }
            Navigator.pop(context);

            final body = {
              'name': _nameCtrl.text.trim(),
              'meal_type': _selectedMealType,
              'items': _tempItems
                  .map((it) => {'food_id': it.foodId, 'qty': it.qty})
                  .toList(),
            };

            try {
              if (widget.editingTemplate == null) {
                await widget.apiClient.post<Map<String, dynamic>>(
                  ApiEndpoints.healthyMeals,
                  data: body,
                );
              } else {
                await widget.apiClient.put<Map<String, dynamic>>(
                  '${ApiEndpoints.healthyMeals}/${widget.editingTemplate!.id}',
                  data: body,
                );
              }
              widget.onSaved?.call();
            } catch (e) {
              debugPrint('Save meal template failed: $e');
            }
          },
          child: const Text('保存模板'),
        ),
      ],
    );
  }
}
