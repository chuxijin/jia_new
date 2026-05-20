import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/core/api/api_response.dart';
import 'package:jia/features/dashboard/data/models/system_overview.dart';

/// 系统概览 Repository
class DashboardRepository {
  DashboardRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// 获取系统概览
  Future<SystemOverview> getSystemOverview() async {
    try {
      final response = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.systemOverview,
      );

      final apiResponse = ApiResponse.fromJson(
        response.data!,
        (data) => SystemOverview.fromJson(data as Map<String, dynamic>),
      );

      if (apiResponse.isSuccess && apiResponse.data != null) {
        return apiResponse.data!;
      }

      throw Exception(apiResponse.message);
    } catch (e) {
      throw Exception('获取系统概览失败: $e');
    }
  }
}
