import 'package:equatable/equatable.dart';

/// 系统概览
class SystemOverview extends Equatable {
  const SystemOverview({
    required this.machine,
    required this.docker,
    required this.services,
    required this.containers,
    required this.dependencies,
    this.latestTask,
  });

  /// 从 JSON 解析
  factory SystemOverview.fromJson(Map<String, dynamic> json) {
    return SystemOverview(
      machine: MachineInfo.fromJson(
        json['machine'] as Map<String, dynamic>? ?? {},
      ),
      docker: DockerInfo.fromJson(
        json['docker'] as Map<String, dynamic>? ?? {},
      ),
      services: (json['services'] as List<dynamic>?)
              ?.map(
                (e) => ServiceStatus.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      containers: (json['containers'] as List<dynamic>?)
              ?.map(
                (e) => ContainerInfo.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      dependencies: (json['dependencies'] as List<dynamic>?)
              ?.map(
                (e) => DependencyStatus.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      latestTask: json['latest_task'] != null
          ? LatestTask.fromJson(json['latest_task'] as Map<String, dynamic>)
          : null,
    );
  }

  /// 主机信息
  final MachineInfo machine;

  /// Docker 信息
  final DockerInfo docker;

  /// 服务状态列表
  final List<ServiceStatus> services;

  /// 容器列表
  final List<ContainerInfo> containers;

  /// 依赖状态列表
  final List<DependencyStatus> dependencies;

  /// 最近任务
  final LatestTask? latestTask;

  @override
  List<Object?> get props => [
        machine,
        docker,
        services,
        containers,
        dependencies,
        latestTask,
      ];
}

/// 主机信息
class MachineInfo extends Equatable {
  const MachineInfo({
    required this.hostname,
    required this.uptimeSeconds,
    required this.cpuPercent,
    required this.memoryPercent,
    required this.memoryUsedBytes,
    required this.memoryTotalBytes,
    required this.diskPath,
    required this.diskPercent,
    required this.diskUsedBytes,
    required this.diskTotalBytes,
  });

  /// 从 JSON 解析
  factory MachineInfo.fromJson(Map<String, dynamic> json) {
    return MachineInfo(
      hostname: json['hostname'] as String? ?? '',
      uptimeSeconds: (json['uptime_seconds'] as num?)?.toInt() ?? 0,
      cpuPercent: (json['cpu_percent'] as num?)?.toDouble() ?? 0,
      memoryPercent: (json['memory_percent'] as num?)?.toDouble() ?? 0,
      memoryUsedBytes: (json['memory_used_bytes'] as num?)?.toInt() ?? 0,
      memoryTotalBytes: (json['memory_total_bytes'] as num?)?.toInt() ?? 0,
      diskPath: json['disk_path'] as String? ?? '',
      diskPercent: (json['disk_percent'] as num?)?.toDouble() ?? 0,
      diskUsedBytes: (json['disk_used_bytes'] as num?)?.toInt() ?? 0,
      diskTotalBytes: (json['disk_total_bytes'] as num?)?.toInt() ?? 0,
    );
  }

  final String hostname;
  final int uptimeSeconds;
  final double cpuPercent;
  final double memoryPercent;
  final int memoryUsedBytes;
  final int memoryTotalBytes;
  final String diskPath;
  final double diskPercent;
  final int diskUsedBytes;
  final int diskTotalBytes;

  /// 格式化运行时间
  String get formattedUptime {
    final days = uptimeSeconds ~/ 86400;
    final hours = (uptimeSeconds % 86400) ~/ 3600;
    final minutes = (uptimeSeconds % 3600) ~/ 60;
    if (days > 0) return '$days 天 $hours 小时';
    if (hours > 0) return '$hours 小时 $minutes 分钟';
    return '$minutes 分钟';
  }

  /// 格式化字节数
  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    var i = 0;
    var size = bytes.toDouble();
    while (size >= 1024 && i < units.length - 1) {
      size /= 1024;
      i++;
    }
    return '${size.toStringAsFixed(1)} ${units[i]}';
  }

  @override
  List<Object?> get props => [
        hostname,
        uptimeSeconds,
        cpuPercent,
        memoryPercent,
        memoryUsedBytes,
        memoryTotalBytes,
        diskPath,
        diskPercent,
        diskUsedBytes,
        diskTotalBytes,
      ];
}

/// Docker 信息
class DockerInfo extends Equatable {
  const DockerInfo({
    required this.runningContainers,
    required this.stoppedContainers,
    required this.imagesTotal,
    required this.imagesActive,
    required this.imagesSize,
    required this.imagesReclaimable,
    required this.containersTotal,
    required this.containersActive,
    required this.containersSize,
  });

  /// 从 JSON 解析
  factory DockerInfo.fromJson(Map<String, dynamic> json) {
    return DockerInfo(
      runningContainers: (json['running_containers'] as num?)?.toInt() ?? 0,
      stoppedContainers: (json['stopped_containers'] as num?)?.toInt() ?? 0,
      imagesTotal: (json['images_total'] as num?)?.toInt() ?? 0,
      imagesActive: (json['images_active'] as num?)?.toInt() ?? 0,
      imagesSize: json['images_size'] as String? ?? '',
      imagesReclaimable: json['images_reclaimable'] as String? ?? '',
      containersTotal: (json['containers_total'] as num?)?.toInt() ?? 0,
      containersActive: (json['containers_active'] as num?)?.toInt() ?? 0,
      containersSize: json['containers_size'] as String? ?? '',
    );
  }

  final int runningContainers;
  final int stoppedContainers;
  final int imagesTotal;
  final int imagesActive;
  final String imagesSize;
  final String imagesReclaimable;
  final int containersTotal;
  final int containersActive;
  final String containersSize;

  @override
  List<Object?> get props => [
        runningContainers,
        stoppedContainers,
        imagesTotal,
        imagesActive,
        imagesSize,
        imagesReclaimable,
        containersTotal,
        containersActive,
        containersSize,
      ];
}

/// 服务状态
class ServiceStatus extends Equatable {
  const ServiceStatus({
    required this.name,
    required this.status,
  });

  /// 从 JSON 解析
  factory ServiceStatus.fromJson(Map<String, dynamic> json) {
    return ServiceStatus(
      name: json['name'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }

  final String name;
  final String status;

  /// 是否正常运行
  /// 是否正常运行（排除法：只有明确异常的状态才判断为不健康）
  bool get isHealthy {
    final s = status.toLowerCase();
    const unhealthy = ['error', 'down', 'failed', 'stopped', 'offline', 'dead'];
    return !unhealthy.any(s.contains);
  }

  @override
  List<Object?> get props => [name, status];
}

/// 容器信息
class ContainerInfo extends Equatable {
  const ContainerInfo({
    required this.name,
    required this.status,
    required this.runningFor,
    required this.cpuPercent,
    required this.memoryPercent,
    required this.memoryUsage,
  });

  /// 从 JSON 解析
  factory ContainerInfo.fromJson(Map<String, dynamic> json) {
    return ContainerInfo(
      name: json['name'] as String? ?? '',
      status: json['status'] as String? ?? '',
      runningFor: json['running_for'] as String? ?? '',
      cpuPercent: (json['cpu_percent'] as num?)?.toDouble() ?? 0,
      memoryPercent: (json['memory_percent'] as num?)?.toDouble() ?? 0,
      memoryUsage: json['memory_usage'] as String? ?? '',
    );
  }

  final String name;
  final String status;
  final String runningFor;
  final double cpuPercent;
  final double memoryPercent;
  final String memoryUsage;

  /// 是否运行中
  bool get isRunning => status.toLowerCase().contains('up');

  @override
  List<Object?> get props => [
        name,
        status,
        runningFor,
        cpuPercent,
        memoryPercent,
        memoryUsage,
      ];
}

/// 依赖状态
class DependencyStatus extends Equatable {
  const DependencyStatus({
    required this.name,
    required this.status,
    required this.detail,
  });

  /// 从 JSON 解析
  factory DependencyStatus.fromJson(Map<String, dynamic> json) {
    return DependencyStatus(
      name: json['name'] as String? ?? '',
      status: json['status'] as String? ?? '',
      detail: json['detail'] as String? ?? '',
    );
  }

  final String name;
  final String status;
  final String detail;

  /// 是否健康
  /// 是否健康（排除法）
  bool get isHealthy {
    final s = status.toLowerCase();
    const unhealthy = ['error', 'down', 'failed', 'stopped', 'offline', 'dead'];
    return !unhealthy.any(s.contains);
  }

  @override
  List<Object?> get props => [name, status, detail];
}

/// 最近任务
class LatestTask extends Equatable {
  const LatestTask({
    required this.taskId,
    required this.status,
    required this.name,
    required this.dateDone,
    required this.warningCount,
    required this.fatalCount,
    this.logPath,
    this.summary,
  });

  /// 从 JSON 解析
  factory LatestTask.fromJson(Map<String, dynamic> json) {
    return LatestTask(
      taskId: json['task_id'] as String? ?? '',
      status: json['status'] as String? ?? '',
      name: json['name'] as String? ?? '',
      dateDone: json['date_done'] as String? ?? '',
      warningCount: (json['warning_count'] as num?)?.toInt() ?? 0,
      fatalCount: (json['fatal_count'] as num?)?.toInt() ?? 0,
      logPath: json['log_path'] as String?,
      summary: json['summary'] as String?,
    );
  }

  final String taskId;
  final String status;
  final String name;
  final String dateDone;
  final int warningCount;
  final int fatalCount;
  final String? logPath;
  final String? summary;

  /// 是否成功
  bool get isSuccess => status == 'SUCCESS';

  /// 是否有警告
  bool get hasWarnings => warningCount > 0;

  /// 是否有错误
  bool get hasFatals => fatalCount > 0;

  @override
  List<Object?> get props => [
        taskId,
        status,
        name,
        dateDone,
        warningCount,
        fatalCount,
        logPath,
        summary,
      ];
}
