import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/features/trail/service/trail_collector.dart';

/// 轨迹数据仓库（Online-First 策略）
///
/// 采集到点 → 立即上传 → 失败才缓存本地 → 后台自动重试
class TrailRepository {
  TrailRepository._();

  static final TrailRepository _instance = TrailRepository._();
  static TrailRepository get instance => _instance;

  Database? _db;
  Timer? _retryTimer;
  static const _tableName = 'trail_point_cache';
  static const _retryBatchSize = 50;

  /// 初始化本地数据库
  Future<void> init() async {
    if (_db != null) return;
    final dbPath = await getDatabasesPath();
    _db = await openDatabase(
      '$dbPath/trail_cache.db',
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            data TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  /// 上传单个轨迹点（Online-First）
  ///
  /// 成功返回 true，失败自动缓存到本地
  Future<bool> uploadPoint(TrailPointData point) async {
    try {
      await ApiClient().dio.post<Map<String, dynamic>>(
        ApiEndpoints.trailPointsBatch,
        data: {
          'points': [point.toJson()],
        },
      );
      debugPrint('[Trail] 上传成功: ${point.locationName ?? point.address}');
      return true;
    } catch (e) {
      debugPrint('[Trail] 上传失败，缓存到本地: $e');
      await _cachePoint(point);
      return false;
    }
  }

  /// 缓存到本地（仅上传失败时调用）
  Future<void> _cachePoint(TrailPointData point) async {
    if (_db == null) await init();
    await _db!.insert(_tableName, {
      'data': jsonEncode(point.toJson()),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// 开启后台自动重试（每 2 分钟重试未同步的缓存）
  void startAutoRetry() {
    _retryTimer?.cancel();
    _retryTimer = Timer.periodic(
      const Duration(minutes: 2),
      (_) => retryCached(),
    );
  }

  /// 停止自动重试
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
          (row) =>
              jsonDecode(row['data'] as String) as Map<String, dynamic>,
        )
        .toList();

    try {
      await ApiClient().dio.post<Map<String, dynamic>>(
        ApiEndpoints.trailPointsBatch,
        data: {'points': points},
      );

      // 上传成功，删除缓存
      final ids = rows.map((r) => r['id'] as int).toList();
      await _db!.delete(
        _tableName,
        where: 'id IN (${ids.join(",")})',
      );
      debugPrint('[Trail] 重试成功，同步 ${ids.length} 个缓存点');
    } catch (e) {
      debugPrint('[Trail] 重试失败，稍后再试: $e');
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

  /// 从后端获取轨迹点列表
  Future<List<TrailPointData>> fetchFromServer({
    required DateTime startTime,
    required DateTime endTime,
    int page = 1,
    int size = 200,
  }) async {
    try {
      final response = await ApiClient().dio.get<Map<String, dynamic>>(
        ApiEndpoints.trailPoints,
        queryParameters: {
          'start_time': startTime.toIso8601String(),
          'end_time': endTime.toIso8601String(),
          'page': page,
          'size': size,
        },
      );

      final data = response.data;
      if (data == null) return [];

      // 解析 ResponseSchemaModel[PageData[GetTrailPointDetail]]
      final body = data['data'] as Map<String, dynamic>?;
      if (body == null) return [];

      final items = body['items'] as List? ?? [];
      return items
          .map((e) => TrailPointData.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[Trail] 从服务器获取数据失败: $e');
      return [];
    }
  }

  /// 获取本地缓存的轨迹点（未同步的）
  Future<List<TrailPointData>> getCachedPoints() async {
    if (_db == null) await init();

    final rows = await _db!.query(
      _tableName,
      orderBy: 'id DESC',
    );

    return rows.map((row) {
      final data =
          jsonDecode(row['data'] as String) as Map<String, dynamic>;
      return TrailPointData.fromJson(data);
    }).toList();
  }

  /// 获取合并后的轨迹点（后端 + 本地未同步）
  Future<List<TrailPointData>> getMergedPoints({
    required DateTime date,
    DateTime? endDate,
  }) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final end = endDate ?? date;
    final endOfDay = DateTime(end.year, end.month, end.day)
        .add(const Duration(days: 1));

    // 并行获取
    final results = await Future.wait([
      fetchFromServer(startTime: startOfDay, endTime: endOfDay),
      getCachedPoints(),
    ]);

    final serverPoints = results[0];
    final cachedPoints = results[1];

    // 合并：后端数据 + 未同步的本地缓存
    final merged = <TrailPointData>[...serverPoints, ...cachedPoints];

    // 按时间倒序
    merged.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));

    return merged;
  }

  /// 释放资源
  void dispose() {
    stopAutoRetry();
    _db?.close();
  }
}
