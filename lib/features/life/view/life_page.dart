import 'package:flutter/material.dart';

import 'package:jia/core/widgets/user_avatar_button.dart';
import 'package:jia/features/life/view/exercise_tab.dart';
import 'package:jia/features/life/view/food_tab.dart';
import 'package:jia/features/life/view/items_tab.dart';

/// 生活页面 - 包含物品、健康等 Tab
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
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('生活'),
        actions: const [
          UserAvatarButton(),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(36),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TabBar(
              controller: _tabController,
              tabAlignment: TabAlignment.start,
              isScrollable: true,
              dividerHeight: 0,
              labelPadding: const EdgeInsets.symmetric(horizontal: 16),
              labelStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.normal,
              ),
              labelColor: colorScheme.primary,
              unselectedLabelColor: colorScheme.onSurfaceVariant,
              indicatorColor: colorScheme.primary,
              indicatorSize: TabBarIndicatorSize.label,
              tabs: const [
                Tab(text: '物品', height: 36),
                Tab(text: '食物', height: 36),
                Tab(text: '锻炼', height: 36),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          ItemsTab(),
          FoodTab(),
          ExerciseTab(),
        ],
      ),
    );
  }
}
