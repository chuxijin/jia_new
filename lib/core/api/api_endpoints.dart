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

  // ==================== 食物管理 ====================
  /// 食物列表
  static const String food = '$apiPrefix/jia/foods';

  /// 单个食物
  static String foodDetail(int id) => '$apiPrefix/jia/foods/$id';

  // ==================== 运动管理 ====================
  /// 运动列表
  static const String exercises = '$apiPrefix/jia/exercises';

  /// 运动详情
  static String exerciseDetail(int id) => '$apiPrefix/jia/exercises/$id';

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
  static String docVerifyAccess(int id) => '$apiPrefix/jia/docs/$id/verify-access';

  // ==================== Copilot ====================
  /// Copilot 基础路径
  static const String copilotBase = '$apiPrefix/jia/copilot';

  /// 锻炼动作外链图片前缀
  static const String exerciseImagePrefix = 'https://ik.imagekit.io/yuhonas/';

  // ==================== 应用版本 ====================
  /// 最新版本信息
  static const String appVersion = '$apiPrefix/jia/app/latest';

  // ==================== 轨迹管理 ====================
  /// 批量上传轨迹点
  static const String trailPointsBatch = '$apiPrefix/trail/points/batch';

  /// 查询轨迹点
  static const String trailPoints = '$apiPrefix/trail/points';

  /// 最新位置
  static const String trailPointsLatest = '$apiPrefix/trail/points/latest';

  // ==================== 系统概览 ====================
  /// 系统概览
  static const String systemOverview = '$apiPrefix/system/overview';
}
