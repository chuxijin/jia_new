import 'dart:io';

import 'package:dio/dio.dart';

import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/core/api/api_response.dart';
import 'package:jia/core/auth/authentication_service.dart';
import 'package:jia/core/services/push_service.dart';

/// 认证 Repository
class AuthRepository {
  AuthRepository({
    ApiClient? apiClient,
    AuthenticationService? authService,
  }) : _apiClient = apiClient ?? ApiClient(),
       _authService = authService ?? AuthenticationService.instance;
  final ApiClient _apiClient;
  final AuthenticationService _authService;

  /// 获取验证码
  Future<CaptchaResult?> getCaptcha() async {
    try {
      final response = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.captcha,
      );

      final data = response.data!;
      if (data['code'] == 200 && data['data'] != null) {
        return CaptchaResult.fromJson(data['data'] as Map<String, dynamic>);
      }
      return null;
    } on Exception catch (_) {
      return null;
    }
  }

  /// 登录
  Future<ApiResponse<LoginResult>> login({
    required String username,
    required String password,
    String? uuid,
    String? captcha,
  }) async {
    try {
      final response = await _apiClient.post<Map<String, dynamic>>(
        ApiEndpoints.login,
        data: {
          'username': username,
          'password': password,
          'uuid': ?uuid,
          'captcha': ?captcha,
        },
      );

      final apiResponse = ApiResponse.fromJson(
        response.data!,
        (data) => LoginResult.fromJson(data as Map<String, dynamic>),
      );

      // 保存 Token
      if (apiResponse.isSuccess && apiResponse.data != null) {
        // 从响应头中获取 Refresh Token (HttpOnly Cookie)
        String? refreshToken;
        final setCookie = response.headers['set-cookie'];
        if (setCookie != null && setCookie.isNotEmpty) {
          for (final cookie in setCookie) {
            if (cookie.contains('fba_refresh_token=')) {
              final parts = cookie.split(';');
              for (final part in parts) {
                if (part.trim().startsWith('fba_refresh_token=')) {
                  refreshToken = part.trim().substring(
                    'fba_refresh_token='.length,
                  );
                  break;
                }
              }
            }
            if (refreshToken != null) break;
          }
        }

        // 如果没有找到 Cookie 中的 refresh_token，尝试使用 access_token
        final finalRefreshToken = refreshToken ?? apiResponse.data!.accessToken;

        await _authService.login(
          apiResponse.data!.accessToken,
          finalRefreshToken,
        );

        // 注册设备以接收推送通知
        if (Platform.isAndroid || Platform.isIOS) {
          await PushService.instance.registerDeviceToServer();
        }
      }

      return apiResponse;
    } on DioException catch (e) {
      // 处理 HTTP 错误响应
      final responseData = e.response?.data;
      if (responseData is Map<String, dynamic>) {
        final msg = responseData['msg'] as String? ?? '请求失败';
        return ApiResponse(code: e.response?.statusCode ?? -1, message: msg);
      }
      return const ApiResponse(code: -1, message: '网络请求失败');
    } on Exception catch (e) {
      return ApiResponse(code: -1, message: '登录失败: $e');
    }
  }

  /// 登出
  Future<void> logout() async {
    try {
      // 注销设备
      if (Platform.isAndroid || Platform.isIOS) {
        await PushService.instance.unregisterDeviceFromServer();
      }
      await _apiClient.post<Map<String, dynamic>>(ApiEndpoints.logout);
    } finally {
      await _authService.logout();
    }
  }

  /// 是否已登录
  Future<bool> isLoggedIn() async {
    return _authService.tokenStorage.hasToken();
  }

  /// 获取当前 Token
  Future<String?> getAccessToken() async {
    return _apiClient.tokenStorage.getAccessToken();
  }

  /// 获取当前用户信息
  Future<UserInfo?> getCurrentUser() async {
    try {
      final response = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.currentUser,
      );
      final data = response.data!;
      if (data['code'] == 200 && data['data'] != null) {
        return UserInfo.fromJson(data['data'] as Map<String, dynamic>);
      }
      return null;
    } on Exception catch (_) {
      return null;
    }
  }

  /// 更新当前用户昵称
  Future<ApiResponse<void>> updateNickname(String nickname) async {
    try {
      final response = await _apiClient.put<Map<String, dynamic>>(
        ApiEndpoints.updateNickname,
        data: {'nickname': nickname},
      );
      return ApiResponse.fromJson(
        response.data!,
        (data) {},
      );
    } on Exception catch (e) {
      return ApiResponse(code: -1, message: '更新昵称失败: $e');
    }
  }

  /// 获取物品统计信息
  Future<Map<String, int>?> getItemStats() async {
    try {
      final response = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.jiaItemStats,
      );
      final data = response.data!;
      if (data['code'] == 200 && data['data'] != null) {
        return Map<String, int>.from(data['data'] as Map<String, dynamic>);
      }
      return null;
    } on Exception catch (_) {
      return null;
    }
  }
}

/// 验证码结果
class CaptchaResult {
  // base64

  const CaptchaResult({
    required this.isEnabled,
    required this.expireSeconds,
    required this.uuid,
    required this.image,
  });

  factory CaptchaResult.fromJson(Map<String, dynamic> json) {
    return CaptchaResult(
      isEnabled: json['is_enabled'] as bool? ?? false,
      expireSeconds: json['expire_seconds'] as int? ?? 60,
      uuid: json['uuid'] as String? ?? '',
      image: json['image'] as String? ?? '',
    );
  }
  final bool isEnabled;
  final int expireSeconds;
  final String uuid;
  final String image;
}

/// 登录结果
class LoginResult {
  const LoginResult({
    required this.accessToken,
    this.accessTokenExpireTime,
    this.sessionUuid,
    this.user,
  });

  factory LoginResult.fromJson(Map<String, dynamic> json) {
    return LoginResult(
      accessToken: json['access_token'] as String? ?? '',
      accessTokenExpireTime: json['access_token_expire_time'] as String?,
      sessionUuid: json['session_uuid'] as String?,
      user: json['user'] != null
          ? UserInfo.fromJson(json['user'] as Map<String, dynamic>)
          : null,
    );
  }
  final String accessToken;
  final String? accessTokenExpireTime;
  final String? sessionUuid;
  final UserInfo? user;
}

/// 用户信息
class UserInfo {
  const UserInfo({
    required this.id,
    required this.uuid,
    required this.username,
    required this.nickname,
    this.email,
    this.phone,
    this.avatar,
    this.isSuperuser = false,
    this.isStaff = false,
  });

  factory UserInfo.fromJson(Map<String, dynamic> json) {
    return UserInfo(
      id: json['id'] as int? ?? 0,
      uuid: json['uuid'] as String? ?? '',
      username: json['username'] as String? ?? '',
      nickname: json['nickname'] as String? ?? '',
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      avatar: json['avatar'] as String?,
      isSuperuser: json['is_superuser'] as bool? ?? false,
      isStaff: json['is_staff'] as bool? ?? false,
    );
  }
  final int id;
  final String uuid;
  final String username;
  final String nickname;
  final String? email;
  final String? phone;
  final String? avatar;
  final bool isSuperuser;
  final bool isStaff;
}
