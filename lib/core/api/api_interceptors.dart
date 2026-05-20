import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/core/auth/authentication_service.dart';

/// 认证拦截器 - 自动添加 Token
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required Dio dio,
    AuthenticationService? authService,
  }) : _dio = dio,
       _authService = authService ?? AuthenticationService.instance;

  final AuthenticationService _authService;
  final Dio _dio;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // 登录接口不需要 Token
    if (options.path.contains('/auth/login')) {
      return handler.next(options);
    }

    final token = await _authService.tokenStorage.getAccessToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    return handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    // 401 未授权 - 尝试刷新 Token
    if (err.response?.statusCode == 401) {
      // 如果也是刷新请求失败，直接返回错误，避免死循环
      if (err.requestOptions.path.contains('auth/refresh')) {
        // 关键：刷新 Token 失败，强制登出
        await _authService.logout();
        return handler.next(err);
      }

      final refreshed = await _refreshToken();
      if (refreshed) {
        // 重试原请求
        final retryResponse = await _retry(err.requestOptions);
        return handler.resolve(retryResponse);
      } else {
        // 刷新失败，强制登出
        await _authService.logout();
      }
    }
    return handler.next(err);
  }

  /// 刷新 Token
  Future<bool> _refreshToken() async {
    try {
      final refreshToken = await _authService.tokenStorage.getRefreshToken();
      if (refreshToken == null) return false;

      // 后端期望从 Cookie 中读取 refresh_token
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.refreshToken,
        options: Options(
          headers: {'Cookie': 'fba_refresh_token=$refreshToken'},
        ),
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data!;
        final tokenData = data['data'] as Map<String, dynamic>;
        final newAccessToken = tokenData['access_token'] as String;

        // 新的 refresh_token 在 Set-Cookie 头中返回
        String? newRefreshToken;
        final setCookie = response.headers['set-cookie'];
        if (setCookie != null && setCookie.isNotEmpty) {
          for (final cookie in setCookie) {
            if (cookie.contains('fba_refresh_token=')) {
              final parts = cookie.split(';');
              for (final part in parts) {
                if (part.trim().startsWith('fba_refresh_token=')) {
                  newRefreshToken = part.trim().substring(
                    'fba_refresh_token='.length,
                  );
                  break;
                }
              }
            }
            if (newRefreshToken != null) break;
          }
        }

        await _authService.login(
          newAccessToken,
          newRefreshToken ?? refreshToken,
        );
        return true;
      }
    } on Exception catch (e) {
      debugPrint('Token refresh failed: $e');
      await _authService.logout();
    }
    return false;
  }

  /// 重试请求
  Future<Response<dynamic>> _retry(RequestOptions requestOptions) async {
    final token = await _authService.tokenStorage.getAccessToken();
    final options = Options(
      method: requestOptions.method,
      headers: {
        ...requestOptions.headers,
        'Authorization': 'Bearer $token',
      },
    );

    return _dio.request(
      requestOptions.path,
      data: requestOptions.data,
      queryParameters: requestOptions.queryParameters,
      options: options,
    );
  }
}

/// 日志拦截器 - 开发调试用
class AppLogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('┌── Request ──────────────────────────────────────');
    debugPrint('│ ${options.method} ${options.uri}');
    if (options.data != null) {
      debugPrint('│ Body: ${options.data}');
    }
    debugPrint('└─────────────────────────────────────────────────');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    debugPrint('┌── Response ─────────────────────────────────────');
    debugPrint('│ ${response.statusCode} ${response.requestOptions.uri}');
    debugPrint('│ Data: ${response.data}');
    debugPrint('└─────────────────────────────────────────────────');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint('┌── Error ────────────────────────────────────────');
    debugPrint('│ ${err.response?.statusCode} ${err.requestOptions.uri}');
    debugPrint('│ Message: ${err.message}');
    debugPrint('└─────────────────────────────────────────────────');
    handler.next(err);
  }
}
