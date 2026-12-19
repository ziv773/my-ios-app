# 纯 Windows 开发并上架 iOS App 脚手架

目标：只有 Windows 电脑 + 已有 Apple Developer 账号，用原生 SwiftUI 开发，上架 App Store。
不需要买 Mac，也不需要租常驻云 Mac——把需要 macOS 的那几分钟交给 GitHub Actions 的 macOS runner。

## 这套方案的原理

- 你只在本机写 SwiftUI 代码和一份 `project.yml`。
- 不提交 `.xcodeproj`（它在 Windows 上打不开、改不动）。CI 里用 XcodeGen 现场生成。
- 用 App Store Connect API Key（`.p8`）做自动签名，不需要在本地导出证书私钥。
- 有向公开仓库 push 时，macOS runner 免费；私有仓库按分钟计费（约 $0.062/分钟）。

## 已知代价

- 没有本地 Xcode：没有 SwiftUI Canvas 预览、没有模拟器。UI 只能靠 iPhone 真机 + TestFlight 看。
- 每次验证代码要等 CI 跑完，约 4–10 分钟。
- 上架要求（2026 年）：Xcode 26+ / iOS 26 SDK 构建；最低部署目标 iOS 13+。
- 上架审核被拒的原因通常是产品本身（如 Guideline 4.3 spam），流水线解决不了这个。

## 快速开始

### 1. 在 App Store Connect 网页（浏览器里做）
1. 创建 App 记录：填 Bundle ID、SKU、主语言。API 建 App 常返回 403，所以这步在网页点。
2. 生成 Team Key：用户和访问 → 集成 → App Store Connect API → Team Keys → 生成 API Key。
   - 角色必须是 **Admin**（App Manager 会在签名阶段报 `Cloud signing permission error`）。
   - 下载 `.p8`（只能下载一次），记下 Key ID 和 Issuer ID。
3. 记下 Team ID：Apple Developer 后台 → Membership details（10 位）。

### 2. 在 GitHub 仓库 Settings → Secrets and variables → Actions
Secrets：
- `ASC_KEY_P8` — `.p8` 文件的完整内容（用 `cat AuthKey_XXX.p8` 复制全部文本，含 BEGIN/END 行）
- `ASC_KEY_ID` — Key ID
- `ASC_ISSUER_ID` — Issuer ID

Variables：
- `TEAM_ID` — 你的 10 位 Team ID
- `APP_BUNDLE_ID` — 你的 Bundle ID，例如 `com.example.myapp`
- `APP_SCHEME` — scheme 名，默认 `MyApp`

### 3. 本地改成你的 App
- 编辑 `project.yml`：改 `name`、`bundleIdPrefix`、`PRODUCT_BUNDLE_IDENTIFIER`、版本号。
- 编辑 `Sources/` 里的 SwiftUI 代码。
- 把 App 图标放到 `Resources/Assets.xcassets/AppIcon.appiconset/`，需要一个 1024×1024 的 PNG（`AppIcon-1024.png`），并在同目录 `Contents.json` 里声明。
- 确认 `.gitignore` 里包含 `.xcodeproj/`，不要提交工程文件。

### 4. 触发构建
```bash
# 只编译验证，不上传
gh workflow run ios.yml -f action=compile

# 编译 + 签名 + 上传到 TestFlight（不提交审核）
gh workflow run ios.yml -f action=dry_run

# 编译 + 上传 + 提交审核（谨慎使用）
gh workflow run ios.yml -f action=release
```
也可以打 `v*` 的 tag 自动触发 release。

### 5. 在 iPhone 上验收
- iPhone 装 TestFlight App，接受内测邀请（内部测试最多 100 人，无需审核）。
- 确认 UI 和功能没问题后，在 App Store Connect 网页填元数据、提交审核。

## 常用排错

- `Your team has no devices...`：自动签名在 archive 时要了开发描述文件。App Store 构建不需要设备——改用手动签名 + App Store 描述文件，或确认用的是 `app-store-connect` 导出方式。
- `Cloud signing permission error`：API Key 角色不是 Admin。
- `Could not find the newly generated certificate installed`：CI 创建了证书，私钥随 runner 销毁，留下孤儿证书。永远在 CI 外生成证书。
- `Unable to find a device matching...`：写死了模拟器名。改用运行时取最新可用设备。
- 构建号重复：每次上传 `CFBundleVersion` 必须递增。脚手架已绑定 `GITHUB_RUN_NUMBER`。

## 想缩短反馈回路？

已经准备好 xtool 本地真机调试环境的完整配置，见 [`xtool/README.md`](xtool/README.md)。
- `xtool/setup.sh` — WSL 内一键安装 Swift 6.4 + xtool
- `xtool/setup-windows.ps1` — Windows 侧 USB 透传辅助脚本
- xtool 用 SwiftPM 项目（不是本仓库的 XcodeGen 工程），把 SwiftUI 代码在两套项目间保持一致即可。它不替代上架流程。

## 实测验证记录（2026-12，已跑通）

本脚手架在真实账号上完整跑通「编译 → 签名 → 上传 TestFlight」。首次上架踩过的坑，按出现顺序：

1. **`Cloud signing permission error`**（导出失败）：API Key 角色不是 Admin。App Manager 只能编译签名，不能创建分发证书。重新生成 Key 时角色必须选 **Admin**（中文界面「管理员」）。
   - 验证 Key 权限的方法：用该 Key 调 `POST /v1/certificates` 创建 `IOS_DISTRIBUTION` 证书，返回 201 = Admin 有效，403 = 权限不足。
2. **缺图标 / 缺屏幕方向**：`Missing CFBundleIconName`、`Missing required icon 120x120/152x152`、`No orientations were specified`。
   - 必须在 `AppIcon.appiconset` 放全套 PNG（20/29/40/58/60/76/80/87/120/152/167/180/1024），并在 `Contents.json` 声明。
   - `project.yml` 需加 `INFOPLIST_KEY_CFBundleIconName: AppIcon` 和 `INFOPLIST_KEY_UISupportedInterfaceOrientations`（含 iPad 变体）。
3. **1024 图标不识别**：`Contents.json` 里 1024 条目要用 `"idiom": "universal"`，用 `"ios"` 会被 actool 判为 `Unknown idiom value` 导致图标丢失。
4. **XcodeGen `Unknown key "resources"`**：把 `resources` 并入 `sources` 更稳妥。
5. **Team ID 从证书里取**：App Store Connect API 没有直接暴露 Team ID 的端点。解析账号内任一开发证书的 `certificateContent`（base64 DER），其 X.509 subject 的 `OU` 字段就是 Team ID。比网页找更快。

一个不阻塞的警告：若用 iOS 26.x SDK 构建，Apple 提示 2027 年 4 月起须用 iOS 27 SDK（Xcode 27+）上传。到时升级 runner 上的 Xcode 即可。

## 文件说明

- `project.yml` — 工程唯一来源，XcodeGen 用它生成 `.xcodeproj`
- `Sources/` — SwiftUI 代码
- `Resources/Assets.xcassets/` — 图标和资源
- `ci/ExportOptions.plist` — 导出/签名方式配置
- `.github/workflows/ios.yml` — 构建、签名、上传流水线
- `.gitignore` — 确保 `.xcodeproj` 不进仓库
