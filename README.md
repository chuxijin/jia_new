# 家 (Jia)

个人管理应用，基于 Flutter + FastAPI Best Architecture 后端。

## 功能概览

| 模块 | 功能 |
|------|------|
| **首页** | Dashboard 概览 |
| **生活** | 物品管理（库存追踪、过期提醒）、食物记录、运动日志（肌肉群可视化） |
| **工作** | 服务/工具集 |
| **学习** | 文档笔记（富文本编辑器、代码块、数学公式、链接预览、看板视图） |
| **账号** | 用户信息、主题切换、版本检查 |
| **推送** | Firebase 消息推送 + 本地通知 |
| **更新** | 应用内版本检查、APK 下载安装、Shorebird 热更新 |

---

## 环境配置

### 环境与 API 地址

| 环境 | API 地址 |
|------|----------|
| development | `http://localhost:8000` |
| staging | `https://admin.yzxj.vip` |
| production | `https://home.yzxj.vip` |

配置文件：`lib/core/config/env_config.dart`

### 前置依赖

- Flutter SDK `^3.38.1`
- Dart SDK `^3.10.0`
- [Shorebird CLI](https://docs.shorebird.dev)（用于发布和热更新）
- Android Studio / VS Code

### 安装

```bash
flutter pub get
```

---

## 调试运行

项目有 3 个 Flavor：**development**、**staging**、**production**。

```bash
# 开发环境
flutter run --flavor development --target lib/main_development.dart

# 预发布环境
flutter run --flavor staging --target lib/main_staging.dart

# 生产环境
flutter run --flavor production --target lib/main_production.dart
```

也可以使用 VS Code / Android Studio 的 launch configuration 直接运行。

---

## 构建发布

### 手动构建 APK

```bash
# 构建 release APK
flutter build apk --flavor production --target lib/main_production.dart

# 构建 release AAB (Play Store)
flutter build appbundle --flavor production --target lib/main_production.dart
```

APK 输出路径：`build/app/outputs/flutter-apk/app-production-release.apk`

### Shorebird 发布 (Release)

Release 会创建新版本的 APK，用户需要重新下载安装。

```bash
shorebird release android --artifact apk --flavor production --target lib/main_production.dart
```

> 发布前需要在 `pubspec.yaml` 中更新 version（如 `1.0.4+5` → `1.0.5+6`），否则版本冲突会导致发布失败。

### Shorebird 热更新 (Patch)

Patch 仅推送 Dart 代码变更，用户无需重新安装 APK，下次启动自动生效。

```bash
shorebird patch --platforms=android --flavor=production --target=lib/main_production.dart --release-version=1.0.4+5
```

**适用场景：** Bug 修复、UI 调整等纯 Dart 代码变更。

**不适用场景：** 新增原生权限、修改 AndroidManifest.xml、更新 assets 文件等原生层变更。

### Shorebird 配置

文件：`shorebird.yaml`

```yaml
app_id: 88011c27-5b35-4ae7-bd98-ed0695ac346b
auto_update: true   # true = 启动时自动下载 patch; false = 需要代码手动触发
```

---

## 一键发布脚本

脚本：`scripts/release_android.ps1`

自动完成：登录 → Shorebird 构建 → 上传 APK → 更新版本信息。

### 使用

```powershell
# 设置服务器地址（首次）
$env:JIA_SERVER_URL = "https://home.yzxj.vip"

# 运行（会提示输入更新日志）
.\scripts\release_android.ps1

# 或带参数
.\scripts\release_android.ps1 -Changelog "1. 修复xxx 2. 新增xxx"
```

### 脚本流程

1. 从 `pubspec.yaml` 读取版本号
2. 用配置的账号登录后端，获取 JWT Token
3. 执行 `shorebird release android` 构建 APK
4. 上传 APK 到服务器 (`POST /api/v1/sys/files/upload`)
5. 创建版本记录 (`POST /api/v1/jia/app`)

### 配置

脚本内的账号密码在文件顶部：

```powershell
$Username = "admin"
$Password = "123456"
```

---

## 应用内更新

### 工作流程

1. App 启动时自动检查版本（`UpdateService.checkForUpdate`）
2. 比较本地 `build_number` 与服务器最新版本
3. 有新版本时弹出更新对话框（支持强制更新）
4. 用户确认后用 Dio 下载 APK，显示下载进度
5. 下载完成后调用 `open_filex` 触发系统安装

### 手动检查

账号页面 → "检查更新" 按钮，会显示当前版本号，点击主动检查。

### 后端接口

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/api/v1/jia/app/latest?platform=android` | 获取最新版本信息 |
| POST | `/api/v1/jia/app?platform=android` | 发布新版本（每次插入新记录） |

### Android 权限

应用内安装 APK 需要以下配置（已添加）：

- `AndroidManifest.xml`：`REQUEST_INSTALL_PACKAGES` 权限
- `AndroidManifest.xml`：FileProvider 配置
- `res/xml/file_paths.xml`：FileProvider 路径声明

---

## 项目结构

```
lib/
├── main.dart                          # 默认入口 (production)
├── main_development.dart              # 开发环境入口
├── main_staging.dart                  # 预发布环境入口
├── main_production.dart               # 生产环境入口
├── bootstrap.dart                     # 初始化（BLoC Observer）
├── app/
│   ├── view/app.dart                  # MaterialApp (主题 + 路由)
│   └── router/app_router.dart         # GoRouter (认证守卫)
├── core/
│   ├── api/                           # Dio HTTP 客户端、拦截器、端点
│   ├── auth/                          # 认证服务、Token 存储
│   ├── config/                        # 环境配置
│   ├── database/                      # SQLite 数据库
│   ├── services/                      # 推送服务、更新服务
│   ├── theme/                         # Material 3 主题、ThemeCubit
│   └── widgets/                       # 通用组件
├── features/
│   ├── auth/                          # 登录
│   ├── home/                          # 底部导航（首页/生活/工作/学习）
│   ├── dashboard/                     # 首页 Tab
│   ├── life/                          # 生活 Tab（物品/食物/运动）
│   ├── items/                         # 物品管理（CRUD + 状态追踪）
│   ├── food/                          # 食物管理
│   ├── exercise/                      # 运动日志
│   ├── study/                         # 文档笔记（富文本编辑器）
│   ├── services/                      # 工作 Tab
│   ├── account/                       # 账号设置
│   └── backup/                        # 数据备份
└── l10n/                              # 国际化 (zh_CN / en_US)
```

---

## 技术栈

| 类别 | 技术 |
|------|------|
| 状态管理 | flutter_bloc / Cubit |
| 路由 | GoRouter |
| 网络请求 | Dio |
| 数据库 | SQLite (sqflite) |
| 主题 | Material 3 + FlexColorScheme + Dynamic Color |
| 编辑器 | AppFlowy Editor (代码块、数学公式、链接预览) |
| 推送 | Firebase Cloud Messaging + flutter_local_notifications |
| 热更新 | Shorebird Code Push |
| 代码规范 | very_good_analysis + bloc_lint |
| 后端 | FastAPI Best Architecture (fba) |

---

## Android 签名配置

签名信息在 `android/key.properties`（不提交 Git）：

```properties
storeFile=../jia-release-key.jks
storePassword=xxx
keyAlias=xxx
keyPassword=xxx
```

也支持通过环境变量配置：

```
ANDROID_KEYSTORE_PATH
ANDROID_KEYSTORE_ALIAS
ANDROID_KEYSTORE_PRIVATE_KEY_PASSWORD
ANDROID_KEYSTORE_PASSWORD
```

---

## 测试

```bash
# 运行所有测试
very_good test --coverage --test-randomize-ordering-seed random

# BLoC Lint 检查
dart run bloc_tools:bloc lint .
```

---

## 数据库迁移（后端）

版本信息表 `jia_app_version` 位于 fba 后端：

```bash
fba alembic revision --autogenerate -m "描述"
fba alembic upgrade head
```
