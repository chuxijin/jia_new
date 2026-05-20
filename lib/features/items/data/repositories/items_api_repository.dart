import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/core/api/api_response.dart';
import 'package:jia/features/items/data/models/item.dart';
import 'package:jia/features/items/data/repositories/i_items_repository.dart';

/// 物品 API Repository - 对接后端 API
class ItemsApiRepository implements IItemsRepository {
  ItemsApiRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// 获取所有物品（分页版本，API 专用）
  Future<PaginatedResponse<Item>> getPaginated({
    int page = 1,
    int size = 50,
    String? category,
    String? status,
    String? search,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'size': size,
      };
      if (category != null) queryParams['category'] = category;
      if (status != null) queryParams['status'] = status;
      if (search != null) queryParams['name'] = search;

      final response = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.items,
        queryParameters: queryParams,
      );

      final apiResponse = ApiResponse.fromJson(
        response.data!,
        (data) => PaginatedResponse<Item>.fromJson(
          data as Map<String, dynamic>,
          Item.fromMap,
        ),
      );

      if (apiResponse.isSuccess && apiResponse.data != null) {
        return apiResponse.data!;
      }

      return const PaginatedResponse(
        items: [],
        total: 0,
        page: 1,
        size: 50,
        pages: 0,
      );
    } catch (e) {
      throw Exception('获取物品列表失败: $e');
    }
  }

  @override
  Future<List<Item>> getAll() async {
    final response = await getPaginated(size: 1000);
    return response.items;
  }

  @override
  Future<List<Item>> getByStatus(String status) async {
    final response = await getPaginated(status: status, size: 1000);
    return response.items;
  }

  @override
  Future<List<Item>> getByCategory(String category) async {
    final response = await getPaginated(category: category, size: 1000);
    return response.items;
  }

  @override
  Future<int> insert(Item item) async {
    try {
      final response = await _apiClient.post<Map<String, dynamic>>(
        ApiEndpoints.items,
        data: item.toMap()..remove('id'),
      );

      final apiResponse = ApiResponse.fromJson(
        response.data!,
        (data) => Item.fromMap(data as Map<String, dynamic>),
      );

      // 返回新创建的物品 ID
      return apiResponse.data?.id ?? 0;
    } catch (e) {
      throw Exception('创建物品失败: $e');
    }
  }

  @override
  Future<int> update(Item item) async {
    if (item.id == null) throw Exception('物品 ID 不能为空');

    try {
      final response = await _apiClient.put<Map<String, dynamic>>(
        ApiEndpoints.item(item.id!),
        data: item.toMap(),
      );

      final apiResponse = ApiResponse<void>.fromJson(
        response.data!,
        null,
      );

      // 返回影响的行数
      return apiResponse.isSuccess ? 1 : 0;
    } catch (e) {
      throw Exception('更新物品失败: $e');
    }
  }

  @override
  Future<int> delete(int id) async {
    try {
      final response = await _apiClient.delete<Map<String, dynamic>>(
        ApiEndpoints.items,
        queryParameters: {'pks': id},
      );

      final apiResponse = ApiResponse.fromJson(
        response.data!,
        (data) => data as int?,
      );

      return apiResponse.data ?? (apiResponse.isSuccess ? 1 : 0);
    } catch (e) {
      throw Exception('删除物品失败: $e');
    }
  }

  @override
  Future<List<String>> getAllCategories() async {
    try {
      final response = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.categoryTree,
      );

      final apiResponse = ApiResponse.fromJson(
        response.data!,
        (data) => (data as List<dynamic>)
            .map((e) => (e as Map<String, dynamic>)['name'] as String)
            .toList(),
      );

      return apiResponse.data ?? [];
    } catch (e) {
      throw Exception('获取分类列表失败: $e');
    }
  }

  @override
  Future<int> clearAll() async {
    // API 通常不支持清空所有，返回 0
    // 如需实现，可调用批量删除接口
    throw UnimplementedError('API 不支持清空所有物品');
  }

  // ==================== API 专用方法 ====================

  /// 获取单个物品
  Future<Item?> getById(int id) async {
    try {
      final response = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.item(id),
      );

      final apiResponse = ApiResponse.fromJson(
        response.data!,
        (data) => Item.fromMap(data as Map<String, dynamic>),
      );

      return apiResponse.data;
    } catch (e) {
      throw Exception('获取物品详情失败: $e');
    }
  }

  /// 批量删除物品
  Future<bool> batchDelete(List<int> ids) async {
    if (ids.isEmpty) return true;

    try {
      final response = await _apiClient.delete<Map<String, dynamic>>(
        ApiEndpoints.items,
        queryParameters: {'pks': ids},
      );

      final apiResponse = ApiResponse.fromJson(
        response.data!,
        (data) => data as int?,
      );

      return apiResponse.isSuccess;
    } catch (e) {
      throw Exception('批量删除物品失败: $e');
    }
  }

  @override
  Future<List<Item>> search({
    String? name,
    bool semantic = false,
    int limit = 20,
  }) async {
    final response = await getPaginated(
      search: name,
      size: limit,
    );
    return response.items;
  }
}
