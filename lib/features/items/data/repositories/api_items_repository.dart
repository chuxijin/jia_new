import 'dart:developer';

import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/features/items/data/models/item.dart';
import 'package:jia/features/items/data/repositories/i_items_repository.dart';

/// 物品 API 数据仓库
class ApiItemsRepository implements IItemsRepository {
  /// 创建仓库实例
  ApiItemsRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  @override
  Future<List<Item>> getAll() async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.jiaItems,
      queryParameters: {'page': 1, 'size': 100},
    );

    final data = response.data!;
    log('[ApiItemsRepository] response code: ${data['code']}');

    if (data['code'] == 200 && data['data'] != null) {
      final pageData = data['data'] as Map<String, dynamic>;
      final items = pageData['items'] as List<dynamic>;
      log('[ApiItemsRepository] items count from API: ${items.length}');

      final result = <Item>[];
      for (final json in items) {
        try {
          final item = Item.fromJson(json as Map<String, dynamic>);
          result.add(item);
          log('[ApiItemsRepository] 解析成功: ${item.name}');
        } on Exception catch (e) {
          log('[ApiItemsRepository] 解析失败: $e, json: $json');
        }
      }
      return result;
    }
    return [];
  }

  @override
  Future<List<Item>> getByStatus(String status) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.jiaItems,
      queryParameters: {'status': status, 'page': 1, 'size': 100},
    );

    final data = response.data!;
    if (data['code'] == 200 && data['data'] != null) {
      final pageData = data['data'] as Map<String, dynamic>;
      final items = pageData['items'] as List<dynamic>;
      return items
          .map((json) => Item.fromJson(json as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<List<Item>> getByCategory(String category) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.jiaItems,
      queryParameters: {'category': category, 'page': 1, 'size': 100},
    );

    final data = response.data!;
    if (data['code'] == 200 && data['data'] != null) {
      final pageData = data['data'] as Map<String, dynamic>;
      final items = pageData['items'] as List<dynamic>;
      return items
          .map((json) => Item.fromJson(json as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<int> insert(Item item) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.jiaItems,
      data: item.toJson(),
    );

    final data = response.data!;
    if (data['code'] == 200 && data['data'] != null) {
      final newItem = data['data'] as Map<String, dynamic>;
      return newItem['id'] as int;
    }
    throw Exception(data['msg'] ?? '创建失败');
  }

  @override
  Future<int> update(Item item) async {
    if (item.id == null) throw Exception('物品 ID 不能为空');

    final response = await _apiClient.put<Map<String, dynamic>>(
      ApiEndpoints.jiaItem(item.id!),
      data: item.toJson(),
    );

    final data = response.data!;
    if (data['code'] == 200) {
      return 1;
    }
    throw Exception(data['msg'] ?? '更新失败');
  }

  @override
  Future<int> delete(int id) async {
    final response = await _apiClient.delete<Map<String, dynamic>>(
      ApiEndpoints.jiaItems,
      queryParameters: {'pks': id},
    );

    final data = response.data!;
    if (data['code'] == 200) {
      return data['data'] as int? ?? 1;
    }
    throw Exception(data['msg'] ?? '删除失败');
  }

  /// 批量删除物品
  Future<int> batchDelete(List<int> ids) async {
    if (ids.isEmpty) return 0;

    final response = await _apiClient.delete<Map<String, dynamic>>(
      ApiEndpoints.jiaItems,
      queryParameters: {'pks': ids},
    );

    final data = response.data!;
    if (data['code'] == 200) {
      return data['data'] as int? ?? ids.length;
    }
    throw Exception(data['msg'] ?? '批量删除失败');
  }

  @override
  Future<List<String>> getAllCategories() async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.jiaItemCategories,
    );

    final data = response.data!;
    if (data['code'] == 200 && data['data'] != null) {
      final categories = data['data'] as List<dynamic>;
      return categories.map((c) => c as String).toList();
    }
    return [];
  }

  @override
  Future<List<Item>> search({
    String? name,
    bool semantic = false,
    int limit = 20,
  }) async {
    final queryParams = <String, dynamic>{
      'name': name,
      'semantic': semantic,
      'limit': limit,
    };

    // 如果不是语义搜索，默认加上分页参数
    if (!semantic) {
      queryParams['page'] = 1;
      queryParams['size'] = limit;
    }

    final response = await _apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.jiaItems,
      queryParameters: queryParams,
    );

    final data = response.data!;
    if (data['code'] == 200 && data['data'] != null) {
      List<dynamic> itemsJson;
      if (semantic) {
        // 语义搜索直接返回列表
        itemsJson = data['data'] as List<dynamic>;
      } else {
        // 普通搜索返回分页对象
        final pageData = data['data'] as Map<String, dynamic>;
        itemsJson = pageData['items'] as List<dynamic>;
      }

      return itemsJson
          .map((json) => Item.fromJson(json as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<int> clearAll() async {
    // API 不支持批量删除所有，需要逐个删除或后端添加接口
    throw UnimplementedError('API 暂不支持清空所有物品');
  }

  /// 获取物品状态统计
  Future<Map<String, int>> getStatusStats() async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.jiaItemStats,
    );

    final data = response.data!;
    if (data['code'] == 200 && data['data'] != null) {
      final stats = data['data'] as Map<String, dynamic>;
      return stats.map((key, value) => MapEntry(key, value as int));
    }
    return {};
  }
}
