import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

/// Snackbar 消息类型
enum SnackbarType { info, success, warning, error }

/// Snackbar 消息模型
class SnackbarMessage extends Equatable {
  const SnackbarMessage({
    required this.title,
    this.description,
    this.type = SnackbarType.info,
    this.duration = const Duration(seconds: 3),
  });

  /// 信息提示
  factory SnackbarMessage.info({
    required String title,
    String? description,
  }) => SnackbarMessage(
    title: title,
    description: description,
  );

  /// 成功提示
  factory SnackbarMessage.success({
    required String title,
    String? description,
  }) => SnackbarMessage(
    title: title,
    description: description,
    type: SnackbarType.success,
  );

  /// 警告提示
  factory SnackbarMessage.warning({
    required String title,
    String? description,
  }) => SnackbarMessage(
    title: title,
    description: description,
    type: SnackbarType.warning,
  );

  /// 错误提示
  factory SnackbarMessage.error({
    required String title,
    String? description,
  }) => SnackbarMessage(
    title: title,
    description: description,
    type: SnackbarType.error,
    duration: const Duration(seconds: 5),
  );
  final String title;
  final String? description;
  final SnackbarType type;
  final Duration duration;

  /// 获取背景颜色
  Color getBackgroundColor(ColorScheme colorScheme) {
    switch (type) {
      case SnackbarType.info:
        return colorScheme.primaryContainer;
      case SnackbarType.success:
        return colorScheme.tertiaryContainer;
      case SnackbarType.warning:
        return colorScheme.secondaryContainer;
      case SnackbarType.error:
        return colorScheme.errorContainer;
    }
  }

  /// 获取文字颜色
  Color getTextColor(ColorScheme colorScheme) {
    switch (type) {
      case SnackbarType.info:
        return colorScheme.onPrimaryContainer;
      case SnackbarType.success:
        return colorScheme.onTertiaryContainer;
      case SnackbarType.warning:
        return colorScheme.onSecondaryContainer;
      case SnackbarType.error:
        return colorScheme.onErrorContainer;
    }
  }

  /// 获取图标
  IconData get icon {
    switch (type) {
      case SnackbarType.info:
        return Icons.info_outline;
      case SnackbarType.success:
        return Icons.check_circle_outline;
      case SnackbarType.warning:
        return Icons.warning_amber;
      case SnackbarType.error:
        return Icons.error_outline;
    }
  }

  @override
  List<Object?> get props => [title, description, type, duration];
}

/// Snackbar 服务 - 全局单例
class SnackbarService {
  SnackbarService._();
  static final SnackbarService _instance = SnackbarService._();
  static SnackbarService get instance => _instance;

  GlobalKey<ScaffoldMessengerState>? _messengerKey;

  /// 获取 messengerKey
  GlobalKey<ScaffoldMessengerState>? get messengerKey => _messengerKey;

  /// 初始化（在 App 中调用）
  set messengerKey(GlobalKey<ScaffoldMessengerState> key) {
    _messengerKey = key;
  }

  /// 显示消息
  void show(SnackbarMessage message, {bool clearIfQueue = false}) {
    final messenger = _messengerKey?.currentState;
    if (messenger == null) return;

    if (clearIfQueue) {
      messenger.clearSnackBars();
    }

    final colorScheme = Theme.of(messenger.context).colorScheme;

    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              message.icon,
              color: message.getTextColor(colorScheme),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: message.getTextColor(colorScheme),
                    ),
                  ),
                  if (message.description != null)
                    Text(
                      message.description!,
                      style: TextStyle(
                        color: message.getTextColor(colorScheme),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: message.getBackgroundColor(colorScheme),
        duration: message.duration,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}

/// 便捷函数
void showSnackbar(
  SnackbarMessage message, {
  bool clearIfQueue = false,
}) {
  SnackbarService.instance.show(message, clearIfQueue: clearIfQueue);
}
