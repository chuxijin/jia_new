import 'package:bloc/bloc.dart';

import 'package:jia/core/auth/auth_repository.dart';
import 'package:jia/core/auth/authentication_service.dart';
import 'package:jia/features/auth/cubit/auth_state.dart';

/// 认证 Cubit
class AuthCubit extends Cubit<AuthState> {
  AuthCubit({AuthRepository? authRepository})
    : _authRepository = authRepository ?? AuthRepository(),
      super(const AuthState()) {
    // 监听全局认证状态变化（例如被拦截器强制登出）
    AuthenticationService.instance.addListener(_onAuthServiceChanged);
  }
  final AuthRepository _authRepository;

  @override
  Future<void> close() {
    AuthenticationService.instance.removeListener(_onAuthServiceChanged);
    return super.close();
  }

  void _onAuthServiceChanged() {
    final status = AuthenticationService.instance.status;
    if (status == AuthenticationStatus.unauthenticated &&
        state.status != AuthStatus.unauthenticated) {
      emit(state.copyWith(status: AuthStatus.unauthenticated));
    }
  }

  /// 检查登录状态
  Future<void> checkAuthStatus() async {
    // 确保 Service 初始化
    await AuthenticationService.instance.init();

    final isLoggedIn = await _authRepository.isLoggedIn();
    if (isLoggedIn) {
      // 已登录，获取用户信息
      final user = await _authRepository.getCurrentUser();
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
        ),
      );
    } else {
      emit(state.copyWith(status: AuthStatus.unauthenticated));
    }
  }

  /// 获取验证码
  Future<CaptchaResult?> getCaptcha() async {
    return _authRepository.getCaptcha();
  }

  /// 登录
  Future<void> login({
    required String username,
    required String password,
    String? uuid,
    String? captcha,
  }) async {
    try {
      final response = await _authRepository.login(
        username: username,
        password: password,
        uuid: uuid,
        captcha: captcha,
      );

      if (response.isSuccess && response.data != null) {
        emit(
          state.copyWith(
            status: AuthStatus.authenticated,
            user: response.data!.user,
          ),
        );
      } else {
        emit(
          state.copyWith(
            status: AuthStatus.unauthenticated,
            errorMessage: response.message,
          ),
        );
      }
    } on Object catch (e) {
      emit(
        state.copyWith(
          status: AuthStatus.unauthenticated,
          errorMessage: '登录失败: $e',
        ),
      );
    }
  }

  /// 登出
  Future<void> logout() async {
    await _authRepository.logout();
    emit(const AuthState(status: AuthStatus.unauthenticated));
  }

  /// 更新昵称
  Future<bool> updateNickname(String nickname) async {
    try {
      final response = await _authRepository.updateNickname(nickname);
      if (response.isSuccess) {
        // 更新成功后重新获取用户信息以同步状态
        await checkAuthStatus();
        return true;
      }
      return false;
    } on Object catch (_) {
      return false;
    }
  }

  /// 获取物品统计
  Future<void> fetchItemStats() async {
    try {
      final stats = await _authRepository.getItemStats();
      if (stats != null) {
        emit(state.copyWith(itemStats: stats));
      }
    } on Object catch (_) {
      // 忽略错误
    }
  }
}
