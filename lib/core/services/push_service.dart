import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';

import 'package:jia/app/router/app_router.dart';
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';

import 'package:jia/core/services/push_handler.dart';

/// 推送服务
class PushService {
  PushService._();
  static final PushService _instance = PushService._();
  static PushService get instance => _instance;

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  String? _deviceId;

  /// 获取设备唯一 ID
  Future<String> getDeviceId() async {
    if (_deviceId != null) return _deviceId!;

    if (Platform.isAndroid) {
      final androidInfo = await _deviceInfo.androidInfo;
      // Android ID - 跨安装保持不变（同一签名密钥+用户+设备）
      _deviceId = androidInfo.id;
    } else if (Platform.isIOS) {
      final iosInfo = await _deviceInfo.iosInfo;
      // iOS identifierForVendor - 跨安装保持不变（同一开发者）
      _deviceId = iosInfo.identifierForVendor ?? 'unknown';
    } else {
      _deviceId = 'unknown';
    }

    return _deviceId!;
  }

  /// 初始化推送服务
  Future<void> initialize() async {
    try {
      // 注册后台消息处理
      FirebaseMessaging.onBackgroundMessage(
        firebaseMessagingBackgroundHandler,
      );

      // 请求通知权限
      await _requestPermission();

      // 初始化本地通知（用于前台显示）
      await _initLocalNotifications();

      // 监听前台消息
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // 监听通知点击
      FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

      // 检查是否从通知启动
      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        _handleNotificationTap(initialMessage);
      }
    } on Exception catch (e, stack) {
      debugPrint('推送服务初始化失败: $e');
      debugPrint(stack.toString());
    }
  }

  /// 请求通知权限
  Future<void> _requestPermission() async {
    final settings = await _messaging.requestPermission();
    debugPrint('通知权限状态: ${settings.authorizationStatus}');
  }

  /// 初始化本地通知
  Future<void> _initLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings();

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        // 解析 payload 并导航
        final payload = response.payload;
        if (payload != null) {
          try {
            // payload 格式: {type: status_change, count: 1}
            final data = _parsePayload(payload);
            _navigateByNotificationType(data);
          } on Exception catch (_) {
            // 解析失败，跳转首页
            final context = AppRouter.rootNavigatorKey.currentContext;
            context?.go(AppRoutes.home);
          }
        }
      },
    );

    // Android 创建通知渠道
    if (Platform.isAndroid) {
      const channel = AndroidNotificationChannel(
        'high_importance_channel',
        '重要通知',
        description: '用于显示重要通知',
        importance: Importance.high,
      );

      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);
    }
  }

  /// 处理前台消息
  void _handleForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    if (notification != null) {
      // 前台时显示本地通知，将 data 转为 JSON 字符串作为 payload
      unawaited(
        _localNotifications.show(
          notification.hashCode,
          notification.title,
          notification.body,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'high_importance_channel',
              '重要通知',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
          ),
          payload: jsonEncode(message.data),
        ),
      );
    }
  }

  /// 处理通知点击
  void _handleNotificationTap(RemoteMessage message) {
    _navigateByNotificationType(message.data);
  }

  /// 解析通知 payload
  Map<String, dynamic> _parsePayload(String payload) {
    try {
      return jsonDecode(payload) as Map<String, dynamic>;
    } on Exception catch (_) {
      return {};
    }
  }

  /// 根据通知类型导航到对应页面
  void _navigateByNotificationType(Map<String, dynamic> data) {
    final context = AppRouter.rootNavigatorKey.currentContext;
    if (context == null) return;

    final type = data['type'] as String?;

    switch (type) {
      case 'status_change':
        // 状态变更通知 → 跳转到状态变更页面
        final itemIdsStr = data['item_ids'] as String?;
        if (itemIdsStr != null && itemIdsStr.isNotEmpty) {
          final itemIds = itemIdsStr
              .split(',')
              .map(int.tryParse)
              .whereType<int>()
              .toList();
          unawaited(context.push(AppRoutes.statusChanged, extra: itemIds));
        } else {
          context.go(AppRoutes.home);
        }
      case 'test':
        // 测试通知 → 跳转首页
        context.go(AppRoutes.home);
      default:
        // 默认跳转首页
        context.go(AppRoutes.home);
    }
  }

  /// 获取 FCM Token
  Future<String?> getToken() async {
    return _messaging.getToken();
  }

  /// 订阅主题
  Future<void> subscribeToTopic(String topic) async {
    await _messaging.subscribeToTopic(topic);
    debugPrint('已订阅主题: $topic');
  }

  /// 取消订阅主题
  Future<void> unsubscribeFromTopic(String topic) async {
    await _messaging.unsubscribeFromTopic(topic);
    debugPrint('已取消订阅主题: $topic');
  }

  /// 注册设备到服务器
  Future<bool> registerDeviceToServer() async {
    try {
      final token = await getToken();
      if (token == null) {
        debugPrint('无法获取 FCM Token，跳过设备注册');
        return false;
      }

      final deviceId = await getDeviceId();
      final deviceType = Platform.isAndroid ? 'android' : 'ios';
      final deviceName = Platform.isAndroid ? 'Android 设备' : 'iOS 设备';

      final response = await ApiClient().post<Map<String, dynamic>>(
        ApiEndpoints.pushDeviceRegister,
        data: {
          'device_id': deviceId,
          'fcm_token': token,
          'device_type': deviceType,
          'device_name': deviceName,
        },
      );

      final data = response.data!;
      if (data['code'] == 200) {
        debugPrint('设备注册成功 (device_id: $deviceId)');
        return true;
      } else {
        debugPrint('设备注册失败: ${data['msg']}');
        return false;
      }
    } on Exception catch (e) {
      debugPrint('设备注册异常: $e');
      return false;
    }
  }

  /// 注销设备
  Future<bool> unregisterDeviceFromServer() async {
    try {
      final token = await getToken();
      if (token == null) return false;

      final response = await ApiClient().delete<Map<String, dynamic>>(
        ApiEndpoints.pushDeviceUnregister,
        queryParameters: {'fcm_token': token},
      );

      final data = response.data!;
      return data['code'] == 200;
    } on Exception catch (e) {
      debugPrint('设备注销异常: $e');
      return false;
    }
  }
}
