import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/core/theme/app_colors.dart';

/// 反应力测试游戏状态与历史记录详情页
class HealthyReactionPage extends StatefulWidget {
  const HealthyReactionPage({super.key});

  @override
  State<HealthyReactionPage> createState() => _HealthyReactionPageState();
}

class _HealthyReactionPageState extends State<HealthyReactionPage> {
  final ApiClient _apiClient = ApiClient();

  // 反应测试游戏状态: 'idle', 'waiting', 'go', 'result', 'cheated', 'summary'
  String _gameState = 'idle';
  Timer? _timer;
  final Stopwatch _stopwatch = Stopwatch();

  List<int> _trials = []; // 存储每次测试的毫秒数 (最多5次)
  int? _currentReaction; // 本次反应时间

  List<ReactionLogDetail> _logs = [];
  bool _isLoadingLogs = true;
  bool _isSaving = false;

  Color get primaryColor => Theme.of(context).colorScheme.primary;

  int get avgReaction => _trials.isNotEmpty
      ? (_trials.reduce((sum, val) => sum + val) / _trials.length).round()
      : 0;

  int get bestReaction => _trials.isNotEmpty ? _trials.reduce(min) : 0;

  int get worstReaction => _trials.isNotEmpty ? _trials.reduce(max) : 0;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stopwatch.stop();
    super.dispose();
  }

  // 加载最近 90 天的记录
  Future<void> _loadLogs() async {
    setState(() => _isLoadingLogs = true);

    try {
      final dateTo = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final dateFromObj = DateTime.now().subtract(const Duration(days: 90));
      final dateFrom = DateFormat('yyyy-MM-dd').format(dateFromObj);

      final res = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.healthyReactions,
        queryParameters: {
          'date_from': dateFrom,
          'date_to': dateTo,
        },
      );

      if (res.data != null && res.data!['code'] == 200) {
        final dataMap = res.data!['data'];
        if (dataMap != null) {
          final items = dataMap['items'] as List<dynamic>?;
          if (items != null) {
            final list = items
                .map(
                  (json) =>
                      ReactionLogDetail.fromJson(json as Map<String, dynamic>),
                )
                .toList();
            // 按 ID 降序排列
            list.sort((a, b) => b.id.compareTo(a.id));
            setState(() {
              _logs = list;
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Load reaction logs error: $e');
    } finally {
      setState(() => _isLoadingLogs = false);
    }
  }

  // 开始一轮测试 (共5次)
  void _startTest() {
    if (_trials.length >= 5) {
      _trials = [];
    }
    setState(() {
      _gameState = 'waiting';
      _currentReaction = null;
    });

    final int delayMs = 2000 + Random().nextInt(3000); // 2-5秒随机延迟
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: delayMs), () {
      if (mounted && _gameState == 'waiting') {
        setState(() {
          _gameState = 'go';
        });
        _stopwatch.reset();
        _stopwatch.start();
      }
    });
  }

  // 用户点击响应区
  void _handleTap() {
    if (_gameState == 'idle' || _gameState == 'summary') {
      _startTest();
    } else if (_gameState == 'waiting') {
      // 抢跑了！
      _timer?.cancel();
      setState(() {
        _gameState = 'cheated';
      });
    } else if (_gameState == 'go') {
      _stopwatch.stop();
      final reaction = _stopwatch.elapsedMilliseconds;
      setState(() {
        _currentReaction = reaction;
        _trials = [..._trials, reaction];
        _gameState = 'result';
      });
    } else if (_gameState == 'result') {
      _nextTrial();
    } else if (_gameState == 'cheated') {
      _startTest();
    }
  }

  // 下一次
  void _nextTrial() {
    if (_trials.length < 5) {
      _startTest();
    } else {
      setState(() {
        _gameState = 'summary';
      });
    }
  }

  // 重新开始
  void _restartTest() {
    _timer?.cancel();
    _stopwatch.stop();
    setState(() {
      _trials = [];
      _currentReaction = null;
      _gameState = 'idle';
    });
  }

  // 保存成绩到服务器
  Future<void> _saveLog() async {
    if (_trials.isEmpty || _isSaving) return;
    setState(() => _isSaving = true);

    try {
      // 1. 获取当前用户 id
      final userRes = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.currentUser,
      );
      int? userId;
      if (userRes.data != null && userRes.data!['code'] == 200) {
        userId = userRes.data!['data']['id'] as int?;
      }

      if (userId == null) {
        throw Exception('无法获取当前登录的用户ID，请重新登录');
      }

      // 计算指标
      final avg = (_trials.reduce((a, b) => a + b) / _trials.length).round();
      final best = _trials.reduce(min);
      final worst = _trials.reduce(max);
      final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

      final body = <String, dynamic>{
        'user_id': userId,
        'log_date': dateStr,
        'training_type': 'visual',
        'duration_seconds': 10,
        'avg_reaction_ms': avg.toDouble(),
        'best_reaction_ms': best.toDouble(),
        'worst_reaction_ms': worst.toDouble(),
        'score': 100 - (avg / 10).round(), // 估算一个分数
        'attempts': 5,
        'successful': 5,
        'details': List.generate(
          5,
          (i) => {'attempt': i + 1, 'ms': _trials[i]},
        ),
        'notes': 'Trials: ${_trials.join(', ')} ms',
      };

      final res = await _apiClient.post<Map<String, dynamic>>(
        ApiEndpoints.healthyReactions,
        data: body,
      );

      if (res.data != null && res.data!['code'] == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('成绩 ${avg}ms 已成功存入历史记录！')),
          );
        }
        setState(() {
          _trials = [];
          _gameState = 'idle';
        });
        await _loadLogs();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  // 反应时间评级
  ReactionRating _getRating(int ms) {
    if (ms < 200)
      return const ReactionRating(label: '🏅 顶级', color: Colors.purple);
    if (ms <= 250)
      return const ReactionRating(label: '✅ 优秀', color: Colors.green);
    if (ms <= 300)
      return const ReactionRating(label: '⚠️ 中等', color: Colors.orange);
    return const ReactionRating(label: '🔴 偏慢', color: Colors.red);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('反应力训练'),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. 顶部视觉反应测试面板 (小游戏)
              _buildReactionTestCard(
                isDark,
                avgReaction,
                bestReaction,
                worstReaction,
              ),
              const SizedBox(height: 20),

              // 2. 双栏/主内容区域：12周排班 + 历史记录
              _buildMainGrid(isDark),
            ],
          ),
        ),
      ),
    );
  }

  // 游戏面板
  Widget _buildReactionTestCard(bool isDark, int avg, int best, int worst) {
    // 决定游戏区颜色
    Color areaColor = isDark ? Colors.grey.shade900 : Colors.grey.shade50;
    Color textColor = isDark ? Colors.white : Colors.grey.shade900;

    if (_gameState == 'waiting') {
      areaColor = Colors.red.shade400;
      textColor = Colors.white;
    } else if (_gameState == 'go') {
      areaColor = Colors.green.shade500;
      textColor = Colors.white;
    } else if (_gameState == 'summary') {
      areaColor = isDark
          ? primaryColor.withValues(alpha: 0.15)
          : primaryColor.withValues(alpha: 0.05);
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '🎮 视觉反应测试',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              if (_isSaving)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 14),

          // 游戏交互响应大矩形
          GestureDetector(
            onTapDown: (_) => _handleTap(),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 80),
              height: 200,
              decoration: BoxDecoration(
                color: areaColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark ? Colors.white10 : Colors.grey.shade300,
                ),
              ),
              alignment: Alignment.center,
              child: _buildGameContent(textColor),
            ),
          ),

          // 下方单轮多次尝试的状态行
          if (_trials.isNotEmpty && _gameState != 'summary') ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '测试进度: ${_trials.length} / 5',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white38 : Colors.grey,
                  ),
                ),
                if (_trials.length >= 2)
                  Text(
                    '当前平均: $avg ms',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(5, (i) {
                final hasValue = i < _trials.length;
                return Container(
                  width: 54,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: hasValue
                        ? primaryColor.withValues(alpha: 0.1)
                        : (isDark ? Colors.grey.shade900 : Colors.grey.shade50),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: hasValue
                          ? primaryColor.withValues(alpha: 0.3)
                          : (isDark ? Colors.white10 : Colors.grey.shade200),
                    ),
                  ),
                  child: Text(
                    hasValue ? '${_trials[i]}' : '--',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: hasValue
                          ? primaryColor
                          : (isDark ? Colors.white30 : Colors.grey.shade400),
                      fontFamily: 'monospace',
                    ),
                    textAlign: TextAlign.center,
                  ),
                );
              }),
            ),
          ],

          // 汇总后的成绩操作区
          if (_gameState == 'summary') ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(5, (i) {
                return Container(
                  width: 54,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: primaryColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    '${_trials[i]}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                      fontFamily: 'monospace',
                    ),
                    textAlign: TextAlign.center,
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _restartTest,
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('重新测试', style: TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _saveLog,
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.save_outlined, size: 16),
                    label: const Text(
                      '保存成绩',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // 根据当前状态返回游戏区文字内容
  Widget _buildGameContent(Color color) {
    switch (_gameState) {
      case 'idle':
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('⏱️', style: TextStyle(fontSize: 32)),
            const SizedBox(height: 8),
            Text(
              '点击开始测试',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              '共 5 次尝试，取平均值为今日成绩',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        );
      case 'waiting':
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '🔴 准备...',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '变绿的瞬间立刻点击屏幕！',
              style: TextStyle(
                fontSize: 11,
                color: color.withValues(alpha: 0.8),
              ),
            ),
          ],
        );
      case 'go':
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '🟢 戳！',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: color,
                letterSpacing: 2,
              ),
            ),
          ],
        );
      case 'result':
        final rating = _getRating(_currentReaction ?? 0);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              '本次反应时间',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
            const SizedBox(height: 4),
            Text(
              '$_currentReaction ms',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: primaryColor,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 4),
            Text(
              rating.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: rating.color,
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _nextTrial,
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                _trials.length < 5 ? '继续 (${_trials.length}/5)' : '查看汇总',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      case 'cheated':
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('⚠️', style: TextStyle(fontSize: 32)),
            const SizedBox(height: 8),
            const Text(
              '抢跑无效',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.redAccent,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              '必须等屏幕变绿后再点击',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _startTest,
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('重新开始', style: TextStyle(fontSize: 11)),
            ),
          ],
        );
      case 'summary':
        final rating = _getRating(avgReaction);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              '5 次测试完成，平均时间',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
            const SizedBox(height: 6),
            Text(
              '${avgReaction} ms',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: primaryColor,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 4),
            Text(
              rating.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: rating.color,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '最快: ',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                ),
                Text(
                  '${bestReaction}ms',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  '最慢: ',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                ),
                Text(
                  '${worstReaction}ms',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.redAccent,
                  ),
                ),
              ],
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  // 下方排班及记录的 Grid (双栏布局)
  Widget _buildMainGrid(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. 历史测试记录趋势
        _buildHistoryCard(isDark),
        const SizedBox(height: 16),

        // 2. 12周反应排班介绍
        _buildGuidelinesCard(isDark),
      ],
    );
  }

  // 历史纪录
  Widget _buildHistoryCard(bool isDark) {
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
          const Text(
            '📈 历史数据 (最近 90 天)',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          if (_isLoadingLogs)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_logs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  '暂无测试历史成绩，快去测试一下吧！',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white30 : Colors.grey.shade400,
                  ),
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _logs.length > 5 ? 5 : _logs.length, // 最多展示5条
              itemBuilder: (context, idx) {
                final log = _logs[idx];
                final rating = _getRating(log.avgReactionMs.round());

                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: isDark
                            ? Colors.grey.shade900
                            : Colors.grey.shade50,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${log.avgReactionMs.round()} ms',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            log.logDate,
                            style: TextStyle(
                              fontSize: 10,
                              color: isDark
                                  ? Colors.white38
                                  : Colors.grey.shade400,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        rating.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: rating.color,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  // 12周指引卡片
  Widget _buildGuidelinesCard(bool isDark) {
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
          const Text(
            '🗓️ 12 周 3 阶段渐进反应训练方案',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          _buildStageItem(
            'R1 重启期 · W1-4 · 目标 270ms',
            '每日必做（5分钟）：',
            [
              '视觉反应测试 5 次（1分钟）',
              '双手持笔凝视切换（2分钟）：双手前伸持笔，凝视双端并交替切换30次',
              '余光外周视野训练（2分钟）：直视正前，用余光敏锐感知两侧双手动作',
            ],
            Colors.purple,
            isDark,
          ),
          const SizedBox(height: 12),
          _buildStageItem(
            'R2 速度期 · W5-8 · 目标 240ms',
            '每日必做（7分钟）：',
            [
              '视觉反应测试 5 次（1分钟）',
              '网球反弹击接（4分钟）：距墙1.5m单手接反弹网球，并左右换接',
              '每周进行乒乓球/羽毛球等球类对抗训练一次，每次30分钟以上',
            ],
            Colors.green,
            isDark,
          ),
          const SizedBox(height: 12),
          _buildStageItem(
            'R3 突破期 · W9-12 · 目标 220ms',
            '每日必做（10分钟）：',
            [
              '色彩/数字复杂混合反应应用训练（4分钟）',
              '双任务接网球（3分钟）：左右运接球时同步高声计算7的倍数',
              '音游按键反应（2分钟）：玩节奏音游 1-2 首以训练高速听视觉',
            ],
            Colors.orange,
            isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildStageItem(
    String title,
    String subtitle,
    List<String> bullets,
    Color color,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.grey.shade900.withValues(alpha: 0.3)
            : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          ...bullets.map(
            (b) => Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '• ',
                    style: TextStyle(
                      fontSize: 11,
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      b,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: isDark ? Colors.white70 : Colors.grey.shade700,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 评级颜色辅助
class ReactionRating {
  final String label;
  final Color color;
  const ReactionRating({required this.label, required this.color});
}

// 数据传输模型
class ReactionLogDetail {
  final int id;
  final String logDate;
  final String trainingType;
  final double avgReactionMs;
  final double bestReactionMs;
  final double worstReactionMs;

  ReactionLogDetail({
    required this.id,
    required this.logDate,
    required this.trainingType,
    required this.avgReactionMs,
    required this.bestReactionMs,
    required this.worstReactionMs,
  });

  factory ReactionLogDetail.fromJson(Map<String, dynamic> json) {
    return ReactionLogDetail(
      id: json['id'] as int,
      logDate: json['log_date'] as String? ?? '',
      trainingType: json['training_type'] as String? ?? 'visual',
      avgReactionMs: (json['avg_reaction_ms'] as num?)?.toDouble() ?? 0.0,
      bestReactionMs: (json['best_reaction_ms'] as num?)?.toDouble() ?? 0.0,
      worstReactionMs: (json['worst_reaction_ms'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
