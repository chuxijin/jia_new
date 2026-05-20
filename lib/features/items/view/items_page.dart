import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:jia/app/router/app_router.dart';
import 'package:jia/core/widgets/user_avatar_button.dart';
import 'package:jia/features/items/cubit/items_cubit.dart';
import 'package:jia/features/items/cubit/items_state.dart';
import 'package:jia/features/items/data/models/item.dart';
import 'package:jia/features/items/widgets/filter_bar.dart';
import 'package:jia/features/items/widgets/item_list_tile.dart';

/// 物品列表页面
class ItemsPage extends StatefulWidget {
  /// 创建页面
  const ItemsPage({super.key});

  @override
  State<ItemsPage> createState() => _ItemsPageState();
}

class _ItemsPageState extends State<ItemsPage> {
  late final ItemsCubit _cubit;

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
    return BlocProvider.value(
      value: _cubit,
      child: const ItemsView(),
    );
  }
}

/// 物品列表视图
class ItemsView extends StatelessWidget {
  /// 创建视图
  const ItemsView({super.key});

  void _showSearch(BuildContext context) {
    final cubit = context.read<ItemsCubit>();
    var query = cubit.state.searchQuery;
    unawaited(
      showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('搜索物品'),
            content: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                hintText: '输入名称、描述、位置...',
                prefixIcon: Icon(Icons.search),
              ),
              controller: TextEditingController(text: query),
              onChanged: (value) => query = value,
              onSubmitted: (value) {
                cubit.setSearch(value);
                Navigator.pop(dialogContext);
              },
            ),
            actions: [
              TextButton(
                onPressed: () {
                  cubit.clearSearch();
                  Navigator.pop(dialogContext);
                },
                child: const Text('清除'),
              ),
              FilledButton(
                onPressed: () {
                  cubit.setSearch(query);
                  Navigator.pop(dialogContext);
                },
                child: const Text('搜索'),
              ),
            ],
          );
        },
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return BlocBuilder<ItemsCubit, ItemsState>(
      builder: (context, state) {
        final cubit = context.read<ItemsCubit>();

        return Scaffold(
          appBar: AppBar(
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('生活'),
                if (state.isCheckingUpdate)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
              ],
            ),
            actions: const [
              UserAvatarButton(),
              SizedBox(width: 8),
            ],
          ),
          body: Column(
            children: [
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
                onSearchTap: () => _showSearch(context),
              ),
              Expanded(
                child: _buildContent(context, state, cubit),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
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
              height: MediaQuery.of(context).size.height * 0.6,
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
