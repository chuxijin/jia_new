import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:jia/app/router/app_router.dart';
import 'package:jia/features/items/cubit/items_cubit.dart';
import 'package:jia/features/items/cubit/items_state.dart';
import 'package:jia/features/items/data/models/item.dart';
import 'package:jia/features/items/widgets/filter_bar.dart';
import 'package:jia/features/items/widgets/item_list_tile.dart';
import 'package:jia/core/widgets/micro_interactions/micro_interactions.dart';

/// 物品 Tab - 用于生活页面的 TabView
class ItemsTab extends StatefulWidget {
  /// 创建组件
  const ItemsTab({super.key});

  @override
  State<ItemsTab> createState() => _ItemsTabState();
}

class _ItemsTabState extends State<ItemsTab>
    with AutomaticKeepAliveClientMixin {
  late final ItemsCubit _cubit;

  @override
  bool get wantKeepAlive => true; // 保持状态，切换 Tab 不重新加载

  @override
  void initState() {
    super.initState();
    _cubit = ItemsCubit();
    unawaited(_cubit.loadItems());
    unawaited(_cubit.checkForUpdate());

    AppRouter.onItemChanged = () => unawaited(_cubit.loadItems());
  }

  @override
  void dispose() {
    AppRouter.onItemChanged = null;
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return BlocProvider.value(
      value: _cubit,
      child: const _ItemsTabContent(),
    );
  }
}

class _ItemsTabContent extends StatefulWidget {
  const _ItemsTabContent();

  @override
  State<_ItemsTabContent> createState() => _ItemsTabContentState();
}

class _ItemsTabContentState extends State<_ItemsTabContent> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<ItemsCubit>();
    _searchController = TextEditingController(text: cubit.state.searchQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _addItem(BuildContext context) async {
    final cubit = context.read<ItemsCubit>();
    final result = await context.push<bool>(AppRoutes.itemAdd);
    if (result ?? false) {
      await cubit.loadItems();
    }
  }

  Future<void> _editItem(BuildContext context, Item item) async {
    final cubit = context.read<ItemsCubit>();
    final result = await context.push<bool>(
      '/item/${item.id}/edit',
      extra: item,
    );
    if (result ?? false) {
      await cubit.loadItems();
    }
  }

  void _showDetail(BuildContext context, Item item) {
    unawaited(context.push('/item/${item.id}', extra: item));
  }

  Future<bool?> _confirmDelete(BuildContext context, Item item) async {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除「${item.name}」吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchHeader(
    BuildContext context,
    ItemsState state,
    ItemsCubit cubit,
  ) {
    // 同步搜索词，如果 Cubit 状态变了（如清除搜索）
    if (_searchController.text != state.searchQuery) {
      _searchController.text = state.searchQuery;
      _searchController.selection = TextSelection.fromPosition(
        TextPosition(offset: _searchController.text.length),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: SearchBar(
              hintText: state.isSemanticSearch
                  ? '试试搜索 "适合放在厨房的东西"...'
                  : '输入名称、描述、位置...',
              leading: Icon(
                Icons.search,
                color: Theme.of(context).colorScheme.primary,
              ),
              trailing: [
                if (state.searchQuery.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () => cubit.clearSearch(),
                  ),
              ],
              onSubmitted: (value) => cubit.setSearch(value),
              onChanged: (value) {
                if (value.isEmpty) cubit.clearSearch();
              },
              controller: _searchController,
              elevation: WidgetStateProperty.all(0),
              backgroundColor: WidgetStateProperty.all(
                Theme.of(
                  context,
                ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
              ),
              shape: WidgetStateProperty.all(
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SquashSwitch(
                value: state.isSemanticSearch,
                width: 44,
                height: 24,
                activeColor: Theme.of(context).colorScheme.primary,
                onChanged: (value) => cubit.setSemanticSearch(enabled: value),
              ),
              const SizedBox(height: 2),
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

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ItemsCubit, ItemsState>(
      builder: (context, state) {
        final cubit = context.read<ItemsCubit>();

        return Scaffold(
          body: Column(
            children: [
              // 搜索栏
              _buildSearchHeader(context, state, cubit),
              // 筛选栏
              FilterBar(
                categories: state.categories,
                selectedCategory: state.selectedCategory,
                selectedStatus: state.selectedStatus,
                sortBy: state.sortBy,
                sortAsc: state.sortAsc,
                hasSearch: state.searchQuery.isNotEmpty,
                itemCount: state.filteredItems.length,
                onCategoryChanged: (value) => cubit.setFilter(
                  category: value,
                  clearCategory: value == null,
                ),
                onStatusChanged: (value) => cubit.setFilter(
                  status: value,
                  clearStatus: value == null,
                ),
                onSortChanged: cubit.setSort,
                onSearchTap: () {}, // 搜索栏已移至上方，点击无动作
              ),
              // 内容
              Expanded(
                child: _buildContent(context, state, cubit),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            heroTag: 'items_fab',
            onPressed: () => unawaited(_addItem(context)),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    ItemsState state,
    ItemsCubit cubit,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    if (state.status == ItemsStatus.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.filteredItems.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => cubit.loadItems(),
        child: ListView(
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.4,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 64,
                      color: colorScheme.outline,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '暂无物品',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '点击 + 添加您的第一件物品',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => cubit.loadItems(),
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 80),
        itemCount: state.filteredItems.length,
        itemBuilder: (context, index) {
          final item = state.filteredItems[index];
          return Dismissible(
            key: Key(item.id.toString()),
            direction: DismissDirection.endToStart,
            background: Container(
              color: colorScheme.error,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 16),
              child: Icon(Icons.delete, color: colorScheme.onError),
            ),
            confirmDismiss: (direction) => _confirmDelete(context, item),
            onDismissed: (direction) {
              if (item.id != null) {
                unawaited(cubit.deleteItem(item.id!));
              }
            },
            child: ItemListTile(
              item: item,
              onTap: () => _showDetail(context, item),
              onLongPress: () => unawaited(_editItem(context, item)),
            ),
          );
        },
      ),
    );
  }
}
