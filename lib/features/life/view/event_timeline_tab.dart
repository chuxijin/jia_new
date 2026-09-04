import 'dart:async';

import 'package:flutter/material.dart';

import 'package:jia/core/theme/app_colors.dart';
import 'package:jia/core/ui/snackbar_service.dart';
import 'package:jia/core/widgets/micro_interactions/micro_interactions.dart';
import 'package:jia/features/life/data/life_repository.dart';
import 'package:jia/features/life/model/life_models.dart';
import 'package:jia/features/life/view/event_edit_page.dart';

/// 事件时间线 Tab（某日事件树: 如 旅行 > 坐车/吃饭）
class EventTimelineTab extends StatefulWidget {
  const EventTimelineTab({super.key});

  @override
  State<EventTimelineTab> createState() => _EventTimelineTabState();
}

class _EventTimelineTabState extends State<EventTimelineTab>
    with AutomaticKeepAliveClientMixin {
  final _repository = LifeRepository.instance;

  DateTime _selectedDate = DateTime.now();
  List<LifeEvent> _events = [];
  bool _isLoading = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    unawaited(_loadEvents());
  }

  Future<void> _loadEvents() async {
    setState(() => _isLoading = true);
    final tree = await _repository.getEventTree(_selectedDate);
    if (mounted) {
      setState(() {
        _events = tree;
        _isLoading = false;
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null && picked != _selectedDate) {
      _selectedDate = picked;
      await _loadEvents();
    }
  }

  Future<void> _createEvent() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EventEditPage(day: _selectedDate),
      ),
    );
    if (created == true) {
      await _loadEvents();
    }
  }

  Future<void> _editEvent(LifeEvent event) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EventEditPage(day: _selectedDate, event: event),
      ),
    );
    if (updated == true) {
      await _loadEvents();
    }
  }

  Future<void> _deleteEvent(LifeEvent event) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除事件'),
        content: Text(
          event.children.isNotEmpty
              ? '「${event.title}」包含 ${event.children.length} 个子事件，将一并删除，确定吗？'
              : '确定删除「${event.title}」吗？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _repository.deleteEvent(event.id);
      showSnackbar(SnackbarMessage.success(title: '已删除', description: event.title));
      await _loadEvents();
    } catch (_) {
      showSnackbar(SnackbarMessage.error(title: '删除失败，请重试'));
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

    return Stack(
      children: [
        Column(
          children: [
            // 顶部操作栏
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
                  const SizedBox(width: 8),
                  Text(
                    '${_totalCount(_events)} 条',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: colorScheme.outline),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: _loadEvents,
                    icon: const Icon(Icons.refresh, size: 20),
                    tooltip: '刷新',
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // 事件树列表（骨架屏 → 内容交叉渐变）
            Expanded(
              child: ShimmerCrossfade(
                isLoading: _isLoading,
                skeleton: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
                  itemCount: 5,
                  separatorBuilder: (_, __) => const SizedBox(height: 4),
                  itemBuilder: (_, __) => _buildEventSkeleton(),
                ),
                child: _events.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.event_note_outlined,
                              size: 48,
                              color: colorScheme.outline.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              isToday ? '还没有记录\n点击右下角 + 记一件事' : '该日期暂无事件',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: colorScheme.outline),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadEvents,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
                          itemCount: _events.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 4),
                          itemBuilder: (context, index) => _buildEventCard(
                            _events[index],
                            isTopLevel: true,
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),

        // FAB（弹簧按压反馈, 与健康页一致的小米蓝圆角风格）
        Positioned(
          right: 16,
          bottom: 16,
          child: SpringTouch(
            onTap: _createEvent,
            child: FloatingActionButton.extended(
              heroTag: 'life_timeline_fab_unique',
              onPressed: _createEvent,
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              icon: const Icon(Icons.add, size: 24),
              label: const Text('记一笔'),
            ),
          ),
        ),
      ],
    );
  }

  /// 事件卡片骨架占位（与真实卡片 1:1 对齐）
  Widget _buildEventSkeleton() {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ShimmerBox(width: 28, height: 28, borderRadius: 14),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBox(height: 16, borderRadius: 4),
                  const SizedBox(height: 8),
                  ShimmerBox(height: 11, borderRadius: 4),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _totalCount(List<LifeEvent> events) {
    var count = events.length;
    for (final e in events) {
      count += e.children.length;
    }
    return count;
  }

  Widget _buildEventCard(LifeEvent event, {bool isTopLevel = false}) {
    final colorScheme = Theme.of(context).colorScheme;

    return SpringTouch(
      onTap: () => _editEvent(event),
      onLongPress: () => _deleteEvent(event),
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: isTopLevel
            ? colorScheme.surface
            : colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: isTopLevel
              ? BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5))
              : BorderSide.none,
        ),
        child: Column(
          children: [
            _buildEventTile(event, isTopLevel: isTopLevel),
            // 子事件（嵌套缩进）
            for (final child in event.children)
              Padding(
                padding: const EdgeInsets.only(left: 28),
                child: _buildEventTile(child),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventTile(LifeEvent event, {bool isTopLevel = false}) {
    final colorScheme = Theme.of(context).colorScheme;
    final timeStr = _formatTime(event.startedAt);
    // 时间段: 已结束显示区间, 进行中显示 "xx - 进行中"
    final timeRange = event.isDuration
        ? (event.endedAt != null
              ? '$timeStr - ${_formatTime(event.endedAt!)}'
              : '$timeStr - 进行中')
        : timeStr;

    // 点击/长按由外层 SpringTouch 接管(弹簧按压反馈)
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
            // 时间点/时间段图标
            CircleAvatar(
              radius: 14,
              backgroundColor: event.isDuration
                  ? colorScheme.primaryContainer
                  : colorScheme.secondaryContainer,
              child: Icon(
                event.isDuration
                    ? (isTopLevel ? Icons.timeline : Icons.subdirectory_arrow_right)
                    : Icons.fiber_manual_record,
                size: isTopLevel ? 14 : 10,
                color: event.isDuration
                    ? colorScheme.onPrimaryContainer
                    : colorScheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(width: 10),

            // 内容
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (event.emoji != null) ...[
                        Text(event.emoji!, style: const TextStyle(fontSize: 15)),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Text(
                          event.title,
                          style: TextStyle(
                            fontSize: isTopLevel ? 15 : 14,
                            fontWeight: isTopLevel ? FontWeight.w600 : FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (event.category != null) ...[
                        const SizedBox(width: 6),
                        _tag(event.category!, colorScheme.primaryContainer,
                            colorScheme.onPrimaryContainer),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule,
                        size: 12,
                        color: colorScheme.outline,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        timeRange,
                        style: TextStyle(
                          fontSize: 11,
                          color: colorScheme.outline,
                        ),
                      ),
                      // 时间段事件显示时长/进行中徽章
                      if (event.isDuration) ...[
                        const SizedBox(width: 6),
                        if (event.duration != null)
                          _tag(
                            _formatDuration(event.duration!),
                            colorScheme.secondaryContainer,
                            colorScheme.onSecondaryContainer,
                          )
                        else
                          _tag(
                            '● 进行中',
                            colorScheme.tertiaryContainer,
                            colorScheme.onTertiaryContainer,
                          ),
                      ],
                      if (event.displayLocation != null) ...[
                        const SizedBox(width: 10),
                        Icon(
                          Icons.place_outlined,
                          size: 12,
                          color: colorScheme.outline,
                        ),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            event.displayLocation!,
                            style: TextStyle(
                              fontSize: 11,
                              color: colorScheme.outline,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                  // 备注摘要（首行预览）
                  if (event.content != null && event.content!.trim().isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      event.content!.trim(),
                      style: TextStyle(
                        fontSize: 11,
                        color: colorScheme.onSurfaceVariant,
                        height: 1.3,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  // 信息条: 天气/步数/设备状态/心理状态/标签/附件, 有则显示
                  if (_hasMeta(event)) ...[
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (event.weather != null)
                          _tag('🌤 ${event.weather!.summary}',
                              colorScheme.surfaceContainerHighest,
                              colorScheme.onSurfaceVariant),
                        if (event.stepCount != null)
                          _tag('👣 ${_formatSteps(event.stepCount!)}',
                              colorScheme.surfaceContainerHighest,
                              colorScheme.onSurfaceVariant),
                        if (event.batteryLevel != null)
                          _tag(
                              '🔋 ${event.batteryLevel}%${event.batteryLevel! <= 20 ? ' 低电量' : ''}',
                              event.batteryLevel! <= 20
                                  ? colorScheme.errorContainer
                                  : colorScheme.surfaceContainerHighest,
                              event.batteryLevel! <= 20
                                  ? colorScheme.onErrorContainer
                                  : colorScheme.onSurfaceVariant),
                        if (event.wifiSsid != null)
                          _tag('📶 ${event.wifiSsid}',
                              colorScheme.surfaceContainerHighest,
                              colorScheme.onSurfaceVariant),
                        if (event.moodScore != null)
                          _tag('心情 ${event.moodScore}',
                              colorScheme.tertiaryContainer,
                              colorScheme.onTertiaryContainer),
                        if (event.energyScore != null)
                          _tag('精力 ${event.energyScore}',
                              colorScheme.tertiaryContainer,
                              colorScheme.onTertiaryContainer),
                        if (event.stressLevel != null)
                          _tag('压力 ${event.stressLevel}',
                              colorScheme.errorContainer,
                              colorScheme.onErrorContainer),
                        for (final tag in (event.tags ?? []).take(3))
                          _tag('#$tag', colorScheme.secondaryContainer,
                              colorScheme.onSecondaryContainer),
                        if (event.attachments.isNotEmpty)
                          _tag(
                              '📎 ${event.attachments.length}${event.attachments.any((a) => a.isAudio) ? ' 含录音' : ''}',
                              colorScheme.primaryContainer,
                              colorScheme.onPrimaryContainer),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // 子事件数量角标
            if (isTopLevel && event.children.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '+${event.children.length}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
          ],
        ),
    );
  }

  bool _hasMeta(LifeEvent event) =>
      event.moodScore != null ||
      event.energyScore != null ||
      event.stressLevel != null ||
      event.weather != null ||
      event.stepCount != null ||
      event.batteryLevel != null ||
      event.wifiSsid != null ||
      event.attachments.isNotEmpty ||
      (event.tags?.isNotEmpty ?? false);

  /// 步数人性化显示（如 12345 → "1.2万步"）
  String _formatSteps(int steps) {
    if (steps >= 10000) return '${(steps / 10000).toStringAsFixed(1)}万步';
    return '$steps步';
  }

  Widget _tag(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, color: fg, fontWeight: FontWeight.w500),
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
        '${time.minute.toString().padLeft(2, '0')}';
  }

  /// 时长人性化显示（如 "2小时30分" / "45分钟" / "1天3小时"）
  String _formatDuration(Duration d) {
    if (d.inMinutes < 1) return '刚刚';
    if (d.inMinutes < 60) return '${d.inMinutes}分钟';
    if (d.inHours < 24) {
      final h = d.inHours;
      final m = d.inMinutes % 60;
      return m == 0 ? '$h小时' : '$h小时$m分';
    }
    final days = d.inDays;
    final h = d.inHours % 24;
    return h == 0 ? '$days天' : '$days天$h小时';
  }
}
