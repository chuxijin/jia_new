import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/features/food/data/models/food.dart';
import 'package:jia/features/food/data/repositories/food_repository.dart';

/// 食物选择结果
class FoodPickResult {
  const FoodPickResult({required this.food, required this.stepSize});
  final Food food;
  final double stepSize;
}

/// 食物选择底部弹窗
class FoodPickerSheet extends StatefulWidget {
  const FoodPickerSheet({super.key});

  /// 显示食物选择弹窗，返回选中的食物及 stepSize
  static Future<FoodPickResult?> show(BuildContext context) {
    return showModalBottomSheet<FoodPickResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const FoodPickerSheet(),
    );
  }

  @override
  State<FoodPickerSheet> createState() => _FoodPickerSheetState();
}

class _FoodPickerSheetState extends State<FoodPickerSheet> {
  final _searchController = TextEditingController();
  final _repository = FoodRepository();
  List<Food> _results = [];
  bool _isLoading = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _results = []);
      return;
    }
    setState(() => _isLoading = true);
    try {
      final results = await _repository.getFoods(name: query, limit: 30);
      if (mounted) setState(() => _results = results);
    } on Exception catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('搜索失败')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _selectFood(Food food) {
    final controller = TextEditingController(
      text: food.servingSize.toStringAsFixed(0),
    );
    unawaited(
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(food.name),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '每 ${food.servingSize}${food.servingUnit}: '
                '${food.energy ?? 0}kcal  '
                'P${food.protein ?? 0}g  '
                'C${food.carbohydrate ?? 0}g  '
                'F${food.fat ?? 0}g',
                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: '步进量 (${food.servingUnit})',
                  helperText: '每次增减的最小量，如馒头设 100，花生酱设 1',
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                final step =
                    double.tryParse(controller.text) ?? food.servingSize;
                Navigator.pop(ctx);
                Navigator.pop(
                  context,
                  FoodPickResult(food: food, stepSize: step),
                );
              },
              child: const Text('确定'),
            ),
          ],
        ),
      ).then((_) => controller.dispose()),
    );
  }

  Future<void> _goAddFood() async {
    // 先关闭弹窗，再跳转新增食物页
    Navigator.pop(context);
    await context.pushNamed('food_add');
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          // 搜索框 + 新增按钮
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: '搜索食物名称...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _results = []);
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerLow,
                    ),
                    onSubmitted: _search,
                    onChanged: (v) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _goAddFood,
                  icon: const Icon(Icons.add),
                  tooltip: '新增食物',
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          // 结果列表
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _results.isEmpty
                ? Center(
                    child: Text(
                      _searchController.text.isEmpty ? '输入食物名称搜索' : '未找到结果',
                      style: TextStyle(color: Colors.grey[500]),
                    ),
                  )
                : ListView.builder(
                    controller: scrollController,
                    itemCount: _results.length,
                    itemBuilder: (context, index) {
                      final food = _results[index];
                      return _buildFoodTile(food);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFoodTile(Food food) {
    return ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 40,
          height: 40,
          child: food.imagePath != null
              ? CachedNetworkImage(
                  imageUrl: _getImageUrl(food.imagePath!),
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => _placeholder(food),
                )
              : _placeholder(food),
        ),
      ),
      title: Text(
        food.name,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${food.energy ?? 0}kcal / ${food.servingSize}${food.servingUnit}  '
        'P${food.protein ?? 0}  C${food.carbohydrate ?? 0}  F${food.fat ?? 0}',
        style: const TextStyle(fontSize: 12),
      ),
      trailing: const Icon(Icons.add_circle_outline, color: Colors.teal),
      onTap: () => _selectFood(food),
    );
  }

  Widget _placeholder(Food food) {
    return Container(
      color: Colors.teal[50],
      alignment: Alignment.center,
      child: Text(
        food.name.substring(0, 1),
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Colors.teal,
        ),
      ),
    );
  }

  String _getImageUrl(String path) {
    if (path.startsWith('http')) return path;
    return '${ApiEndpoints.baseUrl}/static/upload/$path';
  }
}
