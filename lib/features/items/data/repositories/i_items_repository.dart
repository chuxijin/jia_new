import 'package:jia/features/items/data/models/item.dart';

/// 物品 Repository 抽象接口
/// Cubit 依赖此接口，可灵活切换本地/API 实现
abstract class IItemsRepository {
  /// 获取所有物品
  Future<List<Item>> getAll();

  /// 根据状态获取物品
  Future<List<Item>> getByStatus(String status);

  /// 根据分类获取物品
  Future<List<Item>> getByCategory(String category);

  /// 插入物品
  Future<int> insert(Item item);

  /// 更新物品
  Future<int> update(Item item);

  /// 删除物品
  Future<int> delete(int id);

  /// 获取所有分类
  Future<List<String>> getAllCategories();

  /// 搜索物品
  Future<List<Item>> search({
    String? name,
    bool semantic = false,
    int limit = 20,
  });

  /// 清空所有物品
  Future<int> clearAll();
}
