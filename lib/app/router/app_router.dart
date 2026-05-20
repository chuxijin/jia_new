import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:jia/core/ui/webview_page.dart';
import 'package:jia/features/diet/view/diet_page.dart';
import 'package:jia/features/account/view/account_page.dart';
import 'package:jia/features/auth/cubit/auth_cubit.dart';
import 'package:jia/features/auth/cubit/auth_state.dart';
import 'package:jia/features/auth/view/login_page.dart';
import 'package:jia/features/exercise/data/models/exercise.dart';
import 'package:jia/features/exercise/view/exercise_detail_page.dart';
import 'package:jia/features/food/data/models/food.dart';
import 'package:jia/features/food/view/food_detail_page.dart';
import 'package:jia/features/food/view/food_form_page.dart';
import 'package:jia/features/home/view/home_page.dart';
import 'package:jia/features/items/data/models/item.dart';
import 'package:jia/features/items/view/item_detail_page.dart';
import 'package:jia/features/items/view/item_form_page.dart';
import 'package:jia/features/items/view/status_changed_page.dart';

/// 路由路径常量
abstract class AppRoutes {
  /// 登录
  static const String login = '/login';

  /// 首页
  static const String home = '/';

  /// 账号页面
  static const String account = '/account';

  /// 网页浏览
  static const String webview = '/webview';

  /// 物品详情
  static const String itemDetail = '/item/:id';

  /// 添加物品
  static const String itemAdd = '/item/add';

  /// 编辑物品
  static const String itemEdit = '/item/:id/edit';

  /// 添加食物
  static const String foodAdd = '/food/add';

  /// 编辑食物
  static const String foodEdit = '/food/edit';

  /// 食物详情
  static const String foodDetail = '/food/detail';

  /// 状态变更提醒
  static const String statusChanged = '/status-changed';

  /// 锻炼详情
  static const String exerciseDetail = '/exercise/detail';

  /// 智能配餐
  static const String dietPlanner = '/diet/planner';
}

/// 应用路由配置
class AppRouter {
  AppRouter._();

  static final rootNavigatorKey = GlobalKey<NavigatorState>();

  /// 路由回调 - 用于刷新列表
  static VoidCallback? onItemChanged;

  /// 创建路由（需要传入 AuthCubit 以监听状态变化）
  static GoRouter createRouter(AuthCubit authCubit) {
    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: AppRoutes.home,
      debugLogDiagnostics: true,
      refreshListenable: GoRouterRefreshStream(authCubit.stream),
      redirect: (context, state) {
        final authState = authCubit.state;
        final isLoggedIn = authState.status == AuthStatus.authenticated;
        final isLoginPage = state.matchedLocation == AppRoutes.login;

        // 状态未知，等待检查
        if (authCubit.state.status == AuthStatus.unknown) {
          // Check AuthenticationService status as well if needed?
          // For now, rely on AuthCubit which syncs with AuthService
          return null;
        }

        // 未登录且不在登录页 → 跳转登录
        if (!isLoggedIn && !isLoginPage) {
          return AppRoutes.login;
        }

        // 已登录但在登录页 → 跳转首页
        if (isLoggedIn && isLoginPage) {
          return AppRoutes.home;
        }

        return null;
      },
      routes: [
        GoRoute(
          path: AppRoutes.login,
          name: 'login',
          builder: (context, state) => const LoginPage(),
        ),
        GoRoute(
          path: AppRoutes.home,
          name: 'home',
          builder: (context, state) => const HomePage(),
        ),
        GoRoute(
          path: AppRoutes.foodAdd,
          name: 'food_add',
          builder: (context, state) => const FoodFormPage(),
        ),
        GoRoute(
          path: AppRoutes.foodEdit,
          name: 'food_edit',
          builder: (context, state) {
            final food = state.extra as Food?;
            if (food == null) return const HomePage();
            return FoodFormPage(food: food);
          },
        ),
        GoRoute(
          path: AppRoutes.foodDetail,
          name: 'food_detail',
          builder: (context, state) {
            final food = state.extra as Food?;
            if (food == null) return const HomePage();
            return FoodDetailPage(food: food);
          },
        ),
        GoRoute(
          path: AppRoutes.exerciseDetail,
          name: 'exercise_detail',
          builder: (context, state) {
            final exercise = state.extra as Exercise?;
            if (exercise == null) return const HomePage();
            return ExerciseDetailPage(exercise: exercise);
          },
        ),
        GoRoute(
          path: AppRoutes.dietPlanner,
          name: 'diet_planner',
          builder: (context, state) => const DietPage(),
        ),
        GoRoute(
          path: AppRoutes.account,
          name: 'account',
          builder: (context, state) => const AccountPage(),
        ),
        GoRoute(
          path: AppRoutes.webview,
          name: 'webview',
          builder: (context, state) {
            final extra = state.extra as Map<String, String>?;
            return WebViewPage(
              url: extra?['url'] ?? '',
              title: extra?['title'],
            );
          },
        ),
        GoRoute(
          path: AppRoutes.itemAdd,
          name: 'itemAdd',
          builder: (context, state) => const ItemFormPage(),
        ),
        GoRoute(
          path: AppRoutes.statusChanged,
          name: 'statusChanged',
          builder: (context, state) {
            final itemIds = state.extra as List<int>? ?? [];
            return StatusChangedPage(itemIds: itemIds);
          },
        ),
        GoRoute(
          path: '/item/:id',
          name: 'itemDetail',
          builder: (context, state) {
            final item = state.extra as Item?;
            if (item == null) {
              return const HomePage();
            }
            return ItemDetailPage(
              item: item,
              onDeleted: () => onItemChanged?.call(),
              onUpdated: () => onItemChanged?.call(),
            );
          },
          routes: [
            GoRoute(
              path: 'edit',
              name: 'itemEdit',
              builder: (context, state) {
                final item = state.extra as Item?;
                return ItemFormPage(item: item);
              },
            ),
          ],
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        appBar: AppBar(title: const Text('页面未找到')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('抱歉，页面不存在'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.go(AppRoutes.home),
                child: const Text('返回首页'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// GoRouter 刷新流
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    stream.listen((_) => notifyListeners());
  }
}
