import 'package:jia/core/api/api_endpoints.dart';

/// 生活天气记录（对应后端 LifeWeather）
class LifeWeather {
  const LifeWeather({
    required this.id,
    required this.weather,
    this.temperature,
    this.feelsLike,
    this.humidity,
    this.windDirection,
    this.windPower,
    this.airQuality,
    this.aqi,
    this.pressure,
    this.visibility,
    this.cityCode,
    this.cityName,
    this.observedAt,
  });

  final int id;
  final String weather;
  final double? temperature;
  final double? feelsLike;
  final int? humidity;
  final String? windDirection;
  final String? windPower;
  final String? airQuality;
  final int? aqi;
  final double? pressure;
  final double? visibility;
  final String? cityCode;
  final String? cityName;
  final DateTime? observedAt;

  /// 一行摘要（如 "晴 28° 湿度60%"）
  String get summary {
    final parts = <String>[weather];
    if (temperature != null) parts.add('${temperature!.round()}°');
    if (humidity != null) parts.add('湿度$humidity%');
    return parts.join(' ');
  }

  factory LifeWeather.fromJson(Map<String, dynamic> data) {
    return LifeWeather(
      id: data['id'] as int,
      weather: data['weather'] as String,
      temperature: (data['temperature'] as num?)?.toDouble(),
      feelsLike: (data['feels_like'] as num?)?.toDouble(),
      humidity: data['humidity'] as int?,
      windDirection: data['wind_direction'] as String?,
      windPower: data['wind_power'] as String?,
      airQuality: data['air_quality'] as String?,
      aqi: data['aqi'] as int?,
      pressure: (data['pressure'] as num?)?.toDouble(),
      visibility: (data['visibility'] as num?)?.toDouble(),
      cityCode: data['city_code'] as String?,
      cityName: data['city_name'] as String?,
      observedAt: data['observed_at'] != null
          ? DateTime.parse(data['observed_at'] as String).toLocal()
          : null,
    );
  }
}

/// 生活事件附件（对应后端 LifeAttachment）
class LifeAttachment {
  const LifeAttachment({
    required this.id,
    required this.eventId,
    required this.fileType,
    required this.fileName,
    required this.filePath,
    this.fileSize,
    this.mimeType,
    this.duration,
    this.thumbnailPath,
    this.sortOrder = 0,
    this.createdTime,
  });

  /// 文件类型: 1=图片 2=音频 3=视频 4=其他
  final int fileType;
  final int id;
  final int eventId;
  final String fileName;
  final String filePath;
  final int? fileSize;
  final String? mimeType;
  final int? duration;
  final String? thumbnailPath;
  final int sortOrder;
  final DateTime? createdTime;

  /// 可访问 URL（本地存储的相对路径 → 完整地址）
  String get url => '${ApiEndpoints.baseUrl}/static/upload/$filePath';

  bool get isImage => fileType == 1;
  bool get isAudio => fileType == 2;
  bool get isVideo => fileType == 3;

  factory LifeAttachment.fromJson(Map<String, dynamic> data) {
    return LifeAttachment(
      id: data['id'] as int,
      eventId: data['event_id'] as int,
      fileType: data['file_type'] as int,
      fileName: data['file_name'] as String,
      filePath: data['file_path'] as String,
      fileSize: data['file_size'] as int?,
      mimeType: data['mime_type'] as String?,
      duration: data['duration'] as int?,
      thumbnailPath: data['thumbnail_path'] as String?,
      sortOrder: (data['sort_order'] as int?) ?? 0,
      createdTime: data['created_time'] != null
          ? DateTime.parse(data['created_time'] as String).toLocal()
          : null,
    );
  }

  /// 上传后的绑定 payload
  Map<String, dynamic> toBindJson() => {
    'file_type': fileType,
    'file_name': fileName,
    'file_path': filePath,
    'file_size': fileSize,
    'mime_type': mimeType,
    'sort_order': sortOrder,
  };
}

/// 生活事件（对应后端 LifeEvent，支持嵌套/心理状态/附件）
class LifeEvent {
  const LifeEvent({
    required this.id,
    required this.title,
    required this.eventType,
    required this.startedAt,
    this.endedAt,
    this.parentId,
    this.sortOrder = 0,
    this.content,
    this.category,
    this.tags,
    this.trailPointId,
    this.longitude,
    this.latitude,
    this.locationName,
    this.weatherId,
    this.weather,
    this.emoji,
    this.status = 1,
    this.songDetails,
    this.moodScore,
    this.energyScore,
    this.stressLevel,
    this.isPinned = false,
    this.createdTime,
    this.attachments = const [],
    this.children = const [],
    this.batteryLevel,
    this.wifiSsid,
    this.stepCount,
  });

  /// 事件类型: 1=时间点 2=时间段
  final int id;
  final int eventType;
  final String title;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int? parentId;
  final int sortOrder;
  final String? content;
  final String? category;
  final List<String>? tags;
  final int? trailPointId;
  final double? longitude;
  final double? latitude;
  final String? locationName;
  final int? weatherId;
  final LifeWeather? weather;
  final String? emoji;
  final int status;
  final Map<String, dynamic>? songDetails;
  final int? moodScore;
  final int? energyScore;
  final int? stressLevel;
  final bool isPinned;
  final DateTime? createdTime;
  final List<LifeAttachment> attachments;
  final List<LifeEvent> children;

  /// 设备状态快照（取自关联轨迹点: 当时电量/WiFi/当日累计步数）
  final int? batteryLevel;
  final String? wifiSsid;
  final int? stepCount;

  bool get isDuration => eventType == 2;

  /// 展示用地点名（降级链：location_name → city+district）
  String? get displayLocation {
    if (locationName != null) return locationName;
    return null;
  }

  /// 时间段时长（时间段事件）
  Duration? get duration =>
      endedAt != null ? endedAt!.difference(startedAt) : null;

  factory LifeEvent.fromJson(Map<String, dynamic> data) {
    return LifeEvent(
      id: data['id'] as int,
      title: data['title'] as String,
      eventType: data['event_type'] as int,
      startedAt: DateTime.parse(data['started_at'] as String).toLocal(),
      endedAt: data['ended_at'] != null
          ? DateTime.parse(data['ended_at'] as String).toLocal()
          : null,
      parentId: data['parent_id'] as int?,
      sortOrder: (data['sort_order'] as int?) ?? 0,
      content: data['content'] as String?,
      category: data['category'] as String?,
      tags: (data['tags'] as List?)?.cast<String>(),
      trailPointId: data['trail_point_id'] as int?,
      longitude: (data['longitude'] as num?)?.toDouble(),
      latitude: (data['latitude'] as num?)?.toDouble(),
      locationName: data['location_name'] as String?,
      weatherId: data['weather_id'] as int?,
      weather: data['weather'] != null
          ? LifeWeather.fromJson(data['weather'] as Map<String, dynamic>)
          : null,
      emoji: data['emoji'] as String?,
      status: (data['status'] as int?) ?? 1,
      songDetails: data['song_details'] as Map<String, dynamic>?,
      moodScore: data['mood_score'] as int?,
      energyScore: data['energy_score'] as int?,
      stressLevel: data['stress_level'] as int?,
      isPinned: (data['is_pinned'] as bool?) ?? false,
      createdTime: data['created_time'] != null
          ? DateTime.parse(data['created_time'] as String).toLocal()
          : null,
      attachments: (data['attachments'] as List? ?? [])
          .map((e) => LifeAttachment.fromJson(e as Map<String, dynamic>))
          .toList(),
      children: (data['children'] as List? ?? [])
          .map((e) => LifeEvent.fromJson(e as Map<String, dynamic>))
          .toList(),
      batteryLevel:
          (data['trail_point'] as Map<String, dynamic>?)?['battery_level']
              as int?,
      wifiSsid: (data['trail_point'] as Map<String, dynamic>?)?['wifi_ssid']
          as String?,
      stepCount: (data['trail_point'] as Map<String, dynamic>?)?['step_count']
          as int?,
    );
  }

  /// 创建/更新 payload
  Map<String, dynamic> toPayload({bool includeAttachments = false}) {
    final map = <String, dynamic>{
      'title': title,
      'event_type': eventType,
      'started_at': startedAt.toUtc().toIso8601String(),
      'ended_at': endedAt?.toUtc().toIso8601String(),
      'parent_id': parentId,
      'sort_order': sortOrder,
      'content': content,
      'category': category,
      'tags': tags,
      'trail_point_id': trailPointId,
      'longitude': longitude,
      'latitude': latitude,
      'location_name': locationName,
      'weather_id': weatherId,
      'emoji': emoji,
      'status': status,
      'mood_score': moodScore,
      'energy_score': energyScore,
      'stress_level': stressLevel,
      'is_pinned': isPinned,
    };
    if (includeAttachments) {
      map['attachments'] = attachments.map((a) => a.toBindJson()).toList();
    }
    return map;
  }
}

/// 某日回顾（对应后端 GetDailyReviewDetail）
class DailyReview {
  const DailyReview({
    required this.date,
    required this.events,
    required this.eventCount,
    required this.pointCount,
    this.moodAvg,
    this.energyAvg,
    this.stressAvg,
    this.weather,
  });

  final String date;
  final List<LifeEvent> events;
  final int eventCount;
  final int pointCount;
  final double? moodAvg;
  final double? energyAvg;
  final double? stressAvg;
  final LifeWeather? weather;

  factory DailyReview.fromJson(Map<String, dynamic> data) {
    return DailyReview(
      date: data['date'] as String,
      events: (data['events'] as List? ?? [])
          .map((e) => LifeEvent.fromJson(e as Map<String, dynamic>))
          .toList(),
      eventCount: (data['event_count'] as int?) ?? 0,
      pointCount: (data['point_count'] as int?) ?? 0,
      moodAvg: (data['mood_avg'] as num?)?.toDouble(),
      energyAvg: (data['energy_avg'] as num?)?.toDouble(),
      stressAvg: (data['stress_avg'] as num?)?.toDouble(),
      weather: data['weather'] != null
          ? LifeWeather.fromJson(data['weather'] as Map<String, dynamic>)
          : null,
    );
  }
}
