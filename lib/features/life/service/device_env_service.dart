import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:pedometer/pedometer.dart';

/// 设备环境信息
class DeviceEnvData {
  const DeviceEnvData({
    this.batteryLevel,
    this.wifiSsid,
    this.stepCount,
  });

  final int? batteryLevel;
  final String? wifiSsid;
  final int? stepCount;
}

/// 设备环境信息采集服务（单例）
class DeviceEnvService {
  DeviceEnvService._();

  static final DeviceEnvService _instance = DeviceEnvService._();
  static DeviceEnvService get instance => _instance;

  final _battery = Battery();
  final _networkInfo = NetworkInfo();

  int? _latestStepCount;
  StreamSubscription<StepCount>? _pedometerSub;

  /// 初始化（启动计步器监听）
  void init() {
    _pedometerSub ??= Pedometer.stepCountStream.listen(
      (event) => _latestStepCount = event.steps,
      onError: (Object e) => debugPrint('[DeviceEnv] 计步器错误: $e'),
    );
  }

  /// 采集当前设备环境
  Future<DeviceEnvData> collect() async {
    int? battery;
    String? wifi;

    try {
      battery = await _battery.batteryLevel;
    } catch (e) {
      debugPrint('[DeviceEnv] 电量获取失败: $e');
    }

    try {
      wifi = await _networkInfo.getWifiName();
      // 去掉引号
      if (wifi != null) {
        wifi = wifi.replaceAll('"', '');
        if (wifi == '<unknown ssid>') wifi = null;
      }
    } catch (e) {
      debugPrint('[DeviceEnv] WiFi 获取失败: $e');
    }

    return DeviceEnvData(
      batteryLevel: battery,
      wifiSsid: wifi,
      stepCount: _latestStepCount,
    );
  }

  /// 释放资源
  void dispose() {
    _pedometerSub?.cancel();
    _pedometerSub = null;
  }
}
