import 'life_models.dart';

/// 生活轨迹点（对应后端 LifeTrailPoint）
class LifeTrailPoint {
  const LifeTrailPoint({
    required this.longitude,
    required this.latitude,
    required this.recordedAt,
    this.id,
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
    this.foregroundApp,
    this.foregroundAppName,
    this.intervalUsed = 60,
    this.isMoving = false,
    this.batteryLevel,
    this.wifiSsid,
    this.stepCount,
    this.note,
    this.extraData,
    this.weatherId,
    this.weather,
  });

  final int? id;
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
  final String? foregroundApp;
  final String? foregroundAppName;
  final int intervalUsed;
  final bool isMoving;
  final int? batteryLevel;
  final String? wifiSsid;
  final int? stepCount;
  final String? note;
  final Map<String, dynamic>? extraData;
  final int? weatherId;
  final LifeWeather? weather;

  /// 展示用地点名（降级链: location_name → aoi_name → address → city+district）
  String? get displayLocation {
    if (locationName != null && locationName!.isNotEmpty) return locationName;
    if (aoiName != null && aoiName!.isNotEmpty) return aoiName;
    if (address != null && address!.isNotEmpty) return address;
    final parts = <String>[
      if (city != null && city!.isNotEmpty) city!,
      if (district != null && district!.isNotEmpty) district!,
    ];
    return parts.isNotEmpty ? parts.join(' ') : null;
  }

  /// 上传 payload
  Map<String, dynamic> toJson() => {
    'longitude': longitude,
    'latitude': latitude,
    'recorded_at': recordedAt.toUtc().toIso8601String(),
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
    'note': note,
  };

  factory LifeTrailPoint.fromJson(Map<String, dynamic> data) {
    return LifeTrailPoint(
      id: data['id'] as int?,
      longitude: (data['longitude'] as num).toDouble(),
      latitude: (data['latitude'] as num).toDouble(),
      recordedAt: DateTime.parse(data['recorded_at'] as String).toLocal(),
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
      foregroundApp: data['foreground_app'] as String?,
      foregroundAppName: data['foreground_app_name'] as String?,
      intervalUsed: (data['interval_used'] as int?) ?? 60,
      isMoving: (data['is_moving'] as bool?) ?? false,
      batteryLevel: data['battery_level'] as int?,
      wifiSsid: data['wifi_ssid'] as String?,
      stepCount: data['step_count'] as int?,
      note: data['note'] as String?,
      extraData: data['extra_data'] as Map<String, dynamic>?,
      weatherId: data['weather_id'] as int?,
      weather: data['weather'] != null
          ? LifeWeather.fromJson(data['weather'] as Map<String, dynamic>)
          : null,
    );
  }
}
