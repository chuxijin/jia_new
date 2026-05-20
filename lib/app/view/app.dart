import 'dart:async';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:jia/app/router/app_router.dart';
import 'package:jia/core/theme/app_theme.dart';
import 'package:jia/core/theme/cubit/theme_cubit.dart';
import 'package:jia/core/ui/snackbar_service.dart';
import 'package:jia/features/auth/cubit/auth_cubit.dart';

/// 全局 ScaffoldMessenger Key
final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// 应用主组件
class App extends StatefulWidget {
  /// 创建应用
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AuthCubit _authCubit;
  late final ThemeCubit _themeCubit;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authCubit = AuthCubit();
    unawaited(_authCubit.checkAuthStatus());
    _themeCubit = ThemeCubit();
    _router = AppRouter.createRouter(_authCubit);
    SnackbarService.instance.messengerKey = scaffoldMessengerKey;
  }

  @override
  void dispose() {
    unawaited(_authCubit.close());
    unawaited(_themeCubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _authCubit),
        BlocProvider.value(value: _themeCubit),
      ],
      child: BlocBuilder<ThemeCubit, ThemeState>(
        builder: (context, themeState) {
          return DynamicColorBuilder(
            builder: (lightDynamic, darkDynamic) {
              return MaterialApp.router(
                title: '家',
                scaffoldMessengerKey: scaffoldMessengerKey,
                theme: AppTheme.light(lightDynamic),
                darkTheme: AppTheme.dark(darkDynamic),
                themeMode: switch (themeState.themeMode) {
                  AppThemeMode.system => ThemeMode.system,
                  AppThemeMode.light => ThemeMode.light,
                  AppThemeMode.dark => ThemeMode.dark,
                },
                routerConfig: _router,
                debugShowCheckedModeBanner: false,
                // 中文本地化配置
                localizationsDelegates: const [
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                supportedLocales: const [
                  Locale('zh', 'CN'),
                  Locale('en', 'US'),
                ],
                locale: const Locale('zh', 'CN'),
              );
            },
          );
        },
      ),
    );
  }
}
