import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'package:jia/core/ui/snackbar_service.dart';
import 'package:jia/core/widgets/micro_interactions/micro_interactions.dart';
import 'package:jia/features/life/data/life_repository.dart';
import 'package:jia/features/life/model/life_models.dart';
import 'package:jia/features/life/service/amap_location_service.dart';
import 'package:jia/features/life/service/life_collector.dart';

/// 现代化生活事件创建/编辑页
class EventEditPage extends StatefulWidget {
  const EventEditPage({required this.day, super.key, this.event});

  /// 归属日期（决定默认时间与父事件候选）
  final DateTime day;

  /// 编辑时传入原事件
  final LifeEvent? event;

  @override
  State<EventEditPage> createState() => _EventEditPageState();
}

class _EventEditPageState extends State<EventEditPage> {
  final LifeRepository _repository = LifeRepository.instance;
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _categoryController = TextEditingController();
  final _tagInputController = TextEditingController();
  final _locationController = TextEditingController();

  late bool _isEditing;
  late int _eventType;
  late DateTime _startedAt;
  DateTime? _endedAt;
  int? _parentId;

  String? _emoji;
  int? _moodScore;
  int? _energyScore;
  int? _stressLevel;

  double? _longitude;
  double? _latitude;

  LifeWeather? _currentWeather;
  bool _fetchingWeather = false;
  bool _locationFailed = false;

  List<LifeEvent> _parentCandidates = [];
  List<LifeAttachment> _pendingAttachments = [];
  List<String> _tags = [];
  bool _saving = false;
  bool _locating = false;

  static const _emojis = [
    '😀', '😊', '🥰', '🤩', '😎', '🥳',
    '😐', '🤔', '😴', '😣', '😤', '😰',
  ];

  static const _presetCategories = [
    '💻 工作', '📚 学习', '🏃 运动', '☕ 美食',
    '✈️ 旅行', '🏠 居家', '🎮 娱乐', '🧘 冥想',
    '🛒 购物', '💤 休息',
  ];

  bool get _isChild => _parentId != null;
  bool get _isDurationEvent => _eventType == 2;

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    _isEditing = e != null;

    if (e != null) {
      _titleController.text = e.title;
      _contentController.text = e.content ?? '';
      _categoryController.text = e.category ?? '';
      _tags = List.of(e.tags ?? []);
      _locationController.text = e.locationName ?? '';
      _eventType = e.eventType;
      _startedAt = e.startedAt;
      _endedAt = e.endedAt;
      _parentId = e.parentId;
      _emoji = e.emoji;
      _moodScore = e.moodScore;
      _energyScore = e.energyScore;
      _stressLevel = e.stressLevel;
      _longitude = e.longitude;
      _latitude = e.latitude;
      _currentWeather = e.weather;
      _pendingAttachments = List.of(e.attachments);
    } else {
      final now = DateTime.now();
      final isToday = widget.day.year == now.year &&
          widget.day.month == now.month &&
          widget.day.day == now.day;
      _startedAt = isToday
          ? now
          : DateTime(widget.day.year, widget.day.month, widget.day.day, 12);
      _eventType = 1; // 默认时间点
    }

    unawaited(_loadParentCandidates());

    // 新建事件: 进页面自动获取位置与天气
    if (!_isEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_fetchLocation(silent: true));
      });
    }
  }

  Future<void> _loadParentCandidates() async {
    final events = await _repository.fetchEvents(
      startTime: DateTime(widget.day.year, widget.day.month, widget.day.day),
      endTime: DateTime(widget.day.year, widget.day.month, widget.day.day)
          .add(const Duration(days: 1)),
      eventType: 2,
      parentId: 0,
      size: 100,
    );
    var candidates = events
        .where((e) => e.id != widget.event?.id && e.parentId == null)
        .toList();

    final currentParentId = widget.event?.parentId;
    if (currentParentId != null &&
        !candidates.any((e) => e.id == currentParentId)) {
      final parent = await _repository.getEventDetail(currentParentId);
      if (parent != null && parent.parentId == null) {
        candidates = [parent, ...candidates];
      }
    }

    if (mounted) {
      setState(() => _parentCandidates = candidates);
    }
  }

  Future<void> _pickStartedAt() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startedAt,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startedAt),
    );
    if (time == null) return;
    setState(() {
      _startedAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      if (_endedAt != null && _endedAt!.isBefore(_startedAt)) {
        _endedAt = _startedAt.add(const Duration(hours: 1));
      }
    });
  }

  Future<void> _pickEndedAt() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _endedAt ?? _startedAt,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_endedAt ?? _startedAt),
    );
    if (time == null) return;
    final ended = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!ended.isBefore(_startedAt)) {
      setState(() => _endedAt = ended);
    }
  }

  Future<void> _fetchLocation({bool silent = false}) async {
    if (_locating) return;
    setState(() {
      _locating = true;
      _locationFailed = false;
    });

    final service = AmapLocationService.instance;
    final collector = LifeCollector.instance;
    final wasCollecting = collector.isCollecting;
    try {
      final hasPermission = await service.requestPermission();
      if (!hasPermission) {
        if (!silent && mounted) {
          showSnackbar(SnackbarMessage.warning(title: '未授予定位权限'));
        }
        if (mounted) setState(() => _locationFailed = true);
        return;
      }

      final completer = LocationWaiter(service).wait();
      await service.startLocation(intervalMs: 2000);
      final location = await completer;
      if (location != null && mounted) {
        setState(() {
          _longitude = location.longitude;
          _latitude = location.latitude;
          // 仅填 POI 级名; 拿不到就留空, 由后端逆地理编码补全精确名
          // (勿填 district 行政区名, 避免过粗地名覆盖 POI 精度)
          if (_locationController.text.isEmpty && location.locationName != null) {
            _locationController.text = location.locationName!;
          }
        });
        await _fetchWeather(location.longitude, location.latitude);
      } else if (mounted) {
        setState(() => _locationFailed = true);
        if (!silent) {
          showSnackbar(SnackbarMessage.error(title: '定位失败，请重试'));
        }
      }
    } on Object catch (_) {
      if (mounted) {
        setState(() => _locationFailed = true);
        if (!silent) {
          showSnackbar(SnackbarMessage.error(title: '定位失败，请重试'));
        }
      }
    } finally {
      if (wasCollecting) {
        service.stopLocation();
        await service.startLocation(
          intervalMs: collector.currentIntervalSec * 1000,
        );
      } else {
        service.stopLocation();
      }
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _fetchWeather(double longitude, double latitude) async {
    setState(() => _fetchingWeather = true);
    try {
      final weather = await _repository.fetchCurrentWeather(
        longitude,
        latitude,
      );
      if (mounted) {
        setState(() => _currentWeather = weather);
      }
    } finally {
      if (mounted) setState(() => _fetchingWeather = false);
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final xFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 2560,
      imageQuality: 85,
    );
    if (xFile == null) return;
    await _uploadFile(File(xFile.path));
  }

  Future<void> _pickMedia() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (result == null || result.files.single.path == null) return;
    await _uploadFile(File(result.files.single.path!));
  }

  Future<void> _pickVideo() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.video);
    if (result == null || result.files.single.path == null) return;
    await _uploadFile(File(result.files.single.path!));
  }

  Future<void> _uploadFile(File file) async {
    try {
      final attachment = await _repository.uploadAttachment(
        file,
        sortOrder: _pendingAttachments.length,
      );
      if (attachment != null && mounted) {
        setState(() => _pendingAttachments.add(attachment));
      }
    } on Object catch (_) {
      if (mounted) {
        showSnackbar(SnackbarMessage.error(title: '附件上传失败，请重试'));
      }
    }
  }

  Future<void> _removeAttachment(LifeAttachment attachment) async {
    if (attachment.id > 0) {
      try {
        await _repository.deleteAttachment(attachment.id);
      } on Object catch (_) {
        if (mounted) {
          showSnackbar(SnackbarMessage.error(title: '附件删除失败，请重试'));
        }
        return;
      }
    }
    if (mounted) {
      setState(() => _pendingAttachments.remove(attachment));
    }
  }

  void _addTag(String rawText) {
    final clean = rawText.replaceAll(',', ' ').replaceAll('，', ' ').trim();
    if (clean.isNotEmpty && !_tags.contains(clean)) {
      setState(() {
        _tags.add(clean);
        _tagInputController.clear();
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final newAttachments =
          _pendingAttachments.where((a) => a.id <= 0).toList();

      final event = LifeEvent(
        id: widget.event?.id ?? 0,
        title: _titleController.text.trim(),
        eventType: _eventType,
        startedAt: _startedAt,
        endedAt: _isDurationEvent ? _endedAt : null,
        parentId: _isChild ? _parentId : null,
        content: _contentController.text.trim().isEmpty
            ? null
            : _contentController.text.trim(),
        category: _categoryController.text.trim().isEmpty
            ? null
            : _categoryController.text.trim(),
        tags: _tags.isEmpty ? null : _tags,
        longitude: _longitude,
        latitude: _latitude,
        locationName: _locationController.text.trim().isEmpty
            ? null
            : _locationController.text.trim(),
        emoji: _emoji,
        moodScore: _moodScore,
        energyScore: _energyScore,
        stressLevel: _stressLevel,
      );

      if (_isEditing) {
        await _repository.updateEvent(widget.event!.id, event);
        if (newAttachments.isNotEmpty) {
          await _repository.bindAttachments(widget.event!.id, newAttachments);
        }
      } else {
        final id = await _repository.createEvent(
          event,
          attachments: newAttachments,
        );
        if (id == null) {
          if (mounted) {
            showSnackbar(SnackbarMessage.error(title: '保存失败，请重试'));
          }
          return;
        }
      }
      if (mounted) Navigator.pop(context, true);
    } on Object catch (e) {
      showSnackbar(SnackbarMessage.error(title: '保存失败', description: '$e'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _categoryController.dispose();
    _tagInputController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final bg = isDark ? const Color(0xFF121214) : const Color(0xFFF6F7FA);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        scrolledUnderElevation: 0,
        backgroundColor: bg,
        title: Text(
          _isEditing ? '编辑事件' : '记一件事',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 17),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.tonal(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                      '保存',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          children: [
            // 1. 核心 Hero 输入卡片（Emoji + 标题 + 备注）
            _buildHeroInputCard(isDark, colorScheme),
            const SizedBox(height: 14),

            // 2. 时间与模式选择胶囊卡片
            _buildTimeAndModeCard(isDark, colorScheme),
            const SizedBox(height: 14),

            // 3. 分类与标签卡片
            _buildCategoryAndTagsCard(isDark, colorScheme),
            const SizedBox(height: 14),

            // 4. 环境足迹卡片（地点 + 天气）
            _buildAmbientLocationCard(isDark, colorScheme),
            const SizedBox(height: 14),

            // 5. 情绪与身心状态面板
            _buildWellbeingCard(isDark, colorScheme),
            const SizedBox(height: 14),

            // 6. 多媒体附件画廊
            _buildMediaGalleryCard(isDark, colorScheme),
            const SizedBox(height: 14),

            // 7. 父事件层级关联（如存在候选）
            if (_parentCandidates.isNotEmpty) ...[
              _buildParentEventCard(isDark, colorScheme),
              const SizedBox(height: 14),
            ],

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  /// 1. 核心 Hero 输入卡片
  Widget _buildHeroInputCard(bool isDark, ColorScheme colorScheme) {
    return _buildSectionCard(
      isDark: isDark,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题行 + Emoji
          Row(
            children: [
              // Emoji 情绪选择气泡
              GestureDetector(
                onTap: _showEmojiPickerBottomSheet,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _emoji != null
                        ? colorScheme.primaryContainer.withValues(alpha: 0.6)
                        : (isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : const Color(0xFFEEEEF2)),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _emoji != null
                          ? colorScheme.primary.withValues(alpha: 0.3)
                          : Colors.transparent,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _emoji ?? '✨',
                    style: TextStyle(
                      fontSize: _emoji != null ? 22 : 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // 标题输入
              Expanded(
                child: TextFormField(
                  controller: _titleController,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: '写下此刻在做什么...',
                    hintStyle: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w400,
                      color: colorScheme.outline.withValues(alpha: 0.7),
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? '请输入事件标题' : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(
            height: 1,
            thickness: 0.6,
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.05),
          ),
          const SizedBox(height: 8),
          // 多行随笔/详情
          TextFormField(
            controller: _contentController,
            style: const TextStyle(fontSize: 14.5, height: 1.5),
            decoration: InputDecoration(
              hintText: '记录更多细节、灵感或想法...',
              hintStyle: TextStyle(
                fontSize: 14,
                color: colorScheme.outline.withValues(alpha: 0.6),
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
            ),
            minLines: 2,
            maxLines: 6,
          ),
        ],
      ),
    );
  }

  /// 2. 时间与模式选择卡片
  Widget _buildTimeAndModeCard(bool isDark, ColorScheme colorScheme) {
    String? durationText;
    if (_isDurationEvent) {
      if (_endedAt != null) {
        final diff = _endedAt!.difference(_startedAt);
        if (!diff.isNegative) {
          final hours = diff.inHours;
          final mins = diff.inMinutes % 60;
          if (hours > 0 && mins > 0) {
            durationText = '持续 $hours小时$mins分钟';
          } else if (hours > 0) {
            durationText = '持续 $hours小时';
          } else {
            durationText = '持续 ${diff.inMinutes}分钟';
          }
        }
      } else {
        durationText = '进行中...';
      }
    }

    return _buildSectionCard(
      isDark: isDark,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 模式切换小分段胶囊
          Row(
            children: [
              _buildMiniSegmentItem(
                title: '时间点',
                icon: Icons.push_pin_outlined,
                isSelected: !_isDurationEvent,
                onTap: () => setState(() => _eventType = 1),
                isDark: isDark,
                colorScheme: colorScheme,
              ),
              const SizedBox(width: 8),
              _buildMiniSegmentItem(
                title: '时间段',
                icon: Icons.timelapse_rounded,
                isSelected: _isDurationEvent,
                onTap: () => setState(() => _eventType = 2),
                isDark: isDark,
                colorScheme: colorScheme,
              ),
              const Spacer(),
              if (durationText != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _endedAt == null
                        ? colorScheme.tertiaryContainer.withValues(alpha: 0.7)
                        : colorScheme.primaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    durationText,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: _endedAt == null
                          ? colorScheme.onTertiaryContainer
                          : colorScheme.primary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // 时间选择条
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.04)
                  : const Color(0xFFF3F4F7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                // 开始时间
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _pickStartedAt,
                    child: Row(
                      children: [
                        Icon(
                          Icons.play_circle_outline_rounded,
                          size: 17,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '开始时间',
                              style: TextStyle(
                                fontSize: 11,
                                color: colorScheme.outline,
                              ),
                            ),
                            Text(
                              _formatDateTime(_startedAt),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                if (_isDurationEvent) ...[
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 14,
                    color: colorScheme.outline.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 8),

                  // 结束时间
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _pickEndedAt,
                      child: Row(
                        children: [
                          Icon(
                            Icons.stop_circle_outlined,
                            size: 17,
                            color: _endedAt != null
                                ? colorScheme.tertiary
                                : colorScheme.outline,
                          ),
                          const SizedBox(width: 6),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '结束时间',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colorScheme.outline,
                                ),
                              ),
                              Text(
                                _endedAt != null
                                    ? _formatDateTime(_endedAt!)
                                    : '未结束',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: _endedAt != null
                                      ? null
                                      : colorScheme.outline,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (_endedAt == null)
                    GestureDetector(
                      onTap: () {
                        unawaited(HapticFeedback.lightImpact());
                        setState(() => _endedAt = DateTime.now());
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          '现在',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 3. 分类与标签卡片
  Widget _buildCategoryAndTagsCard(bool isDark, ColorScheme colorScheme) {
    return _buildSectionCard(
      isDark: isDark,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.category_outlined,
                size: 16,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 6),
              const Text(
                '分类与标签',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 预设分类 Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _presetCategories.map((cat) {
                final isSelected = _categoryController.text == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(cat),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.normal,
                      color: isSelected ? colorScheme.primary : null,
                    ),
                    selected: isSelected,
                    showCheckmark: false,
                    onSelected: (selected) {
                      setState(() {
                        _categoryController.text = selected ? cat : '';
                      });
                    },
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    visualDensity: VisualDensity.compact,
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),

          // 标签列表与输入
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ..._tags.map(
                (tag) => Chip(
                  label: Text('# $tag', style: const TextStyle(fontSize: 11.5)),
                  deleteIcon: const Icon(Icons.close, size: 13),
                  onDeleted: () => setState(() => _tags.remove(tag)),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                ),
              ),
              // 内嵌快捷加标签输入
              SizedBox(
                width: 120,
                height: 32,
                child: TextField(
                  controller: _tagInputController,
                  style: const TextStyle(fontSize: 12),
                  decoration: InputDecoration(
                    hintText: '+ 添加标签',
                    hintStyle: TextStyle(
                      fontSize: 11.5,
                      color: colorScheme.outline,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.1)
                            : Colors.black.withValues(alpha: 0.1),
                      ),
                    ),
                    isDense: true,
                  ),
                  onSubmitted: _addTag,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 4. 环境足迹卡片（地点 + 实时天气）
  Widget _buildAmbientLocationCard(bool isDark, ColorScheme colorScheme) {
    return _buildSectionCard(
      isDark: isDark,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.fmd_good_rounded,
                size: 16,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 6),
              const Text(
                '地点与环境',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              // 重新定位按钮
              GestureDetector(
                onTap: _locating ? null : () => unawaited(_fetchLocation()),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_locating)
                      const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(strokeWidth: 1.5),
                      )
                    else
                      Icon(
                        Icons.my_location_rounded,
                        size: 13,
                        color: colorScheme.primary,
                      ),
                    const SizedBox(width: 4),
                    Text(
                      _locating
                          ? '定位中...'
                          : (_longitude != null ? '刷新' : '自动定位'),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // 地点输入框
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.04)
                  : const Color(0xFFF3F4F7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: TextField(
              controller: _locationController,
              style: const TextStyle(fontSize: 13.5),
              decoration: InputDecoration(
                hintText: '输入或自动获取位置...',
                hintStyle: TextStyle(
                  fontSize: 13,
                  color: colorScheme.outline.withValues(alpha: 0.6),
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
          ),

          // 天气与空气质量胶囊
          if (_currentWeather != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    _weatherIcon(_currentWeather!.weather),
                    size: 15,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _currentWeather!.summary,
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_currentWeather!.aqi != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: _aqiColor(_currentWeather!.aqi!)
                            .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'AQI ${_currentWeather!.aqi}'
                        '${_currentWeather!.airQuality != null ? ' '
                            '${_currentWeather!.airQuality}' : ''}',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: _aqiColor(_currentWeather!.aqi!),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ] else if (_fetchingWeather) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const SizedBox(
                  width: 10,
                  height: 10,
                  child: CircularProgressIndicator(strokeWidth: 1.2),
                ),
                const SizedBox(width: 6),
                Text(
                  '正在同步环境天气...',
                  style: TextStyle(fontSize: 11, color: colorScheme.outline),
                ),
              ],
            ),
          ],

          if (_locationFailed) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 13,
                  color: colorScheme.error,
                ),
                const SizedBox(width: 4),
                Text(
                  '未获取到精准位置，可点击右上角重试或手动输入',
                  style: TextStyle(fontSize: 11, color: colorScheme.error),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// 5. 情绪与身心状态面板
  Widget _buildWellbeingCard(bool isDark, ColorScheme colorScheme) {
    return _buildSectionCard(
      isDark: isDark,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.spa_outlined,
                size: 16,
                color: Color(0xFF8B5CF6),
              ),
              SizedBox(width: 6),
              Text(
                '身心状态',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 快速表情滚动
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _emojis.length,
              separatorBuilder: (context, index) => const SizedBox(width: 6),
              itemBuilder: (context, idx) {
                final e = _emojis[idx];
                final isSelected = _emoji == e;
                return GestureDetector(
                  onTap: () {
                    unawaited(HapticFeedback.selectionClick());
                    setState(() => _emoji = isSelected ? null : e);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: isSelected ? 42 : 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colorScheme.primary.withValues(alpha: 0.15)
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : const Color(0xFFF3F4F7)),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? colorScheme.primary
                            : Colors.transparent,
                        width: 1.2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(e, style: const TextStyle(fontSize: 19)),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          // 滑动评分条
          _scoreSlider(
            '心情',
            _moodScore,
            (v) => setState(() => _moodScore = v),
            icon: Icons.sentiment_satisfied_alt_rounded,
            activeColor: const Color(0xFF8B5CF6),
          ),
          const SizedBox(height: 8),
          _scoreSlider(
            '精力',
            _energyScore,
            (v) => setState(() => _energyScore = v),
            icon: Icons.bolt_rounded,
            activeColor: const Color(0xFFF59E0B),
          ),
          const SizedBox(height: 8),
          _scoreSlider(
            '压力',
            _stressLevel,
            (v) => setState(() => _stressLevel = v),
            icon: Icons.psychology_alt_rounded,
            activeColor: const Color(0xFFEC4899),
          ),
        ],
      ),
    );
  }

  /// 6. 多媒体附件画廊
  Widget _buildMediaGalleryCard(bool isDark, ColorScheme colorScheme) {
    return _buildSectionCard(
      isDark: isDark,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.perm_media_outlined,
                size: 16,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 6),
              const Text(
                '瞬间留存（附件）',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              _buildAddMediaButton(
                icon: Icons.image_outlined,
                label: '照片',
                onTap: _pickImage,
                colorScheme: colorScheme,
              ),
              const SizedBox(width: 6),
              _buildAddMediaButton(
                icon: Icons.mic_none_rounded,
                label: '音频',
                onTap: _pickMedia,
                colorScheme: colorScheme,
              ),
              const SizedBox(width: 6),
              _buildAddMediaButton(
                icon: Icons.videocam_outlined,
                label: '视频',
                onTap: _pickVideo,
                colorScheme: colorScheme,
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (_pendingAttachments.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.02)
                    : const Color(0xFFFAFAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : Colors.black.withValues(alpha: 0.04),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 28,
                    color: colorScheme.outline.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '添加照片、录音或视频，记录更生动',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.outline.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _pendingAttachments.map((a) {
                return Stack(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.07)
                            : const Color(0xFFF0F1F5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        a.isImage
                            ? Icons.image_rounded
                            : a.isAudio
                                ? Icons.audiotrack_rounded
                                : Icons.videocam_rounded,
                        color: colorScheme.primary,
                        size: 28,
                      ),
                    ),
                    Positioned(
                      top: 2,
                      right: 2,
                      child: GestureDetector(
                        onTap: () => _removeAttachment(a),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  /// 7. 父事件层级关联
  Widget _buildParentEventCard(bool isDark, ColorScheme colorScheme) {
    return _buildSectionCard(
      isDark: isDark,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: DropdownButtonFormField<int?>(
        initialValue: _parentId,
        decoration: InputDecoration(
          labelText: '归属主事件（可选）',
          labelStyle: TextStyle(fontSize: 12, color: colorScheme.outline),
          border: InputBorder.none,
          prefixIcon: Icon(
            Icons.account_tree_outlined,
            size: 18,
            color: colorScheme.primary,
          ),
          isDense: true,
        ),
        items: [
          const DropdownMenuItem(
            child: Text('独立事件（无父级）', style: TextStyle(fontSize: 13.5)),
          ),
          for (final e in _parentCandidates)
            DropdownMenuItem(
              value: e.id,
              child: Text(
                e.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13.5),
              ),
            ),
        ],
        onChanged: (v) => setState(() => _parentId = v),
      ),
    );
  }

  /// 通用圆角卡片底座
  Widget _buildSectionCard({
    required bool isDark,
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E22) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.black.withValues(alpha: 0.03),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.25)
                : Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  /// 微型模式选择胶囊
  Widget _buildMiniSegmentItem({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
    required ColorScheme colorScheme,
  }) {
    return GestureDetector(
      onTap: () {
        unawaited(HapticFeedback.selectionClick());
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? colorScheme.primary
              : (isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : const Color(0xFFEDEDF2)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 13.5,
              color: isSelected
                  ? Colors.white
                  : (isDark ? Colors.white70 : Colors.black87),
            ),
            const SizedBox(width: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : (isDark ? Colors.white70 : Colors.black87),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 添加媒体微型按钮
  Widget _buildAddMediaButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required ColorScheme colorScheme,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: colorScheme.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: colorScheme.primary),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 情绪滑块
  Widget _scoreSlider(
    String label,
    int? value,
    ValueChanged<int?> onChanged, {
    required IconData icon,
    Color? activeColor,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final trackColor = activeColor ?? colorScheme.primary;
    return Row(
      children: [
        Icon(icon, size: 16, color: trackColor),
        const SizedBox(width: 6),
        SizedBox(
          width: 32,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ),
        Expanded(
          child: LiquidSlider(
            value: (value ?? 3).toDouble(),
            min: 1,
            max: 5,
            unit: '分',
            activeColor: trackColor,
            inactiveColor: colorScheme.surfaceContainerHighest,
            onChanged: (v) => onChanged(v.round()),
          ),
        ),
        const SizedBox(width: 6),
        if (value != null)
          GestureDetector(
            onTap: () => onChanged(null),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: trackColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$value分',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: trackColor,
                ),
              ),
            ),
          )
        else
          SizedBox(
            width: 30,
            child: Text(
              '未评',
              style: TextStyle(fontSize: 11, color: colorScheme.outline),
            ),
          ),
      ],
    );
  }

  void _showEmojiPickerBottomSheet() {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '选择心情表情',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: _emojis.map((e) {
                    final isSelected = _emoji == e;
                    return GestureDetector(
                      onTap: () {
                        unawaited(HapticFeedback.selectionClick());
                        setState(() => _emoji = isSelected ? null : e);
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.15)
                              : const Color(0xFFF3F4F7),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(e, style: const TextStyle(fontSize: 24)),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

  String _formatDateTime(DateTime t) {
    return '${t.month}/${t.day} '
        '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}';
  }

  IconData _weatherIcon(String weather) {
    if (weather.contains('雷')) return Icons.thunderstorm_rounded;
    if (weather.contains('雨')) return Icons.umbrella_rounded;
    if (weather.contains('雪')) return Icons.ac_unit_rounded;
    if (weather.contains('雾') || weather.contains('霾')) {
      return Icons.blur_on_rounded;
    }
    if (weather.contains('云')) return Icons.cloud_rounded;
    if (weather.contains('阴')) return Icons.cloud_outlined;
    if (weather.contains('晴')) return Icons.wb_sunny_rounded;
    return Icons.cloud_queue_rounded;
  }

  Color _aqiColor(int aqi) {
    if (aqi <= 50) return const Color(0xFF10B981);
    if (aqi <= 100) return const Color(0xFFF59E0B);
    if (aqi <= 150) return const Color(0xFFEF4444);
    return Theme.of(context).colorScheme.error;
  }
}

/// 一次性获取定位结果的辅助类（超时自动取消订阅, 防泄漏）
class LocationWaiter {
  LocationWaiter(this._service);

  final AmapLocationService _service;

  Future<LocationResult?> wait({
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final completer = Completer<LocationResult?>();
    StreamSubscription<LocationResult>? sub;
    sub = _service.locationStream.listen((location) {
      if (!completer.isCompleted) completer.complete(location);
    });
    try {
      return await completer.future.timeout(timeout);
    } on TimeoutException {
      return null;
    } finally {
      await sub.cancel();
    }
  }
}
