import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:jia/core/widgets/user_avatar_button.dart';
import 'package:jia/features/dashboard/cubit/dashboard_cubit.dart';
import 'package:jia/features/dashboard/cubit/dashboard_state.dart';
import 'package:jia/features/dashboard/data/models/system_overview.dart';

/// 首页仪表盘
class DashboardPage extends StatelessWidget {
  /// 创建页面
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DashboardCubit()..loadOverview(),
      child: const _DashboardView(),
    );
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('首页'),
        actions: const [UserAvatarButton()],
      ),
      body: BlocBuilder<DashboardCubit, DashboardState>(
        builder: (context, state) {
          return switch (state.status) {
            DashboardStatus.initial ||
            DashboardStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            DashboardStatus.failure => _ErrorView(
              message: state.errorMessage ?? '加载失败',
              onRetry: () => context.read<DashboardCubit>().refresh(),
            ),
            DashboardStatus.success => _OverviewContent(
              overview: state.overview!,
              onRefresh: () => context.read<DashboardCubit>().refresh(),
            ),
          };
        },
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 48, color: colorScheme.error),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(color: colorScheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('重试'),
          ),
        ],
      ),
    );
  }
}

class _OverviewContent extends StatelessWidget {
  const _OverviewContent({
    required this.overview,
    required this.onRefresh,
  });

  final SystemOverview overview;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 主机信息卡片
          _MachineCard(machine: overview.machine),
          const SizedBox(height: 12),

          // Docker 概览
          _DockerCard(docker: overview.docker),
          const SizedBox(height: 12),

          // 依赖状态
          if (overview.dependencies.isNotEmpty) ...[
            _DependenciesCard(dependencies: overview.dependencies),
            const SizedBox(height: 12),
          ],

          // 服务状态
          if (overview.services.isNotEmpty) ...[
            _ServicesCard(services: overview.services),
            const SizedBox(height: 12),
          ],

          // 容器列表
          if (overview.containers.isNotEmpty) ...[
            _ContainersCard(
              containers: overview.containers,
              runningTotal: overview.docker.runningContainers,
            ),
            const SizedBox(height: 12),
          ],

          // 最近任务
          if (overview.latestTask != null) ...[
            _LatestTaskCard(task: overview.latestTask!),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

// ==================== 主机信息 ====================

class _MachineCard extends StatelessWidget {
  const _MachineCard({required this.machine});

  final MachineInfo machine;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.dns_outlined, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text('主机', style: textTheme.titleMedium),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    machine.hostname,
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '运行 ${machine.formattedUptime}',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),

            // CPU / 内存 / 磁盘进度条
            _UsageBar(
              label: 'CPU',
              percent: machine.cpuPercent,
              icon: Icons.memory,
            ),
            const SizedBox(height: 12),
            _UsageBar(
              label: '内存',
              percent: machine.memoryPercent,
              icon: Icons.storage,
              detail:
                  '${MachineInfo.formatBytes(machine.memoryUsedBytes)}'
                  ' / ${MachineInfo.formatBytes(machine.memoryTotalBytes)}',
            ),
            const SizedBox(height: 12),
            _UsageBar(
              label: '磁盘',
              percent: machine.diskPercent,
              icon: Icons.disc_full_outlined,
              detail:
                  '${MachineInfo.formatBytes(machine.diskUsedBytes)}'
                  ' / ${MachineInfo.formatBytes(machine.diskTotalBytes)}',
            ),
          ],
        ),
      ),
    );
  }
}

class _UsageBar extends StatelessWidget {
  const _UsageBar({
    required this.label,
    required this.percent,
    required this.icon,
    this.detail,
  });

  final String label;
  final double percent;
  final IconData icon;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final ratio = (percent / 100).clamp(0.0, 1.0);

    // 根据使用率决定颜色
    final barColor = percent > 90
        ? colorScheme.error
        : percent > 70
            ? Colors.orange
            : colorScheme.primary;

    return Column(
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: colorScheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Text(label, style: textTheme.bodySmall),
            const Spacer(),
            Text(
              '${percent.toStringAsFixed(1)}%',
              style: textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: barColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation(barColor),
          ),
        ),
        if (detail != null) ...[
          const SizedBox(height: 2),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              detail!,
              style: textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ==================== Docker 概览 ====================

class _DockerCard extends StatelessWidget {
  const _DockerCard({required this.docker});

  final DockerInfo docker;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.widgets_outlined, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text('Docker', style: textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: '运行中',
                    value: '${docker.runningContainers}',
                    icon: Icons.play_circle_outline,
                    color: Colors.green,
                  ),
                ),
                Expanded(
                  child: _StatTile(
                    label: '已停止',
                    value: '${docker.stoppedContainers}',
                    icon: Icons.stop_circle_outlined,
                    color: colorScheme.outline,
                  ),
                ),
                Expanded(
                  child: _StatTile(
                    label: '镜像',
                    value: '${docker.imagesTotal}',
                    icon: Icons.layers_outlined,
                    color: colorScheme.tertiary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                _InfoChip(
                  label: '镜像大小',
                  value: docker.imagesSize,
                ),
                _InfoChip(
                  label: '容器大小',
                  value: docker.containersSize,
                ),
                _InfoChip(
                  label: '可回收',
                  value: docker.imagesReclaimable,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        '$label: $value',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

// ==================== 依赖状态 ====================

class _DependenciesCard extends StatelessWidget {
  const _DependenciesCard({required this.dependencies});

  final List<DependencyStatus> dependencies;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.link, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text('依赖服务', style: textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            ...dependencies.map((dep) => _DependencyTile(dependency: dep)),
          ],
        ),
      ),
    );
  }
}

class _DependencyTile extends StatelessWidget {
  const _DependencyTile({required this.dependency});

  final DependencyStatus dependency;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isHealthy = dependency.isHealthy;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            isHealthy ? Icons.check_circle : Icons.cancel,
            size: 18,
            color: isHealthy ? Colors.green : colorScheme.error,
          ),
          const SizedBox(width: 8),
          Text(dependency.name, style: textTheme.bodyMedium),
          const Spacer(),
          if (dependency.detail.isNotEmpty)
            Flexible(
              child: Text(
                dependency.detail,
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }
}

// ==================== 服务状态 ====================

class _ServicesCard extends StatelessWidget {
  const _ServicesCard({required this.services});

  final List<ServiceStatus> services;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.miscellaneous_services, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text('系统服务', style: textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: services.map((svc) {
                final isHealthy = svc.isHealthy;
                return Chip(
                  avatar: Icon(
                    isHealthy ? Icons.check_circle : Icons.error,
                    size: 16,
                    color: isHealthy ? Colors.green : colorScheme.error,
                  ),
                  label: Text(svc.name),
                  backgroundColor: isHealthy
                      ? Colors.green.withValues(alpha: 0.08)
                      : colorScheme.errorContainer.withValues(alpha: 0.3),
                  side: BorderSide.none,
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== 容器列表 ====================

class _ContainersCard extends StatelessWidget {
  const _ContainersCard({
    required this.containers,
    required this.runningTotal,
  });

  final List<ContainerInfo> containers;
  final int runningTotal;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final countText = containers.length == runningTotal
        ? '$runningTotal 个'
        : '${containers.length} / $runningTotal 个';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.view_in_ar, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text('容器', style: textTheme.titleMedium),
                const Spacer(),
                Text(
                  countText,
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...containers.map(
              (c) => _ContainerTile(container: c),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContainerTile extends StatelessWidget {
  const _ContainerTile({required this.container});

  final ContainerInfo container;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isRunning = container.isRunning;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isRunning ? Colors.green : colorScheme.outline,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  container.name,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                container.memoryUsage,
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (isRunning) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const SizedBox(width: 16),
                Text(
                  'CPU ${container.cpuPercent.toStringAsFixed(1)}%',
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'MEM ${container.memoryPercent.toStringAsFixed(1)}%',
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                Text(
                  container.runningFor,
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
          const Divider(height: 12),
        ],
      ),
    );
  }
}

// ==================== 最近任务 ====================

class _LatestTaskCard extends StatelessWidget {
  const _LatestTaskCard({required this.task});

  final LatestTask task;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final statusColor = task.isSuccess
        ? Colors.green
        : task.hasFatals
            ? colorScheme.error
            : Colors.orange;
    final statusIcon = task.isSuccess
        ? Icons.check_circle
        : task.hasFatals
            ? Icons.cancel
            : Icons.warning_amber;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.task_alt, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text('最近任务', style: textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(statusIcon, size: 20, color: statusColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    task.name,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    task.status,
                    style: textTheme.labelSmall?.copyWith(color: statusColor),
                  ),
                ),
              ],
            ),
            if (task.dateDone.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '完成时间: ${task.dateDone}',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (task.summary != null && task.summary!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                task.summary!,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            if (task.hasWarnings || task.hasFatals) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  if (task.hasWarnings)
                    _InfoChip(
                      label: '⚠️ 警告',
                      value: '${task.warningCount}',
                    ),
                  if (task.hasFatals)
                    _InfoChip(
                      label: '❌ 错误',
                      value: '${task.fatalCount}',
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
