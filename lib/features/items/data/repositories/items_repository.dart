import 'package:jia/core/database/database_helper.dart';
import 'package:jia/features/items/data/models/item.dart';
import 'package:jia/features/items/data/repositories/i_items_repository.dart';

/// 物品本地数据仓库（SQLite）
class ItemsRepository implements IItemsRepository {
  /// 创建仓库实例
  ItemsRepository({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  @override
  Future<List<Item>> getAll() async {
    return _databaseHelper.getAllItems();
  }

  @override
  Future<List<Item>> getByStatus(String status) async {
    return _databaseHelper.getItemsByStatus(status);
  }

  @override
  Future<List<Item>> getByCategory(String category) async {
    return _databaseHelper.getItemsByCategory(category);
  }

  @override
  Future<int> insert(Item item) async {
    return _databaseHelper.insertItem(item);
  }

  @override
  Future<int> update(Item item) async {
    return _databaseHelper.updateItem(item);
  }

  @override
  Future<int> delete(int id) async {
    return _databaseHelper.deleteItem(id);
  }

  @override
  Future<List<Item>> search({
    String? name,
    bool semantic = false,
    int limit = 20,
  }) async {
    if (name == null || name.isEmpty) {
      return getAll(); // 或者返回空列表，视需求而定
    }
    // 简单的 SQLite LIKE 搜索，忽略 semantic 和 limit (或在内存中处理)
    // 这里直接调用 helper 的 search
    return _databaseHelper.searchItems(name);
  }

  @override
  Future<List<String>> getAllCategories() async {
    return _databaseHelper.getAllCategories();
  }

  @override
  Future<int> clearAll() async {
    return _databaseHelper.clearAllItems();
  }
}
