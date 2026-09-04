import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:jia/features/life/model/life_trail_point.dart';
import 'package:jia/features/life/service/amap_location_service.dart';
import 'package:jia/features/life/service/device_env_service.dart';

/// 生活轨迹采集管理器（单例）
///
/// 负责智能间隔调整、设备环境采集和时间排除
class LifeCollector {
  LifeCollector._();

  static final LifeCollector _instance = LifeCollector._();
  static LifeCollector get instance => _instance;

  /// 基础定位间隔（秒）
  final int baseIntervalSec = 60;

  /// 最大定位间隔（秒）
  final int maxIntervalSec = 600;

  /// 移动判定阈值（米）
  final double movingThresholdMeters = 50;

  /// 睡眠开始时间（时）
  final int sleepStartHour = 23;

  /// 睡眠结束时间（时）
  final int sleepEndHour = 7;

  final _locationService = AmapLocationService.instance;
  final _deviceEnvService = DeviceEnvService.instance;

  StreamSubscription<LocationResult>? _subscription;
  Timer? _sleepCheckTimer;

  final _pointsController = StreamController<LifeTrailPoint>.broadcast();

  /// 采集到的轨迹点流
  Stream<LifeTrailPoint> get pointStream => _pointsController.stream;

  LocationResult? _lastLocation;
  int _currentIntervalSec = 60;
  int _stationaryCount = 0;
  bool _isCollecting = false;

  bool get isCollecting => _isCollecting;
  int get currentIntervalSec => _currentIntervalSec;

  /// 开始采集
  Future<void> start() async {
    if (_isCollecting) return;

    if (_isInSleepTime()) {
      debugPrint('[Life] 当前在睡眠时间内，等待唤醒');
      _scheduleSleepCheck();
      return;
    }

    _deviceEnvService.init();

    _currentIntervalSec = baseIntervalSec;
    await _locationService.startLocation(
      intervalMs: _currentIntervalSec * 1000,
    );
    _subscription = _locationService.locationStream.listen(_onLocation);
    _isCollecting = true;
    _scheduleSleepCheck();
    debugPrint('[Life] 开始轨迹采集，间隔: ${_currentIntervalSec}s');
  }

  /// 停止采集
  void stop() {
    _subscription?.cancel();
    _subscription = null;
    _sleepCheckTimer?.cancel();
    _sleepCheckTimer = null;
    _locationService.stopLocation();
    _isCollecting = false;
    _stationaryCount = 0;
    _lastLocation = null;
    debugPrint('[Life] 停止轨迹采集');
  }

  Future<void> _onLocation(LocationResult location) async {
    final isMoving = _checkIsMoving(location);

    // 智能调整间隔
    if (isMoving) {
      _stationaryCount = 0;
      if (_currentIntervalSec != baseIntervalSec) {
        _currentIntervalSec = baseIntervalSec;
        _restartWithInterval(_currentIntervalSec);
      }
    } else {
      _stationaryCount++;
      if (_stationaryCount >= 3 && _currentIntervalSec < maxIntervalSec) {
        _currentIntervalSec = min(_currentIntervalSec * 2, maxIntervalSec);
        _restartWithInterval(_currentIntervalSec);
        _stationaryCount = 0;
      }
    }

    // 采集设备环境
    final env = await _deviceEnvService.collect();

    final point = LifeTrailPoint(
      longitude: location.longitude,
      latitude: location.latitude,
      recordedAt: DateTime.now(),
      accuracy: location.accuracy,
      speed: location.speed,
      bearing: location.bearing,
      altitude: location.altitude,
      address: location.address,
      locationName: location.locationName,
      provider: location.provider,
      adCode: location.adCode,
      country: location.country,
      province: location.province,
      city: location.city,
      district: location.district,
      street: location.street,
      streetNum: location.streetNum,
      cityCode: location.cityCode,
      aoiName: location.aoiName,
      intervalUsed: _currentIntervalSec,
      isMoving: isMoving,
      batteryLevel: env.batteryLevel,
      wifiSsid: env.wifiSsid,
      stepCount: env.stepCount,
    );

    _pointsController.add(point);
    _lastLocation = location;
  }

  void _restartWithInterval(int intervalSec) {
    _locationService.stopLocation();
    _locationService.startLocation(intervalMs: intervalSec * 1000);
  }

  bool _checkIsMoving(LocationResult current) {
    if (_lastLocation == null) return false;
    final distance = _calculateDistance(
      _lastLocation!.latitude,
      _lastLocation!.longitude,
      current.latitude,
      current.longitude,
    );
    return distance > movingThresholdMeters;
  }

  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadius = 6371000.0;
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  double _toRadians(double degree) => degree * pi / 180;

  bool _isInSleepTime() {
    final now = DateTime.now();
    final hour = now.hour;
    if (sleepStartHour > sleepEndHour) {
      return hour >= sleepStartHour || hour < sleepEndHour;
    }
    return hour >= sleepStartHour && hour < sleepEndHour;
  }

  void _scheduleSleepCheck() {
    _sleepCheckTimer?.cancel();
    _sleepCheckTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) {
        if (_isInSleepTime() && _isCollecting) {
          _subscription?.cancel();
          _locationService.stopLocation();
          _isCollecting = false;
        } else if (!_isInSleepTime() && !_isCollecting) {
          start();
        }
      },
    );
  }

  void dispose() {
    stop();
    _deviceEnvService.dispose();
    _pointsController.close();
  }
}
