# Triomi

**在 Android 和 Windows 上追番、看漫画、读小说。**

Triomi 是一款开源聚合客户端。三个工作区各自提供搜索、收藏与播放或阅读设置。「我的」集中管理历史、离线下载和备份，也能把同一系列的动画、漫画和小说排成一条补完路线。

[下载最新版](https://github.com/HyperionHXH/triomi/releases/latest) · [快速上手](#快速上手) · [问题反馈](https://github.com/HyperionHXH/triomi/issues)

![Triomi 界面截图：Android 追番时间表、Windows 漫画来源浏览、Android 小说发现](docs/readme/triomi-showcase.webp)

## 下载与安装

| 平台 | 安装包 | 安装方式 |
| --- | --- | --- |
| Android 7.0+ | [ARM64](https://github.com/HyperionHXH/triomi/releases/latest/download/triomi-android-arm64-v8a.apk) · [通用 APK](https://github.com/HyperionHXH/triomi/releases/latest/download/triomi-android.apk) | 系统支持 `arm64-v8a` 就选 ARM64，架构不确定就选通用版。 |
| Android 7.0+ | [ARM 32 位](https://github.com/HyperionHXH/triomi/releases/latest/download/triomi-android-armeabi-v7a.apk) · [x86_64](https://github.com/HyperionHXH/triomi/releases/latest/download/triomi-android-x86_64.apk) | 32 位 Android 选 ARM 32 位。Intel 设备或 x86_64 模拟器选 x86_64。 |
| Windows x64 | [MSI 安装版](https://github.com/HyperionHXH/triomi/releases/latest/download/triomi-windows.msi) | 运行安装程序，从开始菜单打开 Triomi。 |
| Windows x64 | [ZIP 便携版](https://github.com/HyperionHXH/triomi/releases/latest/download/triomi-windows.zip) | 解压整个压缩包，在解压目录运行 `triomi.exe`。 |

Windows 两种包任选其一，均包含漫画扩展所需的兼容运行时。Windows 安装包可能提示未知发布者，可用 [SHA-256 校验文件](https://github.com/HyperionHXH/triomi/releases/latest/download/SHA256SUMS.txt) 核对下载。历史版本与更新记录见 [Releases](https://github.com/HyperionHXH/triomi/releases)。

使用 ADB 时可运行 `adb shell getprop ro.product.cpu.abilist` 确认设备架构。应用内更新会自动选择适配设备的包，旧版本发布仅有通用包时会使用通用包。

> Android 构建号 165 及更早的旧版使用不同签名。迁移前先在「我的 → 备份与恢复」导出备份，复制到应用目录之外并确认可恢复，再卸载旧版。同签名的正式版可覆盖升级。

## 快速上手

### 追番

打开「追番 → 设置 → 番剧规则与来源 → 添加插件来源」，从规则仓库添加并启用播放来源。回到追番页浏览推荐和时间表，或在搜索里选择 **Bangumi 资料**和**播放源检索**。前者先找作品资料，再从「开始观看」选择站点。后者直接在已启用的播放来源里按名字查找，也能找 Bangumi 未收录的作品。

**本地番剧**：在「追番 → 本地番剧」选择文件夹。可按 `作品名/第 1 集.mp4`、`作品名/第 2 集.mp4` 存放。Triomi 不复制原件，可从观看历史继续播放。

### 漫画

打开「漫画 → 浏览 → 插件与来源管理」，在右上角「⋯ → 仓库 → 添加扩展仓库」填入 [Hyperion 统一签名仓库](https://raw.githubusercontent.com/HyperionHXH/E-extensions/hyperion-full/index.json)。回到插件库，点「+」安装插件；之后在同一仓库检查更新。也可以添加其他可信的 Mihon 兼容仓库。

统一签名仓库包含从 Keiyoushi 源码构建的插件及 Hyperion 自维护插件。已装 Keiyoushi 原版的用户可以继续用[原签名聚合仓库](https://raw.githubusercontent.com/HyperionHXH/Mihon-Extensions/main/repo/index.json)；签名不同，不能直接覆盖。切换版本前先备份书架、进度和下载。

**本地漫画**：在「漫画 → 浏览 → 本地来源」查看或更换漫画目录。把整本 `作品名.cbz` 直接放进目录，或按 `作品名/第 1 话.cbz`、`作品名/第 2 话/001.jpg` 组织，重新进入或下拉刷新。可用 `cover.jpg` 指定封面，否则取第一张图。也可直接选择外部 CBZ、ZIP 阅读，不复制文件；换机请自留原件并重新授权。

### 小说

在「小说 → 发现」切换轻之国度或轻书架，打开作品后按卷或章节阅读。需要站点书架或登录权限时，在小说设置中找到对应站点的「账号与签到」。本地 TXT、EPUB 可从「小说 → 书架 → ＋」导入并离线续读。

## 功能亮点

- **追番与播放** · 追番列表、放送时间表、选集和续播。播放器支持倍速、画幅及手势。画质选项随实际播放来源提供。在线弹幕支持 B 站、Gamer 和 Animeko，可调显示效果和时间偏移。[弹幕说明](docs/DANMAKU.md)
- **漫画阅读** · 书库分类、章节更新、按话下载和阅读进度。支持条漫滚动、左右翻页、双页、宽页拆分及阅读夜间模式。
- **小说阅读** · 目录分卷，支持整卷下载及离线阅读、本地 TXT 与 EPUB。可选滚动、左右翻页或卡片翻页，并调整字体、行距、段间距和背景。
- **管理收藏与进度** · 历史与下载按追番、漫画、小说浏览和搜索，直接查看章节进度，读完内容以浅色区分。可创建跨媒体补完路线。使用 Bangumi 管理番剧收藏，使用 WebDAV 同步支持的收藏、历史和阅读位置，小说站点书架使用对应站点账号。换机前可通过「备份与恢复」备份本地数据。

## 常见问题

<details>
<summary>搜得到番剧，为什么没有播放地址？</summary>

Bangumi 提供番剧条目与收藏，播放地址由启用的播放规则提供。先检查是否添加并启用了番剧来源，再试「播放源检索」或换一个站点。站点变化、地区、账号权限都会影响播放和下载。

</details>

<details>
<summary>为什么漫画浏览或搜索没有结果？</summary>

如果要通过插件在线阅读，先添加漫画扩展仓库，再安装并启用所需扩展。扩展会执行代码，请选择可信的仓库和插件。已有扩展报错时，先在插件库检查更新，再尝试在该来源内搜索。[来源与平台兼容范围](docs/SOURCE_CAPABILITY_MATRIX.md)

</details>

<details>
<summary>换手机或重装前要保存什么？</summary>

用「我的 → 备份与恢复」导出完整备份，可包含收藏、进度、下载媒体、小说正文与漫画插件。把文件存到应用目录之外。恢复后按需重新登录站点、确认扩展信任。

</details>

反馈时请注明版本、平台、来源名称、发生问题的页面和复现步骤。可附截图或应用复制的诊断信息。[提交问题](https://github.com/HyperionHXH/triomi/issues/new/choose)

## 开发

项目使用 Flutter / Dart。当前构建环境为 Flutter 3.47.5；Android 需要 JDK 17 与 Android SDK，Windows 需要 Visual Studio 2022 的 C++ 桌面开发环境。

```shell
flutter pub get
flutter run -d windows
flutter analyze
flutter test
```

Windows 完整 ZIP/MSI 打包使用 `tools/package_windows.ps1`，另需 JDK 21、Python 3.12+ 与 .NET 10 SDK。Android 正式发布需要已有签名配置，普通 Actions 验收包不能用于覆盖正式签名安装。

Windows 解码库与 ANGLE 的版本、校验值及上游记录见 [媒体依赖清单](windows/media-dependencies.json)。

- [来源规则格式](docs/RULE_FORMAT.md)
- [弹幕来源与使用边界](docs/DANMAKU.md)
- [开发路线与待办](docs/ROADMAP.md)

## 致谢与许可

交互与功能设计参考 [Kazumi](https://github.com/Predidit/Kazumi)、[Komikku](https://github.com/komikku-app/komikku) 和 [Mixn](https://github.com/HyperionHXH/lightnovel-android-aggregator)。作品资料、收藏与追踪对接 Bangumi、AniList，感谢相关开源项目与服务。

客户端源码采用 [GPL-3.0](LICENSE)。Triomi 不运营第三方内容服务，发布包不包含书籍正文或视频；规则、适配器和客户端许可证不代表拥有来源内容授权。请遵守所在地法律法规与各站点服务条款。
