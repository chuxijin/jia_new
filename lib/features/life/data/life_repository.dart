import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/features/life/model/life_models.dart';
import 'package:jia/features/life/model/life_trail_point.dart';

/// 生活数据仓库（Online-First 策略）
///
/// 轨迹点: 采集到点 → 立即上传 → 失败才缓存本地 → 后台自动重试
/// 事件/附件: 直接调用后端 API
class LifeRepository {
  LifeRepository._();

  static final LifeRepository _instance = LifeRepository._();
  static LifeRepository get instance => _instance;

  Dio get _dio => ApiClient().dio;

  Database? _db;
  Timer? _retryTimer;
  static const _tableName = 'trail_point_cache';
  static const _retryBatchSize = 50;

  // ==================== 本地缓存(轨迹点离线重试) ====================

  /// 初始化本地数据库
  Future<void> init() async {
    if (_db != null) return;
    final dbPath = await getDatabasesPath();
    _db = await openDatabase(
      '$dbPath/trail_cache.db',
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            data TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // v2: 上传 payload 改为裸数组, 旧格式缓存直接丢弃(服务器已有历史数据)
        if (oldVersion < 2) {
          await db.delete(_tableName);
        }
      },
    );
  }

  /// 上传轨迹点（单条或批量, Online-First）
  ///
  /// 成功返回 true，失败自动缓存到本地
  Future<bool> uploadPoints(List<LifeTrailPoint> points) async {
    if (points.isEmpty) return true;
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.lifePoints,
        data: points.map((p) => p.toJson()).toList(),
      );
      return true;
    } catch (e) {
      debugPrint('[Life] 轨迹上传失败，缓存到本地: $e');
      await _cachePoints(points);
      return false;
    }
  }

  Future<void> _cachePoints(List<LifeTrailPoint> points) async {
    if (_db == null) await init();
    final batch = _db!.batch();
    final now = DateTime.now().toUtc().toIso8601String();
    for (final p in points) {
      batch.insert(_tableName, {
        'data': jsonEncode(p.toJson()),
        'created_at': now,
      });
    }
    await batch.commit();
  }

  /// 开启后台自动重试（每 2 分钟重试未同步的缓存）
  void startAutoRetry() {
    _retryTimer?.cancel();
    _retryTimer = Timer.periodic(
      const Duration(minutes: 2),
      (_) => retryCached(),
    );
  }

  /// 停止后台自动重试
  void stopAutoRetry() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  /// 重试上传本地缓存
  Future<void> retryCached() async {
    if (_db == null) return;

    final rows = await _db!.query(
      _tableName,
      orderBy: 'id ASC',
      limit: _retryBatchSize,
    );

    if (rows.isEmpty) return;

    final points = rows
        .map(
          (row) => LifeTrailPoint.fromJson(
            jsonDecode(row['data'] as String) as Map<String, dynamic>,
          ),
        )
        .toList();

    final ok = await uploadPoints(points);
    if (ok) {
      final ids = rows.map((r) => r['id'] as int).toList();
      await _db!.delete(
        _tableName,
        where: 'id IN (${ids.join(",")})',
      );
      debugPrint('[Life] 重试成功，同步 ${ids.length} 个缓存点');
    }
  }

  /// 获取未同步缓存数量
  Future<int> getCachedCount() async {
    if (_db == null) await init();
    final result = await _db!.rawQuery(
      'SELECT COUNT(*) as cnt FROM $_tableName',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ==================== 轨迹点查询 ====================

  /// 从后端分页获取轨迹点
  Future<List<LifeTrailPoint>> fetchPoints({
    required DateTime startTime,
    required DateTime endTime,
    int page = 1,
    int size = 200,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.lifePoints,
        queryParameters: {
          'start_time': startTime.toUtc().toIso8601String(),
          'end_time': endTime.toUtc().toIso8601String(),
          'page': page,
          'size': size,
        },
      );

      final data = response.data;
      if (data == null) return [];

      final body = data['data'] as Map<String, dynamic>?;
      if (body == null) return [];

      final items = body['items'] as List? ?? [];
      return items
          .map((e) => LifeTrailPoint.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[Life] 从服务器获取轨迹点失败: $e');
      return [];
    }
  }

  /// 获取最新轨迹点
  Future<LifeTrailPoint?> getLatestPoint() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.lifePointsLatest,
      );
      final data = response.data?['data'];
      if (data == null || data is! Map<String, dynamic>) return null;
      return LifeTrailPoint.fromJson(data);
    } catch (e) {
      debugPrint('[Life] 获取最新轨迹点失败: $e');
      return null;
    }
  }

  /// 获取本地缓存的轨迹点（未同步的）
  Future<List<LifeTrailPoint>> getCachedPoints() async {
    if (_db == null) await init();

    final rows = await _db!.query(
      _tableName,
      orderBy: 'id DESC',
    );

    return rows.map((row) {
      final data = jsonDecode(row['data'] as String) as Map<String, dynamic>;
      return LifeTrailPoint.fromJson(data);
    }).toList();
  }

  /// 获取合并后的轨迹点（后端 + 本地未同步）
  Future<List<LifeTrailPoint>> getMergedPoints({
    required DateTime date,
    DateTime? endDate,
  }) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final end = endDate ?? date;
    final endOfDay = DateTime(
      end.year,
      end.month,
      end.day,
    ).add(const Duration(days: 1));

    final results = await Future.wait([
      fetchPoints(startTime: startOfDay, endTime: endOfDay),
      getCachedPoints(),
    ]);

    final serverPoints = results[0];
    final cachedPoints = results[1];

    final merged = <LifeTrailPoint>[...serverPoints, ...cachedPoints];
    merged.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    return merged;
  }

  /// 历史轨迹点批量补录（地名+天气）
  Future<int> backfillPoints({
    required DateTime startTime,
    required DateTime endTime,
    int limit = 500,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.lifePointsBackfill,
        queryParameters: {
          'start_time': startTime.toUtc().toIso8601String(),
          'end_time': endTime.toUtc().toIso8601String(),
          'limit': limit,
        },
      );
      final count = response.data?['data']?['count'];
      return count is int ? count : 0;
    } catch (e) {
      debugPrint('[Life] 轨迹补录失败: $e');
      return 0;
    }
  }

  // ==================== 天气 ====================

  /// 获取指定坐标当前天气（后端自动拉取并按城市+小时缓存，保存事件时复用）
  Future<LifeWeather?> fetchCurrentWeather(double longitude, double latitude) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.lifeWeatherCurrent,
        queryParameters: {
          'longitude': longitude,
          'latitude': latitude,
        },
      );
      final data = response.data?['data'];
      if (data is! Map<String, dynamic>) return null;
      return LifeWeather.fromJson(data);
    } catch (e) {
      debugPrint('[Life] 获取当前天气失败: $e');
      return null;
    }
  }

  // ==================== 生活事件 ====================

  /// 创建事件（返回事件 ID）
  Future<int?> createEvent(LifeEvent event, {List<LifeAttachment>? attachments}) async {
    try {
      final payload = event.toPayload();
      if (attachments != null && attachments.isNotEmpty) {
        payload['attachments'] = attachments.map((a) => a.toBindJson()).toList();
      }
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.lifeEvents,
        data: payload,
      );
      final id = response.data?['data']?['id'];
      return id is int ? id : null;
    } catch (e) {
      debugPrint('[Life] 创建事件失败: $e');
      rethrow;
    }
  }

  /// 更新事件
  Future<bool> updateEvent(int eventId, LifeEvent event) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.lifeEvent(eventId),
        data: event.toPayload(),
      );
      return true;
    } catch (e) {
      debugPrint('[Life] 更新事件失败: $e');
      rethrow;
    }
  }

  /// 删除事件（子事件级联删除）
  Future<bool> deleteEvent(int eventId) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.lifeEvent(eventId),
      );
      return true;
    } catch (e) {
      debugPrint('[Life] 删除事件失败: $e');
      rethrow;
    }
  }

  /// 获取事件详情
  Future<LifeEvent?> getEventDetail(int eventId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.lifeEvent(eventId),
      );
      final data = response.data?['data'];
      if (data is! Map<String, dynamic>) return null;
      return LifeEvent.fromJson(data);
    } catch (e) {
      debugPrint('[Life] 获取事件详情失败: $e');
      return null;
    }
  }

  /// 分页查询事件列表
  Future<List<LifeEvent>> fetchEvents({
    DateTime? startTime,
    DateTime? endTime,
    int? eventType,
    String? category,
    int? parentId,
    int page = 1,
    int size = 50,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.lifeEvents,
        queryParameters: {
          if (startTime != null) 'start_time': startTime.toUtc().toIso8601String(),
          if (endTime != null) 'end_time': endTime.toUtc().toIso8601String(),
          if (eventType != null) 'event_type': eventType,
          if (category != null) 'category': category,
          if (parentId != null) 'parent_id': parentId,
          'page': page,
          'size': size,
        },
      );
      final body = response.data?['data'] as Map<String, dynamic>?;
      final items = body?['items'] as List? ?? [];
      return items
          .map((e) => LifeEvent.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[Life] 获取事件列表失败: $e');
      return [];
    }
  }

  /// 获取某日事件树（如: 旅行 > 坐车/吃饭）
  Future<List<LifeEvent>> getEventTree(DateTime day) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.lifeEventTree,
        queryParameters: {'day': _formatDay(day)},
      );
      final data = response.data?['data'];
      if (data is! List) return [];
      return data
          .map((e) => LifeEvent.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[Life] 获取事件树失败: $e');
      return [];
    }
  }

  /// 获取某日完整回顾
  Future<DailyReview?> getDailyReview(DateTime day) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.lifeDailyReview,
        queryParameters: {'day': _formatDay(day)},
      );
      final data = response.data?['data'];
      if (data is! Map<String, dynamic>) return null;
      return DailyReview.fromJson(data);
    } catch (e) {
      debugPrint('[Life] 获取日回顾失败: $e');
      return null;
    }
  }

  // ==================== 附件 ====================

  /// 上传附件文件（图片/音频/视频, 返回附件元信息）
  Future<LifeAttachment?> uploadAttachment(File file, {int sortOrder = 0}) async {
    try {
      final fileName = file.path.split(Platform.pathSeparator).last;
      final form = FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path, filename: fileName),
      });
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.lifeAttachmentUpload,
        data: form,
        options: Options(contentType: 'multipart/form-data'),
      );
      final data = response.data?['data'];
      if (data is! Map<String, dynamic>) return null;

      // 上传返回 CreateLifeAttachmentParam(file_type/file_name/file_path/...)
      final fileType = (data['file_type'] as int?) ?? 4;
      final filePath = data['file_path'] as String? ?? '';
      return LifeAttachment(
        id: 0,
        eventId: 0,
        fileType: fileType,
        fileName: data['file_name'] as String? ?? fileName,
        filePath: filePath,
        fileSize: data['file_size'] as int?,
        mimeType: data['mime_type'] as String?,
        sortOrder: sortOrder,
      );
    } catch (e) {
      debugPrint('[Life] 上传附件失败: $e');
      rethrow;
    }
  }

  /// 绑定附件到事件
  Future<bool> bindAttachments(int eventId, List<LifeAttachment> attachments) async {
    if (attachments.isEmpty) return true;
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.lifeEventAttachments(eventId),
        data: attachments.map((a) => a.toBindJson()).toList(),
      );
      return true;
    } catch (e) {
      debugPrint('[Life] 绑定附件失败: $e');
      rethrow;
    }
  }

  /// 删除附件
  Future<bool> deleteAttachment(int attachmentId) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.lifeAttachment(attachmentId),
      );
      return true;
    } catch (e) {
      debugPrint('[Life] 删除附件失败: $e');
      rethrow;
    }
  }

  // ==================== 工具 ====================

  String _formatDay(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  /// 释放资源
  void dispose() {
    stopAutoRetry();
    _db?.close();
  }
}
