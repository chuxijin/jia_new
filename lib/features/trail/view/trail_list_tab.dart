import 'dart:async';

import 'package:flutter/material.dart';

import 'package:jia/features/trail/data/trail_repository.dart';
import 'package:jia/features/trail/service/trail_collector.dart';

/// 轨迹记录列表 Tab
class TrailListTab extends StatefulWidget {
  const TrailListTab({super.key});

  @override
  State<TrailListTab> createState() => _TrailListTabState();
}

class _TrailListTabState extends State<TrailListTab>
    with AutomaticKeepAliveClientMixin {
  final _collector = TrailCollector.instance;
  final _repository = TrailRepository.instance;
  StreamSubscription<TrailPointData>? _pointSub;

  DateTime _selectedDate = DateTime.now();
  final List<TrailPointData> _points = [];
  int _cachedCount = 0;
  bool _isLoading = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    unawaited(_init());
  }

  Future<void> _init() async {
    await _repository.init();
    await _loadPoints();

    // 监听新采集的点
    _pointSub = _collector.pointStream.listen(_onNewPoint);
  }

  @override
  void dispose() {
    _pointSub?.cancel();
    super.dispose();
  }

  /// 加载轨迹点（后端 + 本地缓存合并）
  Future<void> _loadPoints() async {
    setState(() => _isLoading = true);
    final merged = await _repository.getMergedPoints(date: _selectedDate);
    _cachedCount = await _repository.getCachedCount();
    if (mounted) {
      setState(() {
        _points
          ..clear()
          ..addAll(merged);
        _isLoading = false;
      });
    }
  }

  void _onNewPoint(TrailPointData point) {
    // Online-First：立即上传
    unawaited(_repository.uploadPoint(point));

    // 今天的点实时插入列表
    final now = DateTime.now();
    if (_selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day) {
      if (mounted) {
        setState(() => _points.insert(0, point));
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      _selectedDate = picked;
      await _loadPoints();
    }
  }

  Future<void> _toggleCollecting() async {
    if (_collector.isCollecting) {
      _collector.stop();
      _repository.stopAutoRetry();
    } else {
      await _collector.start();
      _repository.startAutoRetry();
    }
    if (mounted) setState(() {});
  }

  Future<void> _retrySync() async {
    setState(() => _isLoading = true);
    await _repository.retryCached();
    await _loadPoints();
  }

  void _showPointDetail(TrailPointData point) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => _PointDetailSheet(point: point),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isToday = _isToday(_selectedDate);
    final dateStr = '${_selectedDate.year}-'
        '${_selectedDate.month.toString().padLeft(2, '0')}-'
        '${_selectedDate.day.toString().padLeft(2, '0')}';

    return Column(
      children: [
        // 顶部操作栏
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              // 日期选择
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.calendar_today,
                          size: 16, color: colorScheme.primary),
                      const SizedBox(width: 6),
                      Text(
                        isToday ? '今天' : dateStr,
                        style: TextStyle(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Icon(Icons.arrow_drop_down,
                          size: 18, color: colorScheme.outline),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${_points.length} 条',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: colorScheme.outline),
              ),
              const Spacer(),
              // 未同步指示
              if (_cachedCount > 0)
                TextButton.icon(
                  onPressed: _isLoading ? null : _retrySync,
                  icon: const Icon(Icons.sync_problem, size: 16),
                  label: Text('$_cachedCount 未同步',
                      style: const TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(
                    foregroundColor: colorScheme.error,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
              // 采集开关
              FilledButton.tonalIcon(
                onPressed: () => unawaited(_toggleCollecting()),
                icon: Icon(
                  _collector.isCollecting ? Icons.stop : Icons.play_arrow,
                  size: 18,
                ),
                label: Text(
                  _collector.isCollecting
                      ? '${_collector.currentIntervalSec}s'
                      : '采集',
                  style: const TextStyle(fontSize: 12),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _collector.isCollecting
                      ? colorScheme.errorContainer
                      : colorScheme.primaryContainer,
                  foregroundColor: _collector.isCollecting
                      ? colorScheme.onErrorContainer
                      : colorScheme.onPrimaryContainer,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  minimumSize: const Size(0, 36),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // 列表
        Expanded(
          child: _isLoading && _points.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : _points.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.location_off_outlined,
                              size: 48,
                              color:
                                  colorScheme.outline.withValues(alpha: 0.5)),
                          const SizedBox(height: 12),
                          Text(
                            isToday
                                ? '还没有轨迹数据\n点击右上角「采集」开始记录'
                                : '该日期暂无数据',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: colorScheme.outline),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadPoints,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemCount: _points.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, indent: 56),
                        itemBuilder: (context, index) =>
                            _buildPointTile(_points[index]),
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _buildPointTile(TrailPointData point) {
    final colorScheme = Theme.of(context).colorScheme;
    final timeStr = _formatTime(point.recordedAt);

    return ListTile(
      dense: true,
      onTap: () => _showPointDetail(point),
      leading: CircleAvatar(
        radius: 16,
        backgroundColor: point.isMoving
            ? colorScheme.primaryContainer
            : colorScheme.surfaceContainerHighest,
        child: Icon(
          point.isMoving ? Icons.directions_walk : Icons.location_on,
          size: 16,
          color: point.isMoving
              ? colorScheme.onPrimaryContainer
              : colorScheme.outline,
        ),
      ),
      title: Text(
        point.locationName ?? point.address ?? '未知位置',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 14),
      ),
      subtitle: Text(
        '${point.longitude.toStringAsFixed(4)}, '
        '${point.latitude.toStringAsFixed(4)}'
        '${point.accuracy != null ? '  精度${point.accuracy!.toStringAsFixed(0)}m' : ''}',
        style: TextStyle(fontSize: 11, color: colorScheme.outline),
      ),
      trailing: Text(
        timeStr,
        style: TextStyle(fontSize: 12, color: colorScheme.outline),
      ),
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}:'
        '${time.second.toString().padLeft(2, '0')}';
  }
}

/// 轨迹点详情底部弹窗（完整字段）
class _PointDetailSheet extends StatelessWidget {
  const _PointDetailSheet({required this.point});

  final TrailPointData point;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 拖拽指示条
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
            const SizedBox(height: 16),

            // 标题行
            Row(
              children: [
                Icon(
                  point.isMoving ? Icons.directions_walk : Icons.location_on,
                  color: colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  point.isMoving ? '移动中' : '静止',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Spacer(),
                Text(
                  _formatDateTime(point.recordedAt),
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: colorScheme.outline),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 位置信息
            _section(context, '位置信息'),
            if (point.locationName != null)
              _row(context, 'POI', point.locationName!),
            if (point.aoiName != null) _row(context, 'AOI', point.aoiName!),
            if (point.address != null) _row(context, '地址', point.address!),
            _row(
              context,
              '经纬度',
              '${point.longitude.toStringAsFixed(6)}, '
                  '${point.latitude.toStringAsFixed(6)}',
            ),

            // 区域
            if (point.province != null || point.city != null) ...[
              _row(
                context,
                '区域',
                [point.province, point.city, point.district]
                    .where((s) => s != null && s.isNotEmpty)
                    .join(' '),
              ),
            ],
            if (point.street != null)
              _row(
                context,
                '街道',
                '${point.street}${point.streetNum ?? ''}',
              ),

            const Divider(height: 20),

            // 定位质量
            _section(context, '定位质量'),
            if (point.accuracy != null)
              _row(context, '精度', '${point.accuracy!.toStringAsFixed(1)} 米'),
            if (point.altitude != null)
              _row(context, '海拔', '${point.altitude!.toStringAsFixed(1)} 米'),
            if (point.speed != null)
              _row(context, '速度', '${point.speed!.toStringAsFixed(1)} m/s'),
            if (point.bearing != null)
              _row(context, '方向', '${point.bearing!.toStringAsFixed(0)}°'),
            if (point.provider != null) _row(context, '来源', point.provider!),
            _row(context, '间隔', '${point.intervalUsed} 秒'),

            // 设备环境
            if (point.batteryLevel != null ||
                point.wifiSsid != null ||
                point.stepCount != null ||
                point.weather != null) ...[
              const Divider(height: 20),
              _section(context, '设备环境'),
              if (point.batteryLevel != null)
                _row(context, '电量', '${point.batteryLevel}%'),
              if (point.wifiSsid != null)
                _row(context, 'WiFi', point.wifiSsid!),
              if (point.stepCount != null)
                _row(context, '步数', '${point.stepCount}'),
              if (point.weather != null) _row(context, '天气', point.weather!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _section(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 56,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  ),
            ),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime t) {
    return '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}:'
        '${t.second.toString().padLeft(2, '0')}';
  }
}
