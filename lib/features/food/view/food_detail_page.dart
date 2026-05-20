import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/features/food/data/models/food.dart';
import 'package:jia/features/food/data/repositories/food_repository.dart';

class FoodDetailPage extends StatefulWidget {
  const FoodDetailPage({required this.food, super.key});

  final Food food;

  @override
  State<FoodDetailPage> createState() => _FoodDetailPageState();
}

class _FoodDetailPageState extends State<FoodDetailPage> {
  late Food _food;
  final _repository = FoodRepository();

  @override
  void initState() {
    super.initState();
    _food = widget.food;
  }

  Future<void> _refreshFood() async {
    try {
      final updatedFood = await _repository.getFoodDetail(_food.id);
      setState(() {
        _food = updatedFood;
      });
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('刷新失败: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          _food.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              final result = await context.pushNamed('food_edit', extra: _food);
              if (result == true) {
                // 编辑成功返回，自动刷新
                await _refreshFood();
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(20),
              child: _buildHeader(context),
            ),
            if (_food.description != null && _food.description!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '食物描述',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _food.description!,
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.grey[700],
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

            // 核心营养素
            _buildSection(
              context,
              title: '核心营养成分',
              children: [
                _buildNutritionItem(
                  context,
                  '能量 (热量)',
                  '${_food.energy ?? '--'}',
                  'kcal',
                  Colors.orange,
                ),
                const Divider(height: 32),
                _buildNutritionItem(
                  context,
                  '蛋白质',
                  '${_food.protein ?? '--'}',
                  'g',
                  Colors.blue,
                ),
                const SizedBox(height: 16),
                _buildNutritionItem(
                  context,
                  '碳水化合物',
                  '${_food.carbohydrate ?? '--'}',
                  'g',
                  Colors.green,
                ),
                const SizedBox(height: 16),
                _buildNutritionItem(
                  context,
                  '脂肪',
                  '${_food.fat ?? '--'}',
                  'g',
                  Colors.red,
                ),
              ],
            ),

            // 其他常规营养
            _buildSection(
              context,
              title: '其他常规成分',
              children: [
                _buildNutritionItem(
                  context,
                  '水分',
                  '${_food.water ?? '--'}',
                  'g',
                  Colors.cyan,
                ),
                const SizedBox(height: 16),
                _buildNutritionItem(
                  context,
                  '膳食纤维',
                  '${_food.fiber ?? '--'}',
                  'g',
                  Colors.brown,
                ),
                const SizedBox(height: 16),
                _buildNutritionItem(
                  context,
                  '灰分',
                  '${_food.ash ?? '--'}',
                  'g',
                  Colors.blueGrey,
                ),
              ],
            ),

            // 维生素
            _buildSection(
              context,
              title: '维生素',
              children: [
                _buildGridItems([
                  _GridData('VA', '${_food.vitaminA ?? '--'}', 'μg'),
                  _GridData('VC', '${_food.vitaminC ?? '--'}', 'mg'),
                  _GridData('VE', '${_food.vitaminE ?? '--'}', 'mg'),
                  _GridData('VB1', '${_food.vitaminB1 ?? '--'}', 'mg'),
                  _GridData('VB2', '${_food.vitaminB2 ?? '--'}', 'mg'),
                  _GridData('烟酸', '${_food.niacin ?? '--'}', 'mg'),
                  _GridData('胡萝卜素', '${_food.carotene ?? '--'}', 'μg'),
                  _GridData('视黄醇当量', '${_food.retinolEq ?? '--'}', 'μg'),
                ]),
              ],
            ),

            // 矿物质
            _buildSection(
              context,
              title: '矿物质',
              children: [
                _buildGridItems([
                  _GridData('钙', '${_food.calcium ?? '--'}', 'mg'),
                  _GridData('铁', '${_food.iron ?? '--'}', 'mg'),
                  _GridData('锌', '${_food.zinc ?? '--'}', 'mg'),
                  _GridData('硒', '${_food.selenium ?? '--'}', 'μg'),
                  _GridData('镁', '${_food.magnesium ?? '--'}', 'mg'),
                  _GridData('钾', '${_food.potassium ?? '--'}', 'mg'),
                  _GridData('钠', '${_food.sodium ?? '--'}', 'mg'),
                  _GridData('锰', '${_food.manganese ?? '--'}', 'mg'),
                  _GridData('铜', '${_food.copper ?? '--'}', 'mg'),
                  _GridData('磷', '${_food.phosphorus ?? '--'}', 'mg'),
                ]),
              ],
            ),

            const SizedBox(height: 40),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('功能开发中: 添加到饮食记录')),
                    );
                  },
                  icon: const Icon(Icons.add_task),
                  label: const Text(
                    '添加到今日饮食',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.teal,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.teal,
            ),
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _buildGridItems(List<_GridData> items) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.9, // 调整比例以适应标题和数值
      ),
      itemCount: items.length,
      itemBuilder: (context, index) => _buildMiniCard(items[index]),
    );
  }

  Widget _buildMiniCard(_GridData item) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            item.label,
            style: TextStyle(fontSize: 11, color: Colors.grey[600]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  item.value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  ' ${item.unit}',
                  style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: _food.imagePath != null
                ? CachedNetworkImage(
                    imageUrl: _getImageUrl(_food.imagePath!),
                    fit: BoxFit.cover,
                    placeholder: (context, url) => const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    errorWidget: (context, url, error) =>
                        const Icon(Icons.error),
                  )
                : Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.orange.shade200,
                          Colors.orange.shade400,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _food.name.substring(0, 1),
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _food.name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              if (_food.alias != null && _food.alias!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  '别名: ${_food.alias}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.teal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '每份量: ${_food.servingSize}${_food.servingUnit}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.teal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNutritionItem(
    BuildContext context,
    String label,
    String value,
    String unit,
    Color color,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 16,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(fontSize: 16, color: Colors.black54),
            ),
          ],
        ),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              TextSpan(
                text: ' $unit',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[400],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _getImageUrl(String path) {
    if (path.startsWith('http')) return path;
    return '${ApiEndpoints.baseUrl}/static/upload/$path';
  }
}

class _GridData {

  const _GridData(this.label, this.value, this.unit);
  final String label;
  final String value;
  final String unit;
}
