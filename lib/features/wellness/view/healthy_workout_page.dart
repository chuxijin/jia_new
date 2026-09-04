import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/core/theme/app_colors.dart';
import 'package:jia/features/wellness/view/healthy_tab.dart'; // 获取 TrainingPhaseModel

// ================== 安全类型转换工具 ==================

int _toInt(dynamic v, [int defaultValue = 0]) {
  if (v == null) return defaultValue;
  if (v is int) return v;
  if (v is double) return v.toInt();
  if (v is String) return int.tryParse(v) ?? defaultValue;
  return defaultValue;
}

int? _toIntOrNull(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is double) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

double _toDouble(dynamic v, [double defaultValue = 0.0]) {
  if (v == null) return defaultValue;
  if (v is double) return v;
  if (v is int) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? defaultValue;
  return defaultValue;
}

double? _toDoubleOrNull(dynamic v) {
  if (v == null) return null;
  if (v is double) return v;
  if (v is int) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

/// 预设训练类型
class WorkoutTypePreset {
  final String value;
  final String emoji;
  const WorkoutTypePreset({required this.value, required this.emoji});
}

const List<WorkoutTypePreset> dayTypePresets = [
  WorkoutTypePreset(value: '推胸日', emoji: '💪'),
  WorkoutTypePreset(value: '拉背日', emoji: '🔙'),
  WorkoutTypePreset(value: '练腿日', emoji: '🦵'),
  WorkoutTypePreset(value: '推肩日', emoji: '🏋️'),
  WorkoutTypePreset(value: '手臂日', emoji: '💪'),
  WorkoutTypePreset(value: '全身日', emoji: '🔥'),
  WorkoutTypePreset(value: '有氧日', emoji: '🏃'),
  WorkoutTypePreset(value: '核心日', emoji: '🎯'),
  WorkoutTypePreset(value: '休息日', emoji: '🛌'),
];

/// 肌群刺激标准预设
class MuscleStimulusTarget {
  final String key;
  final String label;
  final int targetSets; // 推荐有效组数
  final List<String> matchKeywords; // 匹配动作肌群关键词

  const MuscleStimulusTarget({
    required this.key,
    required this.label,
    required this.targetSets,
    required this.matchKeywords,
  });
}

const List<MuscleStimulusTarget> muscleStimulusTargets = [
  MuscleStimulusTarget(
    key: 'chest',
    label: '胸大肌',
    targetSets: 12,
    matchKeywords: ['胸', 'chest', '卧推', '飞鸟', '俯卧撑'],
  ),
  MuscleStimulusTarget(
    key: 'back',
    label: '背阔肌',
    targetSets: 12,
    matchKeywords: ['背', 'back', '引体', '划船', '高位下拉', '硬拉'],
  ),
  MuscleStimulusTarget(
    key: 'quads',
    label: '股四头肌',
    targetSets: 10,
    matchKeywords: ['股四', '大腿', '深蹲', '腿举', '腿屈伸'],
  ),
  MuscleStimulusTarget(
    key: 'glutes_hams',
    label: '臀部/腘绳',
    targetSets: 10,
    matchKeywords: ['臀', '腘绳', '硬拉', '臀桥', '后踢', '腿弯举'],
  ),
  MuscleStimulusTarget(
    key: 'shoulders',
    label: '三角肌',
    targetSets: 10,
    matchKeywords: ['肩', '三角肌', '推举', '平举', '面拉'],
  ),
  MuscleStimulusTarget(
    key: 'arms',
    label: '手臂肌群',
    targetSets: 8,
    matchKeywords: ['二头', '三头', '手臂', '臂', '弯举', '臂屈伸'],
  ),
  MuscleStimulusTarget(
    key: 'core',
    label: '核心腹肌',
    targetSets: 6,
    matchKeywords: ['腹', '核心', '卷腹', '平板支撑', '悬垂举腿'],
  ),
  MuscleStimulusTarget(
    key: 'cardio',
    label: '心肺有氧',
    targetSets: 1,
    matchKeywords: ['有氧', '跑步', '单车', '划船机', '跳绳', '爬楼'],
  ),
];

/// 训练排班日程与每日打卡重构页 (模板分离 + 合并瀑布流 + 肌群刺激分析)
class HealthyWorkoutPage extends StatefulWidget {
  final TrainingPhaseModel? initialPhase;
  final DailyLogModel? initialLog;

  const HealthyWorkoutPage({
    super.key,
    this.initialPhase,
    this.initialLog,
  });

  @override
  State<HealthyWorkoutPage> createState() => _HealthyWorkoutPageState();
}

class _HealthyWorkoutPageState extends State<HealthyWorkoutPage> {
  final ApiClient _apiClient = ApiClient();

  bool _isLoading = true;
  bool _isSavingLog = false;

  TrainingPhaseModel? _currentPhase;
  List<TrainingPlanDetail> _plans = [];

  // 选中的星期几 (1=周一, 7=周日)
  int _activeDay = 1;

  // 当前主动选择的锻炼方案模板 ID
  int? _selectedTemplateId;

  // 动作字典缓存 (key 为 exerciseId)
  final Map<int, ExerciseDetail> _exerciseCache = {};

  // 锻炼方案模板列表
  List<WorkoutTemplateModel> _workoutTemplates = [];

  // 当前选择日期的 DailyLog 记录
  DailyLogDetail? _currentDateLog;

  // 展开记录组数的动作 ID 集合
  final Set<int> _expandedExercises = {};

  Color get primaryColor => Theme.of(context).colorScheme.primary;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now().weekday;
    _activeDay = today;
    _currentPhase = widget.initialPhase;
    _initData();
  }

  Future<void> _initData() async {
    setState(() => _isLoading = true);

    try {
      // 1. 获取当前大阶段
      if (_currentPhase == null) {
        final phasesRes = await _apiClient.get<Map<String, dynamic>>(
          '${ApiEndpoints.healthyPhases}/all',
        );
        if (phasesRes.data != null && phasesRes.data!['code'] == 200) {
          final rawList = phasesRes.data!['data'] as List<dynamic>?;
          if (rawList != null && rawList.isNotEmpty) {
            final list = rawList
                .map(
                  (j) => TrainingPhaseModel.fromJson(j as Map<String, dynamic>),
                )
                .toList();
            _currentPhase = list.firstWhere(
              (p) => p.status == 1,
              orElse: () => list.first,
            );
          }
        }
      }

      // 2. 并行加载排班计划、锻炼模板列表、今日打卡实录
      final List<Future> loaders = [];

      if (_currentPhase != null) {
        loaders.add(_loadPlans());
      }
      loaders.add(_loadWorkoutTemplates());
      loaders.add(_loadDailyLogForActiveDay());

      await Future.wait(loaders);
    } catch (e) {
      debugPrint('Error initializing workout data: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadPlans() async {
    if (_currentPhase == null) return;
    try {
      final plansRes = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.healthyPlansByPhase(_currentPhase!.id),
      );
      if (plansRes.data != null && plansRes.data!['code'] == 200) {
        final rawPlans = plansRes.data!['data'] as List<dynamic>?;
        if (rawPlans != null) {
          _plans = rawPlans
              .map(
                (json) =>
                    TrainingPlanDetail.fromJson(json as Map<String, dynamic>),
              )
              .toList();

          // 提取动作进缓存
          for (final planJson in rawPlans) {
            if (planJson is Map<String, dynamic>) {
              final rawExList = planJson['exercises'];
              if (rawExList is List) {
                for (final item in rawExList) {
                  if (item is Map<String, dynamic>) {
                    final exJson = item['exercise'] as Map<String, dynamic>?;
                    if (exJson != null) {
                      final int exId = _toInt(exJson['id']);
                      _exerciseCache[exId] = ExerciseDetail.fromJson(exJson);
                    }
                  }
                }
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading training plans: $e');
    }
  }

  Future<void> _loadWorkoutTemplates() async {
    try {
      final res = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.healthyWorkoutTemplates,
      );
      if (res.data != null && res.data!['code'] == 200) {
        final rawList =
            res.data!['data']?['items'] as List<dynamic>? ??
            res.data!['data'] as List<dynamic>?;
        if (rawList != null) {
          _workoutTemplates = rawList
              .map(
                (j) => WorkoutTemplateModel.fromJson(j as Map<String, dynamic>),
              )
              .toList();

          // 缓存模板内的动作
          final foodIds = <int>{};
          for (final tmpl in _workoutTemplates) {
            for (final ex in tmpl.exercises) {
              if (ex.exercise != null) {
                _exerciseCache[ex.exerciseId] = ex.exercise!;
              } else {
                foodIds.add(ex.exerciseId);
              }
            }
          }
          if (foodIds.isNotEmpty) {
            unawaited(_preloadExercises(foodIds.toList()));
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading workout templates: $e');
    }
  }

  Future<void> _preloadExercises(List<int> exerciseIds) async {
    final List<Future<void>> loaders = [];
    for (final id in exerciseIds) {
      if (!_exerciseCache.containsKey(id)) {
        loaders.add(_loadSingleExercise(id));
      }
    }
    if (loaders.isNotEmpty) {
      await Future.wait(loaders);
    }
  }

  Future<void> _loadSingleExercise(int id) async {
    try {
      final res = await _apiClient.get<Map<String, dynamic>>(
        '${ApiEndpoints.healthyExercises}/$id',
      );
      if (res.data != null && res.data!['code'] == 200) {
        final data = res.data!['data'];
        if (data != null) {
          _exerciseCache[id] = ExerciseDetail.fromJson(
            data as Map<String, dynamic>,
          );
          if (mounted) setState(() {});
        }
      }
    } catch (_) {}
  }

  // 获取特定星期的日期字符串
  String _getDateStringForDay(int dayOfWeek) {
    final now = DateTime.now();
    final currentDay = now.weekday; // 1=Mon, 7=Sun
    final diffToMon = 1 - currentDay;
    final monday = now.add(Duration(days: diffToMon));
    final targetDate = monday.add(Duration(days: dayOfWeek - 1));
    return DateFormat('yyyy-MM-dd').format(targetDate);
  }

  // 加载选中天的每日打卡实录
  Future<void> _loadDailyLogForActiveDay() async {
    final dateStr = _getDateStringForDay(_activeDay);

    if (dateStr == DateFormat('yyyy-MM-dd').format(DateTime.now()) &&
        widget.initialLog != null &&
        _currentDateLog == null) {
      try {
        final res = await _apiClient.get<Map<String, dynamic>>(
          '${ApiEndpoints.healthyDailyLogs}/date/$dateStr',
        );
        if (res.data != null &&
            res.data!['code'] == 200 &&
            res.data!['data'] != null) {
          _currentDateLog = DailyLogDetail.fromJson(
            res.data!['data'] as Map<String, dynamic>,
          );
          _preloadLogExercises();
          return;
        }
      } catch (_) {}
    }

    try {
      final res = await _apiClient.get<Map<String, dynamic>>(
        '${ApiEndpoints.healthyDailyLogs}/date/$dateStr',
      );
      if (res.data != null &&
          res.data!['code'] == 200 &&
          res.data!['data'] != null) {
        _currentDateLog = DailyLogDetail.fromJson(
          res.data!['data'] as Map<String, dynamic>,
        );
        _preloadLogExercises();
      } else {
        _currentDateLog = null;
      }
    } catch (_) {
      _currentDateLog = null;
    }
  }

  void _preloadLogExercises() {
    if (_currentDateLog == null) return;
    final exIds = <int>{};
    for (final item in _currentDateLog!.training) {
      exIds.add(item.exerciseId);
    }
    if (exIds.isNotEmpty) {
      unawaited(_preloadExercises(exIds.toList()));
    }
  }

  // 获取当前激活天的排班计划对象
  TrainingPlanDetail _getActivePlan() {
    return _plans.firstWhere(
      (p) => p.dayOfWeek == _activeDay,
      orElse: () => TrainingPlanDetail(
        id: 0,
        phaseId: _currentPhase?.id ?? 0,
        venue: 'gym',
        dayOfWeek: _activeDay,
        dayType: _activeDay == 7 ? '休息日' : '训练日',
        dayLabel: _activeDay == 7 ? '休息恢复' : '全身训练',
      ),
    );
  }

  // 获取当前激活的锻炼方案模板（自由选择优先）
  WorkoutTemplateModel? _getActiveWorkoutTemplate() {
    if (_selectedTemplateId != null) {
      final match = _workoutTemplates.firstWhere(
        (t) => t.id == _selectedTemplateId,
        orElse: () => _workoutTemplates.isNotEmpty
            ? _workoutTemplates.first
            : WorkoutTemplateModel(
                id: 0,
                name: '训练方案',
                venue: 'gym',
                sortOrder: 0,
                exercises: [],
              ),
      );
      return match;
    }

    if (_workoutTemplates.isNotEmpty) {
      return _workoutTemplates.first;
    }
    return null;
  }

  // 保存今日训练实录到后端 (支持即时乐观更新)
  Future<void> _saveTrainingLog(
    List<DailyWorkoutDetail> updatedTraining,
  ) async {
    final dateStr = _getDateStringForDay(_activeDay);
    final activePlan = _getActivePlan();
    final dayTypeStr =
        (activePlan.dayType.contains('休') || activePlan.dayType == 'rest')
        ? 'rest'
        : 'train';

    // 1. 立即乐观更新本地状态 (瞬间变绿，0 延迟体验！)
    if (_currentDateLog == null) {
      _currentDateLog = DailyLogDetail(
        id: 0,
        logDate: dateStr,
        dayType: dayTypeStr,
        training: updatedTraining,
      );
    } else {
      _currentDateLog = _currentDateLog!.copyWith(
        training: updatedTraining,
      );
    }
    if (mounted) setState(() {});

    // 2. 后台异步保存至服务器
    final trainingPayload = updatedTraining
        .map((item) => item.toJson())
        .toList();

    try {
      if (_currentDateLog!.id == 0) {
        // 创建新日志
        final createBody = {
          'date': dateStr,
          'day_type': dayTypeStr,
          'phase_id': _currentPhase?.id,
          'training': trainingPayload,
          'meals': [],
        };
        final res = await _apiClient.post<Map<String, dynamic>>(
          ApiEndpoints.healthyDailyLogs,
          data: createBody,
        );
        if (res.data != null &&
            res.data!['code'] == 200 &&
            res.data!['data'] is Map<String, dynamic>) {
          _currentDateLog = DailyLogDetail.fromJson(
            res.data!['data'] as Map<String, dynamic>,
          );
        }
      } else {
        // 更新现有日志
        final updateBody = {
          'training': trainingPayload,
          'day_type': dayTypeStr,
          'phase_id': _currentPhase?.id,
        };
        final res = await _apiClient.put<Map<String, dynamic>>(
          '${ApiEndpoints.healthyDailyLogs}/${_currentDateLog!.id}',
          data: updateBody,
        );
        if (res.data != null &&
            res.data!['code'] == 200 &&
            res.data!['data'] is Map<String, dynamic>) {
          _currentDateLog = DailyLogDetail.fromJson(
            res.data!['data'] as Map<String, dynamic>,
          );
        }
      }
    } catch (e) {
      debugPrint('Error saving training log: $e');
    } finally {
      if (mounted) setState(() {});
    }
  }

  // 一键快速完成/取消打卡动作
  Future<void> _toggleExerciseCompleted(
    int exerciseId,
    WorkoutExerciseItem? tmplItem,
  ) async {
    final currentList = List<DailyWorkoutDetail>.from(
      _currentDateLog?.training ?? [],
    );
    final existingIdx = currentList.indexWhere(
      (it) => it.exerciseId == exerciseId,
    );

    if (existingIdx != -1) {
      final existing = currentList[existingIdx];
      final newCompleted = !existing.isCompleted;
      final updatedSetList = existing.setList
          .map((s) => s.copyWith(isCompleted: newCompleted))
          .toList();

      currentList[existingIdx] = existing.copyWith(
        isCompleted: newCompleted,
        setList: updatedSetList,
      );
    } else {
      // 首次打卡，从模板预设生成全组打卡实录
      final exDetail = _exerciseCache[exerciseId];
      final setsCount = tmplItem?.sets ?? 4;
      final repsStr = tmplItem?.reps ?? '8-12';
      final weightVal = tmplItem?.weight;

      final setList = List.generate(
        setsCount,
        (i) => DailyWorkoutSet(
          setIndex: i + 1,
          weight: weightVal,
          reps: int.tryParse(repsStr.split('-').first) ?? 10,
          isCompleted: true,
          restSeconds: tmplItem?.restSeconds ?? 90,
        ),
      );

      currentList.add(
        DailyWorkoutDetail(
          exerciseId: exerciseId,
          exerciseName:
              exDetail?.name ?? tmplItem?.exercise?.name ?? '动作#$exerciseId',
          targetMuscle:
              exDetail?.targetMuscle ?? tmplItem?.exercise?.targetMuscle,
          sets: setsCount,
          reps: repsStr,
          weight: weightVal,
          setList: setList,
          isCompleted: true,
          notes: tmplItem?.notes,
        ),
      );
    }

    await _saveTrainingLog(currentList);
  }

  // 单独打卡某一动作的某一特定组
  Future<void> _toggleSetCompleted(
    int exerciseId,
    int setIndex,
    WorkoutExerciseItem? tmplItem,
  ) async {
    final currentList = List<DailyWorkoutDetail>.from(
      _currentDateLog?.training ?? [],
    );
    final existingIdx = currentList.indexWhere(
      (it) => it.exerciseId == exerciseId,
    );

    if (existingIdx != -1) {
      final existing = currentList[existingIdx];
      final updatedSetList = existing.setList.map((s) {
        if (s.setIndex == setIndex) {
          return s.copyWith(isCompleted: !s.isCompleted);
        }
        return s;
      }).toList();

      final allCompleted =
          updatedSetList.isNotEmpty &&
          updatedSetList.every((s) => s.isCompleted);

      currentList[existingIdx] = existing.copyWith(
        setList: updatedSetList,
        isCompleted: allCompleted,
      );
    } else {
      // 从模板初始化并只勾选该组
      final exDetail = _exerciseCache[exerciseId];
      final setsCount = tmplItem?.sets ?? 4;
      final repsStr = tmplItem?.reps ?? '8-12';
      final weightVal = tmplItem?.weight;

      final setList = List.generate(
        setsCount,
        (i) => DailyWorkoutSet(
          setIndex: i + 1,
          weight: weightVal,
          reps: int.tryParse(repsStr.split('-').first) ?? 10,
          isCompleted: (i + 1 == setIndex),
          restSeconds: tmplItem?.restSeconds ?? 90,
        ),
      );

      currentList.add(
        DailyWorkoutDetail(
          exerciseId: exerciseId,
          exerciseName:
              exDetail?.name ?? tmplItem?.exercise?.name ?? '动作#$exerciseId',
          targetMuscle:
              exDetail?.targetMuscle ?? tmplItem?.exercise?.targetMuscle,
          sets: setsCount,
          reps: repsStr,
          weight: weightVal,
          setList: setList,
          isCompleted: false,
          notes: tmplItem?.notes,
        ),
      );
    }

    await _saveTrainingLog(currentList);
  }

  // 修改某一组的重量或次数
  Future<void> _updateSetValues(
    int exerciseId,
    int setIndex, {
    double? weight,
    int? reps,
  }) async {
    final currentList = List<DailyWorkoutDetail>.from(
      _currentDateLog?.training ?? [],
    );
    final existingIdx = currentList.indexWhere(
      (it) => it.exerciseId == exerciseId,
    );
    if (existingIdx == -1) return;

    final existing = currentList[existingIdx];
    final updatedSetList = existing.setList.map((s) {
      if (s.setIndex == setIndex) {
        return s.copyWith(
          weight: weight ?? s.weight,
          reps: reps ?? s.reps,
        );
      }
      return s;
    }).toList();

    currentList[existingIdx] = existing.copyWith(setList: updatedSetList);
    await _saveTrainingLog(currentList);
  }

  // 为某个动作追加一组
  Future<void> _addSetToExercise(
    int exerciseId,
    WorkoutExerciseItem? tmplItem,
  ) async {
    final currentList = List<DailyWorkoutDetail>.from(
      _currentDateLog?.training ?? [],
    );
    final existingIdx = currentList.indexWhere(
      (it) => it.exerciseId == exerciseId,
    );

    if (existingIdx != -1) {
      final existing = currentList[existingIdx];
      final newSetIndex = existing.setList.length + 1;
      final lastSet = existing.setList.isNotEmpty
          ? existing.setList.last
          : null;

      final newSetList = [
        ...existing.setList,
        DailyWorkoutSet(
          setIndex: newSetIndex,
          weight: lastSet?.weight ?? tmplItem?.weight,
          reps: lastSet?.reps ?? 10,
          isCompleted: false,
          restSeconds: lastSet?.restSeconds ?? 90,
        ),
      ];

      currentList[existingIdx] = existing.copyWith(
        sets: newSetList.length,
        setList: newSetList,
      );
    } else {
      final exDetail = _exerciseCache[exerciseId];
      final setList = [
        DailyWorkoutSet(
          setIndex: 1,
          weight: tmplItem?.weight,
          reps: 10,
          isCompleted: false,
          restSeconds: tmplItem?.restSeconds ?? 90,
        ),
      ];

      currentList.add(
        DailyWorkoutDetail(
          exerciseId: exerciseId,
          exerciseName: exDetail?.name ?? '动作#$exerciseId',
          targetMuscle: exDetail?.targetMuscle,
          sets: 1,
          reps: '10',
          weight: tmplItem?.weight,
          setList: setList,
          isCompleted: false,
        ),
      );
    }

    await _saveTrainingLog(currentList);
  }

  // 移除某个动作的最后一组
  Future<void> _removeSetFromExercise(int exerciseId) async {
    final currentList = List<DailyWorkoutDetail>.from(
      _currentDateLog?.training ?? [],
    );
    final existingIdx = currentList.indexWhere(
      (it) => it.exerciseId == exerciseId,
    );
    if (existingIdx == -1) return;

    final existing = currentList[existingIdx];
    if (existing.setList.length <= 1) {
      // 移除整个动作打卡
      currentList.removeAt(existingIdx);
    } else {
      final newSetList = existing.setList.sublist(
        0,
        existing.setList.length - 1,
      );
      currentList[existingIdx] = existing.copyWith(
        sets: newSetList.length,
        setList: newSetList,
      );
    }

    await _saveTrainingLog(currentList);
  }

  // 一键将当前锻炼方案模板完整套用到今日打卡
  Future<void> _applyTemplateToToday() async {
    final tmpl = _getActiveWorkoutTemplate();
    if (tmpl == null || tmpl.exercises.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('当前排班无可用锻炼方案模板')),
      );
      return;
    }

    final List<DailyWorkoutDetail> newTraining = [];
    for (final it in tmpl.exercises) {
      final exDetail = _exerciseCache[it.exerciseId];
      final setsCount = it.sets > 0 ? it.sets : 4;
      final repsCount = int.tryParse(it.reps.split('-').first) ?? 10;

      final setList = List.generate(
        setsCount,
        (i) => DailyWorkoutSet(
          setIndex: i + 1,
          weight: it.weight,
          reps: repsCount,
          isCompleted: true,
          restSeconds: it.restSeconds,
        ),
      );

      newTraining.add(
        DailyWorkoutDetail(
          exerciseId: it.exerciseId,
          exerciseName:
              exDetail?.name ?? it.exercise?.name ?? '动作#${it.exerciseId}',
          targetMuscle: exDetail?.targetMuscle ?? it.exercise?.targetMuscle,
          sets: setsCount,
          reps: it.reps,
          weight: it.weight,
          setList: setList,
          isCompleted: true,
          notes: it.notes,
        ),
      );
    }

    await _saveTrainingLog(newTraining);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('已一键应用方案【${tmpl.name}】至今日打卡！'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  // 弹出动作搜索与参数配置弹窗并加入今日训练
  void _showAddExerciseDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => AddExerciseSearchDialog(
        apiClient: _apiClient,
        onExerciseAdded:
            (
              exId,
              exName,
              targetMuscle,
              sets,
              reps,
              weight,
              restSeconds,
            ) async {
              await _preloadExercises([exId]);
              final currentList = List<DailyWorkoutDetail>.from(
                _currentDateLog?.training ?? [],
              );
              final repsNum = int.tryParse(reps.split('-').first) ?? 10;

              final setList = List.generate(
                sets,
                (i) => DailyWorkoutSet(
                  setIndex: i + 1,
                  weight: weight,
                  reps: repsNum,
                  isCompleted: false,
                  restSeconds: restSeconds,
                ),
              );

              final existingIdx = currentList.indexWhere(
                (e) => e.exerciseId == exId,
              );
              if (existingIdx != -1) {
                currentList[existingIdx] = currentList[existingIdx].copyWith(
                  sets: sets,
                  reps: reps,
                  weight: weight,
                  setList: setList,
                );
              } else {
                currentList.add(
                  DailyWorkoutDetail(
                    exerciseId: exId,
                    exerciseName: exName,
                    targetMuscle: targetMuscle,
                    sets: sets,
                    reps: reps,
                    weight: weight,
                    setList: setList,
                    isCompleted: false,
                  ),
                );
              }

              await _saveTrainingLog(currentList);
              if (mounted) {
                setState(() => _expandedExercises.add(exId));
              }
            },
      ),
    );
  }

  // 弹出组间休息倒计时对话框
  void _showRestTimerDialog(int seconds) {
    showDialog<void>(
      context: context,
      builder: (context) => _RestTimerDialog(initialSeconds: seconds),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          '训练排班与每日打卡',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: isDark
            ? AppColors.darkBackground
            : const Color(0xFFF8F9FA),
        actions: [
          IconButton(
            tooltip: '锻炼方案模板库',
            icon: const Icon(Icons.assignment_outlined),
            onPressed: _showWorkoutTemplatesDrawer,
          ),
          IconButton(
            tooltip: '排班类型设置',
            icon: const Icon(Icons.tune_rounded),
            onPressed: _showDayTypePicker,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _initData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. 周一至周日日历导航胶囊
                    _buildWeeklyCalendarRibbon(isDark),
                    const SizedBox(height: 12),

                    // 2. 阶段信息与场地切换简报
                    _buildPhaseHeader(isDark),
                    const SizedBox(height: 14),

                    // 3. 今日训练总览概览卡片 (容量/组数/动作完成度)
                    _buildWorkoutSummaryCard(isDark),
                    const SizedBox(height: 16),

                    // 4. 今日合并动作瀑布流 (预设计划 + 实录打卡)
                    _buildExercisesWaterfall(isDark),
                    const SizedBox(height: 20),

                    // 5. 🎯 肌群刺激与有效组数分布分析板 (对标微量元素板)
                    _buildMuscleGroupStimulusCard(isDark),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
    );
  }

  // ================== 1. 周一至周日日历导航栏 ==================
  Widget _buildWeeklyCalendarRibbon(bool isDark) {
    final now = DateTime.now();
    final currentDay = now.weekday;
    final diffToMon = 1 - currentDay;
    final monday = now.add(Duration(days: diffToMon));

    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(7, (index) {
          final dayOfWeek = index + 1;
          final date = monday.add(Duration(days: index));
          final isSelected = _activeDay == dayOfWeek;
          final isToday = dayOfWeek == currentDay;

          // 匹配该天的排班计划
          final plan = _plans.firstWhere(
            (p) => p.dayOfWeek == dayOfWeek,
            orElse: () => TrainingPlanDetail(
              id: 0,
              phaseId: _currentPhase?.id ?? 0,
              venue: 'gym',
              dayOfWeek: dayOfWeek,
              dayType: dayOfWeek == 7 ? '休息日' : '训练日',
            ),
          );

          final isRest = plan.dayType.contains('休') || plan.dayType == 'rest';
          final dayName = ['一', '二', '三', '四', '五', '六', '日'][index];

          return Expanded(
            child: GestureDetector(
              onTap: () async {
                setState(() => _activeDay = dayOfWeek);
                await _loadDailyLogForActiveDay();
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                decoration: BoxDecoration(
                  color: isSelected
                      ? primaryColor
                      : (isToday
                            ? (isDark
                                  ? Colors.blue.shade900.withValues(alpha: 0.3)
                                  : Colors.blue.shade50)
                            : (isDark ? AppColors.darkSurface : Colors.white)),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? primaryColor
                        : (isToday
                              ? Colors.blue.shade400
                              : (isDark
                                    ? Colors.grey.shade800
                                    : Colors.grey.shade200)),
                    width: isSelected || isToday ? 1.5 : 1.0,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: primaryColor.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '周$dayName',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w500,
                        color: isSelected
                            ? Colors.white
                            : (isDark ? Colors.white70 : Colors.grey.shade700),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormat('MM/dd').format(date),
                      style: TextStyle(
                        fontSize: 9.5,
                        fontFamily: 'monospace',
                        color: isSelected
                            ? Colors.white70
                            : (isDark ? Colors.white38 : Colors.grey.shade400),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.2)
                            : (isRest
                                  ? Colors.grey.withValues(alpha: 0.15)
                                  : Colors.orange.withValues(alpha: 0.15)),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        isRest
                            ? '休'
                            : (plan.dayType.length > 2
                                  ? plan.dayType.substring(0, 2)
                                  : plan.dayType),
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? Colors.white
                              : (isRest ? Colors.grey : Colors.orange.shade700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ================== 2. 阶段信息与方案自由切换简报 ==================
  Widget _buildPhaseHeader(bool isDark) {
    final template = _getActiveWorkoutTemplate();

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // 阶段名称
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
          ),
          child: Text(
            _currentPhase?.name ?? '训练阶段',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),
        ),

        // 方案快速自由切换胶囊
        GestureDetector(
          onTap: _showTemplateSelectorModal,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? Colors.grey.shade700 : Colors.blue.shade200,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.fitness_center_rounded,
                  size: 13,
                  color: Colors.blue,
                ),
                const SizedBox(width: 5),
                Text(
                  template?.name ?? '选择训练方案',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.blue.shade900,
                  ),
                ),
                const SizedBox(width: 3),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: isDark ? Colors.white60 : Colors.grey.shade600,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // 弹出方案自由选择面板
  void _showTemplateSelectorModal() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '🏋️ 选择今日训练方案',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showWorkoutTemplatesDrawer();
                      },
                      icon: const Icon(Icons.tune, size: 14),
                      label: const Text(
                        '管理方案库',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              if (_workoutTemplates.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('暂无预设方案模板')),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    itemCount: _workoutTemplates.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final tmpl = _workoutTemplates[index];
                      final isSelected =
                          _getActiveWorkoutTemplate()?.id == tmpl.id;

                      return InkWell(
                        onTap: () {
                          setState(() => _selectedTemplateId = tmpl.id);
                          Navigator.pop(context);
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? (isDark
                                      ? Colors.blue.shade900.withValues(
                                          alpha: 0.3,
                                        )
                                      : Colors.blue.shade50)
                                : (isDark
                                      ? Colors.grey.shade900.withValues(
                                          alpha: 0.3,
                                        )
                                      : Colors.grey.shade50),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? Colors.blue
                                  : (isDark
                                        ? Colors.grey.shade800
                                        : Colors.grey.shade200),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tmpl.name,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? Colors.blue
                                          : (isDark
                                                ? Colors.white
                                                : Colors.black87),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${tmpl.exercises.length} 个动作 · 目标: ${tmpl.targetMuscle ?? "综合"}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark
                                          ? Colors.white38
                                          : Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: Colors.blue,
                                  size: 20,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ================== 3. 今日训练总览概览卡片 ==================
  Widget _buildWorkoutSummaryCard(bool isDark) {
    final activePlan = _getActivePlan();
    final template = _getActiveWorkoutTemplate();
    final isRest =
        activePlan.dayType.contains('休') || activePlan.dayType == 'rest';

    // 统计总容量与完成度
    final templateItems = template?.exercises ?? [];
    final loggedItems = _currentDateLog?.training ?? [];

    int plannedExercises = templateItems.length;
    int completedExercises = 0;

    int plannedSets = 0;
    for (final it in templateItems) {
      plannedSets += it.sets > 0 ? it.sets : 4;
    }

    int completedSets = 0;
    double totalVolume = 0.0; // kg x reps

    for (final it in loggedItems) {
      if (it.isCompleted) {
        completedExercises++;
      }
      for (final s in it.setList) {
        if (s.isCompleted) {
          completedSets++;
          final w = s.weight ?? 0.0;
          totalVolume += w * s.reps;
        }
      }
    }

    if (plannedExercises == 0 && loggedItems.isNotEmpty) {
      plannedExercises = loggedItems.length;
    }
    if (plannedSets == 0 && loggedItems.isNotEmpty) {
      for (final it in loggedItems) {
        plannedSets += it.sets;
      }
    }

    final double exProgress = plannedExercises > 0
        ? (completedExercises / plannedExercises).clamp(0.0, 1.0)
        : (loggedItems.isNotEmpty ? 1.0 : 0.0);

    final double setProgress = plannedSets > 0
        ? (completedSets / plannedSets).clamp(0.0, 1.0)
        : (completedSets > 0 ? 1.0 : 0.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '📊 今日训练总览',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.blue.shade900.withValues(alpha: 0.3)
                      : Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? Colors.blue.shade800 : Colors.blue.shade200,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.fitness_center_rounded,
                      size: 13,
                      color: Colors.blue.shade600,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '总容量: ${totalVolume.round()} kg',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isDark
                            ? Colors.blue.shade300
                            : Colors.blue.shade700,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (isRest)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.grey.shade900.withValues(alpha: 0.4)
                    : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Text('🛌', style: TextStyle(fontSize: 22)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '今日为排定的休息恢复日',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '建议进行轻度拉伸、保证充足睡眠、补充蛋白质以促进肌肉超量恢复。',
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? Colors.white54
                                : Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            Row(
              children: [
                // 动作完成度
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '动作完成',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? Colors.white60
                                  : Colors.grey.shade600,
                            ),
                          ),
                          Text(
                            '$completedExercises/$plannedExercises',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: exProgress,
                          backgroundColor: isDark
                              ? Colors.grey.shade800
                              : Colors.grey.shade200,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            exProgress >= 1.0 ? Colors.green : Colors.blue,
                          ),
                          minHeight: 6,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),

                // 总组数完成度
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '完成组数',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? Colors.white60
                                  : Colors.grey.shade600,
                            ),
                          ),
                          Text(
                            '$completedSets/$plannedSets 组',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: setProgress,
                          backgroundColor: isDark
                              ? Colors.grey.shade800
                              : Colors.grey.shade200,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            setProgress >= 1.0 ? Colors.green : Colors.orange,
                          ),
                          minHeight: 6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ================== 4. 今日合并动作瀑布流 (对标四餐瀑布流) ==================
  Widget _buildExercisesWaterfall(bool isDark) {
    final template = _getActiveWorkoutTemplate();
    final templateExercises = template?.exercises ?? [];
    final loggedExercises = _currentDateLog?.training ?? [];

    // 合并「模板预设」与「今日实录」
    final List<_UnifiedExerciseItem> displayItems = [];
    final Set<int> addedExerciseIds = {};

    // 1. 优先展示模板中所有预设动作 (保持计划完整性)
    for (final tmplIt in templateExercises) {
      final loggedIt = loggedExercises.cast<DailyWorkoutDetail?>().firstWhere(
        (l) => l?.exerciseId == tmplIt.exerciseId,
        orElse: () => null,
      );

      final exDetail = _exerciseCache[tmplIt.exerciseId];

      displayItems.add(
        _UnifiedExerciseItem(
          exerciseId: tmplIt.exerciseId,
          name:
              exDetail?.name ??
              tmplIt.exercise?.name ??
              '动作#${tmplIt.exerciseId}',
          targetMuscle:
              exDetail?.targetMuscle ??
              tmplIt.exercise?.targetMuscle ??
              template?.targetMuscle,
          plannedSets: tmplIt.sets > 0 ? tmplIt.sets : 4,
          plannedReps: tmplIt.reps,
          plannedWeight: tmplIt.weight,
          restSeconds: tmplIt.restSeconds,
          notes: tmplIt.notes,
          loggedDetail: loggedIt,
          tmplItem: tmplIt,
        ),
      );
      addedExerciseIds.add(tmplIt.exerciseId);
    }

    // 2. 补充放入今日实录中额外添加的加练动作
    for (final loggedIt in loggedExercises) {
      if (!addedExerciseIds.contains(loggedIt.exerciseId)) {
        final exDetail = _exerciseCache[loggedIt.exerciseId];
        displayItems.add(
          _UnifiedExerciseItem(
            exerciseId: loggedIt.exerciseId,
            name:
                loggedIt.exerciseName ??
                exDetail?.name ??
                '动作#${loggedIt.exerciseId}',
            targetMuscle: loggedIt.targetMuscle ?? exDetail?.targetMuscle,
            plannedSets: loggedIt.sets,
            plannedReps: loggedIt.reps,
            plannedWeight: loggedIt.weight,
            restSeconds: 90,
            notes: loggedIt.notes,
            loggedDetail: loggedIt,
            tmplItem: null,
          ),
        );
        addedExerciseIds.add(loggedIt.exerciseId);
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 头部操作条
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Text(
                    '🏋️ 今日训练动作流',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.grey.shade800
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '共 ${displayItems.length} 个动作',
                      style: TextStyle(
                        fontSize: 10,
                        color: isDark ? Colors.white60 : Colors.grey.shade600,
                      ),
                    ),
                  ),
                ],
              ),
              if (template != null && template.exercises.isNotEmpty)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: _applyTemplateToToday,
                  icon: const Icon(Icons.playlist_add_check_rounded, size: 16),
                  label: const Text('一键套用', style: TextStyle(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 12),

          if (displayItems.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.fitness_center_outlined,
                      size: 40,
                      color: isDark ? Colors.white24 : Colors.grey.shade300,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '今日尚未安排训练动作',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.white38 : Colors.grey.shade400,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _showAddExerciseDialog,
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('添加第一个动作'),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: displayItems.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = displayItems[index];
                return _buildExerciseCard(index + 1, item, isDark);
              },
            ),

          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),

          // 底部快捷操作按钮栏
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _showAddExerciseDialog,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('加练动作', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _showSaveAsTemplateDialog,
                  icon: const Icon(Icons.save_as_outlined, size: 16),
                  label: const Text('存为方案', style: TextStyle(fontSize: 12)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 单个动作卡片 (支持快速打勾 + 展开微调组数)
  Widget _buildExerciseCard(int seq, _UnifiedExerciseItem item, bool isDark) {
    final bool isCompleted = item.loggedDetail?.isCompleted ?? false;
    final bool isExpanded = _expandedExercises.contains(item.exerciseId);

    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? (isCompleted
                  ? Colors.green.shade900.withValues(alpha: 0.1)
                  : Colors.grey.shade900.withValues(alpha: 0.3))
            : (isCompleted
                  ? Colors.green.shade50.withValues(alpha: 0.4)
                  : Colors.grey.shade50),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCompleted
              ? (isDark ? Colors.green.shade800 : Colors.green.shade200)
              : (isDark ? Colors.grey.shade800 : Colors.grey.shade200),
        ),
      ),
      child: Column(
        children: [
          // 动作主栏
          InkWell(
            onTap: () {
              setState(() {
                if (isExpanded) {
                  _expandedExercises.remove(item.exerciseId);
                } else {
                  _expandedExercises.add(item.exerciseId);
                }
              });
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  // 序号
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? Colors.green
                          : (isDark
                                ? Colors.grey.shade800
                                : Colors.grey.shade300),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      seq.toString(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isCompleted
                            ? Colors.white
                            : (isDark ? Colors.white70 : Colors.grey.shade700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // 动作名与肌群标签
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                item.name,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  decoration: isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: isCompleted
                                      ? (isDark
                                            ? Colors.white60
                                            : Colors.grey.shade600)
                                      : (isDark
                                            ? Colors.white
                                            : Colors.grey.shade900),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (item.targetMuscle != null &&
                                item.targetMuscle!.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  item.targetMuscle!,
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    color: Colors.blue,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '预设: ${item.plannedSets}组 · ${item.plannedReps}次${item.plannedWeight != null ? " · ${item.plannedWeight}kg" : ""} · 间歇${item.restSeconds}s',
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? Colors.white38
                                : Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 组间休息计时器入口
                  IconButton(
                    tooltip: '组间计时器',
                    onPressed: () => _showRestTimerDialog(item.restSeconds),
                    icon: const Icon(Icons.timer_outlined, size: 18),
                    color: isDark ? Colors.white54 : Colors.grey.shade600,
                    visualDensity: VisualDensity.compact,
                  ),

                  // 快速打卡勾选圆圈
                  IconButton(
                    onPressed: () => _toggleExerciseCompleted(
                      item.exerciseId,
                      item.tmplItem,
                    ),
                    icon: Icon(
                      isCompleted
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: isCompleted
                          ? Colors.green
                          : (isDark ? Colors.white38 : Colors.grey.shade400),
                      size: 22,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
          ),

          // 展开各组明细
          if (isExpanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: _buildSetsEditor(item, isDark),
            ),
          ],
        ],
      ),
    );
  }

  // 动作展开后的各组明细表格
  Widget _buildSetsEditor(_UnifiedExerciseItem item, bool isDark) {
    final loggedDetail = item.loggedDetail;
    final setList =
        loggedDetail?.setList ??
        List.generate(
          item.plannedSets,
          (i) => DailyWorkoutSet(
            setIndex: i + 1,
            weight: item.plannedWeight,
            reps: int.tryParse(item.plannedReps.split('-').first) ?? 10,
            isCompleted: false,
            restSeconds: item.restSeconds,
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 表头
        Row(
          children: [
            const SizedBox(
              width: 40,
              child: Text(
                '组号',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ),
            const Expanded(
              child: Text(
                '重量 (kg)',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ),
            const Expanded(
              child: Text(
                '次数 (reps)',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ),
            const SizedBox(
              width: 40,
              child: Center(
                child: Text(
                  '状态',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),

        // 各组列表
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: setList.length,
          itemBuilder: (context, idx) {
            final setObj = setList[idx];
            final weightCtrl = TextEditingController(
              text: setObj.weight != null ? setObj.weight.toString() : '',
            );
            final repsCtrl = TextEditingController(
              text: setObj.reps.toString(),
            );

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 40,
                    child: Text(
                      'S${setObj.setIndex}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: setObj.isCompleted
                            ? Colors.green
                            : (isDark ? Colors.white70 : Colors.grey.shade800),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      height: 32,
                      margin: const EdgeInsets.only(right: 8),
                      child: TextField(
                        controller: weightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: const TextStyle(
                          fontSize: 12,
                          fontFamily: 'monospace',
                        ),
                        decoration: InputDecoration(
                          hintText: 'kg',
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onSubmitted: (val) {
                          final parsed = double.tryParse(val);
                          _updateSetValues(
                            item.exerciseId,
                            setObj.setIndex,
                            weight: parsed,
                          );
                        },
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      height: 32,
                      margin: const EdgeInsets.only(right: 8),
                      child: TextField(
                        controller: repsCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(
                          fontSize: 12,
                          fontFamily: 'monospace',
                        ),
                        decoration: InputDecoration(
                          hintText: 'reps',
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onSubmitted: (val) {
                          final parsed = int.tryParse(val);
                          if (parsed != null) {
                            _updateSetValues(
                              item.exerciseId,
                              setObj.setIndex,
                              reps: parsed,
                            );
                          }
                        },
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 40,
                    child: IconButton(
                      onPressed: () => _toggleSetCompleted(
                        item.exerciseId,
                        setObj.setIndex,
                        item.tmplItem,
                      ),
                      icon: Icon(
                        setObj.isCompleted
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        size: 18,
                        color: setObj.isCompleted ? Colors.green : Colors.grey,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ),
                ],
              ),
            );
          },
        ),

        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton.icon(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              onPressed: () =>
                  _addSetToExercise(item.exerciseId, item.tmplItem),
              icon: const Icon(Icons.add, size: 14),
              label: const Text('加一组', style: TextStyle(fontSize: 11)),
            ),
            if (setList.length > 1)
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: Colors.red.shade400,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => _removeSetFromExercise(item.exerciseId),
                icon: const Icon(Icons.remove, size: 14),
                label: const Text('减末组', style: TextStyle(fontSize: 11)),
              ),
          ],
        ),
      ],
    );
  }

  // ================== 5. 🎯 肌群刺激与组数分布分析板 (对标微量元素板) ==================
  Widget _buildMuscleGroupStimulusCard(bool isDark) {
    // 统计已打卡完成的组数 vs 计划预设组数
    final Map<String, int> actualMuscleSets = {};
    final Map<String, int> plannedMuscleSets = {};

    final template = _getActiveWorkoutTemplate();
    final templateExercises = template?.exercises ?? [];
    final loggedExercises = _currentDateLog?.training ?? [];

    // 1. 累加计划组数
    for (final tmplIt in templateExercises) {
      final exDetail = _exerciseCache[tmplIt.exerciseId];
      final muscle =
          exDetail?.targetMuscle ?? tmplIt.exercise?.targetMuscle ?? '';
      final sets = tmplIt.sets > 0 ? tmplIt.sets : 4;

      for (final target in muscleStimulusTargets) {
        if (target.matchKeywords.any(
          (k) =>
              muscle.contains(k) || (tmplIt.exercise?.name ?? '').contains(k),
        )) {
          plannedMuscleSets[target.key] =
              (plannedMuscleSets[target.key] ?? 0) + sets;
        }
      }
    }

    // 2. 累加已打卡完成组数
    for (final logIt in loggedExercises) {
      final exDetail = _exerciseCache[logIt.exerciseId];
      final muscle = logIt.targetMuscle ?? exDetail?.targetMuscle ?? '';
      int completedSets = 0;
      for (final s in logIt.setList) {
        if (s.isCompleted) completedSets++;
      }
      if (completedSets == 0 && logIt.isCompleted) {
        completedSets = logIt.sets;
      }

      for (final target in muscleStimulusTargets) {
        if (target.matchKeywords.any(
          (k) => muscle.contains(k) || (logIt.exerciseName ?? '').contains(k),
        )) {
          actualMuscleSets[target.key] =
              (actualMuscleSets[target.key] ?? 0) + completedSets;
        }
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  '🎯 肌群刺激与组数分布',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '已打卡 / 推荐目标',
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white38 : Colors.grey.shade500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: muscleStimulusTargets.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 16,
              childAspectRatio: 2.7,
            ),
            itemBuilder: (context, index) {
              final target = muscleStimulusTargets[index];
              final int actualSets = actualMuscleSets[target.key] ?? 0;
              final int plannedSets = plannedMuscleSets[target.key] ?? 0;

              final double pct = (actualSets / target.targetSets).clamp(
                0.0,
                2.0,
              );
              final int pctPercent = (pct * 100).round();

              Color barColor = Colors.green.shade400;
              if (pctPercent == 0) {
                barColor = isDark ? Colors.grey.shade600 : Colors.grey.shade400;
              } else if (pctPercent < 50) {
                barColor = Colors.orange.shade400;
              } else if (pctPercent > 100) {
                barColor = Colors.green.shade600;
              }

              return InkWell(
                onTap: () => _showMuscleContributionsDialog(
                  target,
                  actualSets,
                  plannedSets,
                ),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.grey.shade900.withValues(alpha: 0.3)
                        : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            target.label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          Text(
                            '$pctPercent%',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: pctPercent > 0
                                  ? barColor
                                  : (isDark
                                        ? Colors.white30
                                        : Colors.grey.shade400),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$actualSets/${target.targetSets} 组',
                            style: TextStyle(
                              fontSize: 9,
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w600,
                              color: pctPercent > 0
                                  ? (isDark
                                        ? Colors.green.shade300
                                        : Colors.green.shade700)
                                  : (isDark
                                        ? Colors.white54
                                        : Colors.grey.shade600),
                            ),
                          ),
                          if (plannedSets > 0 && actualSets == 0)
                            Text(
                              '预设 $plannedSets 组',
                              style: TextStyle(
                                fontSize: 8.5,
                                color: isDark
                                    ? Colors.white30
                                    : Colors.grey.shade400,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: pct > 1.0 ? 1.0 : pct,
                          backgroundColor: isDark
                              ? Colors.grey.shade800
                              : Colors.grey.shade200,
                          valueColor: AlwaysStoppedAnimation<Color>(barColor),
                          minHeight: 4,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // 弹出肌群动作贡献明细弹窗
  void _showMuscleContributionsDialog(
    MuscleStimulusTarget target,
    int actualSets,
    int plannedSets,
  ) {
    final List<_MuscleContributionItem> contribs = [];
    final Set<int> seenExIds = {};

    final loggedExercises = _currentDateLog?.training ?? [];
    final template = _getActiveWorkoutTemplate();
    final templateExercises = template?.exercises ?? [];

    // 1. 实录打卡动作
    for (final logIt in loggedExercises) {
      final exDetail = _exerciseCache[logIt.exerciseId];
      final muscle = logIt.targetMuscle ?? exDetail?.targetMuscle ?? '';
      if (target.matchKeywords.any(
        (k) => muscle.contains(k) || (logIt.exerciseName ?? '').contains(k),
      )) {
        int cSets = 0;
        for (final s in logIt.setList) {
          if (s.isCompleted) cSets++;
        }
        if (cSets == 0 && logIt.isCompleted) cSets = logIt.sets;

        if (cSets > 0) {
          contribs.add(
            _MuscleContributionItem(
              name: '✔ ${logIt.exerciseName ?? exDetail?.name ?? "动作"}',
              sets: cSets,
              isCompleted: true,
            ),
          );
          seenExIds.add(logIt.exerciseId);
        }
      }
    }

    // 2. 计划待打卡动作
    for (final tmplIt in templateExercises) {
      if (!seenExIds.contains(tmplIt.exerciseId)) {
        final exDetail = _exerciseCache[tmplIt.exerciseId];
        final muscle =
            exDetail?.targetMuscle ?? tmplIt.exercise?.targetMuscle ?? '';
        if (target.matchKeywords.any(
          (k) =>
              muscle.contains(k) || (tmplIt.exercise?.name ?? '').contains(k),
        )) {
          contribs.add(
            _MuscleContributionItem(
              name:
                  '⭕ ${exDetail?.name ?? tmplIt.exercise?.name ?? "动作"} (待打卡)',
              sets: tmplIt.sets > 0 ? tmplIt.sets : 4,
              isCompleted: false,
            ),
          );
        }
      }
    }

    contribs.sort((a, b) => b.sets.compareTo(a.sets));

    showDialog<void>(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final pctOfTarget = (actualSets / target.targetSets * 100).round();

        return AlertDialog(
          backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '🎯 ${target.label} 刺激排行',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, size: 20),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.grey.shade900.withValues(alpha: 0.5)
                        : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '今日已练: $actualSets 组 (推荐 ${target.targetSets} 组)',
                            style: const TextStyle(fontSize: 13),
                          ),
                          Text(
                            '$pctOfTarget%',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: pctOfTarget >= 100
                                  ? Colors.green
                                  : Colors.orange,
                            ),
                          ),
                        ],
                      ),
                      if (plannedSets > 0) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              '全天计划预设: $plannedSets 组',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark
                                    ? Colors.white38
                                    : Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (contribs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text(
                        '今日方案中暂无刺激该肌群的动作',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white38 : Colors.grey.shade400,
                        ),
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: contribs.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, idx) {
                        final c = contribs[idx];
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                c.name,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '${c.sets} 组',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 方案另存为新模板弹窗
  void _showSaveAsTemplateDialog() {
    final nameCtrl = TextEditingController(
      text: '方案_${DateFormat("MMdd").format(DateTime.now())}',
    );
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('保存为锻炼方案模板'),
          content: TextField(
            controller: nameCtrl,
            decoration: const InputDecoration(
              labelText: '方案名称',
              hintText: '如: 推胸高容量增强版',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(context);

                final currentTraining = _currentDateLog?.training ?? [];
                final exList = currentTraining.map((t) {
                  return {
                    'exercise_id': t.exerciseId,
                    'sets': t.sets,
                    'reps': t.reps,
                    'weight': t.weight,
                    'rest_seconds': 90,
                  };
                }).toList();

                try {
                  final res = await _apiClient.post<Map<String, dynamic>>(
                    ApiEndpoints.healthyWorkoutTemplates,
                    data: {
                      'name': name,
                      'venue': 'gym',
                      'exercises': exList,
                    },
                  );
                  if (res.data != null && res.data!['code'] == 200) {
                    await _loadWorkoutTemplates();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('方案【$name】已成功存入模板库！'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  }
                } catch (e) {
                  debugPrint('Error creating workout template: $e');
                }
              },
              child: const Text('保存'),
            ),
          ],
        );
      },
    );
  }

  // 打开锻炼方案模板管理抽屉
  void _showWorkoutTemplatesDrawer() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _WorkoutTemplatesDrawer(
        initialTemplates: _workoutTemplates,
        apiClient: _apiClient,
        onTemplateSelected: (tmplId) {
          setState(() => _selectedTemplateId = tmplId);
        },
        onTemplatesChanged: () async {
          await _loadWorkoutTemplates();
          if (mounted) setState(() {});
        },
      ),
    );
  }

  // 快速切换当前天训练类型
  void _showDayTypePicker() {
    final activePlan = _getActivePlan();
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '周${['一', '二', '三', '四', '五', '六', '日'][_activeDay - 1]} 训练类型',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: dayTypePresets.map((preset) {
                  final isSelected = activePlan.dayType == preset.value;
                  return ChoiceChip(
                    label: Text('${preset.emoji} ${preset.value}'),
                    selected: isSelected,
                    onSelected: (val) async {
                      Navigator.pop(context);
                      if (val) {
                        try {
                          if (activePlan.id != 0) {
                            await _apiClient.put<Map<String, dynamic>>(
                              '${ApiEndpoints.healthyPlans}/${activePlan.id}',
                              data: {
                                'day_type': preset.value,
                                'day_label': preset.value,
                              },
                            );
                          }
                          await _loadPlans();
                          if (mounted) setState(() {});
                        } catch (_) {}
                      }
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ================== 辅助统一动作模型 ==================
class _UnifiedExerciseItem {
  final int exerciseId;
  final String name;
  final String? targetMuscle;
  final int plannedSets;
  final String plannedReps;
  final double? plannedWeight;
  final int restSeconds;
  final String? notes;
  final DailyWorkoutDetail? loggedDetail;
  final WorkoutExerciseItem? tmplItem;

  _UnifiedExerciseItem({
    required this.exerciseId,
    required this.name,
    this.targetMuscle,
    required this.plannedSets,
    required this.plannedReps,
    this.plannedWeight,
    required this.restSeconds,
    this.notes,
    this.loggedDetail,
    this.tmplItem,
  });
}

class _MuscleContributionItem {
  final String name;
  final int sets;
  final bool isCompleted;

  _MuscleContributionItem({
    required this.name,
    required this.sets,
    required this.isCompleted,
  });
}

// ================== 锻炼方案模板管理抽屉 ==================
class _WorkoutTemplatesDrawer extends StatefulWidget {
  final List<WorkoutTemplateModel> initialTemplates;
  final ApiClient apiClient;
  final Function(int) onTemplateSelected;
  final VoidCallback onTemplatesChanged;

  const _WorkoutTemplatesDrawer({
    required this.initialTemplates,
    required this.apiClient,
    required this.onTemplateSelected,
    required this.onTemplatesChanged,
  });

  @override
  State<_WorkoutTemplatesDrawer> createState() =>
      _WorkoutTemplatesDrawerState();
}

class _WorkoutTemplatesDrawerState extends State<_WorkoutTemplatesDrawer> {
  late List<WorkoutTemplateModel> _templates;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _templates = List.from(widget.initialTemplates);
  }

  Future<void> _refreshTemplates() async {
    setState(() => _isLoading = true);
    try {
      final res = await widget.apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.healthyWorkoutTemplates,
      );
      if (res.data != null && res.data!['code'] == 200) {
        final rawList =
            res.data!['data']?['items'] as List<dynamic>? ??
            res.data!['data'] as List<dynamic>?;
        if (rawList != null) {
          _templates = rawList
              .map(
                (j) => WorkoutTemplateModel.fromJson(j as Map<String, dynamic>),
              )
              .toList();
        }
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _isLoading = false);
      widget.onTemplatesChanged();
    }
  }

  // 一键初始化经典分化方案
  Future<void> _initializeDefaultPresets() async {
    setState(() => _isLoading = true);
    try {
      final presets = [
        {
          'name': '胸三头推力日',
          'target_muscle': '胸大肌/肱三头肌',
          'venue': 'gym',
          'exercises': [
            {
              'exercise_id': 1,
              'sets': 4,
              'reps': '8-12',
              'weight': 60.0,
              'rest_seconds': 90,
            },
            {
              'exercise_id': 2,
              'sets': 4,
              'reps': '10-12',
              'weight': 20.0,
              'rest_seconds': 60,
            },
            {
              'exercise_id': 3,
              'sets': 3,
              'reps': '12-15',
              'weight': 25.0,
              'rest_seconds': 60,
            },
          ],
        },
        {
          'name': '拉背二头拉力日',
          'target_muscle': '背阔肌/肱二头肌',
          'venue': 'gym',
          'exercises': [
            {
              'exercise_id': 4,
              'sets': 4,
              'reps': '8-10',
              'weight': 50.0,
              'rest_seconds': 90,
            },
            {
              'exercise_id': 5,
              'sets': 4,
              'reps': '10-12',
              'weight': 40.0,
              'rest_seconds': 90,
            },
            {
              'exercise_id': 6,
              'sets': 3,
              'reps': '12-15',
              'weight': 15.0,
              'rest_seconds': 60,
            },
          ],
        },
        {
          'name': '腿部力量轰炸日',
          'target_muscle': '股四头肌/臀腿',
          'venue': 'gym',
          'exercises': [
            {
              'exercise_id': 7,
              'sets': 4,
              'reps': '6-10',
              'weight': 80.0,
              'rest_seconds': 120,
            },
            {
              'exercise_id': 8,
              'sets': 4,
              'reps': '10-12',
              'weight': 120.0,
              'rest_seconds': 90,
            },
          ],
        },
        {
          'name': '肩部立体塑形日',
          'target_muscle': '三角肌',
          'venue': 'gym',
          'exercises': [
            {
              'exercise_id': 10,
              'sets': 4,
              'reps': '8-12',
              'weight': 18.0,
              'rest_seconds': 90,
            },
            {
              'exercise_id': 11,
              'sets': 4,
              'reps': '12-15',
              'weight': 10.0,
              'rest_seconds': 60,
            },
          ],
        },
        {
          'name': '手臂专注强化日',
          'target_muscle': '二头/三头',
          'venue': 'gym',
          'exercises': [
            {
              'exercise_id': 6,
              'sets': 4,
              'reps': '10-12',
              'weight': 15.0,
              'rest_seconds': 60,
            },
            {
              'exercise_id': 3,
              'sets': 4,
              'reps': '10-12',
              'weight': 25.0,
              'rest_seconds': 60,
            },
          ],
        },
        {
          'name': '全身综合与心肺日',
          'target_muscle': '全身/心肺',
          'venue': 'gym',
          'exercises': [
            {
              'exercise_id': 12,
              'sets': 4,
              'reps': '15-20',
              'weight': 0.0,
              'rest_seconds': 45,
            },
          ],
        },
        {
          'name': '休息恢复日',
          'target_muscle': '全身拉伸',
          'venue': 'home',
          'exercises': [],
        },
      ];

      for (final p in presets) {
        await widget.apiClient.post<Map<String, dynamic>>(
          ApiEndpoints.healthyWorkoutTemplates,
          data: p,
        );
      }
      await _refreshTemplates();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('已成功初始化经典锻炼方案库！'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('初始化失败: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 打开方案编辑器 (新建或编辑)
  void _openTemplateEditor([WorkoutTemplateModel? template]) {
    showDialog<void>(
      context: context,
      builder: (context) => WorkoutTemplateEditorDialog(
        initialTemplate: template,
        apiClient: widget.apiClient,
        onSaved: () async {
          await _refreshTemplates();
        },
      ),
    );
  }

  // 删除方案
  Future<void> _deleteTemplate(WorkoutTemplateModel tmpl) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除方案确认'),
        content: Text('确定要删除锻炼方案【${tmpl.name}】吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await widget.apiClient.delete<Map<String, dynamic>>(
          ApiEndpoints.healthyWorkoutTemplates,
          data: {
            'pks': [tmpl.id],
          },
        );
        await _refreshTemplates();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('删除失败: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // 顶部栏
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.assignment_outlined,
                      size: 20,
                      color: Colors.blue,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      '锻炼方案模板库',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.blue.withValues(alpha: 0.1),
                        foregroundColor: Colors.blue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                      ),
                      onPressed: () => _openTemplateEditor(),
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text(
                        '新建方案',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _templates.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.fitness_center_outlined,
                            size: 54,
                            color: isDark
                                ? Colors.white24
                                : Colors.grey.shade300,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            '暂无预设锻炼方案模板',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '您可以手动创建自定义方案，或一键导入推荐的经典课表',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? Colors.white38
                                  : Colors.grey.shade500,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => _openTemplateEditor(),
                                icon: const Icon(Icons.add, size: 16),
                                label: const Text('手动新建方案'),
                              ),
                              const SizedBox(width: 12),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: _initializeDefaultPresets,
                                icon: const Icon(
                                  Icons.flash_on_rounded,
                                  size: 16,
                                ),
                                label: const Text('一键初始化经典方案'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _templates.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final tmpl = _templates[index];
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.grey.shade900.withValues(alpha: 0.4)
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark
                                ? Colors.grey.shade800
                                : Colors.grey.shade200,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tmpl.name,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      if (tmpl.targetMuscle != null &&
                                          tmpl.targetMuscle!.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          '目标: ${tmpl.targetMuscle}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.blue.shade400,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blue,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.pop(context);
                                    widget.onTemplateSelected(tmpl.id);
                                  },
                                  child: const Text(
                                    '选择此方案 ➔',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '动作数: ${tmpl.exercises.length} 个',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark
                                        ? Colors.white38
                                        : Colors.grey.shade500,
                                  ),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      tooltip: '编辑方案',
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 16,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () =>
                                          _openTemplateEditor(tmpl),
                                    ),
                                    IconButton(
                                      tooltip: '删除方案',
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 16,
                                      ),
                                      color: Colors.red.shade400,
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => _deleteTemplate(tmpl),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ================== 锻炼方案编辑器 Dialog (新建/编辑) ==================
class WorkoutTemplateEditorDialog extends StatefulWidget {
  final WorkoutTemplateModel? initialTemplate;
  final ApiClient apiClient;
  final VoidCallback onSaved;

  const WorkoutTemplateEditorDialog({
    super.key,
    this.initialTemplate,
    required this.apiClient,
    required this.onSaved,
  });

  @override
  State<WorkoutTemplateEditorDialog> createState() =>
      _WorkoutTemplateEditorDialogState();
}

class _WorkoutTemplateEditorDialogState
    extends State<WorkoutTemplateEditorDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _muscleCtrl;
  final List<WorkoutExerciseItem> _exercises = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final tmpl = widget.initialTemplate;
    _nameCtrl = TextEditingController(text: tmpl?.name ?? '');
    _muscleCtrl = TextEditingController(text: tmpl?.targetMuscle ?? '');
    if (tmpl != null) {
      _exercises.addAll(tmpl.exercises);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _muscleCtrl.dispose();
    super.dispose();
  }

  void _addExercise() {
    showDialog<void>(
      context: context,
      builder: (context) => AddExerciseSearchDialog(
        apiClient: widget.apiClient,
        onExerciseAdded:
            (id, name, targetMuscle, sets, reps, weight, restSeconds) {
              setState(() {
                _exercises.add(
                  WorkoutExerciseItem(
                    exerciseId: id,
                    sets: sets,
                    reps: reps,
                    weight: weight,
                    restSeconds: restSeconds,
                    exercise: ExerciseDetail(
                      id: id,
                      name: name,
                      targetMuscle: targetMuscle,
                    ),
                  ),
                );
              });
            },
      ),
    );
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入方案名称')),
      );
      return;
    }

    setState(() => _isSaving = true);
    final payloadExercises = _exercises.map((e) {
      return {
        'exercise_id': e.exerciseId,
        'sets': e.sets,
        'reps': e.reps,
        'weight': e.weight,
        'rest_seconds': e.restSeconds,
        'notes': e.notes,
      };
    }).toList();

    final data = {
      'name': name,
      'target_muscle': _muscleCtrl.text.trim(),
      'venue': 'gym',
      'exercises': payloadExercises,
    };

    try {
      if (widget.initialTemplate == null) {
        // 新建
        await widget.apiClient.post<Map<String, dynamic>>(
          ApiEndpoints.healthyWorkoutTemplates,
          data: data,
        );
      } else {
        // 编辑更新
        await widget.apiClient.put<Map<String, dynamic>>(
          '${ApiEndpoints.healthyWorkoutTemplates}/${widget.initialTemplate!.id}',
          data: data,
        );
      }
      if (mounted) {
        Navigator.pop(context);
        widget.onSaved();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEditing = widget.initialTemplate != null;

    return Dialog(
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 600),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEditing ? '✏️ 编辑锻炼方案' : '➕ 新建锻炼方案',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 20),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: '方案名称',
                  hintText: '如: 胸三头推力增强日',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
              const SizedBox(height: 10),

              TextField(
                controller: _muscleCtrl,
                decoration: InputDecoration(
                  labelText: '目标肌群 (选填)',
                  hintText: '如: 胸部/肱三头肌',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '动作配置列表',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  TextButton.icon(
                    onPressed: _addExercise,
                    icon: const Icon(Icons.add, size: 14),
                    label: const Text('添加动作', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              Expanded(
                child: _exercises.isEmpty
                    ? Center(
                        child: Text(
                          '暂无动作，点击上方添加动作',
                          style: TextStyle(
                            color: isDark
                                ? Colors.white38
                                : Colors.grey.shade400,
                            fontSize: 12,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: _exercises.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, idx) {
                          final ex = _exercises[idx];
                          return Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.grey.shade900.withValues(alpha: 0.5)
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ex.exercise?.name ??
                                            '动作 #${ex.exerciseId}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${ex.sets}组 · ${ex.reps}次 · 建议${ex.weight ?? 0}kg · 间歇${ex.restSeconds}s',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color: isDark
                                              ? Colors.white54
                                              : Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                    color: Colors.red,
                                  ),
                                  onPressed: () {
                                    setState(() => _exercises.removeAt(idx));
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _isSaving ? null : _save,
                    child: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('保存方案'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ================== 动作搜索与组数配置 Dialog ==================
class AddExerciseSearchDialog extends StatefulWidget {
  final ApiClient apiClient;
  final Function(
    int id,
    String name,
    String? targetMuscle,
    int sets,
    String reps,
    double? weight,
    int restSeconds,
  )
  onExerciseAdded;

  const AddExerciseSearchDialog({
    super.key,
    required this.apiClient,
    required this.onExerciseAdded,
  });

  @override
  State<AddExerciseSearchDialog> createState() =>
      _AddExerciseSearchDialogState();
}

class _AddExerciseSearchDialogState extends State<AddExerciseSearchDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<ExerciseSearchResult> _results = [];
  bool _isSearching = false;
  Timer? _debounce;

  // 选中的动作 (为 null 时处于搜索列表状态，不为 null 时处于参数配置状态)
  ExerciseSearchResult? _selectedExercise;

  // 参数配置状态
  int _configuredSets = 4;
  String _configuredReps = '8-12';
  double _configuredWeight = 20.0;
  int _configuredRestSeconds = 90;

  final TextEditingController _repsCtrl = TextEditingController(text: '8-12');
  final TextEditingController _weightCtrl = TextEditingController(text: '20.0');

  @override
  void initState() {
    super.initState();
    _searchExercises('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _repsCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      _searchExercises(query);
    });
  }

  Future<void> _searchExercises(String query) async {
    setState(() => _isSearching = true);
    try {
      final res = await widget.apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.healthyExercises,
        queryParameters: {'name': query, 'limit': 30},
      );
      if (res.data != null && res.data!['code'] == 200) {
        final rawList =
            res.data!['data']?['items'] as List<dynamic>? ??
            res.data!['data'] as List<dynamic>?;
        if (rawList != null) {
          _results = rawList
              .map(
                (j) => ExerciseSearchResult.fromJson(j as Map<String, dynamic>),
              )
              .toList();
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _isSearching = false);
  }

  void _selectExerciseToConfigure(ExerciseSearchResult ex) {
    setState(() {
      _selectedExercise = ex;
      _configuredSets = 4;
      _configuredReps = '8-12';
      _configuredWeight = 20.0;
      _configuredRestSeconds = 90;
      _repsCtrl.text = '8-12';
      _weightCtrl.text = '20.0';
    });
  }

  void _confirmAdd() {
    if (_selectedExercise == null) return;
    final parsedWeight =
        double.tryParse(_weightCtrl.text.trim()) ?? _configuredWeight;
    final repsStr = _repsCtrl.text.trim().isNotEmpty
        ? _repsCtrl.text.trim()
        : _configuredReps;

    widget.onExerciseAdded(
      _selectedExercise!.id,
      _selectedExercise!.name,
      _selectedExercise!.targetMuscle,
      _configuredSets,
      repsStr,
      parsedWeight,
      _configuredRestSeconds,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 580),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: _selectedExercise == null
              ? _buildSearchStep(isDark)
              : _buildConfigStep(isDark),
        ),
      ),
    );
  }

  // 第一步：动作搜索列表
  Widget _buildSearchStep(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(Icons.search, size: 20, color: Colors.blue),
                SizedBox(width: 8),
                Text(
                  '选择训练动作',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close, size: 20),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
        const SizedBox(height: 12),

        TextField(
          controller: _searchCtrl,
          decoration: InputDecoration(
            hintText: '搜索动作 (如: 卧推, 深蹲, 引体向上)',
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: _searchCtrl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () {
                      _searchCtrl.clear();
                      _searchExercises('');
                    },
                  )
                : null,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
          ),
          onChanged: _onSearchChanged,
        ),
        const SizedBox(height: 12),

        Expanded(
          child: _isSearching
              ? const Center(child: CircularProgressIndicator())
              : _results.isEmpty
              ? Center(
                  child: Text(
                    '未找到匹配动作',
                    style: TextStyle(
                      color: isDark ? Colors.white38 : Colors.grey.shade400,
                      fontSize: 13,
                    ),
                  ),
                )
              : ListView.separated(
                  itemCount: _results.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final ex = _results[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(
                              ex.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (ex.nameEn != null && ex.nameEn!.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                ex.nameEn!,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? Colors.white38
                                      : Colors.grey.shade500,
                                  fontStyle: FontStyle.italic,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          '${ex.targetMuscle ?? ex.category ?? "综合"} · ${ex.equipment ?? "常规器械"}${ex.difficulty != null ? " · ${ex.difficulty}" : ""}',
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? Colors.white54
                                : Colors.grey.shade600,
                          ),
                        ),
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: Colors.blue,
                      ),
                      onTap: () => _selectExerciseToConfigure(ex),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // 第二步：精细化组数与参数配置
  Widget _buildConfigStep(bool isDark) {
    final ex = _selectedExercise!;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 动作信息头部
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: '返回重选',
                onPressed: () => setState(() => _selectedExercise = null),
                icon: const Icon(Icons.arrow_back_ios_rounded, size: 18),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ex.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '目标: ${ex.targetMuscle ?? "综合"} · 器械: ${ex.equipment ?? "常规"}',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white38 : Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, size: 20),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),

          // 1. 组数配置 (Sets)
          const Text(
            '1. 预设组数',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: isDark
                      ? Colors.grey.shade800
                      : Colors.grey.shade200,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  if (_configuredSets > 1) {
                    setState(() => _configuredSets--);
                  }
                },
                icon: const Icon(Icons.remove, size: 16),
              ),
              Container(
                width: 70,
                alignment: Alignment.center,
                child: Text(
                  '$_configuredSets 组',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: isDark
                      ? Colors.grey.shade800
                      : Colors.grey.shade200,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  if (_configuredSets < 20) {
                    setState(() => _configuredSets++);
                  }
                },
                icon: const Icon(Icons.add, size: 16),
              ),
              const SizedBox(width: 12),
              // 组数快捷胶囊
              Expanded(
                child: Wrap(
                  spacing: 6,
                  children: [3, 4, 5, 6].map((s) {
                    final isSel = _configuredSets == s;
                    return GestureDetector(
                      onTap: () => setState(() => _configuredSets = s),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isSel
                              ? Colors.blue
                              : (isDark
                                    ? Colors.grey.shade900
                                    : Colors.grey.shade100),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$s组',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isSel
                                ? Colors.white
                                : (isDark
                                      ? Colors.white70
                                      : Colors.grey.shade700),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2. 目标重量 (Weight kg)
          const Text(
            '2. 建议目标重量 (kg)',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _weightCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    hintText: '如 50.0',
                    suffixText: 'kg',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  onChanged: (val) {
                    final p = double.tryParse(val);
                    if (p != null) _configuredWeight = p;
                  },
                ),
              ),
              const SizedBox(width: 8),
              // 重量快捷调整
              Wrap(
                spacing: 4,
                children: [
                  _buildWeightAdjustBtn('+2.5'),
                  _buildWeightAdjustBtn('+5'),
                  _buildWeightAdjustBtn('+10'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 3. 推荐次数 (Reps)
          const Text(
            '3. 推荐每组次数 (reps)',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _repsCtrl,
                  decoration: InputDecoration(
                    hintText: '如 8-12',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  onChanged: (val) => _configuredReps = val,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: ['6-8 (力量)', '8-12 (增肌)', '10-15 (塑形)', '15-20 (耐力)'].map(
              (r) {
                final rawReps = r.split(' ').first;
                final isSel = _repsCtrl.text == rawReps;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _configuredReps = rawReps;
                      _repsCtrl.text = rawReps;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isSel
                          ? Colors.blue
                          : (isDark
                                ? Colors.grey.shade900
                                : Colors.grey.shade100),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      r,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: isSel
                            ? Colors.white
                            : (isDark ? Colors.white70 : Colors.grey.shade700),
                      ),
                    ),
                  ),
                );
              },
            ).toList(),
          ),
          const SizedBox(height: 16),

          // 4. 组间休息时间 (Rest Seconds)
          const Text(
            '4. 推荐组间休息 (秒)',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [60, 90, 120, 180].map((sec) {
              final isSel = _configuredRestSeconds == sec;
              return GestureDetector(
                onTap: () => setState(() => _configuredRestSeconds = sec),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isSel
                        ? Colors.blue
                        : (isDark
                              ? Colors.grey.shade900
                              : Colors.grey.shade100),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${sec}s 休息',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isSel
                          ? Colors.white
                          : (isDark ? Colors.white70 : Colors.grey.shade700),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),

          // 确认添加大按钮
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _confirmAdd,
              icon: const Icon(Icons.check_circle_rounded, size: 18),
              label: const Text(
                '确认添加此动作 ➔',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeightAdjustBtn(String deltaStr) {
    return ActionChip(
      padding: EdgeInsets.zero,
      labelPadding: const EdgeInsets.symmetric(horizontal: 6),
      label: Text(
        deltaStr,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
      ),
      onPressed: () {
        final current = double.tryParse(_weightCtrl.text) ?? 0.0;
        final delta = double.tryParse(deltaStr) ?? 0.0;
        final newWeight = (current + delta).clamp(0.0, 999.0);
        setState(() {
          _configuredWeight = newWeight;
          _weightCtrl.text = newWeight.toString();
        });
      },
    );
  }
}

// ================== 组间休息倒计时 Dialog ==================
class _RestTimerDialog extends StatefulWidget {
  final int initialSeconds;
  const _RestTimerDialog({required this.initialSeconds});

  @override
  State<_RestTimerDialog> createState() => _RestTimerDialogState();
}

class _RestTimerDialogState extends State<_RestTimerDialog> {
  late int _remaining;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _remaining = widget.initialSeconds;
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_remaining > 0) {
        setState(() => _remaining--);
      } else {
        _timer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final minutes = _remaining ~/ 60;
    final seconds = _remaining % 60;
    final timeStr =
        '${minutes.toString().padLeft(2, "0")}:${seconds.toString().padLeft(2, "0")}';

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text('⏱ 组间间歇倒计时', textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            timeStr,
            style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.w900,
              fontFamily: 'monospace',
              color: Colors.blue,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton(
                onPressed: () => setState(() => _remaining += 30),
                child: const Text('+30s'),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => setState(
                  () => _remaining = (_remaining - 30).clamp(0, 999),
                ),
                child: const Text('-30s'),
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('结束休息'),
        ),
      ],
    );
  }
}

// ================== 数据实体模型 ==================

class ExerciseDetail {
  final int id;
  final String name;
  final String? nameEn;
  final String? targetMuscle;
  final String? category;
  final String? equipment;
  final String? difficulty;
  final String? description;
  final List<String>? images;
  final List<String>? instructions;

  ExerciseDetail({
    required this.id,
    required this.name,
    this.nameEn,
    this.targetMuscle,
    this.category,
    this.equipment,
    this.difficulty,
    this.description,
    this.images,
    this.instructions,
  });

  factory ExerciseDetail.fromJson(Map<String, dynamic> json) {
    final nameZh = json['name_zh'] as String?;
    final nameVal = json['name'] as String?;
    final nameEnVal = json['name_en'] as String?;

    String? muscleStr;
    if (json['primary_muscles'] is List) {
      final muscles = (json['primary_muscles'] as List)
          .map((e) => e.toString())
          .toList();
      if (muscles.isNotEmpty) {
        muscleStr = muscles.join('/');
      }
    }
    muscleStr ??=
        json['target_muscle'] as String? ?? json['category'] as String?;

    return ExerciseDetail(
      id: _toInt(json['id']),
      name: nameZh?.isNotEmpty == true
          ? nameZh!
          : (nameVal?.isNotEmpty == true ? nameVal! : (nameEnVal ?? '')),
      nameEn: nameEnVal,
      targetMuscle: muscleStr,
      category: json['category'] as String?,
      equipment: json['equipment'] as String?,
      difficulty: json['difficulty'] as String?,
      description: json['description'] as String?,
      images: (json['images'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
      instructions: (json['instructions'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
    );
  }
}

class ExerciseSearchResult {
  final int id;
  final String name;
  final String? nameEn;
  final String? targetMuscle;
  final String? category;
  final String? equipment;
  final String? difficulty;

  ExerciseSearchResult({
    required this.id,
    required this.name,
    this.nameEn,
    this.targetMuscle,
    this.category,
    this.equipment,
    this.difficulty,
  });

  factory ExerciseSearchResult.fromJson(Map<String, dynamic> json) {
    final nameZh = json['name_zh'] as String?;
    final nameVal = json['name'] as String?;
    final nameEnVal = json['name_en'] as String?;

    String? muscleStr;
    if (json['primary_muscles'] is List) {
      final muscles = (json['primary_muscles'] as List)
          .map((e) => e.toString())
          .toList();
      if (muscles.isNotEmpty) {
        muscleStr = muscles.join('/');
      }
    }
    muscleStr ??=
        json['target_muscle'] as String? ?? json['category'] as String?;

    return ExerciseSearchResult(
      id: _toInt(json['id']),
      name: nameZh?.isNotEmpty == true
          ? nameZh!
          : (nameVal?.isNotEmpty == true ? nameVal! : (nameEnVal ?? '')),
      nameEn: nameEnVal,
      targetMuscle: muscleStr,
      category: json['category'] as String?,
      equipment: json['equipment'] as String?,
      difficulty: json['difficulty'] as String?,
    );
  }
}

class DailyWorkoutSet {
  final int setIndex;
  final double? weight;
  final int reps;
  final bool isCompleted;
  final int restSeconds;

  DailyWorkoutSet({
    required this.setIndex,
    this.weight,
    required this.reps,
    required this.isCompleted,
    this.restSeconds = 90,
  });

  DailyWorkoutSet copyWith({
    int? setIndex,
    double? weight,
    int? reps,
    bool? isCompleted,
    int? restSeconds,
  }) {
    return DailyWorkoutSet(
      setIndex: setIndex ?? this.setIndex,
      weight: weight ?? this.weight,
      reps: reps ?? this.reps,
      isCompleted: isCompleted ?? this.isCompleted,
      restSeconds: restSeconds ?? this.restSeconds,
    );
  }

  factory DailyWorkoutSet.fromJson(Map<String, dynamic> json) {
    return DailyWorkoutSet(
      setIndex: _toInt(json['set_index'], 1),
      weight: _toDoubleOrNull(json['weight']),
      reps: _toInt(json['reps'], 10),
      isCompleted: json['is_completed'] as bool? ?? false,
      restSeconds: _toInt(json['rest_seconds'], 90),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'set_index': setIndex,
      'weight': weight,
      'reps': reps,
      'is_completed': isCompleted,
      'rest_seconds': restSeconds,
    };
  }
}

class DailyWorkoutDetail {
  final int exerciseId;
  final String? exerciseName;
  final String? targetMuscle;
  final int sets;
  final String reps;
  final double? weight;
  final List<DailyWorkoutSet> setList;
  final String? notes;
  final bool isCompleted;

  DailyWorkoutDetail({
    required this.exerciseId,
    this.exerciseName,
    this.targetMuscle,
    required this.sets,
    required this.reps,
    this.weight,
    required this.setList,
    this.notes,
    required this.isCompleted,
  });

  DailyWorkoutDetail copyWith({
    int? exerciseId,
    String? exerciseName,
    String? targetMuscle,
    int? sets,
    String? reps,
    double? weight,
    List<DailyWorkoutSet>? setList,
    String? notes,
    bool? isCompleted,
  }) {
    return DailyWorkoutDetail(
      exerciseId: exerciseId ?? this.exerciseId,
      exerciseName: exerciseName ?? this.exerciseName,
      targetMuscle: targetMuscle ?? this.targetMuscle,
      sets: sets ?? this.sets,
      reps: reps ?? this.reps,
      weight: weight ?? this.weight,
      setList: setList ?? this.setList,
      notes: notes ?? this.notes,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  factory DailyWorkoutDetail.fromJson(Map<String, dynamic> json) {
    final rawSets =
        json['set_list'] as List<dynamic>? ??
        json['sets_data'] as List<dynamic>?;
    final List<DailyWorkoutSet> parsedSets = [];
    if (rawSets != null) {
      for (final s in rawSets) {
        if (s is Map<String, dynamic>) {
          parsedSets.add(DailyWorkoutSet.fromJson(s));
        }
      }
    }

    return DailyWorkoutDetail(
      exerciseId: _toInt(json['exercise_id']),
      exerciseName: json['exercise_name'] as String?,
      targetMuscle: json['target_muscle'] as String?,
      sets: _toInt(json['sets'], parsedSets.isNotEmpty ? parsedSets.length : 4),
      reps: json['reps']?.toString() ?? '8-12',
      weight: _toDoubleOrNull(json['weight']),
      setList: parsedSets,
      notes: json['notes'] as String?,
      isCompleted: json['is_completed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'exercise_id': exerciseId,
      'exercise_name': exerciseName,
      'target_muscle': targetMuscle,
      'sets': sets,
      'reps': reps,
      'weight': weight,
      'set_list': setList.map((s) => s.toJson()).toList(),
      'notes': notes,
      'is_completed': isCompleted,
    };
  }
}

class DailyLogDetail {
  final int id;
  final String logDate;
  final String? dayType;
  final List<DailyWorkoutDetail> training;

  DailyLogDetail({
    required this.id,
    required this.logDate,
    this.dayType,
    required this.training,
  });

  DailyLogDetail copyWith({
    int? id,
    String? logDate,
    String? dayType,
    List<DailyWorkoutDetail>? training,
  }) {
    return DailyLogDetail(
      id: id ?? this.id,
      logDate: logDate ?? this.logDate,
      dayType: dayType ?? this.dayType,
      training: training ?? this.training,
    );
  }

  factory DailyLogDetail.fromJson(Map<String, dynamic> json) {
    final rawTraining = json['training'] as List<dynamic>? ?? [];
    final List<DailyWorkoutDetail> parsed = [];
    for (final it in rawTraining) {
      if (it is Map<String, dynamic>) {
        parsed.add(DailyWorkoutDetail.fromJson(it));
      }
    }

    return DailyLogDetail(
      id: _toInt(json['id']),
      logDate: (json['log_date'] ?? json['date']) as String? ?? '',
      dayType: json['day_type'] as String?,
      training: parsed,
    );
  }
}

class WorkoutExerciseItem {
  final int exerciseId;
  final int sets;
  final String reps;
  final double? weight;
  final int restSeconds;
  final String? notes;
  final ExerciseDetail? exercise;

  WorkoutExerciseItem({
    required this.exerciseId,
    required this.sets,
    required this.reps,
    this.weight,
    required this.restSeconds,
    this.notes,
    this.exercise,
  });

  factory WorkoutExerciseItem.fromJson(Map<String, dynamic> json) {
    final exJson = json['exercise'] as Map<String, dynamic>?;
    return WorkoutExerciseItem(
      exerciseId: _toInt(json['exercise_id']),
      sets: _toInt(json['sets'], 4),
      reps: json['reps']?.toString() ?? '8-12',
      weight: _toDoubleOrNull(json['weight']),
      restSeconds: _toInt(json['rest_seconds'], 90),
      notes: json['notes'] as String?,
      exercise: exJson != null ? ExerciseDetail.fromJson(exJson) : null,
    );
  }
}

class WorkoutTemplateModel {
  final int id;
  final String name;
  final String? targetMuscle;
  final String venue;
  final String? description;
  final int sortOrder;
  final List<WorkoutExerciseItem> exercises;
  final String? notes;

  WorkoutTemplateModel({
    required this.id,
    required this.name,
    this.targetMuscle,
    required this.venue,
    this.description,
    required this.sortOrder,
    required this.exercises,
    this.notes,
  });

  factory WorkoutTemplateModel.fromJson(Map<String, dynamic> json) {
    final rawList = json['exercises'] as List<dynamic>? ?? [];
    final List<WorkoutExerciseItem> parsed = [];
    for (final it in rawList) {
      if (it is Map<String, dynamic>) {
        parsed.add(WorkoutExerciseItem.fromJson(it));
      }
    }

    return WorkoutTemplateModel(
      id: _toInt(json['id']),
      name: json['name'] as String? ?? '',
      targetMuscle: json['target_muscle'] as String?,
      venue: json['venue'] as String? ?? 'gym',
      description: json['description'] as String?,
      sortOrder: _toInt(json['sort_order']),
      exercises: parsed,
      notes: json['notes'] as String?,
    );
  }
}

class TrainingPlanDetail {
  final int id;
  final int phaseId;
  final String venue;
  final int dayOfWeek;
  final String dayType;
  final String? dayLabel;
  final int? workoutTemplateId;
  final List<dynamic> exerciseIds;

  TrainingPlanDetail({
    required this.id,
    required this.phaseId,
    required this.venue,
    required this.dayOfWeek,
    required this.dayType,
    this.dayLabel,
    this.workoutTemplateId,
    this.exerciseIds = const [],
  });

  factory TrainingPlanDetail.fromJson(Map<String, dynamic> json) {
    return TrainingPlanDetail(
      id: _toInt(json['id']),
      phaseId: _toInt(json['phase_id']),
      venue: json['venue'] as String? ?? 'gym',
      dayOfWeek: _toInt(json['day_of_week'], 1),
      dayType: json['day_type'] as String? ?? '训练日',
      dayLabel: json['day_label'] as String?,
      workoutTemplateId: _toIntOrNull(json['workout_template_id']),
      exerciseIds: json['exercise_ids'] as List<dynamic>? ?? const [],
    );
  }
}
