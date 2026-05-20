import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:jia/core/config/env_config.dart';
import 'package:jia/features/trail/service/amap_location_service.dart';
import 'package:jia/features/trail/service/device_env_service.dart';
import 'package:jia/features/trail/service/weather_service.dart';

/// 轨迹点数据（完整字段）
class TrailPointData {
  const TrailPointData({
    required this.longitude,
    required this.latitude,
    required this.recordedAt,
    this.accuracy,
    this.speed,
    this.bearing,
    this.altitude,
    this.address,
    this.locationName,
    this.provider,
    this.adCode,
    this.country,
    this.province,
    this.city,
    this.district,
    this.street,
    this.streetNum,
    this.cityCode,
    this.aoiName,
    this.intervalUsed = 60,
    this.isMoving = false,
    this.batteryLevel,
    this.wifiSsid,
    this.stepCount,
    this.weather,
  });

  final double longitude;
  final double latitude;
  final DateTime recordedAt;
  final double? accuracy;
  final double? speed;
  final double? bearing;
  final double? altitude;
  final String? address;
  final String? locationName;
  final String? provider;
  final String? adCode;
  final String? country;
  final String? province;
  final String? city;
  final String? district;
  final String? street;
  final String? streetNum;
  final String? cityCode;
  final String? aoiName;
  final int intervalUsed;
  final bool isMoving;
  final int? batteryLevel;
  final String? wifiSsid;
  final int? stepCount;
  final String? weather;

  Map<String, dynamic> toJson() => {
        'longitude': longitude,
        'latitude': latitude,
        'recorded_at': recordedAt.toIso8601String(),
        'accuracy': accuracy,
        'speed': speed,
        'bearing': bearing,
        'altitude': altitude,
        'address': address,
        'location_name': locationName,
        'provider': provider,
        'aoi_name': aoiName,
        'country': country,
        'province': province,
        'city': city,
        'district': district,
        'street': street,
        'street_num': streetNum,
        'city_code': cityCode,
        'ad_code': adCode,
        'interval_used': intervalUsed,
        'is_moving': isMoving,
        'battery_level': batteryLevel,
        'wifi_ssid': wifiSsid,
        'step_count': stepCount,
        'weather': weather,
      };

  /// 从后端 JSON 反序列化
  factory TrailPointData.fromJson(Map<String, dynamic> data) {
    return TrailPointData(
      longitude: (data['longitude'] as num).toDouble(),
      latitude: (data['latitude'] as num).toDouble(),
      recordedAt: DateTime.parse(data['recorded_at'] as String),
      accuracy: (data['accuracy'] as num?)?.toDouble(),
      speed: (data['speed'] as num?)?.toDouble(),
      bearing: (data['bearing'] as num?)?.toDouble(),
      altitude: (data['altitude'] as num?)?.toDouble(),
      address: data['address'] as String?,
      locationName: data['location_name'] as String?,
      provider: data['provider'] as String?,
      adCode: data['ad_code'] as String?,
      country: data['country'] as String?,
      province: data['province'] as String?,
      city: data['city'] as String?,
      district: data['district'] as String?,
      street: data['street'] as String?,
      streetNum: data['street_num'] as String?,
      cityCode: data['city_code'] as String?,
      aoiName: data['aoi_name'] as String?,
      intervalUsed: (data['interval_used'] as int?) ?? 60,
      isMoving: (data['is_moving'] as bool?) ?? false,
      batteryLevel: data['battery_level'] as int?,
      wifiSsid: data['wifi_ssid'] as String?,
      stepCount: data['step_count'] as int?,
      weather: data['weather'] as String?,
    );
  }
}

/// 轨迹采集管理器（单例）
///
/// 负责智能间隔调整、设备环境采集、天气附带和时间排除
class TrailCollector {
  TrailCollector._();

  static final TrailCollector _instance = TrailCollector._();
  static TrailCollector get instance => _instance;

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
  final _weatherService = WeatherService.instance;

  StreamSubscription<LocationResult>? _subscription;
  Timer? _sleepCheckTimer;

  final _pointsController = StreamController<TrailPointData>.broadcast();

  /// 采集到的轨迹点流
  Stream<TrailPointData> get pointStream => _pointsController.stream;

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
      debugPrint('[Trail] 当前在睡眠时间内，等待唤醒');
      _scheduleSleepCheck();
      return;
    }

    _deviceEnvService.init();
    _weatherService.init(webApiKey: EnvConfig.amapWebKey);

    _currentIntervalSec = baseIntervalSec;
    await _locationService.startLocation(
      intervalMs: _currentIntervalSec * 1000,
    );
    _subscription = _locationService.locationStream.listen(_onLocation);
    _isCollecting = true;
    _scheduleSleepCheck();
    debugPrint('[Trail] 开始轨迹采集，间隔: ${_currentIntervalSec}s');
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
    debugPrint('[Trail] 停止轨迹采集');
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

    // 天气（内部有 10 分钟节流）
    if (location.adCode != null && location.adCode!.isNotEmpty) {
      await _weatherService.updateByAdcode(location.adCode!);
    }

    final point = TrailPointData(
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
      weather: _weatherService.currentWeather,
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
    final a = sin(dLat / 2) * sin(dLat / 2) +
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
    _weatherService.dispose();
    _pointsController.close();
  }
}
