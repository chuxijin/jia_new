import 'package:equatable/equatable.dart';

import 'package:jia/core/auth/auth_repository.dart';

/// 认证状态
enum AuthStatus { unknown, authenticated, unauthenticated }

/// 认证状态
class AuthState extends Equatable {

  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.itemStats,
    this.errorMessage,
  });
  final AuthStatus status;
  final UserInfo? user;
  final Map<String, int>? itemStats;
  final String? errorMessage;

  AuthState copyWith({
    AuthStatus? status,
    UserInfo? user,
    Map<String, int>? itemStats,
    String? errorMessage,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      itemStats: itemStats ?? this.itemStats,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, user, itemStats, errorMessage];
}
