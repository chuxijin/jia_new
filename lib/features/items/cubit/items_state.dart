import 'package:equatable/equatable.dart';

import 'package:jia/features/items/data/models/item.dart';

/// 物品列表状态枚举
enum ItemsStatus {
  /// 初始状态
  initial,

  /// 加载中
  loading,

  /// 加载成功
  success,

  /// 加载失败
  failure,
}

/// 物品列表状态
class ItemsState extends Equatable {
  /// 创建状态实例
  const ItemsState({
    this.status = ItemsStatus.initial,
    this.items = const [],
    this.selectedCategory,
    this.selectedStatus,
    this.searchQuery = '',
    this.sortBy = 'created_at',
    this.sortAsc = true,
    this.isSemanticSearch = false,
    this.isCheckingUpdate = false,
    this.errorMessage,
  });

  /// 状态
  final ItemsStatus status;

  /// 物品列表
  final List<Item> items;

  /// 选中的分类
  final String? selectedCategory;

  /// 选中的状态
  final String? selectedStatus;

  /// 搜索关键词
  final String searchQuery;

  /// 排序字段
  final String sortBy;

  /// 是否升序
  final bool sortAsc;

  /// 是否启用语义搜索
  final bool isSemanticSearch;

  /// 是否正在检查更新
  final bool isCheckingUpdate;

  /// 错误信息
  final String? errorMessage;

  /// 过滤后的物品列表
  List<Item> get filteredItems {
    final filtered = items.where((item) {
      if (selectedCategory != null && item.category != selectedCategory) {
        return false;
      }
      // 状态过滤
      if (selectedStatus != null) {
        if (selectedStatus == 'expiring_soon') {
          if (!item.isExpiringSoon && !item.isExpired) return false;
        } else if (item.status != selectedStatus) {
          return false;
        }
      }
      // 如果启用语义搜索，搜索结果由后端直接返回列表，不需要前端再过滤 searchQuery
      if (!isSemanticSearch && searchQuery.isNotEmpty) {
        final query = searchQuery.toLowerCase();
        final matchName = item.name.toLowerCase().contains(query);
        final matchDesc =
            item.description?.toLowerCase().contains(query) ?? false;
        final matchLocation =
            item.location?.toLowerCase().contains(query) ?? false;
        final matchCategory =
            item.category?.toLowerCase().contains(query) ?? false;
        if (!matchName && !matchDesc && !matchLocation && !matchCategory) {
          return false;
        }
      }
      return true;
    }).toList()
      ..sort((a, b) {
      int result;
      switch (sortBy) {
        case 'category':
          result = (a.category ?? '').compareTo(b.category ?? '');
        case 'status':
          const order = {'缺失': 0, '待补货': 1, '不足': 2, '充足': 3};
          final scoreA = order[a.status] ?? 4;
          final scoreB = order[b.status] ?? 4;
          result = scoreA.compareTo(scoreB);
        case 'quantity':
          result = a.quantity.compareTo(b.quantity);
        case 'name':
          result = a.name.compareTo(b.name);
        default:
          result = a.createdAt.compareTo(b.createdAt);
      }
      return sortAsc ? result : -result;
    });

    return filtered;
  }

  /// 所有分类
  List<String> get categories {
    return items
        .where((item) => item.category != null)
        .map((item) => item.category!)
        .toSet()
        .toList();
  }

  /// 复制并修改
  ItemsState copyWith({
    ItemsStatus? status,
    List<Item>? items,
    String? selectedCategory,
    String? selectedStatus,
    String? searchQuery,
    String? sortBy,
    bool? sortAsc,
    bool? isSemanticSearch,
    bool? isCheckingUpdate,
    String? errorMessage,
    bool clearCategory = false,
    bool clearStatus = false,
  }) {
    return ItemsState(
      status: status ?? this.status,
      items: items ?? this.items,
      selectedCategory: clearCategory
          ? null
          : (selectedCategory ?? this.selectedCategory),
      selectedStatus: clearStatus
          ? null
          : (selectedStatus ?? this.selectedStatus),
      searchQuery: searchQuery ?? this.searchQuery,
      sortBy: sortBy ?? this.sortBy,
      sortAsc: sortAsc ?? this.sortAsc,
      isSemanticSearch: isSemanticSearch ?? this.isSemanticSearch,
      isCheckingUpdate: isCheckingUpdate ?? this.isCheckingUpdate,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    items,
    selectedCategory,
    selectedStatus,
    searchQuery,
    sortBy,
    sortAsc,
    isSemanticSearch,
    isCheckingUpdate,
    errorMessage,
  ];
}
