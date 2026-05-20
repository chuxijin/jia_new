import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/features/food/data/models/food.dart';
import 'package:jia/features/food/data/repositories/food_repository.dart';

/// 食物/健康 Tab
class FoodTab extends StatefulWidget {
  const FoodTab({super.key});

  @override
  State<FoodTab> createState() => _FoodTabState();
}

class _FoodTabState extends State<FoodTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final TextEditingController _searchController = TextEditingController();
  final FoodRepository _repository = FoodRepository();

  List<Food> _searchResults = [];
  bool _isSearching = false;
  bool _isLoading = false;
  String? _error;
  bool _isSemanticSearch = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _isSearching = true;
      _error = null;
    });

    try {
      final results = await _repository.getFoods(
        name: query,
        semantic: _isSemanticSearch,
        limit: 50,
      );
      setState(() {
        _searchResults = results;
      });
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('搜索失败: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _clearSearch() {
    setState(() {
      _isSearching = false;
      _searchResults = [];
      _error = null;
      _searchController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await context.pushNamed('food_add');
          if (result == true) {
            if (_isSearching && _searchController.text.isNotEmpty) {
              unawaited(_performSearch(_searchController.text));
            }
          }
        },
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchHeader(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_isSearching) _buildSearchResultsHeader(),
                          if (!_isSearching) ...[
                            Text(
                              '计算工具',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                            ),
                            const SizedBox(height: 16),
                            _buildToolsGrid(),
                          ] else
                            _buildSearchResults(),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResultsHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          '搜索结果 (${_searchResults.length})',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        TextButton.icon(
          onPressed: _clearSearch,
          icon: const Icon(Icons.close, size: 18),
          label: const Text('返回工具'),
          style: TextButton.styleFrom(foregroundColor: Colors.grey[600]),
        ),
      ],
    );
  }

  Widget _buildSearchResults() {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Column(
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('搜索失败: $_error'),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => _performSearch(_searchController.text),
                child: const Text('重试'),
              ),
            ],
          ),
        ),
      );
    }

    if (_searchResults.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 60),
          child: Column(
            children: [
              Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text(
                '未找到相关食物',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final food = _searchResults[index];
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 44,
                height: 44,
                child: food.imagePath != null
                    ? CachedNetworkImage(
                        imageUrl: _getImageUrl(food.imagePath!),
                        fit: BoxFit.cover,
                        placeholder: (context, url) => const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        errorWidget: (context, url, error) =>
                            const Icon(Icons.broken_image, color: Colors.grey),
                      )
                    : CircleAvatar(
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.primaryContainer,
                        child: Text(
                          food.name.substring(0, 1),
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
              ),
            ),
            title: Text(
              food.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  '${food.energy ?? '--'} kcal / ${food.servingSize}${food.servingUnit}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.secondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _buildMacroMini(
                      '蛋白质',
                      '${food.protein ?? '--'}g',
                      Colors.blue,
                    ),
                    const SizedBox(width: 8),
                    _buildMacroMini(
                      '碳水',
                      '${food.carbohydrate ?? '--'}g',
                      Colors.green,
                    ),
                    const SizedBox(width: 8),
                    _buildMacroMini('脂肪', '${food.fat ?? '--'}g', Colors.red),
                  ],
                ),
              ],
            ),
            trailing: const Icon(Icons.chevron_right, color: Colors.grey),
            onTap: () {
              unawaited(context.pushNamed('food_detail', extra: food));
            },
          ),
        );
      },
    );
  }

  Widget _buildMacroMini(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '$label $value',
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSearchHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: SearchBar(
              controller: _searchController,
              hintText: _isSemanticSearch ? '试试搜索 "高蛋白质的肉类"...' : '搜索食物名称...',
              leading: Icon(
                Icons.search,
                color: Theme.of(context).colorScheme.primary,
              ),
              trailing: [
                if (_searchController.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear, color: Colors.grey),
                    onPressed: _clearSearch,
                  ),
              ],
              onSubmitted: _performSearch,
              onChanged: (value) {
                if (value.isEmpty) unawaited(_performSearch(''));
              },
              elevation: WidgetStateProperty.all(0),
              backgroundColor: WidgetStateProperty.all(
                Theme.of(context).colorScheme.surface,
              ),
              shape: WidgetStateProperty.all(
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.scale(
                scale: 0.8,
                child: Switch(
                  value: _isSemanticSearch,
                  onChanged: (value) {
                    setState(() => _isSemanticSearch = value);
                    if (_searchController.text.isNotEmpty) {
                      unawaited(_performSearch(_searchController.text));
                    }
                  },
                  activeThumbColor: Theme.of(context).colorScheme.primary,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              const Text(
                '语义搜索',
                style: TextStyle(
                  fontSize: 9,
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildToolsGrid() {
    final tools = [
      _ToolItem(
        title: 'BMI计算',
        subtitle: '#超重与肥胖筛查#',
        icon: Icons.monitor_weight_outlined,
        color: const Color(0xFFB2DFDB),
        iconColor: Colors.teal,
        route: '/bmi',
      ),
      _ToolItem(
        title: 'BMI未成年',
        subtitle: '#超重与肥胖筛查#',
        icon: Icons.child_care,
        color: const Color(0xFFB2DFDB),
        iconColor: Colors.teal,
        route: '/bmi-child',
      ),
      _ToolItem(
        title: '标准体重',
        subtitle: '#计算标准/理想体重#',
        icon: Icons.accessibility_new,
        color: const Color(0xFFFFECB3),
        iconColor: Colors.orange,
        route: '/ideal-weight',
      ),
      _ToolItem(
        title: '体脂率计算',
        subtitle: '#计算你的体脂率#',
        icon: Icons.donut_large,
        color: const Color(0xFFFFECB3),
        iconColor: Colors.orange,
        route: '/body-fat',
      ),
      _ToolItem(
        title: '智能配餐',
        subtitle: '#三餐营养素自动分配#',
        icon: Icons.restaurant,
        color: const Color(0xFFF8BBD0),
        iconColor: Colors.pink,
        route: '/diet/planner',
      ),
      _ToolItem(
        title: '卡路里计算',
        subtitle: '#能量消耗计算器#',
        icon: Icons.local_fire_department,
        color: const Color(0xFFBBDEFB),
        iconColor: Colors.blue,
        route: '/calories',
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.6,
      ),
      itemCount: tools.length,
      itemBuilder: (context, index) {
        final tool = tools[index];
        return _buildToolCard(tool);
      },
    );
  }

  Widget _buildToolCard(_ToolItem tool) {
    return InkWell(
      onTap: () {
        if (tool.route == '/diet/planner') {
          unawaited(context.pushNamed('diet_planner'));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('功能开发中: ${tool.title}')),
          );
        }
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: tool.color.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    tool.title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: tool.iconColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.8),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    tool.icon,
                    color: tool.iconColor,
                    size: 24,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              tool.subtitle,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: tool.iconColor.withValues(alpha: 0.8),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  String _getImageUrl(String path) {
    if (path.startsWith('http')) return path;
    return '${ApiEndpoints.baseUrl}/static/upload/$path';
  }
}

class _ToolItem {
  _ToolItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.iconColor,
    required this.route,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color iconColor;
  final String route;
}
