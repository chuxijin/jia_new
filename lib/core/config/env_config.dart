/// 应用环境
enum AppEnvironment {
  /// 开发环境
  development,

  /// 预发布环境
  staging,

  /// 生产环境
  production,
}

/// 环境配置
class EnvConfig {
  /// 当前环境
  static AppEnvironment environment = AppEnvironment.development;

  /// 是否开发环境
  static bool get isDevelopment => environment == AppEnvironment.development;

  /// 是否生产环境
  static bool get isProduction => environment == AppEnvironment.production;

  /// API 基础 URL
  static String get apiBaseUrl {
    switch (environment) {
      case AppEnvironment.development:
        return 'http://100.80.0.126:8000';
      case AppEnvironment.staging:
        return 'https://admin.yzxj.vip';
      case AppEnvironment.production:
        return 'https://home.yzxj.vip';
    }
  }

  /// 高德 Web 服务 Key（用于天气 API）
  /// 请在高德控制台申请「Web服务」类型的 Key
  static const String amapWebKey = '0e8d2b424700e70d2b3eab52355aade0';
}
