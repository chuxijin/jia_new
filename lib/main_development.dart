import 'package:jia/app/app.dart';
import 'package:jia/bootstrap.dart';
import 'package:jia/core/config/env_config.dart';

Future<void> main() async {
  EnvConfig.environment = AppEnvironment.development;
  await bootstrap(() => const App());
}
