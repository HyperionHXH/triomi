# Triomi

**在 iPhone 和 iPad 上追番、看漫画、读小说。**

Triomi 是一款开源聚合客户端。三个工作区各自提供搜索、收藏与播放或阅读设置。「我的」集中管理历史、离线下载和备份，也能把同一系列的动画、漫画和小说排成一条补完路线。

[下载 iOS 版](https://github.com/HyperionHXH/triomi/releases/tag/v0.19.10-ios.244) · [快速上手](#快速上手) · [问题反馈](https://github.com/HyperionHXH/triomi/issues)

![Triomi 主线界面示例：Android 追番时间表、Windows 漫画来源浏览、Android 小说发现](docs/readme/triomi-showcase.webp)

## 下载与安装

| 平台 | 安装包 | 安装方式 |
| --- | --- | --- |
| iOS / iPadOS 15.0+ | [未签名 IPA](https://github.com/HyperionHXH/triomi/releases/download/v0.19.10-ios.244/Triomi-iOS-Unsigned.ipa) | 下载后使用与你的设备兼容的签名工具侧载；不能直接点开安装。 |

在同一发布页下载 [SHA-256 校验文件](https://github.com/HyperionHXH/triomi/releases/download/v0.19.10-ios.244/SHA256SUMS.txt) 核对 IPA。覆盖升级请沿用原有应用标识和签名身份，不要先卸载。安装与应用内更新步骤见 [iOS 适配与侧载指南](docs/IOS_ADAPTATION.md)。Android 和 Windows 版见 [主线 README](https://github.com/HyperionHXH/triomi/tree/master#readme)。

## 快速上手

### 追番

打开「追番 → 设置 → 番剧规则与来源 → 添加插件来源」，从规则仓库添加并启用播放来源。回到追番页浏览推荐和时间表，或在搜索里选择 **Bangumi 资料**和**播放源检索**。前者先找作品资料，再从「开始观看」选择站点；后者直接在已启用的播放来源里按名字查找，也能找 Bangumi 未收录的作品。

**本地番剧**：在「追番 → 本地番剧」选择文件夹，或把 MP4、M4V、MOV 放进「文件 → 我的 iPhone → Triomi → local-videos」。原地播放，可从观看历史续播。

### 漫画

打开「漫画 → 浏览 → 插件与来源管理」，在右上角「⋯ → 仓库 → 添加扩展仓库」填入 [Hyperion 统一签名仓库](https://raw.githubusercontent.com/HyperionHXH/E-extensions/hyperion-full/index.json)，iOS 会读取它指向的 [Triomi 兼容规则索引](https://raw.githubusercontent.com/HyperionHXH/Mihon-Extensions/main/repo/triomi/index.json)。之前已添加兼容规则索引的用户无需更换。

回到插件库，点「+」安装规则，启用后可浏览和搜索。iOS 只安装兼容规则，不执行 Mihon 的 APK／DEX 扩展。

从「漫画 → 浏览 → 本地来源」读取「文件」App 中 Triomi 的 `downloads/local`。可直接放入整本 CBZ／ZIP，或用作品文件夹组织分话压缩包和图片；也可选择文件或漫画文件夹原位阅读。移出作品不删除原件或阅读进度。目录授权不随备份迁移，换机后请保留原件并重新选择。

### 小说

在「小说 → 发现」切换轻之国度或轻书架，打开作品后按卷或章节阅读。需要站点书架或登录权限时，在小说设置中找到对应站点的「账号与签到」。本地 TXT、EPUB 可从「小说 → 书架 → ＋ → 选择文件」导入并离线续读；在「本地」长按书籍可批量移除应用内副本，原文件和阅读历史保留。

## 功能亮点

- **追番与播放** · 支持选集、续播、倍速、画幅调整和手势控制，可选双击两侧跳转 15 秒。画质随播放来源提供；使用系统 AVPlayer，支持画中画和后台音频。在线弹幕支持 B 站、Gamer 和 Animeko。[弹幕说明](docs/DANMAKU.md)
- **漫画阅读** · 支持书库分类、手动检查章节更新、按话下载和阅读进度。支持条漫滚动、左右翻页、双页、宽页拆分及夜间模式。
- **小说阅读** · 目录分卷，支持整卷下载及离线阅读。可选连续滚动、左右翻页、上下翻页或卡片翻页，并调整字体、行距、段间距和背景。
- **收藏、进度与下载** · 在「我的」按追番、漫画、小说搜索历史和下载，查看章节位置，或创建补完路线。使用 Bangumi 管理番剧收藏，使用 WebDAV 同步支持的收藏、历史和阅读位置。已下载的 MP4／HLS 可从下载页离线续播；下载任务在 iOS 挂起时暂停，返回前台后只恢复符合条件的任务。

## 常见问题

<details>
<summary>搜得到番剧，为什么没有播放地址？</summary>

Bangumi 提供番剧条目与收藏，播放地址由启用的播放规则提供。先检查是否添加并启用了番剧来源，再试「播放源检索」或换一个站点。站点变化、地区和账号权限都会影响播放和下载。

</details>

<details>
<summary>为什么漫画浏览或搜索没有结果？</summary>

确认仓库提供 Triomi 兼容 JS／API 规则，且已安装并启用相应来源。规则会执行代码，请选择可信的仓库和来源。已有来源报错时，先在插件库检查更新，再尝试在该来源内搜索。[来源与平台兼容范围](docs/SOURCE_CAPABILITY_MATRIX.md)

</details>

<details>
<summary>换手机或重装前要保存什么？</summary>

用「我的 → 备份与恢复」导出完整备份，可包含收藏、进度、下载媒体、小说正文和兼容来源规则。把文件保存到应用目录之外并确认可恢复。账号凭据和插件信任不随备份迁移；恢复后按需重新登录站点、确认规则信任。

</details>

反馈时请注明版本、平台、来源名称、发生问题的页面和复现步骤。可附截图或应用复制的诊断信息。[提交问题](https://github.com/HyperionHXH/triomi/issues/new/choose)

## 开发

项目使用 Flutter / Dart，当前构建环境为 Flutter 3.47.5。iOS 使用 GitHub Actions 的 macOS 构建和 Windows USB 真机验收，不需要在本地运行 Mac 虚拟机。[构建与真机验收](docs/IOS_ADAPTATION.md#github-actions-构建与-usb-真机验收)

```shell
flutter pub get
flutter analyze
flutter test
```

- [来源规则格式](docs/RULE_FORMAT.md)
- [弹幕来源与使用边界](docs/DANMAKU.md)
- [当前状态](docs/CURRENT_STATUS.md)
- [开发路线与待办](docs/ROADMAP.md)

## 致谢与许可

交互与功能设计参考 [Kazumi](https://github.com/Predidit/Kazumi)、[Komikku](https://github.com/komikku-app/komikku) 和 [Mixn](https://github.com/HyperionHXH/lightnovel-android-aggregator)。作品资料、收藏与追踪对接 Bangumi、AniList，感谢相关开源项目与服务。

客户端源码采用 [GPL-3.0](LICENSE)。Triomi 不运营第三方内容服务，发布包不包含书籍正文或视频；规则、适配器和客户端许可证不代表拥有来源内容授权。请遵守所在地法律法规与各站点服务条款。
