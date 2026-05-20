import 'package:flutter/foundation.dart';
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/core/api/api_response.dart';
import 'package:jia/features/exercise/data/models/exercise.dart';

class ExerciseRepository {
  ExerciseRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// 获取动作列表
  Future<List<Exercise>> getExercises({
    String? name,
    bool semantic = false,
    int limit = 20,
    int page = 1,
    int size = 20,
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
        ApiEndpoints.exercises,
        queryParameters: queryParams,
      );

      final data = response.data;
      if (data != null && data['code'] == 200 && data['data'] != null) {
        List<dynamic> itemsJson;
        final rawData = data['data'];
        if (semantic) {
          // 语义搜索直接返回列表
          itemsJson = rawData as List<dynamic>;
        } else {
          // 普通搜索可能返回分页对象或列表
          if (rawData is Map<String, dynamic> && rawData['items'] != null) {
            itemsJson = rawData['items'] as List<dynamic>;
          } else if (rawData is List<dynamic>) {
            itemsJson = rawData;
          } else {
            itemsJson = [];
          }
        }

        return itemsJson
            .map((json) => Exercise.fromJson(json as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching exercises: $e');
      throw Exception('获取动作列表失败: $e');
    }
  }

  /// 获取动作详情
  Future<Exercise> getExerciseDetail(int id) async {
    try {
      final response = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.exerciseDetail(id),
      );

      if (response.data == null) {
        throw Exception('获取动作详情失败: 响应数据为空');
      }

      final apiResponse = ApiResponse.fromJson(
        response.data!,
        (data) => Exercise.fromJson(data as Map<String, dynamic>),
      );

      if (apiResponse.isSuccess && apiResponse.data != null) {
        return apiResponse.data!;
      }
      throw Exception(apiResponse.message);
    } catch (e) {
      throw Exception('获取动作详情失败: $e');
    }
  }

  /// 语义搜索动作
  Future<List<Exercise>> searchExercisesSemantic(
    String query, {
    int limit = 20,
  }) async {
    return getExercises(name: query, semantic: true, limit: limit);
  }
}
