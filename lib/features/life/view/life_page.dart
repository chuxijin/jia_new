import 'package:flutter/material.dart';

import 'package:jia/core/widgets/modern_tab_bar.dart';
import 'package:jia/core/widgets/user_avatar_button.dart';
import 'package:jia/features/life/view/daily_review_tab.dart';
import 'package:jia/features/life/view/event_timeline_tab.dart';
import 'package:jia/features/life/view/life_settings_tab.dart';
import 'package:jia/features/life/view/trail_map_tab.dart';

/// 生活记录页面 - 包含时间线、回顾、地图、设置 Tab
class LifePage extends StatefulWidget {
  /// 创建页面
  const LifePage({super.key});

  @override
  State<LifePage> createState() => _LifePageState();
}

class _LifePageState extends State<LifePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('生活记录'),
        actions: const [
          UserAvatarButton(),
        ],
        bottom: ModernSegmentedTabBar(
          controller: _tabController,
          tabs: const [
            ModernTabItem(
              label: '时间线',
              icon: Icons.timeline_outlined,
              selectedIcon: Icons.timeline_rounded,
            ),
            ModernTabItem(
              label: '回顾',
              icon: Icons.auto_stories_outlined,
              selectedIcon: Icons.auto_stories_rounded,
            ),
            ModernTabItem(
              label: '地图',
              icon: Icons.map_outlined,
              selectedIcon: Icons.map_rounded,
            ),
            ModernTabItem(
              label: '设置',
              icon: Icons.tune_outlined,
              selectedIcon: Icons.tune_rounded,
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          EventTimelineTab(),
          DailyReviewTab(),
          TrailMapTab(),
          LifeSettingsTab(),
        ],
      ),
    );
  }
}
