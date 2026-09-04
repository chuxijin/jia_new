import 'dart:async';

import 'package:disable_battery_optimization/disable_battery_optimization.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:jia/features/life/data/life_repository.dart';
import 'package:jia/features/life/service/life_collector.dart';

/// 轨迹设置 Tab
class LifeSettingsTab extends StatefulWidget {
  const LifeSettingsTab({super.key});

  @override
  State<LifeSettingsTab> createState() => _LifeSettingsTabState();
}

class _LifeSettingsTabState extends State<LifeSettingsTab>
    with AutomaticKeepAliveClientMixin {
  final _collector = LifeCollector.instance;
  final _repository = LifeRepository.instance;
  int _pendingCount = 0;

  // 权限状态
  bool _batteryOptimized = true; // true 表示未豁免
  bool _activityRecognitionGranted = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPending());
    unawaited(_checkPermissions());
  }

  Future<void> _loadPending() async {
    _pendingCount = await _repository.getCachedCount();
    if (mounted) setState(() {});
  }

  Future<void> _checkPermissions() async {
    final batteryOptDisabled =
        await DisableBatteryOptimization.isBatteryOptimizationDisabled ?? false;
    final activityStatus = await Permission.activityRecognition.status;

    if (mounted) {
      setState(() {
        _batteryOptimized = !batteryOptDisabled;
        _activityRecognitionGranted = activityStatus.isGranted;
      });
    }
  }

  Future<void> _requestBatteryOptimization() async {
    await DisableBatteryOptimization.showDisableBatteryOptimizationSettings();
    // 回来后重新检查
    await Future<void>.delayed(const Duration(seconds: 1));
    await _checkPermissions();
  }

  Future<void> _requestActivityRecognition() async {
    final status = await Permission.activityRecognition.request();
    if (mounted) {
      setState(() => _activityRecognitionGranted = status.isGranted);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final colorScheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 采集状态卡片
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Icon(
                  _collector.isCollecting
                      ? Icons.gps_fixed
                      : Icons.gps_off_outlined,
                  size: 48,
                  color: _collector.isCollecting
                      ? colorScheme.primary
                      : colorScheme.outline,
                ),
                const SizedBox(height: 12),
                Text(
                  _collector.isCollecting ? '正在采集' : '已停止',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  '间隔: ${_collector.currentIntervalSec}秒',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colorScheme.outline),
                ),
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  onPressed: () async {
                    if (_collector.isCollecting) {
                      _collector.stop();
                    } else {
                      await _collector.start();
                    }
                    setState(() {});
                  },
                  icon: Icon(
                    _collector.isCollecting ? Icons.stop : Icons.play_arrow,
                  ),
                  label: Text(_collector.isCollecting ? '停止采集' : '开始采集'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 后台保活设置
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  '后台保活',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              // 电池优化
              ListTile(
                dense: true,
                leading: Icon(
                  _batteryOptimized
                      ? Icons.battery_alert
                      : Icons.battery_charging_full,
                  size: 20,
                  color: _batteryOptimized
                      ? colorScheme.error
                      : colorScheme.primary,
                ),
                title: const Text('电池优化', style: TextStyle(fontSize: 14)),
                subtitle: Text(
                  _batteryOptimized ? '未豁免 — 后台可能被系统杀死' : '已豁免',
                  style: TextStyle(
                    fontSize: 12,
                    color: _batteryOptimized ? colorScheme.error : null,
                  ),
                ),
                trailing: _batteryOptimized
                    ? TextButton(
                        onPressed: _requestBatteryOptimization,
                        child: const Text('去设置'),
                      )
                    : Icon(
                        Icons.check_circle,
                        size: 20,
                        color: colorScheme.primary,
                      ),
              ),
              // 计步权限
              ListTile(
                dense: true,
                leading: Icon(
                  _activityRecognitionGranted
                      ? Icons.directions_walk
                      : Icons.directions_walk_outlined,
                  size: 20,
                  color: _activityRecognitionGranted
                      ? colorScheme.primary
                      : colorScheme.outline,
                ),
                title: const Text('运动识别权限', style: TextStyle(fontSize: 14)),
                subtitle: Text(
                  _activityRecognitionGranted ? '已授权（计步器可用）' : '未授权',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: _activityRecognitionGranted
                    ? Icon(
                        Icons.check_circle,
                        size: 20,
                        color: colorScheme.primary,
                      )
                    : TextButton(
                        onPressed: _requestActivityRecognition,
                        child: const Text('授权'),
                      ),
              ),
              // 自启动引导
              ListTile(
                dense: true,
                leading: Icon(
                  Icons.autorenew,
                  size: 20,
                  color: colorScheme.outline,
                ),
                title: const Text('自启动权限', style: TextStyle(fontSize: 14)),
                subtitle: const Text(
                  '需在系统设置中手动开启',
                  style: TextStyle(fontSize: 12),
                ),
                trailing: TextButton(
                  onPressed: () => _showAutoStartGuide(context),
                  child: const Text('查看'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 缓存状态
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  '数据缓存',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              _buildSettingTile(
                icon: Icons.storage_outlined,
                title: '未同步缓存',
                subtitle: '$_pendingCount 个点',
              ),
              _buildSettingTile(
                icon: Icons.cloud_done_outlined,
                title: '同步策略',
                subtitle: 'Online-First（实时上传，失败缓存重试）',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 说明
        Card(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 16,
                      color: colorScheme.outline,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '智能间隔说明',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '• 移动时按基础间隔采集\n'
                  '• 连续静止 3 次后间隔翻倍\n'
                  '• 检测到移动立即恢复基础间隔\n'
                  '• 睡眠时段自动暂停',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.outline,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showAutoStartGuide(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('自启动设置'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '不同手机品牌设置路径不同：',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            SizedBox(height: 12),
            Text('小米/红米：\n设置 → 应用设置 → 应用管理 → 找到本应用 → 自启动'),
            SizedBox(height: 8),
            Text('华为/荣耀：\n设置 → 电池 → 启动管理 → 找到本应用 → 允许自启动'),
            SizedBox(height: 8),
            Text('OPPO/一加：\n设置 → 电池 → 更多电池设置 → 优化电池使用'),
            SizedBox(height: 8),
            Text('vivo：\n设置 → 电池 → 后台高耗电 → 允许本应用'),
            SizedBox(height: 8),
            Text('三星：\n设置 → 电池 → 后台使用限制 → 添加本应用'),
            SizedBox(height: 12),
            Text(
              '开启后可保证轨迹在后台持续采集不被系统杀死。',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return ListTile(
      dense: true,
      leading: Icon(icon, size: 20),
      title: Text(title, style: const TextStyle(fontSize: 14)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
    );
  }
}
