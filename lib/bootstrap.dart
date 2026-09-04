import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:amap_map/amap_map.dart';
import 'package:bloc/bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:jia/core/config/env_config.dart';
import 'package:jia/core/services/push_service.dart';
import 'package:jia/core/utils/platform_utils.dart';
import 'package:x_amap_base/x_amap_base.dart';

/// BLoC 观察者
class AppBlocObserver extends BlocObserver {
  /// 创建观察者实例
  const AppBlocObserver();

  @override
  void onCreate(BlocBase<dynamic> bloc) {
    super.onCreate(bloc);
    log('[Bloc] 创建: ${bloc.runtimeType}');
  }

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    log(
      '[Bloc] ${bloc.runtimeType}: '
      '${change.currentState.runtimeType} → ${change.nextState.runtimeType}',
    );
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    log('[Bloc] ${bloc.runtimeType} 错误: $error');
    super.onError(bloc, error, stackTrace);
  }

  @override
  void onClose(BlocBase<dynamic> bloc) {
    super.onClose(bloc);
    log('[Bloc] 关闭: ${bloc.runtimeType}');
  }
}

/// 应用启动引导
Future<void> bootstrap(FutureOr<Widget> Function() builder) async {
  // 确保 Flutter bindings 初始化
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    log(details.exceptionAsString(), stackTrace: details.stack);
  };

  Bloc.observer = const AppBlocObserver();

  // 高德地图 SDK 隐私协议: 必须在任何地图引擎初始化之前完成,
  // 否则 SDK 拒绝加载原生库, 引擎 Handler 会 UnsatisfiedLinkError 刷屏
  if (Platform.isAndroid || Platform.isIOS) {
    AMapInitializer.updatePrivacyAgree(
      const AMapPrivacyStatement(
        hasContains: true,
        hasShow: true,
        hasAgree: true,
      ),
    );
  }

  // 加载持久化的服务器与环境配置
  await EnvConfig.loadFromPrefs();

  // 初始化桌面平台数据库
  await PlatformUtils.initializeForDesktop();

  // 初始化 Firebase 和推送服务（仅移动端，异步不阻塞）
  if (Platform.isAndroid || Platform.isIOS) {
    unawaited(_initFirebase());
  }

  runApp(await builder());
}

/// 异步初始化 Firebase（不阻塞应用启动）
Future<void> _initFirebase() async {
  try {
    await Firebase.initializeApp();
    await PushService.instance.initialize();
  } on Object catch (e) {
    log('Firebase 初始化失败: $e');
  }
}
