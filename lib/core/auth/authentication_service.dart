import 'package:flutter/foundation.dart';
import 'package:jia/core/auth/token_storage.dart';

/// 认证状态
enum AuthenticationStatus {
  unknown,
  authenticated,
  unauthenticated,
}

/// 认证服务 - 管理登录状态并通知路由
class AuthenticationService extends ChangeNotifier {

  AuthenticationService._() : _tokenStorage = TokenStorage();
  static final AuthenticationService _instance = AuthenticationService._();
  static AuthenticationService get instance => _instance;

  final TokenStorage _tokenStorage;
  AuthenticationStatus _status = AuthenticationStatus.unknown;

  AuthenticationStatus get status => _status;

  /// 初始化 - 检查本地 Token
  Future<void> init() async {
    final hasToken = await _tokenStorage.hasToken();
    _status = hasToken
        ? AuthenticationStatus.authenticated
        : AuthenticationStatus.unauthenticated;
    notifyListeners();
  }

  /// 登录成功
  Future<void> login(String accessToken, String refreshToken) async {
    await _tokenStorage.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    _status = AuthenticationStatus.authenticated;
    notifyListeners();
  }

  /// 登出 / Token 失效
  Future<void> logout() async {
    await _tokenStorage.clearTokens();
    _status = AuthenticationStatus.unauthenticated;
    notifyListeners();
  }

  TokenStorage get tokenStorage => _tokenStorage;
}
