import 'package:flutter_bloc/flutter_bloc.dart';

/// 主题模式
enum AppThemeMode { system, light, dark }

/// 主题状态
class ThemeState {
  const ThemeState(this.themeMode);

  final AppThemeMode themeMode;
}

/// 主题管理 Cubit
class ThemeCubit extends Cubit<ThemeState> {
  ThemeCubit() : super(const ThemeState(AppThemeMode.system));

  /// 设置主题模式
  void setThemeMode(AppThemeMode mode) {
    emit(ThemeState(mode));
  }

  /// 切换主题模式
  void toggleTheme() {
    if (state.themeMode == AppThemeMode.light) {
      setThemeMode(AppThemeMode.dark);
    } else {
      setThemeMode(AppThemeMode.light);
    }
  }
}
