import 'package:flutter/foundation.dart';
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/core/api/api_response.dart';
import 'package:jia/features/food/data/models/food.dart';

class FoodRepository {
  FoodRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();
  final ApiClient _apiClient;

  /// 获取食物列表
  Future<List<Food>> getFoods({
    int page = 1,
    int size = 20,
    String? name,
    bool semantic = false,
    int limit = 20,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'name': name,
        'semantic': semantic,
        'limit': limit,
      };

      if (!semantic) {
        queryParams['page'] = page;
        queryParams['size'] = size;
      }

      final response = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.food,
        queryParameters: queryParams,
      );

      final data = response.data!;
      if (data['code'] == 200 && data['data'] != null) {
        if (semantic) {
          // 语义搜索直接返回列表
          final items = data['data'] as List<dynamic>;
          return items
              .map((json) => Food.fromJson(json as Map<String, dynamic>))
              .toList();
        } else {
          // 普通搜索返回分页对象
          final apiResponse = ApiResponse.fromJson(
            response.data!,
            (data) => PaginatedResponse<Food>.fromJson(
              data as Map<String, dynamic>,
              Food.fromJson,
            ),
          );
          return apiResponse.data?.items ?? [];
        }
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching foods: $e');
      throw Exception('获取食物列表失败: $e');
    }
  }

  /// 创建食物
  Future<void> createFood(Map<String, dynamic> foodData) async {
    try {
      await _apiClient.post<Map<String, dynamic>>(
        ApiEndpoints.food,
        data: foodData,
      );
    } catch (e) {
      throw Exception('创建食物失败: $e');
    }
  }

  /// 更新食物
  Future<void> updateFood(int id, Map<String, dynamic> foodData) async {
    try {
      await _apiClient.put<Map<String, dynamic>>(
        ApiEndpoints.foodDetail(id),
        data: foodData,
      );
    } catch (e) {
      throw Exception('更新食物失败: $e');
    }
  }

  /// 获取食物详情
  Future<Food> getFoodDetail(int id) async {
    try {
      final response = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.foodDetail(id),
      );
      final apiResponse = ApiResponse.fromJson(
        response.data!,
        (data) => Food.fromJson(data as Map<String, dynamic>),
      );

      if (apiResponse.isSuccess && apiResponse.data != null) {
        return apiResponse.data!;
      }
      throw Exception(apiResponse.message);
    } catch (e) {
      throw Exception('获取食物详情失败: $e');
    }
  }
}
