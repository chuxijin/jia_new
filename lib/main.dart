import 'package:jia/app/app.dart';
import 'package:jia/bootstrap.dart';
import 'package:jia/core/config/env_config.dart';

Future<void> main() async {
  // 使用 production 环境避免 google-services.json 包名问题
  EnvConfig.environment = AppEnvironment.production;
  await bootstrap(() => const App());
}
