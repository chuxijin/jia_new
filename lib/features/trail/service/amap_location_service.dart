import 'dart:async';

import 'package:amap_flutter_location_plus/amap_flutter_location_plus.dart';
import 'package:amap_flutter_location_plus/amap_location_option.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// 定位结果（对齐高德 SDK 所有可用字段）
class LocationResult {
  const LocationResult({
    required this.longitude,
    required this.latitude,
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
  });

  final double longitude;
  final double latitude;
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
}

/// 高德定位服务（单例）
class AmapLocationService {
  AmapLocationService._();

  static final AmapLocationService _instance = AmapLocationService._();
  static AmapLocationService get instance => _instance;

  AMapFlutterLocation? _location;
  StreamSubscription<Map<String, Object>>? _subscription;

  final _locationController = StreamController<LocationResult>.broadcast();

  /// 定位结果流
  Stream<LocationResult> get locationStream => _locationController.stream;

  bool _isStarted = false;
  bool get isStarted => _isStarted;

  /// 初始化定位
  Future<void> init() async {
    AMapFlutterLocation.updatePrivacyShow(true, true);
    AMapFlutterLocation.updatePrivacyAgree(true);

    _location = AMapFlutterLocation();
    _subscription = _location!.onLocationChanged().listen(_onLocationChanged);
  }

  /// 请求定位权限
  Future<bool> requestPermission() async {
    var status = await Permission.locationWhenInUse.status;
    if (status.isDenied) {
      status = await Permission.locationWhenInUse.request();
    }
    return status.isGranted;
  }

  /// 开始持续定位
  Future<void> startLocation({int intervalMs = 60000}) async {
    if (_location == null) await init();

    final hasPermission = await requestPermission();
    if (!hasPermission) {
      debugPrint('[Location] 定位权限未授予');
      return;
    }

    _location!.setLocationOption(
      AMapLocationOption(
        needAddress: true,
        locationInterval: intervalMs,
        locationMode: AMapLocationMode.Hight_Accuracy,
        geoLanguage: GeoLanguage.DEFAULT,
      ),
    );
    _location!.startLocation();
    _isStarted = true;
    debugPrint('[Location] 开始定位，间隔: ${intervalMs}ms');
  }

  /// 停止定位
  void stopLocation() {
    _location?.stopLocation();
    _isStarted = false;
    debugPrint('[Location] 停止定位');
  }

  void _onLocationChanged(Map<String, Object> result) {
    final errorCode = result['errorCode'] as int?;
    if (errorCode != null && errorCode != 0) {
      debugPrint('[Location] 定位失败: ${result['errorInfo']}');
      return;
    }

    final lng = result['longitude'] as double?;
    final lat = result['latitude'] as double?;
    if (lng == null || lat == null || lng == 0 || lat == 0) return;

    final location = LocationResult(
      longitude: lng,
      latitude: lat,
      accuracy: result['accuracy'] as double?,
      speed: result['speed'] as double?,
      bearing: result['bearing'] as double?,
      altitude: result['altitude'] as double?,
      address: result['address'] as String?,
      locationName: result['poiName'] as String?,
      provider: result['locationType']?.toString(),
      adCode: result['adCode']?.toString(),
      country: result['country'] as String?,
      province: result['province'] as String?,
      city: result['city'] as String?,
      district: result['district'] as String?,
      street: result['street'] as String?,
      streetNum: result['streetNumber'] as String?,
      cityCode: result['cityCode']?.toString(),
      aoiName: result['aoiName'] as String?,
    );

    _locationController.add(location);
  }

  /// 释放资源
  void dispose() {
    _subscription?.cancel();
    _location?.destroy();
    _locationController.close();
  }
}
