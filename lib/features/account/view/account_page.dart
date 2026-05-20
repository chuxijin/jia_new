import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:jia/core/auth/auth_repository.dart';
import 'package:jia/core/services/update_service.dart';
import 'package:jia/core/theme/cubit/theme_cubit.dart';
import 'package:jia/features/auth/cubit/auth_cubit.dart';
import 'package:jia/features/auth/cubit/auth_state.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// 账号页面 - Google 风格
class AccountPage extends StatefulWidget {
  /// 创建页面
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  @override
  void initState() {
    super.initState();
    // 异步加载统计数据
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(context.read<AuthCubit>().fetchItemStats());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // Google 风格的米色背景
    final backgroundColor = Color.lerp(
      colorScheme.primaryContainer,
      colorScheme.surface,
      0.7,
    )!;

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        final user = state.user;

        return Scaffold(
          backgroundColor: backgroundColor,
          body: SafeArea(
            child: Column(
              children: [
                // 顶部栏
                _buildHeader(context, user),
                // 内容区域
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 头像区域
                        _buildAvatarSection(context, user),
                        const SizedBox(height: 16),
                        // 切换账号
                        _buildSwitchAccountCard(context),
                        const SizedBox(height: 16),
                        // 统计概览
                        _buildStatsCard(context),
                        const SizedBox(height: 24),
                        // 功能标题
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 8),
                          child: Text(
                            '"家"所支持的更多操作',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ),
                        // 功能列表
                        _buildFeaturesCard(context),
                        const SizedBox(height: 16),
                        // 设置列表
                        _buildSettingsCard(context),
                        const SizedBox(height: 24),
                        // 底部链接
                        _buildFooterLinks(context),
                        const SizedBox(height: 16),
                      ],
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

  Widget _buildHeader(BuildContext context, UserInfo? user) {
    // 优先显示邮箱，否则显示用户名
    final displayText = user?.email ?? user?.username ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          const SizedBox(width: 48),
          Expanded(
            child: Text(
              displayText,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          IconButton(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarSection(BuildContext context, UserInfo? user) {
    final colorScheme = Theme.of(context).colorScheme;
    final avatar = user?.avatar;
    final nickname = user?.nickname ?? '用户';
    final firstChar = nickname.isNotEmpty ? nickname[0] : '家';

    return Center(
      child: Column(
        children: [
          const SizedBox(height: 8),
          // 头像
          Stack(
            children: [
              CircleAvatar(
                radius: 48,
                backgroundColor: colorScheme.primary,
                backgroundImage: avatar != null ? NetworkImage(avatar) : null,
                child: avatar == null
                    ? Text(
                        firstChar,
                        style: Theme.of(context).textTheme.headlineLarge
                            ?.copyWith(
                              color: colorScheme.onPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                      )
                    : null,
              ),
              // 相机图标
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: colorScheme.outline.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Icon(
                    Icons.camera_alt_outlined,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // 问候语
          GestureDetector(
            onTap: () => unawaited(_editNickname(context, nickname)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$nickname，您好！',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.edit_outlined,
                  size: 16,
                  color: colorScheme.outline,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // 管理账号按钮
          OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              side: BorderSide(color: colorScheme.outline),
            ),
            child: const Text('管理您的账号'),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchAccountCard(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        title: const Text('切换账号'),
        trailing: Icon(
          Icons.keyboard_arrow_down,
          color: colorScheme.onSurfaceVariant,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        onTap: () {},
      ),
    );
  }

  Widget _buildFeaturesCard(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _buildListTile(
            context,
            icon: Icons.auto_awesome_outlined,
            title: '新变化',
            onTap: () {},
          ),
          const Divider(height: 1, indent: 56),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('消息通知'),
            trailing: Switch(
              value: true,
              onChanged: (value) {},
              thumbColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Theme.of(context).colorScheme.primary;
                }
                return null;
              }),
            ),
            onTap: () {},
          ),
          const Divider(height: 1, indent: 56),
          _buildListTile(
            context,
            icon: Icons.swap_horiz,
            title: '导入/导出数据',
            onTap: () {},
          ),
          const Divider(height: 1, indent: 56),
          _buildListTile(
            context,
            icon: Icons.science_outlined,
            title: '实验性功能',
            onTap: () {},
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsCard(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _buildListTile(
            context,
            icon: Icons.settings_outlined,
            title: '设置',
            onTap: () {},
          ),
          const Divider(height: 1, indent: 56),
          BlocBuilder<ThemeCubit, ThemeState>(
            builder: (context, themeState) {
              var themeLabel = '系统默认';
              var themeIcon = Icons.brightness_auto;
              if (themeState.themeMode == AppThemeMode.light) {
                themeLabel = '浅色模式';
                themeIcon = Icons.light_mode;
              } else if (themeState.themeMode == AppThemeMode.dark) {
                themeLabel = '深色模式';
                themeIcon = Icons.dark_mode;
              }

              return ListTile(
                leading: Icon(themeIcon),
                title: const Text('主题模式'),
                trailing: Text(
                  themeLabel,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 14,
                  ),
                ),
                onTap: () => _showThemeDialog(context, themeState.themeMode),
              );
            },
          ),
          const Divider(height: 1, indent: 56),
          _buildListTile(
            context,
            icon: Icons.help_outline,
            title: '帮助',
            onTap: () {},
          ),
          const Divider(height: 1, indent: 56),
          _buildListTile(
            context,
            icon: Icons.feedback_outlined,
            title: '反馈',
            onTap: () {},
          ),
          const Divider(height: 1, indent: 56),
          _buildVersionTile(context),
          const Divider(height: 1, indent: 56),
          ListTile(
            leading: Icon(Icons.logout, color: colorScheme.error),
            title: Text(
              '退出登录',
              style: TextStyle(color: colorScheme.error),
            ),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
            ),
            onTap: () => _handleLogout(context),
          ),
        ],
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('退出登录'),
        content: const Text('确定要退出登录吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确定'),
          ),
        ],
      ),
    );

    if ((confirmed ?? false) && context.mounted) {
      await context.read<AuthCubit>().logout();
    }
  }

  Widget _buildListTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isLast = false,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(isLast ? 0 : 0),
          bottom: Radius.circular(isLast ? 16 : 0),
        ),
      ),
      onTap: onTap,
    );
  }

  Widget _buildVersionTile(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        final version = snapshot.hasData
            ? 'v${snapshot.data!.version}'
            : '';

        return ListTile(
          leading: const Icon(Icons.info_outline),
          title: const Text('检查更新'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                version,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 14,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                size: 20,
              ),
            ],
          ),
          onTap: () => unawaited(UpdateService.manualCheckForUpdate(context)),
        );
      },
    );
  }

  Widget _buildFooterLinks(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TextButton(
            onPressed: () {},
            child: Text(
              '隐私权政策',
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
          ),
          Text(
            '•',
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
          TextButton(
            onPressed: () {},
            child: Text(
              '服务条款',
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCard(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return BlocBuilder<AuthCubit, AuthState>(
      buildWhen: (previous, current) => previous.itemStats != current.itemStats,
      builder: (context, state) {
        final stats = state.itemStats;
        final total = stats?['total']?.toString() ?? '--';
        final expiring = stats?['expiring_soon']?.toString() ?? '0';

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '概览统计',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (expiring != '0')
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade100,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$expiring 个物品即将过期',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.orange.shade900,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatItem(
                      context,
                      '物品',
                      total,
                      Icons.inventory_2_outlined,
                    ),
                    _buildStatItem(context, '食物', '--', Icons.restaurant),
                    _buildStatItem(context, '锻炼', '--', Icons.fitness_center),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Icon(icon, color: colorScheme.outline, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  void _showThemeDialog(BuildContext context, AppThemeMode currentMode) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('选择主题模式'),
          content: RadioGroup<AppThemeMode>(
            groupValue: currentMode,
            onChanged: (value) {
              if (value == null) return;
              context.read<ThemeCubit>().setThemeMode(value);
              Navigator.pop(context);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildThemeOption('系统默认', AppThemeMode.system),
                _buildThemeOption('浅色模式', AppThemeMode.light),
                _buildThemeOption('深色模式', AppThemeMode.dark),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThemeOption(String title, AppThemeMode mode) {
    return RadioListTile<AppThemeMode>(
      title: Text(title),
      value: mode,
    );
  }

  Future<void> _editNickname(
    BuildContext context,
    String currentNickname,
  ) async {
    final controller = TextEditingController(text: currentNickname);
    final newNickname = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('修改昵称'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: '请输入新昵称',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('确定'),
          ),
        ],
      ),
    );

    if (newNickname != null &&
        newNickname.isNotEmpty &&
        newNickname != currentNickname) {
      if (context.mounted) {
        final success = await context.read<AuthCubit>().updateNickname(
          newNickname,
        );
        if (success && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('昵称更新成功')),
          );
        } else if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('更新失败，请稍后重试')),
          );
        }
      }
    }
  }
}
