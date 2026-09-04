import 'package:jia/core/config/env_config.dart';

/// API 端点配置
class ApiEndpoints {
  const ApiEndpoints._();

  /// 基础 URL - 根据环境自动切换
  static String get baseUrl => EnvConfig.apiBaseUrl;

  /// API 版本前缀
  static const String apiPrefix = '/api/v1';

  // ==================== 认证 ====================
  /// 获取验证码
  static const String captcha = '$apiPrefix/auth/captcha';

  /// 登录
  static const String login = '$apiPrefix/auth/login';

  /// 刷新 Token
  static const String refreshToken = '$apiPrefix/auth/refresh';

  /// 登出
  static const String logout = '$apiPrefix/auth/logout';

  // ==================== 用户 ====================
  /// 当前用户信息
  static const String currentUser = '$apiPrefix/sys/users/me';

  /// 更新用户昵称
  static const String updateNickname = '$apiPrefix/sys/users/me/nickname';

  /// 更新用户头像
  static const String updateAvatar = '$apiPrefix/sys/users/me/avatar';

  // ==================== 物品管理 ====================
  /// 物品列表
  static const String items = '$apiPrefix/sys/items';

  /// 单个物品
  static String item(int id) => '$apiPrefix/sys/items/$id';

  // ==================== 分类管理 ====================
  /// 分类列表
  static const String categories = '$apiPrefix/sys/categories';

  /// 分类树
  static const String categoryTree = '$apiPrefix/sys/categories/tree';

  // ==================== 推送管理 ====================
  /// 注册设备
  static const String pushDeviceRegister =
      '$apiPrefix/jia/push/device/register';

  /// 注销设备
  static const String pushDeviceUnregister =
      '$apiPrefix/jia/push/device/unregister';

  /// 测试推送
  static const String pushTest = '$apiPrefix/jia/push/push/test';

  // ==================== 物品管理 ====================
  /// 物品列表
  static const String jiaItems = '$apiPrefix/jia/items';

  /// 物品详情
  static String jiaItem(int id) => '$apiPrefix/jia/items/$id';

  /// 物品分类列表
  static const String jiaItemCategories = '$apiPrefix/jia/items/categories';

  /// 物品状态统计
  static const String jiaItemStats = '$apiPrefix/jia/items/stats';

  // ==================== 健康管理 ====================
  /// 健康管理前缀
  static const String healthyPrefix = '$apiPrefix/healthy';

  /// 运动列表/创建
  static const String healthyExercises = '$healthyPrefix/exercises';

  /// 运动详情/更新/删除
  static String healthyExercise(int id) => '$healthyPrefix/exercises/$id';

  /// 食物列表/创建
  static const String healthyFoods = '$healthyPrefix/foods';

  /// 食物详情/更新/删除
  static String healthyFood(int id) => '$healthyPrefix/foods/$id';

  /// 训练阶段列表/创建
  static const String healthyPhases = '$healthyPrefix/phases';

  /// 当前生效的训练阶段
  static const String healthyPhasesCurrent = '$healthyPrefix/phases/current';

  /// 训练阶段详情/更新/删除
  static String healthyPhase(int id) => '$healthyPrefix/phases/$id';

  /// 训练计划列表/创建
  static const String healthyPlans = '$healthyPrefix/plans';

  /// 阶段下所有训练计划
  static String healthyPlansByPhase(int phaseId) =>
      '$healthyPrefix/plans/phase/$phaseId';

  /// 训练计划详情/更新/删除
  static String healthyPlan(int id) => '$healthyPrefix/plans/$id';

  /// 锻炼模板列表/创建
  static const String healthyWorkoutTemplates =
      '$healthyPrefix/workout-templates';

  /// 锻炼模板详情/更新/删除
  static String healthyWorkoutTemplate(int id) =>
      '$healthyPrefix/workout-templates/$id';

  /// 餐模板列表/创建
  static const String healthyMeals = '$healthyPrefix/meals';

  /// 餐模板详情/更新/删除
  static String healthyMeal(int id) => '$healthyPrefix/meals/$id';

  /// 每日日志列表/创建
  static const String healthyDailyLogs = '$healthyPrefix/daily-logs';

  /// 按日期获取每日日志
  static String healthyDailyLogByDate(String date) =>
      '$healthyPrefix/daily-logs/date/$date';

  /// 应用锻炼模板与餐模板到当日日志（生成独立快照）
  static String healthyDailyLogApplyTemplate(String date) =>
      '$healthyPrefix/daily-logs/date/$date/apply-template';

  /// 将当日某餐实录另存为新餐模板
  static String healthyDailyLogSaveAsMealTemplate(String date) =>
      '$healthyPrefix/daily-logs/date/$date/save-as-meal-template';

  /// 每日日志详情/更新/删除
  static String healthyDailyLog(int id) => '$healthyPrefix/daily-logs/$id';

  /// 反应训练列表/创建
  static const String healthyReactions = '$healthyPrefix/reactions';

  /// 反应训练详情/更新/删除
  static String healthyReaction(int id) => '$healthyPrefix/reactions/$id';

  /// 健康档案列表/创建/更新
  static const String healthyProfiles = '$healthyPrefix/profiles';

  /// 获取健康档案详情
  static String healthyProfile(int id) => '$healthyPrefix/profiles/$id';

  // ==================== 文件上传 ====================
  /// 上传文件
  static const String fileUpload = '$apiPrefix/sys/files/upload';

  // ==================== 文档管理 ====================
  /// 文件夹树
  static const String docFolderTree = '$apiPrefix/jia/docs/folders/tree';

  /// 文件夹详情 / 更新 / 删除
  static String docFolder(int id) => '$apiPrefix/jia/docs/folders/$id';

  /// 创建文件夹
  static const String docFolders = '$apiPrefix/jia/docs/folders';

  /// 文档列表（分页）
  static const String docs = '$apiPrefix/jia/docs';

  /// 移动文档
  static const String docMove = '$apiPrefix/jia/docs/move';

  /// 文档详情 / 更新 / 删除
  static String doc(int id) => '$apiPrefix/jia/docs/$id';

  /// 文档移入回收站
  static String docTrash(int id) => '$apiPrefix/jia/docs/$id/trash';

  /// 文档从回收站恢复
  static String docRestore(int id) => '$apiPrefix/jia/docs/$id/restore';

  /// 文档验证访问密码
  static String docVerifyAccess(int id) =>
      '$apiPrefix/jia/docs/$id/verify-access';

  // ==================== Copilot ====================
  /// Copilot 基础路径
  static const String copilotBase = '$apiPrefix/jia/copilot';

  /// 锻炼动作外链图片前缀
  static const String exerciseImagePrefix = 'https://ik.imagekit.io/yuhonas/';

  // ==================== 应用版本 ====================
  /// 最新版本信息
  static const String appVersion = '$apiPrefix/jia/app/latest';

  // ==================== 生活记录(life) ====================
  /// 生活事件列表/创建
  static const String lifeEvents = '$apiPrefix/life/events';

  /// 单个生活事件(详情/更新/删除)
  static String lifeEvent(int id) => '$apiPrefix/life/events/$id';

  /// 某日事件树
  static const String lifeEventTree = '$apiPrefix/life/events/tree/day';

  /// 某日完整回顾
  static const String lifeDailyReview = '$apiPrefix/life/events/daily/day';

  /// 绑定附件到事件
  static String lifeEventAttachments(int eventId) =>
      '$apiPrefix/life/events/$eventId/attachments';

  /// 上传附件文件
  static const String lifeAttachmentUpload = '$apiPrefix/life/attachments/upload';

  /// 删除附件
  static String lifeAttachment(int id) => '$apiPrefix/life/attachments/$id';

  /// 批量上传轨迹点(裸数组)
  static const String lifePoints = '$apiPrefix/life/points';

  /// 最新位置
  static const String lifePointsLatest = '$apiPrefix/life/points/latest';

  /// 完整轨迹线(非分页)
  static const String lifePointsRoute = '$apiPrefix/life/points/route';

  /// 历史轨迹点批量补录
  static const String lifePointsBackfill = '$apiPrefix/life/points/backfill';

  /// 获取坐标当前天气
  static const String lifeWeatherCurrent = '$apiPrefix/life/weather/current';

  // ==================== 系统概览 ====================
  /// 系统概览
  static const String systemOverview = '$apiPrefix/system/overview';

  /// 系统 Docker 详情
  static const String systemDocker = '$apiPrefix/system/docker';

  /// 监控机器列表
  static const String systemMachines = '$apiPrefix/system/machines';
}
