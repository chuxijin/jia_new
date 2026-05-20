import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// 天气服务（单例）
///
/// 使用高德天气 Web API，每 10 分钟整点刷新（8:00, 8:10, 8:20...）
class WeatherService {
  WeatherService._();

  static final WeatherService _instance = WeatherService._();
  static WeatherService get instance => _instance;

  /// 高德 Web 服务 Key（需要在高德控制台申请「Web服务」类型的 Key）
  String? _webApiKey;

  final _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 5),
  ));

  String? _cachedWeather;
  String? _cachedAdcode;
  DateTime? _lastFetchTime;
  Timer? _timer;

  /// 最新天气描述
  String? get currentWeather => _cachedWeather;

  /// 初始化（传入高德 Web 服务 Key）
  void init({required String webApiKey}) {
    _webApiKey = webApiKey;
    _scheduleTimer();
  }

  /// 根据 adcode 更新天气（由定位结果提供 adcode）
  Future<void> updateByAdcode(String adcode) async {
    _cachedAdcode = adcode;

    // 检查是否需要刷新（每 10 分钟整点）
    final now = DateTime.now();
    if (_lastFetchTime != null) {
      final minuteSlot = now.minute ~/ 10;
      final lastSlot = _lastFetchTime!.minute ~/ 10;
      if (now.hour == _lastFetchTime!.hour &&
          minuteSlot == lastSlot &&
          now.day == _lastFetchTime!.day) {
        return; // 同一个 10 分钟时段，不重复请求
      }
    }

    await _fetchWeather(adcode);
  }

  Future<void> _fetchWeather(String adcode) async {
    if (_webApiKey == null || _webApiKey!.isEmpty) return;

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://restapi.amap.com/v3/weather/weatherInfo',
        queryParameters: {
          'city': adcode,
          'key': _webApiKey,
          'extensions': 'base',
          'output': 'JSON',
        },
      );

      final data = response.data;
      if (data != null && data['status'] == '1') {
        final lives = data['lives'] as List?;
        if (lives != null && lives.isNotEmpty) {
          final live = lives[0] as Map<String, dynamic>;
          _cachedWeather =
              '${live['weather']} ${live['temperature']}℃';
          _lastFetchTime = DateTime.now();
          debugPrint('[Weather] 天气更新: $_cachedWeather');
        }
      }
    } catch (e) {
      debugPrint('[Weather] 天气获取失败: $e');
    }
  }

  /// 定时刷新（每 10 分钟对齐）
  void _scheduleTimer() {
    _timer?.cancel();

    // 计算下一个 10 分钟整点
    final now = DateTime.now();
    final nextSlot = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      (now.minute ~/ 10 + 1) * 10,
    );
    final delay = nextSlot.difference(now);

    _timer = Timer(delay, () {
      // 到了 10 分钟整点，刷新一次，然后每 10 分钟继续
      if (_cachedAdcode != null) {
        _fetchWeather(_cachedAdcode!);
      }
      _timer = Timer.periodic(const Duration(minutes: 10), (_) {
        if (_cachedAdcode != null) {
          _fetchWeather(_cachedAdcode!);
        }
      });
    });
  }

  /// 释放资源
  void dispose() {
    _timer?.cancel();
    _timer = null;
  }
}
