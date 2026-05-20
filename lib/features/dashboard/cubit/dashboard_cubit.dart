import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:jia/features/dashboard/cubit/dashboard_state.dart';
import 'package:jia/features/dashboard/data/repositories/dashboard_repository.dart';

/// Dashboard Cubit
class DashboardCubit extends Cubit<DashboardState> {
  /// 创建 Cubit 实例
  DashboardCubit({DashboardRepository? repository})
    : _repository = repository ?? DashboardRepository(),
      super(const DashboardState());

  final DashboardRepository _repository;

  /// 加载系统概览
  Future<void> loadOverview() async {
    if (isClosed) return;
    emit(state.copyWith(status: DashboardStatus.loading));

    try {
      log('[DashboardCubit] 开始加载系统概览...');
      final overview = await _repository.getSystemOverview();

      log('[DashboardCubit] 加载完成');
      if (isClosed) return;
      emit(
        state.copyWith(
          status: DashboardStatus.success,
          overview: overview,
        ),
      );
    } on Exception catch (e, stack) {
      log('[DashboardCubit] 加载失败: $e');
      log('[DashboardCubit] Stack: $stack');
      if (isClosed) return;
      emit(
        state.copyWith(
          status: DashboardStatus.failure,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  /// 刷新数据
  Future<void> refresh() async {
    await loadOverview();
  }
}
