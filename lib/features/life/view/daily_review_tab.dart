import 'dart:async';

import 'package:flutter/material.dart';

import 'package:jia/core/widgets/micro_interactions/micro_interactions.dart';
import 'package:jia/features/life/data/life_repository.dart';
import 'package:jia/features/life/model/life_models.dart';

/// 某日回顾 Tab（事件树摘要 + 统计 + 天气 + 心理状态）
class DailyReviewTab extends StatefulWidget {
  const DailyReviewTab({super.key});

  @override
  State<DailyReviewTab> createState() => _DailyReviewTabState();
}

class _DailyReviewTabState extends State<DailyReviewTab>
    with AutomaticKeepAliveClientMixin {
  final _repository = LifeRepository.instance;

  DateTime _selectedDate = DateTime.now();
  DailyReview? _review;
  bool _isLoading = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    unawaited(_loadReview());
  }

  Future<void> _loadReview() async {
    setState(() => _isLoading = true);
    final review = await _repository.getDailyReview(_selectedDate);
    if (mounted) {
      setState(() {
        _review = review;
        _isLoading = false;
      });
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
      await _loadReview();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isToday = _isToday(_selectedDate);
    final dateStr =
        '${_selectedDate.year}-'
        '${_selectedDate.month.toString().padLeft(2, '0')}-'
        '${_selectedDate.day.toString().padLeft(2, '0')}';

    return Column(
      children: [
        // 顶部日期栏
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              InkWell(
                onTap: _pickDate,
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
                        Icons.calendar_today,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isToday ? '今天' : dateStr,
                        style: TextStyle(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w500,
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
              const Spacer(),
              IconButton(
                onPressed: _loadReview,
                icon: const Icon(Icons.refresh, size: 20),
                tooltip: '刷新',
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        Expanded(
          child: _isLoading
              // 骨架屏占位（天气卡 + 统计卡 1:1 对齐）
              ? ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ShimmerBox(height: 88, borderRadius: 12),
                    const SizedBox(height: 12),
                    ShimmerBox(height: 96, borderRadius: 12),
                    const SizedBox(height: 12),
                    ShimmerBox(height: 72, borderRadius: 12),
                  ],
                )
              : _review == null
                  ? Center(
                      child: Text(
                        '加载失败，下拉重试',
                        style: TextStyle(color: colorScheme.outline),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadReview,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          // 天气卡
                          if (_review!.weather != null)
                            _weatherCard(colorScheme, _review!.weather!),
                          if (_review!.weather != null)
                            const SizedBox(height: 12),

                          // 统计卡
                          _statsCard(colorScheme),
                          const SizedBox(height: 12),

                          // 心理状态卡
                          if (_review!.moodAvg != null ||
                              _review!.energyAvg != null ||
                              _review!.stressAvg != null) ...[
                            _moodCard(colorScheme),
                            const SizedBox(height: 12),
                          ],

                          // 事件摘要
                          _eventsSummaryCard(colorScheme),
                        ],
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _weatherCard(ColorScheme colorScheme, LifeWeather weather) {
    return Card(
      elevation: 0,
      color: colorScheme.primaryContainer.withValues(alpha: 0.4),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              _weatherIcon(weather.weather),
              size: 40,
              color: colorScheme.primary,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    weather.weather,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (weather.temperature != null)
                        RollingCount(
                          value: weather.temperature!,
                          fractionDigits: 0,
                          suffix: '°C',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      if (weather.temperature != null &&
                          (weather.feelsLike != null || weather.humidity != null))
                        const SizedBox(width: 8),
                      if (weather.feelsLike != null)
                        Text(
                          '体感 ${weather.feelsLike!.round()}°',
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      if (weather.feelsLike != null && weather.humidity != null)
                        const SizedBox(width: 8),
                      if (weather.humidity != null)
                        Text(
                          '湿度 ${weather.humidity}%',
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      if (weather.windDirection != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          '${weather.windDirection}${weather.windPower ?? ""}',
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (weather.aqi != null)
              Column(
                children: [
                  Text(
                    '${weather.aqi}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: _aqiColor(colorScheme, weather.aqi!),
                    ),
                  ),
                  Text(
                    weather.airQuality ?? 'AQI',
                    style: TextStyle(
                      fontSize: 10,
                      color: colorScheme.outline,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _statsCard(ColorScheme colorScheme) {
    final review = _review!;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _statItem(
              colorScheme,
              icon: Icons.event_note,
              rollingValue: review.eventCount,
              useRolling: true,
              value: '${review.eventCount}',
              label: '事件',
            ),
            _statItem(
              colorScheme,
              icon: Icons.route,
              rollingValue: review.pointCount,
              useRolling: true,
              value: '${review.pointCount}',
              label: '轨迹点',
            ),
            _statItem(
              colorScheme,
              icon: Icons.layers,
              rollingValue: review.events.where((e) => e.children.isNotEmpty).length,
              useRolling: true,
              value: '${review.events.where((e) => e.children.isNotEmpty).length}',
              label: '组合事件',
            ),
          ],
        ),
      ),
    );
  }

  Widget _statItem(
    ColorScheme colorScheme, {
    required IconData icon,
    required String value,
    required String label,
    bool useRolling = false,
    int? rollingValue,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 22, color: colorScheme.primary),
        const SizedBox(height: 6),
        if (useRolling && rollingValue != null)
          RollingCount(
            value: rollingValue,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          )
        else
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: colorScheme.outline),
        ),
      ],
    );
  }

  Widget _moodCard(ColorScheme colorScheme) {
    final review = _review!;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (review.moodAvg != null)
              _moodBar('心情', review.moodAvg!, colorScheme.primary),
            if (review.energyAvg != null) ...[
              const SizedBox(height: 10),
              _moodBar('精力', review.energyAvg!, colorScheme.tertiary),
            ],
            if (review.stressAvg != null) ...[
              const SizedBox(height: 10),
              _moodBar('压力', review.stressAvg!, colorScheme.error),
            ],
          ],
        ),
      ),
    );
  }

  Widget _moodBar(String label, double value, Color color) {
    return Row(
      children: [
        SizedBox(
          width: 40,
          child: Text(label, style: const TextStyle(fontSize: 13)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value / 5,
              minHeight: 8,
              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 26,
          child: Text(
            value.toStringAsFixed(1),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _eventsSummaryCard(ColorScheme colorScheme) {
    final review = _review!;
    if (review.events.isEmpty) {
      return Card(
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              '当天没有事件记录',
              style: TextStyle(color: colorScheme.outline),
            ),
          ),
        ),
      );
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('当日概览', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            for (final event in review.events)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 44,
                      child: Text(
                        _formatTime(event.startedAt),
                        style: TextStyle(
                          fontSize: 11,
                          color: colorScheme.outline,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${event.isDuration ? "▸" : "·"} ${event.title}'
                            '${event.children.isNotEmpty ? "（含 ${event.children.length} 项）" : ""}',
                            style: const TextStyle(fontSize: 13),
                          ),
                          for (final child in event.children)
                            Padding(
                              padding: const EdgeInsets.only(left: 12, top: 2),
                              child: Text(
                                '· ${child.title}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  IconData _weatherIcon(String weather) {
    if (weather.contains('雷')) return Icons.thunderstorm;
    if (weather.contains('雨')) return Icons.umbrella;
    if (weather.contains('雪')) return Icons.ac_unit;
    if (weather.contains('雾') || weather.contains('霾')) return Icons.blur_on;
    if (weather.contains('云')) return Icons.cloud;
    if (weather.contains('阴')) return Icons.cloud_outlined;
    if (weather.contains('晴')) return Icons.wb_sunny;
    return Icons.cloud_queue;
  }

  Color _aqiColor(ColorScheme colorScheme, int aqi) {
    if (aqi <= 50) return Colors.green;
    if (aqi <= 100) return Colors.orange;
    if (aqi <= 150) return Colors.redAccent;
    return colorScheme.error;
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }
}
