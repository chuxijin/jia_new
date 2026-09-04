import 'dart:async';
import 'dart:math';

import 'package:amap_map/amap_map.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:x_amap_base/x_amap_base.dart';

import 'package:jia/features/life/data/life_repository.dart';
import 'package:jia/features/life/model/life_trail_point.dart';
import 'package:jia/features/life/service/life_collector.dart';

/// 轨迹地图 Tab（日期范围 + 轨迹回放）
class TrailMapTab extends StatefulWidget {
  const TrailMapTab({super.key});

  @override
  State<TrailMapTab> createState() => _TrailMapTabState();
}

class _TrailMapTabState extends State<TrailMapTab>
    with AutomaticKeepAliveClientMixin {
  final _collector = LifeCollector.instance;
  final _repository = LifeRepository.instance;

  AMapController? _mapController;
  StreamSubscription<LifeTrailPoint>? _pointSub;

  // 日期范围
  late DateTimeRange _dateRange;
  List<LifeTrailPoint> _points = [];
  bool _isLoading = false;

  // 地图状态
  MapType _mapType = MapType.normal;
  bool _trafficEnabled = false;

  // 回放状态
  bool _isPlaying = false;
  int _playIndex = 0;
  Timer? _playTimer;
  double _playSpeed = 1.0; // 1x, 2x, 4x

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _dateRange = DateTimeRange(start: now, end: now);

    // 高德隐私协议已在 bootstrap() 启动时完成(须先于地图引擎初始化)

    unawaited(_loadPoints());
    _pointSub = _collector.pointStream.listen(_onNewPoint);
  }

  @override
  void dispose() {
    _pointSub?.cancel();
    _stopPlayback();
    super.dispose();
  }

  // ─── 数据加载 ────────────────────────────────────

  Future<void> _loadPoints() async {
    setState(() => _isLoading = true);
    _stopPlayback();
    await _repository.init();
    final merged = await _repository.getMergedPoints(
      date: _dateRange.start,
      endDate: _dateRange.end,
    );
    if (mounted) {
      setState(() {
        _points = merged;
        _isLoading = false;
      });
      _fitMapToPoints();
    }
  }

  void _onNewPoint(LifeTrailPoint point) {
    final now = DateTime.now();
    final inRange =
        !now.isBefore(_dateRange.start) &&
        !now.isAfter(_dateRange.end.add(const Duration(days: 1)));
    if (inRange && mounted && !_isPlaying) {
      setState(() => _points.insert(0, point));
    }
  }

  // ─── 日期范围选择 ────────────────────────────────

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _dateRange,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      helpText: '选择轨迹日期范围',
      saveText: '确定',
      locale: const Locale('zh', 'CN'),
    );
    if (picked != null) {
      _dateRange = picked;
      await _loadPoints();
    }
  }

  // ─── 地图视野 ────────────────────────────────────

  List<LifeTrailPoint> get _sortedPoints {
    final sorted = List<LifeTrailPoint>.from(_points)
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    return sorted;
  }

  void _fitMapToPoints() {
    if (_mapController == null || _points.isEmpty) return;

    if (_points.length == 1) {
      _mapController!.moveCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(_points.first.latitude, _points.first.longitude),
          16,
        ),
      );
      return;
    }

    var minLat = _points.first.latitude;
    var maxLat = _points.first.latitude;
    var minLng = _points.first.longitude;
    var maxLng = _points.first.longitude;

    for (final p in _points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    _mapController!.moveCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        40,
      ),
    );
  }

  // ─── 轨迹回放 ────────────────────────────────────

  void _togglePlayback() {
    if (_isPlaying) {
      _pausePlayback();
    } else {
      _startPlayback();
    }
  }

  void _startPlayback() {
    final sorted = _sortedPoints;
    if (sorted.length < 2) return;

    // 如果播完了，从头开始
    if (_playIndex >= sorted.length - 1) {
      _playIndex = 0;
    }

    setState(() => _isPlaying = true);

    // 每帧间隔 = 基础 100ms / 倍速
    final intervalMs = (100 / _playSpeed).round();
    _playTimer = Timer.periodic(Duration(milliseconds: intervalMs), (timer) {
      if (_playIndex >= sorted.length - 1) {
        _pausePlayback();
        return;
      }

      setState(() => _playIndex++);

      // 镜头跟随
      final p = sorted[_playIndex];
      _mapController?.moveCamera(
        CameraUpdate.newLatLng(LatLng(p.latitude, p.longitude)),
      );
    });
  }

  void _pausePlayback() {
    _playTimer?.cancel();
    _playTimer = null;
    if (mounted) setState(() => _isPlaying = false);
  }

  void _stopPlayback() {
    _playTimer?.cancel();
    _playTimer = null;
    _playIndex = 0;
    _isPlaying = false;
  }

  void _cycleSpeed() {
    setState(() {
      if (_playSpeed == 1.0) {
        _playSpeed = 2.0;
      } else if (_playSpeed == 2.0) {
        _playSpeed = 4.0;
      } else {
        _playSpeed = 1.0;
      }
    });

    // 如果正在播放，重新启动以应用新速度
    if (_isPlaying) {
      _pausePlayback();
      _startPlayback();
    }
  }

  // ─── 点击交互 ────────────────────────────────────

  void _onMapTap(LatLng position) {
    if (_points.isEmpty || _isPlaying) return;

    LifeTrailPoint? nearest;
    var minDist = double.infinity;

    for (final p in _points) {
      final dist = _haversine(
        position.latitude,
        position.longitude,
        p.latitude,
        p.longitude,
      );
      if (dist < minDist) {
        minDist = dist;
        nearest = p;
      }
    }

    if (nearest == null || minDist > 50) return;
    _showPointCard(nearest);
  }

  void _showPointCard(LifeTrailPoint point) {
    final colorScheme = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  point.isMoving ? Icons.directions_walk : Icons.location_on,
                  color: colorScheme.primary,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    point.displayLocation ?? '未知位置',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  _formatTimeFull(point.recordedAt),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colorScheme.outline),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (point.accuracy != null)
                  _chip('精度 ${point.accuracy!.toStringAsFixed(0)}m'),
                if (point.altitude != null && point.altitude != 0)
                  _chip('海拔 ${point.altitude!.toStringAsFixed(0)}m'),
                if (point.speed != null && point.speed! > 0)
                  _chip('${point.speed!.toStringAsFixed(1)} m/s'),
                if (point.batteryLevel != null)
                  _chip('🔋 ${point.batteryLevel}%'),
                if (point.wifiSsid != null) _chip('📶 ${point.wifiSsid}'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label, style: const TextStyle(fontSize: 11)),
    );
  }

  double _haversine(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371000.0;
    final dLat = (lat2 - lat1) * pi / 180;
    final dLon = (lon2 - lon1) * pi / 180;
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180) *
            cos(lat2 * pi / 180) *
            sin(dLon / 2) *
            sin(dLon / 2);
    return r * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  // ─── 构建 UI ────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final colorScheme = Theme.of(context).colorScheme;
    final sorted = _sortedPoints;

    // 回放模式：只绘制到当前播放位置
    final visiblePoints = _isPlaying || _playIndex > 0
        ? sorted.take(_playIndex + 1).toList()
        : sorted;

    final polylineCoords = visiblePoints
        .map((p) => LatLng(p.latitude, p.longitude))
        .toList();

    // 标记
    final markers = <Marker>{};
    if (visiblePoints.isNotEmpty) {
      // 起点
      markers.add(
        Marker(
          position: LatLng(
            visiblePoints.first.latitude,
            visiblePoints.first.longitude,
          ),
          infoWindow: InfoWindow(
            title: '起点',
            snippet: _formatTimeFull(visiblePoints.first.recordedAt),
          ),
        ),
      );

      // 回放中：当前位置标记
      if ((_isPlaying || _playIndex > 0) && visiblePoints.length > 1) {
        final current = visiblePoints.last;
        markers.add(
          Marker(
            position: LatLng(current.latitude, current.longitude),
            infoWindow: InfoWindow(
              title: current.address ?? '当前位置',
              snippet: _formatTimeFull(current.recordedAt),
            ),
          ),
        );
      } else if (!_isPlaying && _playIndex == 0 && sorted.length > 1) {
        // 非回放：终点
        markers.add(
          Marker(
            position: LatLng(sorted.last.latitude, sorted.last.longitude),
            infoWindow: InfoWindow(
              title: '终点',
              snippet: _formatTimeFull(sorted.last.recordedAt),
            ),
          ),
        );
      }
    }

    // 轨迹线
    final polylines = <Polyline>{};
    if (polylineCoords.length >= 2) {
      polylines.add(
        Polyline(
          points: polylineCoords,
          color: colorScheme.primary,
          width: 6,
          capType: CapType.round,
          joinType: JoinType.round,
        ),
      );
    }

    return Stack(
      children: [
        Column(
          children: [
            // 顶部：日期范围 + 播放按钮
            _buildTopBar(colorScheme, sorted),
            const Divider(height: 1),

            // 地图
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : AMapWidget(
                      initialCameraPosition: CameraPosition(
                        target: sorted.isNotEmpty
                            ? LatLng(
                                sorted.last.latitude,
                                sorted.last.longitude,
                              )
                            : const LatLng(30.27, 120.37),
                        zoom: 15,
                      ),
                      mapType: _mapType,
                      trafficEnabled: _trafficEnabled,
                      compassEnabled: true,
                      scaleEnabled: true,
                      zoomGesturesEnabled: true,
                      scrollGesturesEnabled: true,
                      rotateGesturesEnabled: true,
                      tiltGesturesEnabled: true,
                      gestureRecognizers:
                          <Factory<OneSequenceGestureRecognizer>>{
                            Factory<OneSequenceGestureRecognizer>(
                              () => EagerGestureRecognizer(),
                            ),
                          },
                      myLocationStyleOptions: MyLocationStyleOptions(
                        true,
                        circleFillColor: Colors.transparent,
                        circleStrokeColor: Colors.transparent,
                        circleStrokeWidth: 0,
                      ),
                      markers: markers,
                      polylines: polylines,
                      onTap: _onMapTap,
                      onMapCreated: (controller) {
                        _mapController = controller;
                        _fitMapToPoints();
                      },
                    ),
            ),

            // 回放进度条（播放时显示）
            if ((_isPlaying || _playIndex > 0) && sorted.length > 1)
              _buildPlaybackBar(colorScheme, sorted),
          ],
        ),

        // 右侧浮动按钮
        Positioned(
          right: 12,
          bottom: (_isPlaying || _playIndex > 0) ? 180 : 120,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _floatingBtn(
                icon: Icons.gps_fixed,
                tooltip: '定位到轨迹',
                onPressed: _fitMapToPoints,
              ),
              const SizedBox(height: 8),
              _floatingBtn(
                icon: _mapType == MapType.normal
                    ? Icons.satellite_alt
                    : Icons.map,
                tooltip: _mapType == MapType.normal ? '卫星图' : '标准图',
                onPressed: () => setState(() {
                  _mapType = _mapType == MapType.normal
                      ? MapType.satellite
                      : MapType.normal;
                }),
              ),
              const SizedBox(height: 8),
              _floatingBtn(
                icon: Icons.traffic,
                tooltip: _trafficEnabled ? '关闭路况' : '路况',
                active: _trafficEnabled,
                onPressed: () =>
                    setState(() => _trafficEnabled = !_trafficEnabled),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar(ColorScheme colorScheme, List<LifeTrailPoint> sorted) {
    final isSameDay =
        _dateRange.start.year == _dateRange.end.year &&
        _dateRange.start.month == _dateRange.end.month &&
        _dateRange.start.day == _dateRange.end.day;

    final now = DateTime.now();
    final isToday =
        isSameDay &&
        _dateRange.start.year == now.year &&
        _dateRange.start.month == now.month &&
        _dateRange.start.day == now.day;

    String dateLabel;
    if (isToday) {
      dateLabel = '今天';
    } else if (isSameDay) {
      dateLabel = _formatDate(_dateRange.start);
    } else {
      dateLabel =
          '${_formatDate(_dateRange.start)} ~ ${_formatDate(_dateRange.end)}';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          // 日期范围按钮
          Expanded(
            child: InkWell(
              onTap: _pickDateRange,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.date_range,
                      size: 16,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        dateLabel,
                        style: TextStyle(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(
                      Icons.arrow_drop_down,
                      size: 18,
                      color: colorScheme.outline,
                    ),
                  ],
                ),
              ),
            ),
          ),
          // 重置到今天
          if (!isToday)
            IconButton(
              onPressed: () {
                final now = DateTime.now();
                _dateRange = DateTimeRange(start: now, end: now);
                _loadPoints();
              },
              icon: const Icon(Icons.today, size: 18),
              tooltip: '回到今天',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
          const SizedBox(width: 4),
          Text(
            '${_points.length}点',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: colorScheme.outline),
          ),
          const SizedBox(width: 4),

          // 倍速按钮
          if (sorted.length >= 2)
            SizedBox(
              width: 40,
              child: InkWell(
                onTap: _cycleSpeed,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(
                    '${_playSpeed.toStringAsFixed(0)}x',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
              ),
            ),

          // 播放/暂停按钮
          if (sorted.length >= 2)
            IconButton(
              onPressed: _togglePlayback,
              icon: Icon(
                _isPlaying ? Icons.pause_circle : Icons.play_circle,
                color: colorScheme.primary,
              ),
              iconSize: 32,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              tooltip: _isPlaying ? '暂停回放' : '播放轨迹',
            ),
        ],
      ),
    );
  }

  Widget _buildPlaybackBar(
    ColorScheme colorScheme,
    List<LifeTrailPoint> sorted,
  ) {
    final current = sorted[_playIndex];
    final progress = sorted.length > 1 ? _playIndex / (sorted.length - 1) : 0.0;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      color: colorScheme.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 进度条
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            ),
            child: Slider(
              value: progress,
              onChanged: (v) {
                final idx = (v * (sorted.length - 1)).round();
                setState(() => _playIndex = idx);
                final p = sorted[idx];
                _mapController?.moveCamera(
                  CameraUpdate.newLatLng(LatLng(p.latitude, p.longitude)),
                );
              },
            ),
          ),
          // 信息行
          Row(
            children: [
              Text(
                _formatTimeFull(current.recordedAt),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  current.address ?? '',
                  style: TextStyle(fontSize: 11, color: colorScheme.outline),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${_playIndex + 1}/${sorted.length}',
                style: TextStyle(fontSize: 11, color: colorScheme.outline),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _floatingBtn({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    bool active = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      elevation: 2,
      shape: const CircleBorder(),
      color: active ? colorScheme.primaryContainer : colorScheme.surface,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(
            icon,
            size: 20,
            color: active
                ? colorScheme.onPrimaryContainer
                : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  String _formatTimeFull(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}:'
        '${time.second.toString().padLeft(2, '0')}';
  }
}
