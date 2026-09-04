import 'dart:async';
import 'package:flutter/material.dart';
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/core/theme/app_colors.dart';
import 'package:jia/features/wellness/model/diet_models.dart';
import 'package:jia/core/widgets/micro_interactions/micro_interactions.dart';

/// 食物搜索与添加对话框（支持 AI 智能极速估算建档打卡闭环）
class AddFoodSearchDialog extends StatefulWidget {
  const AddFoodSearchDialog({
    required this.onFoodSelected,
    required this.apiClient,
    super.key,
  });

  final void Function(int) onFoodSelected;
  final ApiClient apiClient;

  @override
  State<AddFoodSearchDialog> createState() => _AddFoodSearchDialogState();
}

class _AddFoodSearchDialogState extends State<AddFoodSearchDialog> {
  final TextEditingController _searchController = TextEditingController();
  List<FoodSearchResult> _searchResults = [];
  bool _isSearching = false;
  bool _isAiCreating = false;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (query.trim().isNotEmpty) {
        unawaited(_searchFood(query));
      } else {
        setState(() => _searchResults = []);
      }
    });
  }

  Future<void> _searchFood(String query) async {
    setState(() => _isSearching = true);
    try {
      final res = await widget.apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.healthyFoods,
        queryParameters: {'name': query},
      );
      if (res.data != null && res.data!['code'] == 200) {
        final dataMap = res.data!['data'] as Map<String, dynamic>?;
        if (dataMap != null) {
          final items = dataMap['items'] as List<dynamic>?;
          if (items != null) {
            setState(() {
              _searchResults = items
                  .map(
                    (json) =>
                        FoodSearchResult.fromJson(json as Map<String, dynamic>),
                  )
                  .toList();
            });
          }
        }
      }
    } on Exception catch (e) {
      debugPrint('Search food error: $e');
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  /// AI 智能极速估算并自动建档打卡
  Future<void> _aiCreateAndAddFood(String foodDescription) async {
    final queryText = foodDescription.trim();
    if (queryText.isEmpty) return;

    setState(() => _isAiCreating = true);

    try {
      // 1. 调用 AI 识别接口
      final aiRes = await widget.apiClient.post<Map<String, dynamic>>(
        '${ApiEndpoints.copilotBase}/analyze-food',
        data: {'text': queryText},
      );

      final aiData = aiRes.data;
      if (aiData == null || aiData['code'] != 200 || aiData['data'] == null) {
        throw Exception(aiData?['msg'] ?? 'AI 分析失败');
      }

      final r = aiData['data'] as Map<String, dynamic>;
      final foodName = (r['name'] as String?)?.trim() ?? queryText;

      // 2. 将 AI 分析出的营养成分写入食物库
      final createBody = {
        'name': foodName,
        'alias': r['alias'] ?? '',
        'category': r['category'] ?? 'carb',
        'description': r['description'] ?? '由 AI 智能识别自动创建',
        'serving_size': (r['serving_size'] as num?)?.toDouble() ?? 100.0,
        'serving_unit': r['serving_unit'] ?? 'g',
        'serving_price':
            (r['serving_price'] as num?)?.toDouble() ??
            (r['price'] as num?)?.toDouble() ??
            0.0,
        'step_size': (r['step_size'] as num?)?.toDouble() ?? 10.0,
        'energy': (r['energy'] as num?)?.toDouble() ?? 100.0,
        'protein': (r['protein'] as num?)?.toDouble() ?? 10.0,
        'fat': (r['fat'] as num?)?.toDouble() ?? 5.0,
        'carbohydrate': (r['carbohydrate'] as num?)?.toDouble() ?? 15.0,
        'water': (r['water'] as num?)?.toDouble() ?? 0.0,
        'fiber': (r['fiber'] as num?)?.toDouble() ?? 0.0,
        'gi': (r['gi'] as num?)?.toDouble(),
        'minerals': {
          if (r['sodium'] is num) '钠': (r['sodium'] as num).toDouble(),
        },
      };

      await widget.apiClient.post<Map<String, dynamic>>(
        ApiEndpoints.healthyFoods,
        data: createBody,
      );

      // 3. 重新查询刚创建的食物以获取 ID
      final queryRes = await widget.apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.healthyFoods,
        queryParameters: {'name': foodName},
      );

      int? newFoodId;
      if (queryRes.data != null && queryRes.data!['code'] == 200) {
        final queryData = queryRes.data!['data'] as Map<String, dynamic>?;
        final items = queryData?['items'] as List<dynamic>?;
        if (items != null && items.isNotEmpty) {
          final matched =
              items.firstWhere(
                    (it) => (it as Map<String, dynamic>)['name'] == foodName,
                    orElse: () => items.first,
                  )
                  as Map<String, dynamic>;
          newFoodId = matched['id'] as int?;
        }
      }

      if (newFoodId != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✨ AI 智能建档成功：$foodName 已加入本餐！'),
            backgroundColor: Colors.green,
          ),
        );
        widget.onFoodSelected(newFoodId);
      } else {
        throw Exception('未能获取到新建食物的档案编号');
      }
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('智能建档失败: $e'),
            backgroundColor: Colors.red.shade400,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isAiCreating = false);
    }
  }

  /// 弹出自定义/AI 识别确认框
  void _showAiConfirmDialog(String initialText) {
    final textCtrl = TextEditingController(text: initialText);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    unawaited(
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.auto_awesome, color: Colors.amber, size: 20),
              SizedBox(width: 8),
              Text('AI 极速估算并添加到本餐', style: TextStyle(fontSize: 15)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '输入您吃的食物（可包含大致份量或做法），AI 将在 2 秒内估算营养并直接打卡：',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white60 : Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: textCtrl,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: '如：黄焖鸡米饭1份、路边摊煎饼果子...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton.icon(
              onPressed: () {
                final query = textCtrl.text.trim();
                if (query.isEmpty) return;
                Navigator.pop(ctx);
                unawaited(_aiCreateAndAddFood(query));
              },
              icon: const Icon(Icons.auto_awesome, size: 16),
              label: const Text('智能建档并打卡'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.teal,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final searchText = _searchController.text.trim();

    return Dialog(
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '🔍 搜索并添加食物',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: '输入食物名称...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 12),

            if (_isAiCreating)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 24),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '✨ AI 正在极速分析营养并自动建档...',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.teal.shade400,
                      ),
                    ),
                  ],
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: _isSearching
                    ? ListView.separated(
                        shrinkWrap: true,
                        itemCount: 3,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, __) => Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              const ShimmerBox(
                                width: 36,
                                height: 36,
                                borderRadius: 8,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
                                    ShimmerBox(
                                      width: 120,
                                      height: 14,
                                      borderRadius: 4,
                                    ),
                                    SizedBox(height: 6),
                                    ShimmerBox(
                                      width: 180,
                                      height: 10,
                                      borderRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _searchResults.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              searchText.isEmpty
                                  ? '在上方输入以开始查找食物'
                                  : '食物库未找到 "$searchText"',
                              style: TextStyle(
                                color: isDark
                                    ? Colors.white54
                                    : Colors.grey.shade600,
                                fontSize: 13,
                              ),
                            ),
                            if (searchText.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              SpringTouch(
                                onTap: () => _showAiConfirmDialog(searchText),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.teal.shade900.withValues(
                                            alpha: 0.3,
                                          )
                                        : Colors.teal.shade50,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isDark
                                          ? Colors.teal.shade700
                                          : Colors.teal.shade200,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.auto_awesome,
                                        color: Colors.teal,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          '✨ 让 AI 估算 "$searchText" 并加入本餐',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.teal,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: _searchResults.length,
                        itemBuilder: (context, idx) {
                          final food = _searchResults[idx];
                          return FluidRipple(
                            onTap: () => widget.onFoodSelected(food.id),
                            borderRadius: BorderRadius.circular(12),
                            child: ListTile(
                              title: Text(
                                food.name,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '${food.energy.round()}kcal/100${food.servingUnit} · ${food.protein.round()}P / ${food.carbohydrate.round()}C / ${food.fat.round()}F',
                                style: const TextStyle(fontSize: 11),
                              ),
                              trailing: const Icon(Icons.add, size: 20),
                            ),
                          );
                        },
                      ),
              ),

            // 底部常驻辅助建档入口
            if (!_isAiCreating && _searchResults.isNotEmpty) ...[
              const Divider(height: 20),
              InkWell(
                onTap: () => _showAiConfirmDialog(searchText),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        size: 14,
                        color: Colors.teal,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '没找到想吃的？点击 AI 极速估算建档',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isDark
                              ? Colors.teal.shade300
                              : Colors.teal.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
