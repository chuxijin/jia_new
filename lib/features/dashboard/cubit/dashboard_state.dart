import 'package:equatable/equatable.dart';

import 'package:jia/features/dashboard/data/models/system_overview.dart';

/// Dashboard 状态枚举
enum DashboardStatus {
  /// 初始状态
  initial,

  /// 加载中
  loading,

  /// 加载成功
  success,

  /// 加载失败
  failure,
}

/// Dashboard 状态
class DashboardState extends Equatable {
  const DashboardState({
    this.status = DashboardStatus.initial,
    this.overview,
    this.errorMessage,
  });

  /// 状态
  final DashboardStatus status;

  /// 系统概览数据
  final SystemOverview? overview;

  /// 错误信息
  final String? errorMessage;

  /// 复制并修改
  DashboardState copyWith({
    DashboardStatus? status,
    SystemOverview? overview,
    String? errorMessage,
  }) {
    return DashboardState(
      status: status ?? this.status,
      overview: overview ?? this.overview,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, overview, errorMessage];
}
