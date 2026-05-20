import 'dart:async';

import 'package:flutter/material.dart';

import 'package:jia/core/services/update_service.dart';
import 'package:jia/features/dashboard/view/dashboard_page.dart';
import 'package:jia/features/life/view/life_page.dart';
import 'package:jia/features/services/view/services_page.dart';
import 'package:jia/features/study/view/study_page.dart';
import 'package:jia/features/trail/view/trail_page.dart';

/// 主页（包含底部导航）
class HomePage extends StatefulWidget {
  /// 创建主页
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;

  /// 已构建的页面缓存，首次切换到某个 tab 时才构建
  final Map<int, Widget> _builtPages = {};

  /// 记录哪些 tab 曾被选中（用于 IndexedStack）
  final Set<int> _visitedIndices = {0};

  static const _pageCount = 5;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(UpdateService.checkForUpdate(context));
    });
  }

  Widget _buildPage(int index) {
    return switch (index) {
      0 => const DashboardPage(),
      1 => const TrailPage(),
      2 => const LifePage(),
      3 => const ServicesPage(),
      4 => const StudyPage(),
      _ => const SizedBox.shrink(),
    };
  }

  @override
  Widget build(BuildContext context) {
    // 确保当前 tab 已构建
    _visitedIndices.add(_currentIndex);
    for (final i in _visitedIndices) {
      _builtPages.putIfAbsent(i, () => _buildPage(i));
    }

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: List.generate(_pageCount, (i) {
          return _builtPages[i] ?? const SizedBox.shrink();
        }),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: '首页',
          ),
          NavigationDestination(
            icon: Icon(Icons.route_outlined),
            selectedIcon: Icon(Icons.route),
            label: '轨迹',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_outline),
            selectedIcon: Icon(Icons.favorite),
            label: '生活',
          ),
          NavigationDestination(
            icon: Icon(Icons.work_outline),
            selectedIcon: Icon(Icons.work),
            label: '工作',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: '学习',
          ),
        ],
      ),
    );
  }
}
