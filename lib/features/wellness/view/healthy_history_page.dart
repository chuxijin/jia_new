import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/core/theme/app_colors.dart';
import 'package:jia/core/theme/app_decorations.dart';

/// 历史日志页面
class HealthyHistoryPage extends StatefulWidget {
  const HealthyHistoryPage({super.key});

  @override
  State<HealthyHistoryPage> createState() => _HealthyHistoryPageState();
}

class _HealthyHistoryPageState extends State<HealthyHistoryPage> {
  final ApiClient _apiClient = ApiClient();
  bool _isLoading = true;
  String? _errorMessage;
  List<HistoryLogItem> _logs = [];

  @override
  void initState() {
    super.initState();
    _loadHistoryLogs();
  }

  Future<void> _loadHistoryLogs() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final today = DateTime.now();
      // 获取过去 90 天的日志
      final ninetyDaysAgo = today.subtract(const Duration(days: 90));
      final dateFromStr = DateFormat('yyyy-MM-dd').format(ninetyDaysAgo);
      final todayStr = DateFormat('yyyy-MM-dd').format(today);

      final listRes = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.healthyDailyLogs,
        queryParameters: {
          'date_from': dateFromStr,
          'date_to': todayStr,
        },
      );

      if (listRes.data != null && listRes.data!['code'] == 200) {
        final rawList = listRes.data!['data']?['items'] as List<dynamic>?;
        if (rawList != null) {
          final List<HistoryLogItem> parsedLogs = [];
          for (final item in rawList) {
            if (item is Map<String, dynamic>) {
              parsedLogs.add(HistoryLogItem.fromJson(item));
            }
          }
          // 倒序排列，最新的日期在最前面
          parsedLogs.sort((a, b) => b.date.compareTo(a.date));
          setState(() {
            _logs = parsedLogs;
            _isLoading = false;
          });
        } else {
          setState(() {
            _logs = [];
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _errorMessage = listRes.data!['msg'] as String? ?? '加载失败，服务器异常';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = '连接服务器失败: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // 亮色模式下使用精致淡雅的奶油黄到薄橙色的渐变
    // 暗色模式下使用深邃的午夜紫到深蓝色的渐变
    final List<Color> bgGradientColors = isDark
        ? [const Color(0xFF130F26), const Color(0xFF0F2027)]
        : [const Color(0xFFFFF9E6), const Color(0xFFFFECE0)];

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: bgGradientColors,
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildAppBar(context, isDark),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _errorMessage != null
                    ? _buildErrorView()
                    : _logs.isEmpty
                    ? _buildEmptyView(isDark)
                    : RefreshIndicator(
                        onRefresh: _loadHistoryLogs,
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                          itemCount: _logs.length,
                          itemBuilder: (context, index) {
                            return _buildHistoryLogCard(
                              _logs[index],
                              isDark,
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: isDark ? Colors.white70 : Colors.black87,
              size: 20,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Text(
              '健康历史日志',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
          ),
          IconButton(
            tooltip: '查看最新身体画像',
            icon: Icon(
              Icons.assignment_ind_outlined,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
            onPressed: _fetchAndShowUserPortrait,
          ),
          IconButton(
            icon: Icon(
              Icons.refresh,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
            onPressed: _loadHistoryLogs,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('⚠️', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 16),
            Text(
              _errorMessage ?? '未知错误',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadHistoryLogs,
              child: const Text('重试'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyView(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '📭',
            style: TextStyle(
              fontSize: 64,
              color: isDark ? Colors.white30 : Colors.black26,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '暂无历史打卡日志记录',
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white38 : Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '快去主页点右下角“+”打卡吧',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.white24 : Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryLogCard(HistoryLogItem log, bool isDark) {
    final cardBorder = Border.all(
      color: AppColors.primaryAccent.withValues(alpha: 0.08),
      width: 1.5,
    );

    // 解析日期
    String formattedDate = log.date;
    String relativeTag = '';
    String weekdayStr = '';

    try {
      final parsedDate = DateTime.parse(log.date);
      formattedDate = DateFormat('MM月dd日').format(parsedDate);

      final today = DateTime.now();
      final difference = DateTime(
        parsedDate.year,
        parsedDate.month,
        parsedDate.day,
      ).difference(DateTime(today.year, today.month, today.day)).inDays;

      if (difference == 0) {
        relativeTag = '今天';
      } else if (difference == -1) {
        relativeTag = '昨天';
      } else if (difference == -2) {
        relativeTag = '前天';
      }

      final weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
      weekdayStr = weekdays[parsedDate.weekday - 1];
    } catch (_) {}

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: AppDecorations.surfaceCard.copyWith(border: cardBorder),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 头部日期与标签
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      children: [
                        Text(
                          formattedDate,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          weekdayStr,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? Colors.white38
                                : Colors.grey.shade500,
                          ),
                        ),
                        if (relativeTag.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue.withValues(
                                alpha: 0.15,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              relativeTag,
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // 热量标签
                  Text(
                    '🔥 ${log.totalKcal} kcal',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryOrange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // 体重、水分、睡眠展示小标签 Row
              Row(
                children: [
                  Expanded(
                    child: _buildMiniStatItem(
                      '⚖️ 体重',
                      log.weight != null ? '${log.weight} kg' : '--',
                      isDark,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildMiniStatItem(
                      '💧 水分',
                      log.waterMl != null ? '${log.waterMl} ml' : '--',
                      isDark,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildMiniStatItem(
                      '😴 睡眠',
                      log.sleepHours != null ? '${log.sleepHours} h' : '--',
                      isDark,
                    ),
                  ),
                ],
              ),
            ],
          ),
          children: [
            const Divider(
              height: 1,
              indent: 16,
              endIndent: 16,
              color: Colors.black12,
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 宏量营养素总结
                  _buildMacroNutritionSummary(log, isDark),
                  const SizedBox(height: 16),
                  // 饮食详情
                  _buildDietDetails(log.meals, isDark),
                  const SizedBox(height: 16),
                  // 训练详情
                  _buildTrainingDetails(log.training, isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniStatItem(String label, String value, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.black.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: isDark ? Colors.white30 : Colors.grey.shade500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildMacroNutritionSummary(HistoryLogItem log, bool isDark) {
    final double totalMacros = log.totalProtein + log.totalCarbs + log.totalFat;
    final double pPct = totalMacros > 0 ? log.totalProtein / totalMacros : 0;
    final double cPct = totalMacros > 0 ? log.totalCarbs / totalMacros : 0;
    final double fPct = totalMacros > 0 ? log.totalFat / totalMacros : 0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.02)
            : Colors.black.withValues(alpha: 0.01),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '📊 宏量营养素三大占比',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          // 比例进度条
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  if (log.totalProtein > 0)
                    Expanded(
                      flex: (log.totalProtein * 100).round(),
                      child: Container(color: Colors.blue.shade400),
                    ),
                  if (log.totalCarbs > 0)
                    Expanded(
                      flex: (log.totalCarbs * 100).round(),
                      child: Container(color: Colors.orange.shade400),
                    ),
                  if (log.totalFat > 0)
                    Expanded(
                      flex: (log.totalFat * 100).round(),
                      child: Container(color: Colors.red.shade400),
                    ),
                  if (totalMacros == 0)
                    Expanded(
                      child: Container(color: Colors.grey.shade300),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _buildMacroText(
                '蛋白质',
                log.totalProtein,
                pPct,
                Colors.blue.shade400,
              ),
              _buildMacroText(
                '碳水',
                log.totalCarbs,
                cPct,
                Colors.orange.shade400,
              ),
              _buildMacroText('脂肪', log.totalFat, fPct, Colors.red.shade400),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMacroText(String label, double val, double pct, Color color) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          '$label: ${val.toStringAsFixed(1)}g (${(pct * 100).toStringAsFixed(0)}%)',
          style: const TextStyle(fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildDietDetails(List<HistoryMeal> meals, bool isDark) {
    // 过滤掉 items 为空的餐次
    final validMeals = meals.where((m) => m.items.isNotEmpty).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Text('🍳', style: TextStyle(fontSize: 14)),
            SizedBox(width: 8),
            Text(
              '今日饮食',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (validMeals.isEmpty)
          _buildEmptyDetailPlaceholder('暂无今日饮食记录', isDark)
        else
          ...validMeals.map((meal) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: AppColors.primaryBlue.withValues(alpha: 0.6),
                    width: 3,
                  ),
                ),
                color: isDark
                    ? Colors.white.withValues(alpha: 0.01)
                    : Colors.black.withValues(alpha: 0.01),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    meal.name,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...meal.items.map((item) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.foodName,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          Text(
                            '${item.qty.toStringAsFixed(0)}g',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Text(
                            '${item.kcal} kcal',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildTrainingDetails(List<HistoryWorkout> training, bool isDark) {
    // 过滤掉空的或者没组数的训练
    final validWorkouts = training.where((w) => w.sets.isNotEmpty).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Text('💪', style: TextStyle(fontSize: 14)),
            SizedBox(width: 8),
            Text(
              '今日训练',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (validWorkouts.isEmpty)
          _buildEmptyDetailPlaceholder('今日休息，无训练打卡', isDark)
        else
          ...validWorkouts.map((workout) {
            // 按动作分组展示组数
            final exerciseSetsMap = <String, List<HistoryWorkoutSet>>{};
            for (final s in workout.sets) {
              exerciseSetsMap.putIfAbsent(s.exerciseName, () => []).add(s);
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: Colors.green.shade400,
                    width: 3,
                  ),
                ),
                color: isDark
                    ? Colors.white.withValues(alpha: 0.01)
                    : Colors.black.withValues(alpha: 0.01),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        workout.trainingType,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '⏱️ ${workout.durationMin} 分钟',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ...exerciseSetsMap.entries.map((entry) {
                    final exName = entry.key;
                    final setsList = entry.value;

                    // 将动作下各组转化为优雅的文字摘要：如 "4 组：15kg × 10, 15kg × 8, 15kg × 8, 15kg × 8"
                    final setSummaries = setsList
                        .map((s) {
                          final weightPart =
                              s.weightKg != null && s.weightKg! > 0
                              ? '${s.weightKg}kg'
                              : '';
                          final repPart = s.reps != null ? '${s.reps}次' : '';
                          final rirPart = s.rir != null && s.rir! > 0
                              ? ' (RIR ${s.rir})'
                              : '';

                          if (weightPart.isNotEmpty && repPart.isNotEmpty) {
                            return '$weightPart × $repPart$rirPart';
                          } else if (repPart.isNotEmpty) {
                            return '$repPart$rirPart';
                          } else {
                            return '完成';
                          }
                        })
                        .join(' | ');

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Text(
                              exName,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 4,
                            child: Text(
                              '${setsList.length}组 [$setSummaries]',
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildEmptyDetailPlaceholder(String text, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.01)
            : Colors.black.withValues(alpha: 0.01),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          color: isDark ? Colors.white30 : Colors.grey.shade500,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }

  Future<void> _fetchAndShowUserPortrait() async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      final userRes = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.currentUser,
      );
      int? userId;
      if (userRes.data != null && userRes.data!['code'] == 200) {
        userId = userRes.data!['data']['id'] as int?;
      }

      if (userId == null) {
        if (mounted) Navigator.pop(context);
        _showErrorSnackBar('未能获取到登录用户ID');
        return;
      }

      final profileRes = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.healthyProfiles,
        queryParameters: {
          'user_id': userId,
        },
      );

      if (mounted) Navigator.pop(context);

      if (profileRes.data != null && profileRes.data!['code'] == 200) {
        final List<dynamic>? items =
            profileRes.data!['data']?['items'] as List<dynamic>?;
        if (items != null && items.isNotEmpty) {
          final latestProfile = items[0] as Map<String, dynamic>;
          if (mounted) {
            _showPortraitDialog(context, latestProfile);
          }
        } else {
          _showErrorSnackBar('您当前尚未录入任何体脂秤数据，请在健康首页点击加号录入。');
        }
      } else {
        _showErrorSnackBar(profileRes.data!['msg'] as String? ?? '获取健康档案失败');
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _showErrorSnackBar('加载失败: $e');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('⚠️ $message')),
    );
  }

  void _showPortraitDialog(BuildContext context, Map<String, dynamic> profile) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dialogBgColor = isDark
        ? AppColors.darkSurface
        : const Color(0xFFFFFDF9);
    final cardBorder = Border.all(
      color: isDark
          ? Colors.amber.shade900.withValues(alpha: 0.1)
          : Colors.amber.shade100.withValues(alpha: 0.4),
      width: 1.5,
    );

    showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: dialogBgColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '👤 详细身体画像报告',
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
                if (profile['measured_at'] != null) ...[
                  Text(
                    '测量时间: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.parse(profile['measured_at'] as String).toLocal())}',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white30 : Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                const Divider(height: 1, thickness: 0.5),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildPortraitSection(
                          title: '📐 核心身体指标',
                          isDark: isDark,
                          border: cardBorder,
                          children: [
                            _buildPortraitRow(
                              '身高',
                              '${profile['height_cm'] ?? '--'} cm',
                            ),
                            _buildPortraitRow(
                              '年龄',
                              '${profile['age'] ?? '--'} 岁',
                            ),
                            _buildPortraitRow(
                              '体重',
                              '${profile['weight_kg'] ?? '--'} kg',
                              isBold: true,
                            ),
                            _buildPortraitRow(
                              '体脂率',
                              '${profile['body_fat_pct'] ?? '--'} %',
                              isBold: true,
                              valueColor: AppColors.primaryOrange,
                            ),
                            _buildPortraitRow(
                              'BMI 指数',
                              '${profile['bmi'] ?? '--'}',
                              valueColor: Colors.blue,
                            ),
                            _buildPortraitRow(
                              '心率',
                              '${profile['heart_rate'] ?? '--'} bpm',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildPortraitSection(
                          title: '🥗 健康评分与建议',
                          isDark: isDark,
                          border: cardBorder,
                          children: [
                            _buildPortraitRow(
                              '健康得分',
                              '${profile['health_score'] ?? '--'} 分',
                              isBold: true,
                              valueColor: Colors.green,
                            ),
                            if (profile['health_advice'] != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  '建议: ${profile['health_advice']}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? Colors.white70
                                        : Colors.grey.shade700,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildPortraitSection(
                          title: '💧 水分与蛋白质',
                          isDark: isDark,
                          border: cardBorder,
                          children: [
                            _buildPortraitRow(
                              '身体水分率',
                              '${profile['body_water_pct'] ?? '--'} %',
                            ),
                            _buildPortraitRow(
                              '总水分量',
                              '${profile['total_water_kg'] ?? '--'} kg (${profile['total_water_status'] ?? '--'})',
                            ),
                            _buildPortraitRow(
                              '蛋白质率',
                              '${profile['protein_pct'] ?? '--'} %',
                            ),
                            _buildPortraitRow(
                              '蛋白质质量',
                              '${profile['protein_kg'] ?? '--'} kg (${profile['protein_status'] ?? '--'})',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildPortraitSection(
                          title: '🍖 肌肉与脂肪量',
                          isDark: isDark,
                          border: cardBorder,
                          children: [
                            _buildPortraitRow(
                              '肌肉量',
                              '${profile['muscle_kg'] ?? '--'} kg (${profile['muscle_status'] ?? '--'})',
                            ),
                            _buildPortraitRow(
                              '肌肉率',
                              '${profile['muscle_pct'] ?? '--'} %',
                            ),
                            _buildPortraitRow(
                              '骨骼肌量',
                              '${profile['skeletal_muscle_kg'] ?? '--'} kg (${profile['skeletal_muscle_status'] ?? '--'})',
                            ),
                            _buildPortraitRow(
                              '骨骼肌指数',
                              '${profile['skeletal_muscle_index'] ?? '--'}',
                            ),
                            _buildPortraitRow(
                              '脂肪质量',
                              '${profile['fat_kg'] ?? '--'} kg (${profile['fat_status'] ?? '--'})',
                            ),
                            _buildPortraitRow(
                              '骨骼质量',
                              '${profile['bone_mass_kg'] ?? '--'} kg (${profile['bone_status'] ?? '--'})',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildPortraitSection(
                          title: '🔥 代谢与体型',
                          isDark: isDark,
                          border: cardBorder,
                          children: [
                            _buildPortraitRow(
                              '基础代谢',
                              '${profile['basal_metabolism'] ?? '--'} kcal',
                            ),
                            _buildPortraitRow(
                              '推荐卡路里',
                              '${profile['recommended_calories'] ?? '--'} kcal',
                            ),
                            _buildPortraitRow(
                              '去脂体重',
                              '${profile['fat_free_weight'] ?? '--'} kg',
                            ),
                            _buildPortraitRow(
                              '内脏脂肪等级',
                              '${profile['visceral_fat_level'] ?? '--'}',
                            ),
                            _buildPortraitRow(
                              '身体年龄',
                              '${profile['body_age'] ?? '--'} 岁',
                            ),
                            _buildPortraitRow(
                              '腰臀比',
                              '${profile['waist_hip_ratio'] ?? '--'}',
                            ),
                            _buildPortraitRow(
                              '体型',
                              '${profile['body_shape'] ?? '--'}',
                            ),
                            _buildPortraitRow(
                              '身体类型',
                              '${profile['body_type'] ?? '--'}',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildPortraitSection(
                          title: '🔬 肢体成分对称性分析',
                          isDark: isDark,
                          border: cardBorder,
                          children: [
                            _buildPortraitRow(
                              '左/右上肢脂肪',
                              '${profile['left_upper_fat_kg'] ?? '--'} kg / ${profile['right_upper_fat_kg'] ?? '--'} kg',
                            ),
                            _buildPortraitRow(
                              '左/右下肢脂肪',
                              '${profile['left_lower_fat_kg'] ?? '--'} kg / ${profile['right_lower_fat_kg'] ?? '--'} kg',
                            ),
                            _buildPortraitRow(
                              '躯干脂肪量',
                              '${profile['trunk_fat_kg'] ?? '--'} kg',
                            ),
                            _buildPortraitRow(
                              '肢体脂肪平衡',
                              '上肢: ${profile['upper_limb_balance'] ?? '--'} / 下肢: ${profile['lower_limb_balance'] ?? '--'}',
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 4),
                              child: Divider(height: 1, thickness: 0.5),
                            ),
                            _buildPortraitRow(
                              '左/右上肢肌肉',
                              '${profile['left_upper_muscle_kg'] ?? '--'} kg / ${profile['right_upper_muscle_kg'] ?? '--'} kg',
                            ),
                            _buildPortraitRow(
                              '左/右下肢肌肉',
                              '${profile['left_lower_muscle_kg'] ?? '--'} kg / ${profile['right_lower_muscle_kg'] ?? '--'} kg',
                            ),
                            _buildPortraitRow(
                              '躯干肌肉量',
                              '${profile['trunk_muscle_kg'] ?? '--'} kg',
                            ),
                            _buildPortraitRow(
                              '肢体肌肉平衡',
                              '上肢: ${profile['upper_limb_muscle_balance'] ?? '--'} / 下肢: ${profile['lower_limb_muscle_balance'] ?? '--'}',
                            ),
                          ],
                        ),
                        if (profile['device_model'] != null) ...[
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              '设备信息: ${profile['device_model']}',
                              style: TextStyle(
                                fontSize: 10,
                                color: isDark
                                    ? Colors.white24
                                    : Colors.grey.shade400,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(50),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        '已阅报告',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPortraitSection({
    required String title,
    required bool isDark,
    required BoxBorder border,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.02)
            : Colors.black.withValues(alpha: 0.01),
        borderRadius: BorderRadius.circular(16),
        border: border,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _buildPortraitRow(
    String label,
    String value, {
    Color? valueColor,
    bool isBold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

// ======================== 数据模型 ========================

class HistoryLogItem {
  final int? id;
  final String date;
  final double? weight;
  final double? bodyFat;
  final double? sleepHours;
  final int? steps;
  final int? waterMl;
  final int? phaseId;
  final String? dayType;
  final int totalKcal;
  final double totalProtein;
  final double totalCarbs;
  final double totalFat;
  final String? notes;
  final List<HistoryMeal> meals;
  final List<HistoryWorkout> training;
  final Map<String, bool> habits;

  HistoryLogItem({
    this.id,
    required this.date,
    this.weight,
    this.bodyFat,
    this.sleepHours,
    this.steps,
    this.waterMl,
    this.phaseId,
    this.dayType,
    required this.totalKcal,
    required this.totalProtein,
    required this.totalCarbs,
    required this.totalFat,
    this.notes,
    required this.meals,
    required this.training,
    required this.habits,
  });

  factory HistoryLogItem.fromJson(Map<String, dynamic> json) {
    // 解析 meals
    final rawMeals = json['meals'];
    List<HistoryMeal> parsedMeals = [];
    if (rawMeals is List) {
      parsedMeals = rawMeals
          .map((v) => HistoryMeal.fromJson(v as Map<String, dynamic>))
          .toList();
    } else if (rawMeals is String) {
      try {
        final decoded = jsonDecode(rawMeals);
        if (decoded is List) {
          parsedMeals = decoded
              .map((v) => HistoryMeal.fromJson(v as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {}
    }

    // 解析 training
    final rawTraining = json['training'];
    List<HistoryWorkout> parsedTraining = [];
    if (rawTraining is List) {
      parsedTraining = rawTraining
          .map((v) => HistoryWorkout.fromJson(v as Map<String, dynamic>))
          .toList();
    } else if (rawTraining is String) {
      try {
        final decoded = jsonDecode(rawTraining);
        if (decoded is List) {
          parsedTraining = decoded
              .map((v) => HistoryWorkout.fromJson(v as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {}
    }

    // 解析 habits
    final habitsMap = <String, bool>{};
    final habitsData = json['habits'];
    if (habitsData is Map<String, dynamic>) {
      habitsData.forEach((key, value) {
        if (value is bool) habitsMap[key] = value;
      });
    } else if (habitsData is String) {
      try {
        final decoded = jsonDecode(habitsData);
        if (decoded is Map<String, dynamic>) {
          decoded.forEach((key, value) {
            if (value is bool) habitsMap[key] = value;
          });
        }
      } catch (_) {}
    }

    return HistoryLogItem(
      id: _toIntOrNull(json['id']),
      date: json['log_date'] as String? ?? json['date'] as String? ?? '',
      weight: _toDoubleOrNull(json['weight_kg'] ?? json['weight']),
      bodyFat: _toDoubleOrNull(json['body_fat_pct'] ?? json['bodyFat']),
      sleepHours: _toDoubleOrNull(json['sleep_hours'] ?? json['sleepHours']),
      steps: _toIntOrNull(json['steps']),
      waterMl: _toIntOrNull(json['water_ml'] ?? json['waterMl']),
      phaseId: _toIntOrNull(json['phase_id'] ?? json['phaseId']),
      dayType: json['day_type'] as String? ?? json['dayType'] as String?,
      totalKcal: _toInt(json['total_kcal'] ?? json['totalKcal'], 0),
      totalProtein: _toDouble(
        json['total_protein'] ?? json['totalProtein'],
        0.0,
      ),
      totalCarbs: _toDouble(json['total_carbs'] ?? json['totalCarbs'], 0.0),
      totalFat: _toDouble(json['total_fat'] ?? json['totalFat'], 0.0),
      notes: json['notes'] as String?,
      meals: parsedMeals,
      training: parsedTraining,
      habits: habitsMap,
    );
  }
}

class HistoryMeal {
  final int mealIndex;
  final String name;
  final List<HistoryMealItem> items;

  HistoryMeal({
    required this.mealIndex,
    required this.name,
    required this.items,
  });

  factory HistoryMeal.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    List<HistoryMealItem> parsedItems = [];
    if (rawItems is List) {
      parsedItems = rawItems
          .map((v) => HistoryMealItem.fromJson(v as Map<String, dynamic>))
          .toList();
    }
    return HistoryMeal(
      mealIndex: _toInt(json['mealIndex'] ?? json['meal_index'], 0),
      name: json['name'] as String? ?? '',
      items: parsedItems,
    );
  }
}

class HistoryMealItem {
  final int foodId;
  final String foodName;
  final double qty;
  final double protein;
  final double carbs;
  final double fat;
  final int kcal;

  HistoryMealItem({
    required this.foodId,
    required this.foodName,
    required this.qty,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.kcal,
  });

  factory HistoryMealItem.fromJson(Map<String, dynamic> json) {
    return HistoryMealItem(
      foodId: _toInt(json['foodId'] ?? json['food_id'] ?? json['id'], 0),
      foodName:
          json['foodName'] as String? ?? json['food_name'] as String? ?? '未知食物',
      qty: _toDouble(json['qty'], 0.0),
      protein: _toDouble(json['protein'], 0.0),
      carbs: _toDouble(json['carbs'], 0.0),
      fat: _toDouble(json['fat'], 0.0),
      kcal: _toInt(json['kcal'], 0),
    );
  }
}

class HistoryWorkout {
  final int? id;
  final String trainingType;
  final int durationMin;
  final List<HistoryWorkoutSet> sets;

  HistoryWorkout({
    this.id,
    required this.trainingType,
    required this.durationMin,
    required this.sets,
  });

  factory HistoryWorkout.fromJson(Map<String, dynamic> json) {
    final rawSets = json['sets'];
    List<HistoryWorkoutSet> parsedSets = [];
    if (rawSets is List) {
      parsedSets = rawSets
          .map((v) => HistoryWorkoutSet.fromJson(v as Map<String, dynamic>))
          .toList();
    }
    return HistoryWorkout(
      id: _toIntOrNull(json['id']),
      trainingType:
          json['trainingType'] as String? ??
          json['training_type'] as String? ??
          '力量训练',
      durationMin: _toInt(json['durationMin'] ?? json['duration_min'], 45),
      sets: parsedSets,
    );
  }
}

class HistoryWorkoutSet {
  final int exerciseId;
  final String exerciseName;
  final int setIndex;
  final double? weightKg;
  final int? reps;
  final int? rir;

  HistoryWorkoutSet({
    required this.exerciseId,
    required this.exerciseName,
    required this.setIndex,
    this.weightKg,
    this.reps,
    this.rir,
  });

  factory HistoryWorkoutSet.fromJson(Map<String, dynamic> json) {
    return HistoryWorkoutSet(
      exerciseId: _toInt(json['exerciseId'] ?? json['exercise_id'], 0),
      exerciseName:
          json['exerciseName'] as String? ??
          json['exercise_name'] as String? ??
          '',
      setIndex: _toInt(json['setIndex'] ?? json['set_index'], 1),
      weightKg: _toDoubleOrNull(json['weightKg'] ?? json['weight_kg']),
      reps: _toIntOrNull(json['reps']),
      rir: _toIntOrNull(json['rir']),
    );
  }
}

// ======================== 辅助转换函数 ========================

int _toInt(dynamic v, [int defaultValue = 0]) {
  if (v == null) return defaultValue;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? defaultValue;
  return defaultValue;
}

double _toDouble(dynamic v, [double defaultValue = 0.0]) {
  if (v == null) return defaultValue;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? defaultValue;
  return defaultValue;
}

int? _toIntOrNull(dynamic v) {
  if (v == null || v == 'None') return null;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

double? _toDoubleOrNull(dynamic v) {
  if (v == null || v == 'None') return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}
