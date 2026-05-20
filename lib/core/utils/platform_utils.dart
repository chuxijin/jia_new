import 'dart:ffi';
import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqlite3/open.dart';
import 'package:sqlite3_flutter_libs/sqlite3_flutter_libs.dart';

/// 平台相关工具
class PlatformUtils {
  const PlatformUtils._();

  /// 初始化桌面平台数据库
  static Future<void> initializeForDesktop() async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      // 使用 sqlite3_flutter_libs 提供的 DLL
      await applyWorkaroundToOpenSqlite3OnOldAndroidVersions();
      open.overrideFor(OperatingSystem.windows, openSqliteOnWindows);

      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
  }
}

/// Windows 平台打开 SQLite
DynamicLibrary openSqliteOnWindows() {
  // sqlite3_flutter_libs 会把 DLL 放到正确位置
  return DynamicLibrary.open('sqlite3.dll');
}
