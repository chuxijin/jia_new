import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jia/features/items/cubit/items_state.dart';
import 'package:jia/features/items/data/models/item.dart';
import 'package:jia/features/items/data/repositories/api_items_repository.dart';
import 'package:jia/features/items/data/repositories/i_items_repository.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

/// 物品列表 Cubit
class ItemsCubit extends Cubit<ItemsState> {
  /// 创建 Cubit 实例
  ItemsCubit({
    IItemsRepository? repository,
    ShorebirdUpdater? updater,
  }) : _repository = repository ?? ApiItemsRepository(),
       _updater = updater ?? ShorebirdUpdater(),
       super(const ItemsState());

  final IItemsRepository _repository;
  final ShorebirdUpdater _updater;

  /// 加载物品列表
  Future<void> loadItems() async {
    if (isClosed) return;
    emit(state.copyWith(status: ItemsStatus.loading));
    try {
      log(
        '[ItemsCubit] 开始加载物品 '
        '(semantic: ${state.isSemanticSearch}, query: ${state.searchQuery})...',
      );
      List<Item> items;
      if (state.isSemanticSearch && state.searchQuery.isNotEmpty) {
        items = await _repository.search(
          name: state.searchQuery,
          semantic: true,
          limit: 50,
        );
      } else {
        items = await _repository.getAll();
      }

      log('[ItemsCubit] 加载完成，数量: ${items.length}');
      if (isClosed) return;
      emit(state.copyWith(status: ItemsStatus.success, items: items));
    } on Exception catch (e, stack) {
      log('[ItemsCubit] 加载失败: $e');
      log('[ItemsCubit] Stack: $stack');
      if (isClosed) return;
      emit(
        state.copyWith(
          status: ItemsStatus.failure,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  /// 检查更新
  Future<void> checkForUpdate() async {
    if (!_updater.isAvailable) return;
    if (isClosed) return;

    emit(state.copyWith(isCheckingUpdate: true));

    try {
      final status = await _updater.checkForUpdate();

      if (status == UpdateStatus.outdated) {
        await _updater.update();
      }
    } on Exception catch (_) {
      // Update check failed silently
    }

    if (isClosed) return;
    emit(state.copyWith(isCheckingUpdate: false));
  }

  /// 设置筛选条件
  void setFilter({
    String? category,
    String? status,
    bool clearCategory = false,
    bool clearStatus = false,
  }) {
    emit(
      state.copyWith(
        selectedCategory: category,
        selectedStatus: status,
        clearCategory: clearCategory,
        clearStatus: clearStatus,
      ),
    );
  }

  /// 设置搜索关键词
  void setSearch(String query) {
    if (state.searchQuery == query) return;
    emit(state.copyWith(searchQuery: query));
    unawaited(loadItems());
  }

  /// 设置是否启用语义搜索
  void setSemanticSearch({required bool enabled}) {
    if (state.isSemanticSearch == enabled) return;
    emit(state.copyWith(isSemanticSearch: enabled));
    unawaited(loadItems());
  }

  /// 清除搜索
  void clearSearch() {
    if (state.searchQuery.isEmpty) return;
    emit(state.copyWith(searchQuery: ''));
    unawaited(loadItems());
  }

  /// 设置排序
  void setSort(String sortBy) {
    if (state.sortBy == sortBy) {
      emit(state.copyWith(sortAsc: !state.sortAsc));
    } else {
      emit(state.copyWith(sortBy: sortBy, sortAsc: true));
    }
  }

  /// 删除物品
  Future<void> deleteItem(int id) async {
    try {
      await _repository.delete(id);
      await loadItems();
    } on Exception catch (e) {
      emit(state.copyWith(errorMessage: '删除失败: $e'));
    }
  }
}
