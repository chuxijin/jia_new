import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/core/theme/app_colors.dart';
import 'package:jia/core/theme/app_decorations.dart';
import 'package:jia/features/wellness/view/healthy_diet_page.dart';
import 'package:jia/features/wellness/view/healthy_reaction_page.dart';
import 'package:jia/features/wellness/view/healthy_workout_page.dart';
import 'package:jia/features/wellness/view/training_phases_page.dart';
import 'package:jia/features/wellness/view/healthy_history_page.dart';
import 'package:jia/core/widgets/micro_interactions/micro_interactions.dart';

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

/// 训练阶段数据模型
class TrainingPhaseModel {
  TrainingPhaseModel({
    required this.id,
    required this.phaseKey,
    required this.name,
    this.shortName,
    this.description,
    this.startDate,
    this.endDate,
    required this.status,
    this.trainKcal,
    this.trainProtein,
    this.trainCarbs,
    this.trainFat,
    this.restKcal,
    this.restProtein,
    this.restCarbs,
    this.restFat,
  });

  factory TrainingPhaseModel.fromJson(Map<String, dynamic> json) {
    return TrainingPhaseModel(
      id: _toInt(json['id']),
      phaseKey: json['phase_key'] as String? ?? '',
      name: json['name'] as String? ?? '',
      shortName: json['short_name'] as String?,
      description: json['description'] as String?,
      startDate: json['start_date'] as String?,
      endDate: json['end_date'] as String?,
      status: _toInt(json['status']),
      trainKcal: _toIntOrNull(json['train_kcal']),
      trainProtein: _toDoubleOrNull(json['train_protein_g']),
      trainCarbs: _toDoubleOrNull(json['train_carbs_g']),
      trainFat: _toDoubleOrNull(json['train_fat_g']),
      restKcal: _toIntOrNull(json['rest_kcal']),
      restProtein: _toDoubleOrNull(json['rest_protein_g']),
      restCarbs: _toDoubleOrNull(json['rest_carbs_g']),
      restFat: _toDoubleOrNull(json['rest_fat_g']),
    );
  }

  final int id;
  final String phaseKey;
  final String name;
  final String? shortName;
  final String? description;
  final String? startDate;
  final String? endDate;
  final int status;
  final int? trainKcal;
  final double? trainProtein;
  final double? trainCarbs;
  final double? trainFat;
  final int? restKcal;
  final double? restProtein;
  final double? restCarbs;
  final double? restFat;
}

/// 健康档案数据模型
class UserProfileModel {
  UserProfileModel({
    required this.name,
    this.age,
    this.heightCm,
    this.startWeight,
    this.startBodyFat,
    this.targetWeight,
    this.targetBodyFatLow,
    this.targetBodyFatHigh,
    required this.currentPhase,
    this.planStartDate,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      name: json['name'] as String? ?? '未设置',
      age: _toIntOrNull(json['age']),
      heightCm: _toDoubleOrNull(json['height_cm']),
      startWeight: _toDoubleOrNull(json['start_weight']),
      startBodyFat: _toDoubleOrNull(json['start_body_fat']),
      targetWeight: _toDoubleOrNull(json['target_weight']),
      targetBodyFatLow: _toDoubleOrNull(json['target_body_fat_low']),
      targetBodyFatHigh: _toDoubleOrNull(json['target_body_fat_high']),
      currentPhase: json['current_phase'] as String? ?? '未设定阶段',
      planStartDate: json['plan_start_date'] as String?,
    );
  }
  final String name;
  final int? age;
  final double? heightCm;
  final double? startWeight;
  final double? startBodyFat;
  final double? targetWeight;
  final double? targetBodyFatLow;
  final double? targetBodyFatHigh;
  final String currentPhase;
  final String? planStartDate;
}

/// 每日日志数据模型
class DailyLogModel {
  DailyLogModel({
    this.id,
    required this.date,
    this.weight,
    this.bodyFat,
    this.kcalIntake = 0,
    this.kcalTarget = 2200,
    this.waterMl,
    this.sleepHours,
    required this.habits,
  });

  factory DailyLogModel.fromJson(Map<String, dynamic> json) {
    final habitsMap = <String, bool>{};
    final habitsData = json['habits'];
    if (habitsData is Map<String, dynamic>) {
      habitsData.forEach((key, value) {
        if (value is bool) habitsMap[key] = value;
      });
    }

    // 统计热量
    double kcal = 0;
    final meals = (json['meals'] as List<dynamic>?) ?? [];
    for (final m in meals) {
      if (m is Map<String, dynamic> && m['items'] != null) {
        final items = m['items'] as List<dynamic>;
        for (final it in items) {
          if (it is Map<String, dynamic>) {
            kcal += _toDouble(it['kcal']);
          }
        }
      }
    }

    return DailyLogModel(
      id: _toIntOrNull(json['id']),
      date: json['log_date'] as String? ?? '',
      weight: _toDoubleOrNull(json['weight_kg']),
      bodyFat: _toDoubleOrNull(json['body_fat_pct']),
      kcalIntake: kcal.round(),
      kcalTarget: 2200,
      waterMl: _toIntOrNull(json['water_ml']),
      sleepHours: _toDoubleOrNull(json['sleep_hours']),
      habits: habitsMap,
    );
  }
  final int? id;
  final String date;
  final double? weight;
  final double? bodyFat;
  final int kcalIntake;
  final int kcalTarget;
  final int? waterMl;
  final double? sleepHours;
  final Map<String, bool> habits;
}

/// 健康与体脂趋势点模型
class HealthyTrendPoint {
  HealthyTrendPoint({
    required this.date,
    this.weight,
    this.bodyFat,
  });

  factory HealthyTrendPoint.fromJson(Map<String, dynamic> json) {
    return HealthyTrendPoint(
      date: json['log_date'] as String? ?? '',
      weight: _toDoubleOrNull(json['weight_kg']),
      bodyFat: _toDoubleOrNull(json['body_fat_pct']),
    );
  }
  final String date;
  final double? weight;
  final double? bodyFat;
}

/// 总览页使用的训练计划摘要
class TrainingPlanSummary {
  TrainingPlanSummary({
    required this.id,
    required this.phaseId,
    required this.venue,
    required this.dayOfWeek,
    this.dayLabel,
    required this.dayType,
    required this.exerciseIds,
  });

  factory TrainingPlanSummary.fromJson(Map<String, dynamic> json) {
    final List<int> exerciseIds = [];

    // 从关联的 workout_template 中解析动作
    if (json['workout_template'] is Map<String, dynamic>) {
      final wt = json['workout_template'] as Map<String, dynamic>;
      final rawEx = wt['exercises'];
      if (rawEx is List) {
        for (final item in rawEx) {
          if (item is Map<String, dynamic>) {
            final exIdVal = item['exercise_id'];
            if (exIdVal != null) {
              final int exId = _toInt(exIdVal);
              if (exId > 0) exerciseIds.add(exId);
            }
          }
        }
      }
    }

    // 兼容历史字段 'exercise_ids'
    final rawExerciseIds = json['exercise_ids'];
    if (rawExerciseIds is List && exerciseIds.isEmpty) {
      exerciseIds.addAll(
        rawExerciseIds.map(_toInt).where((id) => id > 0),
      );
    }

    // 解析后端可能带有的 'exercises' 列表格式
    final rawExList = json['exercises'];
    if (rawExList is List && exerciseIds.isEmpty) {
      for (final item in rawExList) {
        if (item is Map<String, dynamic>) {
          final exIdVal = item['exercise_id'];
          if (exIdVal != null) {
            final int exId = _toInt(exIdVal);
            if (exId > 0) {
              exerciseIds.add(exId);
            }
          }
        }
      }
    }

    return TrainingPlanSummary(
      id: _toInt(json['id']),
      phaseId: _toInt(json['phase_id']),
      venue: json['venue'] as String? ?? 'gym',
      dayOfWeek: _toInt(json['day_of_week'], 1),
      dayLabel: json['day_label'] as String?,
      dayType: json['day_type'] as String? ?? 'train',
      exerciseIds: exerciseIds,
    );
  }

  final int id;
  final int phaseId;
  final String venue;
  final int dayOfWeek;
  final String? dayLabel;
  final String dayType;
  final List<int> exerciseIds;

  bool get isRestDay =>
      dayType == 'rest' || dayType.contains('休') || dayType.contains('rest');

  String get displayLabel {
    if (isRestDay) return '休息日';
    final label = dayLabel?.trim();
    if (label != null && label.isNotEmpty) return label;
    return '力量训练';
  }
}

/// 生活页面 - 健康管理 Tab (集成自原 fitness 核心总览与打卡功能)
class HealthyTab extends StatefulWidget {
  const HealthyTab({super.key});

  @override
  State<HealthyTab> createState() => _HealthyTabState();
}

class _HealthyTabState extends State<HealthyTab>
    with AutomaticKeepAliveClientMixin {
  final ApiClient _apiClient = ApiClient();

  bool _isLoading = true;
  UserProfileModel? _profile;
  DailyLogModel? _todayLog;
  TrainingPhaseModel? _currentPhase;
  List<TrainingPlanSummary> _trainingPlans = [];
  List<HealthyTrendPoint> _trendHistory = [];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadHealthyData();
  }

  /// 细化网络加载：对各个请求进行独立 try-catch 拦截，保障非全错韧性，让体重历史折线图始终使用真实后端数据
  Future<void> _loadHealthyData() async {
    setState(() => _isLoading = true);
    _trainingPlans = [];

    // 1. 获取 User Profile 档案
    try {
      final profileRes = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.healthyProfiles,
      );
      if (profileRes.data != null && profileRes.data!['code'] == 200) {
        final profileData = profileRes.data!['data'];
        if (profileData != null) {
          _profile = UserProfileModel.fromJson(
            profileData as Map<String, dynamic>,
          );
        }
      }
    } catch (_) {}

    // 2. 获取今日 Log
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    try {
      final logRes = await _apiClient.get<Map<String, dynamic>>(
        '${ApiEndpoints.healthyDailyLogs}/date/$todayStr',
      );
      if (logRes.data != null && logRes.data!['code'] == 200) {
        final logData = logRes.data!['data'];
        if (logData != null) {
          _todayLog = DailyLogModel.fromJson(logData as Map<String, dynamic>);
        }
      }
    } catch (_) {}

    // 3. 获取训练阶段列表并计算当前阶段
    try {
      final phasesRes = await _apiClient.get<Map<String, dynamic>>(
        '${ApiEndpoints.healthyPhases}/all',
      );
      if (phasesRes.data != null && phasesRes.data!['code'] == 200) {
        final rawList = phasesRes.data!['data'] as List<dynamic>?;
        if (rawList != null) {
          final list = rawList
              .map(
                (json) =>
                    TrainingPhaseModel.fromJson(json as Map<String, dynamic>),
              )
              .toList();

          _currentPhase = list.firstWhere(
            (p) => p.status == 1,
            orElse: () {
              final today = DateTime.now();
              return list.firstWhere(
                (p) {
                  if (p.startDate == null || p.endDate == null) return false;
                  try {
                    final start = DateTime.parse(p.startDate!);
                    final end = DateTime.parse(
                      p.endDate!,
                    ).add(const Duration(hours: 23, minutes: 59));
                    return today.isAfter(start) && today.isBefore(end);
                  } catch (_) {
                    return false;
                  }
                },
                orElse: () => list.isNotEmpty ? list.first : list[0],
              );
            },
          );
        }
      }
    } catch (_) {}

    // 4. 获取当前阶段下所有训练排班，用于总览页“今日训练”
    if (_currentPhase != null) {
      try {
        final plansRes = await _apiClient.get<Map<String, dynamic>>(
          ApiEndpoints.healthyPlansByPhase(_currentPhase!.id),
        );
        if (plansRes.data != null && plansRes.data!['code'] == 200) {
          final rawPlans = plansRes.data!['data'] as List<dynamic>?;
          if (rawPlans != null) {
            _trainingPlans = rawPlans
                .map(
                  (json) => TrainingPlanSummary.fromJson(
                    json as Map<String, dynamic>,
                  ),
                )
                .toList();
          }
        }
      } catch (_) {}
    }

    // 5. 从真实后端获取最近 30 天体重与体脂变化趋势 (使用后端专用趋势接口)
    try {
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
      final dateFromStr = DateFormat('yyyy-MM-dd').format(thirtyDaysAgo);
      final listRes = await _apiClient.get<Map<String, dynamic>>(
        '${ApiEndpoints.healthyDailyLogs}/trend',
        queryParameters: {
          'date_from': dateFromStr,
          'date_to': todayStr,
        },
      );
      if (listRes.data != null && listRes.data!['code'] == 200) {
        final rawList = listRes.data!['data'] as List<dynamic>?;
        if (rawList != null) {
          final list = rawList
              .map(
                (json) =>
                    HealthyTrendPoint.fromJson(json as Map<String, dynamic>),
              )
              .toList();
          setState(() {
            _trendHistory = list;
          });
        }
      }
    } catch (_) {}

    // 6. 极备容错：仅当完全无任何接口响应时，加载 Mock 框架以保障首次演示完备
    if (_profile == null && _currentPhase == null && _trendHistory.isEmpty) {
      _loadMockData();
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _loadMockData() {
    _profile = UserProfileModel(
      name: '薄肌探索者',
      age: 26,
      heightCm: 178,
      startWeight: 75.0,
      targetWeight: 70.0,
      currentPhase: '增肌塑形期',
      planStartDate: '2026-05-01',
    );

    _todayLog = DailyLogModel(
      date: DateFormat('yyyy-MM-dd').format(DateTime.now()),
      weight: 72.8,
      bodyFat: 16.2,
      kcalIntake: 1450,
      kcalTarget: 2200,
      waterMl: 800,
      sleepHours: 7.5,
      habits: {},
    );

    _currentPhase = TrainingPhaseModel(
      id: 0,
      phaseKey: 'P1',
      name: '增肌塑形·基础适应期',
      shortName: '第一阶段',
      description: '基础构建与耐力爬坡周，重点关注膳食热量盈余。',
      startDate: '2026-05-01',
      endDate: '2026-07-31',
      status: 1,
      trainKcal: 2300,
      restKcal: 1900,
    );

    _trendHistory = [
      HealthyTrendPoint(date: '05-24', weight: 75.0, bodyFat: 19.2),
      HealthyTrendPoint(date: '05-25', weight: 74.8, bodyFat: 18.5),
      HealthyTrendPoint(date: '05-26', weight: 74.2, bodyFat: 18.2),
      HealthyTrendPoint(date: '05-27', weight: 73.9, bodyFat: 18.0),
      HealthyTrendPoint(date: '05-28', weight: 74.1, bodyFat: 18.1),
      HealthyTrendPoint(date: '05-29', weight: 73.5, bodyFat: 17.8),
      HealthyTrendPoint(date: '05-30', weight: 73.2, bodyFat: 17.5),
      HealthyTrendPoint(date: '05-31', weight: 73.0, bodyFat: 17.3),
      HealthyTrendPoint(date: '06-01', weight: 72.7, bodyFat: 17.0),
      HealthyTrendPoint(date: '06-02', weight: 72.8, bodyFat: 17.1),
    ];
  }

  void _showAddOptionsBottomSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (context) {
        final cardBorderColor = isDark
            ? Colors.amber.shade900.withValues(alpha: 0.1)
            : Colors.amber.shade100.withValues(alpha: 0.4);
        return Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : const Color(0xFFFFFDF9),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(
                color: cardBorderColor,
                width: 1.5,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.black12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '➕ 选择记录内容',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              // 今日日常记录入口
              InkWell(
                onTap: () {
                  Navigator.pop(context);
                  _showQuickLogBottomSheet(context);
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.03)
                        : Colors.black.withValues(alpha: 0.01),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark ? Colors.white10 : Colors.grey.shade200,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.blue.shade900.withValues(alpha: 0.2)
                              : Colors.blue.shade50,
                          shape: BoxShape.circle,
                        ),
                        child: const Text('📝', style: TextStyle(fontSize: 18)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '今日健康打卡',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '记录今日体重、体脂、饮水量和睡眠时长',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark
                                    ? Colors.white30
                                    : Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: isDark ? Colors.white24 : Colors.grey.shade400,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // 体脂秤详细导入/快速记录入口
              InkWell(
                onTap: () {
                  Navigator.pop(context);
                  _showUserProfileRecordDialog(context);
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.03)
                        : Colors.black.withValues(alpha: 0.01),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark ? Colors.white10 : Colors.grey.shade200,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.orange.shade900.withValues(alpha: 0.2)
                              : Colors.orange.shade50,
                          shape: BoxShape.circle,
                        ),
                        child: const Text('⚖️', style: TextStyle(fontSize: 18)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '录入体脂秤档案',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '支持快速手动记录，或一键粘贴 JSON 导入多维数据',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark
                                    ? Colors.white30
                                    : Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: isDark ? Colors.white24 : Colors.grey.shade400,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showUserProfileRecordDialog(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final ageController = TextEditingController(
      text: _profile?.age?.toString() ?? '',
    );
    final heightController = TextEditingController(
      text: _profile?.heightCm?.toString() ?? '',
    );
    final weightController = TextEditingController();
    final bodyFatController = TextEditingController();
    final heartRateController = TextEditingController();
    String selectedGender = 'male';

    final jsonController = TextEditingController();

    const String exampleJson = '''{
  "gender": "male",
  "age": 28,
  "height_cm": 175.0,
  "weight_kg": 72.5,
  "body_fat_pct": 15.5,
  "heart_rate": 72,
  "basal_metabolism": 1650,
  "body_water_pct": 58.2,
  "protein_pct": 18.5,
  "bone_mass_kg": 3.2,
  "muscle_kg": 56.4,
  "visceral_fat_level": 5.0,
  "body_age": 26,
  "total_water_kg": 42.2,
  "protein_kg": 13.4,
  "fat_kg": 11.2,
  "left_upper_fat_kg": 0.4,
  "right_upper_fat_kg": 0.4,
  "trunk_fat_kg": 6.2,
  "left_lower_fat_kg": 2.1,
  "right_lower_fat_kg": 2.1,
  "left_upper_muscle_kg": 3.1,
  "right_upper_muscle_kg": 3.1,
  "trunk_muscle_kg": 26.2,
  "left_lower_muscle_kg": 8.8,
  "right_lower_muscle_kg": 8.8,
  "device_model": "Mi Body Fat Scale 2"
}''';

    showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return DefaultTabController(
              length: 2,
              child: AlertDialog(
                backgroundColor: isDark
                    ? AppColors.darkSurface
                    : const Color(0xFFFFFDF9),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: BorderSide(
                    color: isDark
                        ? Colors.grey.shade800
                        : Colors.orange.shade100.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                contentPadding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                title: Row(
                  children: [
                    Text(
                      '⚖️ 录入体脂秤数据',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                content: Container(
                  width: double.maxFinite,
                  constraints: const BoxConstraints(
                    maxWidth: 400,
                    maxHeight: 420,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        height: 38,
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.04)
                              : Colors.black.withValues(alpha: 0.02),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: TabBar(
                          dividerColor: Colors.transparent,
                          indicatorColor: Colors.transparent,
                          labelColor: isDark
                              ? Colors.white
                              : AppColors.primaryBlue,
                          unselectedLabelColor: isDark
                              ? Colors.white38
                              : Colors.grey.shade500,
                          indicatorSize: TabBarIndicatorSize.tab,
                          indicator: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: isDark
                                ? []
                                : [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.05,
                                      ),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                          ),
                          tabs: const [
                            Tab(text: '快速记录'),
                            Tab(text: 'JSON 导入'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Expanded(
                        child: TabBarView(
                          children: [
                            // 1. 快速记录表单
                            SingleChildScrollView(
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildDialogInputColumn(
                                          label: '年龄 (岁)',
                                          controller: ageController,
                                          keyboardType: TextInputType.number,
                                          hintText: '28',
                                          isDark: isDark,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildDialogInputColumn(
                                          label: '身高 (cm)',
                                          controller: heightController,
                                          keyboardType:
                                              const TextInputType.numberWithOptions(
                                                decimal: true,
                                              ),
                                          hintText: '175.0',
                                          isDark: isDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildDialogInputColumn(
                                          label: '体重 (kg)',
                                          controller: weightController,
                                          keyboardType:
                                              const TextInputType.numberWithOptions(
                                                decimal: true,
                                              ),
                                          hintText: '72.5',
                                          isDark: isDark,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildDialogInputColumn(
                                          label: '体脂率 (%)',
                                          controller: bodyFatController,
                                          keyboardType:
                                              const TextInputType.numberWithOptions(
                                                decimal: true,
                                              ),
                                          hintText: '15.5',
                                          isDark: isDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildDialogInputColumn(
                                          label: '心率 (bpm)',
                                          controller: heartRateController,
                                          keyboardType: TextInputType.number,
                                          hintText: '72',
                                          isDark: isDark,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '性别',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: isDark
                                                    ? Colors.white60
                                                    : Colors.grey.shade700,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Container(
                                              height: 44,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: isDark
                                                    ? Colors.white.withValues(
                                                        alpha: 0.05,
                                                      )
                                                    : Colors.black.withValues(
                                                        alpha: 0.02,
                                                      ),
                                                borderRadius:
                                                    BorderRadius.circular(16),
                                              ),
                                              child: DropdownButtonHideUnderline(
                                                child: DropdownButton<String>(
                                                  value: selectedGender,
                                                  isExpanded: true,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    color: isDark
                                                        ? Colors.white
                                                        : Colors.black87,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                  dropdownColor: isDark
                                                      ? AppColors.darkSurface
                                                      : Colors.white,
                                                  items: const [
                                                    DropdownMenuItem(
                                                      value: 'male',
                                                      child: Text('男 (male)'),
                                                    ),
                                                    DropdownMenuItem(
                                                      value: 'female',
                                                      child: Text('女 (female)'),
                                                    ),
                                                  ],
                                                  onChanged: (val) {
                                                    if (val != null) {
                                                      setDialogState(() {
                                                        selectedGender = val;
                                                      });
                                                    }
                                                  },
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            // 2. JSON 导入
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      '请粘贴体脂秤测量的完整 JSON 数据：',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isDark
                                            ? Colors.white38
                                            : Colors.grey.shade600,
                                      ),
                                    ),
                                    const Spacer(),
                                    InkWell(
                                      onTap: () async {
                                        await Clipboard.setData(
                                          const ClipboardData(
                                            text: exampleJson,
                                          ),
                                        );
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                '📋 示例 JSON 已复制到剪切板，请直接粘贴！',
                                              ),
                                              duration: Duration(seconds: 2),
                                            ),
                                          );
                                        }
                                      },
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryBlue
                                              .withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.copy,
                                              size: 12,
                                              color: AppColors.primaryBlue,
                                            ),
                                            SizedBox(width: 4),
                                            Text(
                                              '复制示例',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.primaryBlue,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Expanded(
                                  child: TextField(
                                    controller: jsonController,
                                    maxLines: 7,
                                    style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 12,
                                    ),
                                    decoration: InputDecoration(
                                      hintText:
                                          '{\n  "weight_kg": 72.5,\n  "body_fat_pct": 15.5,\n  ...\n}',
                                      hintStyle: TextStyle(
                                        fontSize: 11,
                                        color: isDark
                                            ? Colors.white24
                                            : Colors.grey.shade400,
                                      ),
                                      filled: true,
                                      fillColor: isDark
                                          ? Colors.white.withValues(alpha: 0.03)
                                          : Colors.black.withValues(
                                              alpha: 0.01,
                                            ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        borderSide: BorderSide.none,
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        borderSide: BorderSide(
                                          color: AppColors.primaryBlue
                                              .withValues(alpha: 0.5),
                                          width: 1.5,
                                        ),
                                      ),
                                      contentPadding: const EdgeInsets.all(12),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('取消'),
                  ),
                  Builder(
                    builder: (context) {
                      return ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(50),
                          ),
                        ),
                        onPressed: () async {
                          final int tabIndex = DefaultTabController.of(
                            context,
                          ).index;

                          try {
                            final userRes = await _apiClient
                                .get<Map<String, dynamic>>(
                                  ApiEndpoints.currentUser,
                                );
                            int? userId;
                            if (userRes.data != null &&
                                userRes.data!['code'] == 200) {
                              userId = userRes.data!['data']['id'] as int?;
                            }
                            if (userId == null) {
                              throw Exception('未能获取到登录用户ID');
                            }

                            final body = <String, dynamic>{
                              'user_id': userId,
                            };

                            if (tabIndex == 0) {
                              final w = double.tryParse(weightController.text);
                              if (w == null) {
                                throw Exception('体重为必填项');
                              }
                              body['weight_kg'] = w;
                              body['measured_at'] = DateTime.now()
                                  .toUtc()
                                  .toIso8601String();
                              body['gender'] = selectedGender;

                              final age = int.tryParse(ageController.text);
                              if (age != null) body['age'] = age;

                              final h = double.tryParse(heightController.text);
                              if (h != null) body['height_cm'] = h;

                              final bf = double.tryParse(
                                bodyFatController.text,
                              );
                              if (bf != null) body['body_fat_pct'] = bf;

                              final hr = int.tryParse(heartRateController.text);
                              if (hr != null) body['heart_rate'] = hr;
                            } else {
                              final text = jsonController.text.trim();
                              if (text.isEmpty) {
                                throw Exception('粘贴内容不能为空');
                              }
                              final Map<String, dynamic> parsed =
                                  jsonDecode(text) as Map<String, dynamic>;
                              body.addAll(parsed);

                              if (!body.containsKey('measured_at')) {
                                body['measured_at'] = DateTime.now()
                                    .toUtc()
                                    .toIso8601String();
                              }
                            }

                            final res = await _apiClient
                                .post<Map<String, dynamic>>(
                                  ApiEndpoints.healthyProfiles,
                                  data: body,
                                );

                            if (res.data != null && res.data!['code'] == 200) {
                              if (context.mounted) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('🎉 体脂秤健康档案录入成功！'),
                                  ),
                                );
                              }
                              await _loadHealthyData();
                            } else {
                              throw Exception(res.data!['msg'] ?? '提交档案失败');
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('⚠️ 录入失败: $e')),
                              );
                            }
                          }
                        },
                        child: const Text('确定导入'),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDialogInputColumn({
    required String label,
    required TextEditingController controller,
    required TextInputType keyboardType,
    required String hintText,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white60 : Colors.grey.shade700,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.white30 : Colors.grey.shade400,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
            filled: true,
            fillColor: isDark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.black.withValues(alpha: 0.02),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: AppColors.primaryBlue.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 弹出“快速记录今日数据” BottomSheet 表单
  void _showQuickLogBottomSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    final weightController = TextEditingController(
      text: _todayLog?.weight?.toString() ?? '',
    );
    final bodyFatController = TextEditingController(
      text: _todayLog?.bodyFat?.toString() ?? '',
    );
    final sleepController = TextEditingController(
      text: _todayLog?.sleepHours?.toString() ?? '',
    );
    final waterController = TextEditingController(
      text: _todayLog?.waterMl?.toString() ?? '',
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (context) {
        final cardBorderColor = isDark
            ? Colors.amber.shade900.withValues(alpha: 0.1)
            : Colors.amber.shade100.withValues(alpha: 0.4);
        return Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : const Color(0xFFFFFDF9),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(
                color: cardBorderColor,
                width: 1.5,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.black12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text(
                    '📝 快速记录今日健康数据',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  Text(
                    todayStr,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white38 : Colors.grey.shade500,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _buildInputColumn(
                      label: '体重 (kg)',
                      controller: weightController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      hintText: '如 72.5',
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildInputColumn(
                      label: '体脂率 (%)',
                      controller: bodyFatController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      hintText: '如 15.5',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildInputColumn(
                      label: '饮水量 (ml)',
                      controller: waterController,
                      keyboardType: TextInputType.number,
                      hintText: '如 1200',
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildInputColumn(
                      label: '睡眠时长 (小时)',
                      controller: sleepController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      hintText: '如 7.5',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50), // 药丸型圆角
                    ),
                    shadowColor: AppColors.primaryBlue.withValues(alpha: 0.3),
                  ),
                  onPressed: () async {
                    final double? w = double.tryParse(weightController.text);
                    final double? bf = double.tryParse(bodyFatController.text);
                    final double? s = double.tryParse(sleepController.text);
                    final int? wt = int.tryParse(waterController.text);

                    final body = <String, dynamic>{
                      'log_date': todayStr,
                    };
                    if (w != null) body['weight_kg'] = w;
                    if (bf != null) body['body_fat_pct'] = bf;
                    if (s != null) body['sleep_hours'] = s;
                    if (wt != null) body['water_ml'] = wt;

                    if (_todayLog != null) {
                      body['habits'] = _todayLog!.habits;
                    }

                    try {
                      if (_todayLog?.id != null) {
                        await _apiClient.put<Map<String, dynamic>>(
                          '${ApiEndpoints.healthyDailyLogs}/${_todayLog!.id}',
                          data: body,
                        );
                      } else {
                        await _apiClient.post<Map<String, dynamic>>(
                          ApiEndpoints.healthyDailyLogs,
                          data: body,
                        );
                      }

                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('今日数据记录成功！'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                      await _loadHealthyData();
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('保存数据失败: $e')),
                        );
                      }
                    }
                  },
                  child: const Text(
                    '保存今日记录',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInputColumn({
    required String label,
    required TextEditingController controller,
    required TextInputType keyboardType,
    required String hintText,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white60 : Colors.grey.shade700,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.white30 : Colors.grey.shade400,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            filled: true,
            fillColor: isDark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.black.withValues(alpha: 0.02),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16), // 16dp 圆角
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: AppColors.primaryBlue.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBorder = Border.all(
      color: AppColors.primaryAccent.withValues(alpha: 0.08),
      width: 1.5,
    );

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadHealthyData,
        child: ShimmerCrossfade(
          isLoading: _isLoading && _profile == null,
          skeleton: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                ShimmerBox(
                  width: double.infinity,
                  height: 90,
                  borderRadius: 16,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: ShimmerBox(height: 130, borderRadius: 20)),
                    const SizedBox(width: 12),
                    Expanded(child: ShimmerBox(height: 130, borderRadius: 20)),
                  ],
                ),
                const SizedBox(height: 16),
                ShimmerBox(
                  width: double.infinity,
                  height: 260,
                  borderRadius: 20,
                ),
                const SizedBox(height: 16),
                ShimmerBox(
                  width: double.infinity,
                  height: 75,
                  borderRadius: 20,
                ),
              ],
            ),
          ),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. 计划当前阶段 Banner
                _buildPhaseBanner(context),
                const SizedBox(height: 16),

                // 2. 今日饮食与今日训练并排卡片大组
                _buildAdaptiveIntakeWorkoutCards(cardBorder),
                const SizedBox(height: 16),

                // 3. 动态折线图 (使用真实体重追踪趋势)
                _buildWeightTrendCard(isDark, cardBorder),
                const SizedBox(height: 16),

                // 历史日志入口
                _buildHistoryLogsCard(isDark, cardBorder),
                const SizedBox(height: 16),

                // 4. 反应力训练入口
                _buildReactionTrainingCard(isDark, cardBorder),
                const SizedBox(height: 80), // 留出 FAB 悬浮空间
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: SpringTouch(
        onTap: () => _showAddOptionsBottomSheet(context),
        child: FloatingActionButton(
          heroTag: 'healthy_tab_fab_unique',
          onPressed: () => _showAddOptionsBottomSheet(context),
          backgroundColor: AppColors.primaryBlue,
          foregroundColor: Colors.white,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.add, size: 24),
        ),
      ),
    );
  }

  /// 1. 当前计划 Banner
  Widget _buildPhaseBanner(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // 智能组合阶段简称与名称，去掉“24个月薄肌计划”硬编码前缀
    final stageName = _currentPhase != null
        ? '${_currentPhase!.shortName ?? _currentPhase!.phaseKey}：${_currentPhase!.name}'
        : '尚未激活健身阶段';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.blue.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.blue.shade100,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stageName,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white70 : Colors.blue.shade900,
                  ),
                ),
                if (_currentPhase != null &&
                    _currentPhase!.startDate != null &&
                    _currentPhase!.endDate != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '📅 ${_currentPhase!.startDate} 至 ${_currentPhase!.endDate}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white38 : Colors.blue.shade600,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  _currentPhase?.description ?? '请添加你的计划时间周段，以开启日常目标统计。',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white60 : Colors.blue.shade700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (context) => const TrainingPhasesPage(),
                ),
              ).then((_) => _loadHealthyData());
            },
            icon: Icon(
              Icons.add_circle_outline,
              color: isDark ? Colors.white70 : Colors.blue.shade800,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  /// 2. 重组后的“今日饮食”与“今日训练”卡片网格
  Widget _buildAdaptiveIntakeWorkoutCards(BoxBorder border) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final todayPlan = _getTodayTrainingPlan();
    final bool isRest = todayPlan?.isRestDay ?? false;
    final int kcal = _todayLog?.kcalIntake ?? 0;
    final int kcalTarget = isRest
        ? (_currentPhase?.restKcal ??
              _currentPhase?.trainKcal ??
              _todayLog?.kcalTarget ??
              1900)
        : (_currentPhase?.trainKcal ??
              _currentPhase?.restKcal ??
              _todayLog?.kcalTarget ??
              2200);
    final double kcalProgress = (kcal / kcalTarget).clamp(0.0, 1.0);
    final workoutTitle = todayPlan == null
        ? '尚未配置课表'
        : isRest
        ? '🛋️ 休息日'
        : todayPlan.displayLabel;
    final workoutMeta = todayPlan == null
        ? '点击进入配置计划'
        : isRest
        ? '今天安排恢复休息'
        : '${_venueText(todayPlan.venue)} · ${todayPlan.exerciseIds.length} 个动作';

    // 优雅的 Wonderous 风格卡片背景色
    final dietColors = isDark
        ? [AppColors.darkSurface, Colors.grey.shade900]
        : [
            const Color(0xFFFFFDF9),
            const Color(0xFFFFF3E0).withValues(alpha: 0.35),
          ];

    final workoutColors = isDark
        ? [AppColors.darkSurface, Colors.grey.shade900]
        : [
            const Color(0xFFFFFDF9),
            const Color(0xFFFFEBEE).withValues(alpha: 0.3),
          ];

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. 今日饮食卡片 (接入 SpringTouch 物理弹簧按压)
          Expanded(
            child: SpringTouch(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (context) => HealthyDietPage(
                      initialPhase: _currentPhase,
                      initialLog: _todayLog,
                    ),
                  ),
                ).then((_) => _loadHealthyData());
              },
              pressedScale: 0.95,
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: dietColors,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: border,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.015),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // 右下角淡雅艺术水印
                    Positioned(
                      right: -8,
                      bottom: -8,
                      child: Transform.rotate(
                        angle: -0.26, // 约 -15 度
                        child: Text(
                          '🍽️',
                          style: TextStyle(
                            fontSize: 60,
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.03)
                                : Colors.orange.shade100.withValues(
                                    alpha: 0.25,
                                  ),
                          ),
                        ),
                      ),
                    ),
                    // 正式内容 Column
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  '🍽️',
                                  style: TextStyle(fontSize: 13),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                '今日饮食',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          RollingCount(
                            value: kcal.toDouble(),
                            suffix: ' / $kcalTarget kcal',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: kcalProgress,
                                    minHeight: 5,
                                    backgroundColor: isDark
                                        ? Colors.white10
                                        : Colors.grey.shade100,
                                    valueColor: const AlwaysStoppedAnimation(
                                      AppColors.primaryBlue,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${(kcalProgress * 100).toInt()}%',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: isDark
                                      ? Colors.white60
                                      : Colors.grey.shade600,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // 2. 今日训练卡片 (接入 SpringTouch 物理弹簧按压)
          Expanded(
            child: SpringTouch(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (context) => HealthyWorkoutPage(
                      initialPhase: _currentPhase,
                      initialLog: _todayLog,
                    ),
                  ),
                ).then((_) => _loadHealthyData());
              },
              pressedScale: 0.95,
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: workoutColors,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: border,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.015),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // 右下角淡雅艺术水印
                    Positioned(
                      right: -8,
                      bottom: -8,
                      child: Transform.rotate(
                        angle: -0.26, // 约 -15 度
                        child: Text(
                          '💪',
                          style: TextStyle(
                            fontSize: 60,
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.03)
                                : Colors.red.shade100.withValues(alpha: 0.22),
                          ),
                        ),
                      ),
                    ),
                    // 正式内容 Column
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.red.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  '💪',
                                  style: TextStyle(fontSize: 13),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                '今日训练',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            workoutTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Icon(
                                Icons.directions_run,
                                size: 14,
                                color: isDark
                                    ? Colors.white60
                                    : Colors.grey.shade500,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  workoutMeta,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: isDark
                                        ? Colors.white60
                                        : Colors.grey.shade600,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  TrainingPlanSummary? _getTodayTrainingPlan() {
    if (_trainingPlans.isEmpty) return null;

    final today = DateTime.now().weekday;
    final todayPlans = _trainingPlans.where((p) => p.dayOfWeek == today);
    if (todayPlans.isEmpty) return null;

    return todayPlans.firstWhere(
      (p) => p.venue == 'gym',
      orElse: () => todayPlans.first,
    );
  }

  String _venueText(String venue) {
    return venue == 'home' ? '居家' : '健身房';
  }

  /// 3. 体脂与体重趋势图卡片 (双 Y 轴)
  Widget _buildWeightTrendCard(bool isDark, BoxBorder border) {
    // 过滤出有体重的点
    final weightPoints = _trendHistory
        .where((p) => p.weight != null)
        .map((p) => p.weight!)
        .toList();
    final double currentW = weightPoints.isNotEmpty ? weightPoints.last : 0;
    final double startW = _profile?.startWeight ?? 0;
    final double diffW = startW > 0 && currentW > 0 ? currentW - startW : 0;

    // 过滤出有体脂的点
    final fatPoints = _trendHistory
        .where((p) => p.bodyFat != null)
        .map((p) => p.bodyFat!)
        .toList();
    final double currentFat = fatPoints.isNotEmpty ? fatPoints.last : 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.surfaceCard.copyWith(border: border),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '健康变化趋势 (左轴体重 / 右轴体脂)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              Row(
                children: [
                  if (startW > 0 && currentW > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: diffW < 0
                            ? Colors.green.withValues(alpha: 0.1)
                            : Colors.orange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '体重: ${diffW > 0 ? "+" : ""}${diffW.toStringAsFixed(1)} kg',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: diffW < 0 ? Colors.green : Colors.orange,
                        ),
                      ),
                    ),
                  if (currentFat > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryOrange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '体脂: ${currentFat.toStringAsFixed(1)}%',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryOrange,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_trendHistory.length < 2)
            const SizedBox(
              height: 160,
              child: Center(
                child: Text(
                  '暂无真实健康趋势数据。记录 2 次以上开始绘制趋势。',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            )
          else
            SizedBox(
              height: 160,
              width: double.infinity,
              child: CustomPaint(
                painter: HealthyTrendPainter(_trendHistory),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHistoryLogsCard(bool isDark, BoxBorder border) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (context) => const HealthyHistoryPage(),
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: AppDecorations.surfaceCard.copyWith(border: border),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.amber.shade900.withValues(alpha: 0.2)
                    : Colors.amber.shade50,
                shape: BoxShape.circle,
              ),
              child: const Text(
                '📅',
                style: TextStyle(fontSize: 20),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '健康历史日志',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '查看每日状态数据，吃了什么，练了什么',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white38 : Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: isDark ? Colors.white30 : Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReactionTrainingCard(bool isDark, BoxBorder border) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (context) => const HealthyReactionPage(),
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: AppDecorations.surfaceCard.copyWith(border: border),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.purple.shade900.withValues(alpha: 0.2)
                    : Colors.purple.shade50,
                shape: BoxShape.circle,
              ),
              child: const Text(
                '⚡',
                style: TextStyle(fontSize: 20),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '反应力训练专区',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '视觉速度小游戏与 12 周渐进训练指引',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white38 : Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: isDark ? Colors.white30 : Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }
}

/// 自绘制体重变化折线图
class HealthyTrendPainter extends CustomPainter {
  HealthyTrendPainter(this.points);
  final List<HealthyTrendPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final weightPoints = points
        .where((p) => p.weight != null)
        .map((p) => p.weight!)
        .toList();
    final fatPoints = points
        .where((p) => p.bodyFat != null)
        .map((p) => p.bodyFat!)
        .toList();

    if (weightPoints.isEmpty && fatPoints.isEmpty) return;

    final double stepX = size.width / (points.length - 1);

    // 体重区间 (左轴)
    double minWeight = 60.0;
    double maxWeight = 80.0;
    if (weightPoints.isNotEmpty) {
      minWeight = weightPoints.reduce((a, b) => a < b ? a : b);
      maxWeight = weightPoints.reduce((a, b) => a > b ? a : b);
    }
    double weightRange = maxWeight - minWeight;
    if (weightRange == 0) weightRange = 1.0;
    minWeight -= weightRange * 0.15;
    maxWeight += weightRange * 0.15;
    weightRange = maxWeight - minWeight;

    // 体脂区间 (右轴)
    double minFat = 10.0;
    double maxFat = 20.0;
    if (fatPoints.isNotEmpty) {
      minFat = fatPoints.reduce((a, b) => a < b ? a : b);
      maxFat = fatPoints.reduce((a, b) => a > b ? a : b);
    }
    double fatRange = maxFat - minFat;
    if (fatRange == 0) fatRange = 1.0;
    minFat -= fatRange * 0.15;
    maxFat += fatRange * 0.15;
    fatRange = maxFat - minFat;

    double getWeightY(double val) {
      final padding = size.height * 0.15;
      final usableHeight = size.height - padding * 2;
      return size.height -
          padding -
          ((val - minWeight) / weightRange) * usableHeight;
    }

    double getFatY(double val) {
      final padding = size.height * 0.15;
      final usableHeight = size.height - padding * 2;
      return size.height - padding - ((val - minFat) / fatRange) * usableHeight;
    }

    // 体重画笔 (蓝色)
    final weightLinePaint = Paint()
      ..color = AppColors.primaryBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final weightFillPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.primaryBlue.withValues(alpha: 0.15),
          AppColors.primaryBlue.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    // 体脂画笔 (橙色)
    final fatLinePaint = Paint()
      ..color = AppColors.primaryOrange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final fatFillPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.primaryOrange.withValues(alpha: 0.15),
          AppColors.primaryOrange.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    // 背景网格线与 Y 轴刻度
    final gridPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.1)
      ..strokeWidth = 1;

    for (int i = 0; i < 3; i++) {
      final padding = size.height * 0.15;
      final usableHeight = size.height - padding * 2;
      final y = padding + (i * usableHeight / 2);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);

      // 左轴刻度 (体重)
      if (weightPoints.isNotEmpty) {
        final wVal = maxWeight - (i * weightRange / 2);
        final tp = TextPainter(
          text: TextSpan(
            text: '${wVal.toStringAsFixed(1)}kg',
            style: const TextStyle(
              color: AppColors.primaryBlue,
              fontSize: 8,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(4, y - 10));
      }

      // 右轴刻度 (体脂)
      if (fatPoints.isNotEmpty) {
        final fVal = maxFat - (i * fatRange / 2);
        final tp = TextPainter(
          text: TextSpan(
            text: '${fVal.toStringAsFixed(1)}%',
            style: const TextStyle(
              color: AppColors.primaryOrange,
              fontSize: 8,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(size.width - tp.width - 4, y - 10));
      }
    }

    // 绘制体重线
    if (weightPoints.isNotEmpty) {
      final path = Path();
      final fillPath = Path();
      bool first = true;
      double lastX = 0;

      for (int i = 0; i < points.length; i++) {
        final p = points[i];
        if (p.weight == null) continue;
        final x = i * stepX;
        final y = getWeightY(p.weight!);

        if (first) {
          path.moveTo(x, y);
          fillPath.moveTo(x, size.height);
          fillPath.lineTo(x, y);
          first = false;
        } else {
          path.lineTo(x, y);
          fillPath.lineTo(x, y);
        }
        lastX = x;
      }

      if (!first) {
        fillPath.lineTo(lastX, size.height);
        fillPath.close();
        canvas.drawPath(fillPath, weightFillPaint);
        canvas.drawPath(path, weightLinePaint);
      }

      // 绘制端点圆圈
      final dotPaint = Paint()
        ..color = AppColors.primaryBlue
        ..style = PaintingStyle.fill;
      final borderPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;

      for (int i = 0; i < points.length; i++) {
        final p = points[i];
        if (p.weight == null) continue;
        final x = i * stepX;
        final y = getWeightY(p.weight!);
        canvas.drawCircle(Offset(x, y), 3.5, dotPaint);
        canvas.drawCircle(Offset(x, y), 3.5, borderPaint);
      }
    }

    // 绘制体脂线
    if (fatPoints.isNotEmpty) {
      final path = Path();
      final fillPath = Path();
      bool first = true;
      double lastX = 0;

      for (int i = 0; i < points.length; i++) {
        final p = points[i];
        if (p.bodyFat == null) continue;
        final x = i * stepX;
        final y = getFatY(p.bodyFat!);

        if (first) {
          path.moveTo(x, y);
          fillPath.moveTo(x, size.height);
          fillPath.lineTo(x, y);
          first = false;
        } else {
          path.lineTo(x, y);
          fillPath.lineTo(x, y);
        }
        lastX = x;
      }

      if (!first) {
        fillPath.lineTo(lastX, size.height);
        fillPath.close();
        canvas.drawPath(fillPath, fatFillPaint);
        canvas.drawPath(path, fatLinePaint);
      }

      // 绘制端点圆圈
      final dotPaint = Paint()
        ..color = AppColors.primaryOrange
        ..style = PaintingStyle.fill;
      final borderPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;

      for (int i = 0; i < points.length; i++) {
        final p = points[i];
        if (p.bodyFat == null) continue;
        final x = i * stepX;
        final y = getFatY(p.bodyFat!);
        canvas.drawCircle(Offset(x, y), 3.5, dotPaint);
        canvas.drawCircle(Offset(x, y), 3.5, borderPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant HealthyTrendPainter oldDelegate) {
    return oldDelegate.points != points;
  }
}
