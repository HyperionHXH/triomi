# Triomi 当前状态

iOS 开发与发布见 [GitHub Actions 构建与 USB 真机验收](IOS_ADAPTATION.md#github-actions-构建与-usb-真机验收)。

## iOS 主线同步：0.19.3 / 构建 237

同步 `41a03b7` 至 `ac841c8`。首次设置可恢复本地备份或配置 WebDAV，应用更新页精简为当前版本、检查、说明和下载，保留独立 iOS 发布的 IPA 校验与安装工具交接。纳入漫画夜间切章、播放器收键盘后保留剧集，以及瓜子漫画和包子漫画+解析修复。

瓜子漫画的目录在 Windows 探测及上一轮 iOS 实网审计中连接超时。喵趣原目录域名的公开 DNS 返回 NXDOMAIN，可访问的官方页面只提供客户端下载。两条规则保留既有站点和错误提示。

源码 `39c5213` 的 [GitHub 候选构建](https://github.com/HyperionHXH/triomi/actions/runs/49218539460) 通过。静态分析无问题，172 项定向测试通过。iOS 15.8.3 USB 真机验收 470 项通过，零失败和零诊断；33 张实屏截图中检查了漫画夜间模式、AVPlayer 弹幕和小说下载管理。仅安装及卸载独立验收 App，未操作正式 App 或数据。

[独立 iOS Release](https://github.com/HyperionHXH/triomi/releases/tag/v0.19.3-ios.237) 由同一提交的 [发布流程](https://github.com/HyperionHXH/triomi/actions/runs/49221635251) 编译。四项附件已匿名回下载并核对大小与 SHA-256。未签名 IPA 为 14,952,868 字节，SHA-256 `0eb70defdcd431579c906f3af34591df975f7b2a00632afe8f81de352d5e60f2`。主线 Latest 仍为 `v0.19.3`。本轮没有重跑完整模拟器实网审计，真机夹具不代表各来源当前可达。

## iOS 主线同步：0.19.2 / 构建 236

同步 `2ba2d83`。下载管理从仍可读的旧小说正文补齐离线记录，无需重新下载。移除小说下载会清除对应的离线正文，保留章节目录和阅读历史。

源码 `e0d0d00` 通过 [GitHub 候选构建](https://github.com/HyperionHXH/triomi/actions/runs/49138875586) 和 iOS 15.8.3 USB 真机验收。468 项通过，零失败和零诊断。33 张实屏截图中检查了小说下载管理和漫画重开后的夜间模式。独立验收 App 已卸载。

[独立 iOS Release](https://github.com/HyperionHXH/triomi/releases/tag/v0.19.2-ios.236) 由同一提交的 [发布流程](https://github.com/HyperionHXH/triomi/actions/runs/49141678132) 构建。四项公开附件均已匿名回下载，大小和 SHA-256 与 GitHub 一致。未签名 IPA 为 14,968,709 字节，SHA-256 `4650f82d0286750e3b6af717db6062d07a5cc9fef595c017ac872af8bc7cb4ab`。

发布后的 `feat/ios` 修复了漫画切章的无障碍树断言（`28c5dcc`）和收键盘时播放器丢失剧集（`7753bb1`）。本地 36 项漫画回归、35 项路由与弹幕回归、静态分析通过。[模拟器运行 49178456156](https://github.com/HyperionHXH/triomi/actions/runs/49178456156) 的综合测试和 87 状态视觉巡检通过；87 张截图及录屏的 SHA-256 均核对，录屏可解码 3,046 帧，目视抽查了弹幕时间校准、小说已下载筛选和漫画暂停下载。上述修复不在已发布的 236 IPA 中。

`dc147e0` 适配了瓜子漫画的章节图片结构和包子漫画+的详情元数据。14 项规则测试通过，Windows 生产 JS 从公开站点解码了瓜子漫画、包子漫画+和咚漫首图。[iOS 实网复验](https://github.com/HyperionHXH/triomi/actions/runs/49182549987) 的综合测试和 87 状态视觉巡检通过，实网审计从 13/17 提升到 15/17，包子漫画+和咚漫通过。瓜子漫画在发现页连接超时，喵趣在发现页 DNS 失败，Copy 与后续来源验收因此跳过。

## iOS 主线同步：0.19.1 / 构建 235

同步主线 `54628b0` 的四种小说阅读模式、换章预读和本地书架多选移除。iOS 保留「文件」App 中 TXT／EPUB 多选导入、插图独立重试及原有进度。文件夹递归导入仍仅在 Android 和 Windows 提供。真机验收及发布不在本轮进行。

本地静态分析无问题，88 项定向 Flutter 回归及 43 项打包和 USB 工具测试通过。

## iOS 主线同步：0.19.0 / 构建 234

同步主线 `06e9cd6..b5168c3`：本地漫画目录、TXT／EPUB 小说导入及段间距、分类搜索历史与下载、已读与进度合并，以及紧凑弹幕面板与 Triomi 番剧规则目录。iOS 保留现有 AVPlayer、离线 MP4／HLS、插件设置与已装版本下载入口。真机验收及发布不在本轮进行。

本地静态分析无问题，29 个定向 Flutter 测试文件共 255 项通过、1 项跳过。覆盖数据库升级、旧容器下载路径、离线播放、插件设置和本地阅读。打包与 USB 验收工具测试共 43 项通过。

## iOS 主线同步：0.18.26 / 构建 231

同步 `1e047fa..06e9cd6` 的小说界面、下载限流、移动端双击跳转和可靠性修复。保留 iOS 的 AVPlayer、插件设置、书签存储和旧下载路径恢复。

iOS 漫画更新保留手动刷新，不提供系统定时后台检查；不改变已有后台偏好。iOS 下载仍在应用前台运行，切换画质和从下载页播放仍使用 AVPlayer。

最终源码 `e9bf2ef` 通过 [GitHub 候选构建](https://github.com/HyperionHXH/triomi/actions/runs/48339927710) 和 iOS 15.8.3 USB 真机验收。463 项全部通过，零失败和零诊断。查看了 25 张实屏截图中的 8 张，覆盖小说发现、书架、目录和阅读器、漫画夜间模式、HLS 画质切换及 MP4/HLS 离线播放。独立验收 App 已卸载。

[独立 iOS Release](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.26-ios.231) 来自同一提交的 [发布流程](https://github.com/HyperionHXH/triomi/actions/runs/48345833421)。四项公开附件已匿名回下载，大小及 SHA-256 与 GitHub 一致。正式未签名 IPA 为 14,621,298 字节，SHA-256 `25d3152fe0079b85ec60d7d3dd69c0120d5d06a90a7a9caf1ee8e1bf84a6f0a3`。

## iOS 主线同步：0.18.22 / 构建 227

同步 `953f335..1e047fa`：选站直达播放器、可用 HLS 画质与批量下载、番剧资料后台补全、主动恢复旧来源和番剧规则测试。保留 iOS 原生播放、插件设置、MP4/HLS 离线续播与旧下载路径恢复；数据库从 v16 增量升级到 v17。

源码 `6dbd8c6` 的 [候选构建 47759482338](https://github.com/HyperionHXH/triomi/actions/runs/47759482338) 通过：本地 32 项定向测试和静态分析通过；iOS 15.8.3 独立 USB 验收 App 461 项全通过、零失败和零诊断。21 张实屏截图中查看了切换 180p、MP4 从 4 秒续播及 HLS 从 12 秒续播三张。测试确认切换画质保留暂停状态和进度、源服务关闭后仍能离线续播、缺文件不回退到在线播放。未覆盖正式 App 或清除正式数据；夹具不代表各第三方站点和真实账号重新验收。

[独立 iOS Release](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.22-ios.227) 由同一源码的 [发布流程 47762505092](https://github.com/HyperionHXH/triomi/actions/runs/47762505092) 打包。四项公开附件已匿名回下载，大小及 SHA-256 与 GitHub 一致；正式未签名 IPA 为 14,596,507 字节，SHA-256 `519316cd385876497ca9ff2e2e05f628909f10fb6a4ab861e7e102a7eba8bde7`。仓库 Latest 仍为主线 `v0.18.22`。

## 0.19.3（构建 237，本地验收）

- Android 增加 ARM64、ARM 32 位和 x86_64 APK。应用内更新按设备选包，保留通用包和原覆盖升级规则。
- Windows 漫画运行时去掉未启用的 WebUI 和其他平台的原生库。新版直接加载包内运行时。首次成功启动 Mihon 运行时后，清理与旧版哈希一致的冗余副本。原生播放器继续使用 mpv。
- 应用更新页保留当前版本、检查更新、版本说明与下载。首次设置加入可跳过的 WebDAV 备份指引，下载和书架等页面删减重复说明。
- 空数据库和空设置库通过本地 ZIP 恢复三类收藏、书架进度、章节位置和漫画书签，重新打开后数据保留。小说网站收藏仍从原站账号读取，换机后重新登录。
- 本地验收包实测（十进制 MB）为 Android ARM64 45.0、ARM 32 位 40.6、x86_64 49.0、通用 125.5。四包的包名、版本、签名一致性及 128 项 Mihon API 校验通过。最终 x86_64 包在 API 35 保数据覆盖并启动，三项原生插件兼容检查及更新页和 WebDAV 引导验证通过。
- Windows ZIP 279.2 MB，MSI 261.9 MB，解包文件合计 424.9 MB。原生 mpv 与 WebView2 回归通过。随包 JVM 在隔离目录启动、验证并安装漫画插件，读取来源和筛选。另通过 MangaDex 筛选兼容测试。MSI 已校验文件摘要，本轮未安装 MSI。
- 更新、引导、备份和来源等定向回归 158 项通过，后续文案相关回归 31 项通过。改动范围静态分析无问题。0.19.3 产物为本地验收构建。
- 后续移除 Android 默认壁纸、32 位 Windows WebP 库和 Java 编译用链接库。Windows x64 漫画运行时解包大小由 237.3 MB 降至 232.2 MB。私有 JVM 启动、图像处理和筛选测试通过。上面的 MSI／ZIP 尺寸为本轮精简前的构建。
- 「恢复本地备份」移到首次设置的备份步骤。完整 ZIP 可恢复已导入的本地漫画、TXT/EPUB 和可打包的离线下载。外部漫画目录需要另行复制到新设备并重新选择目录。插件包需确认后启用，账号需重新登录。71 项定向回归通过，覆盖首次设置选取完整 ZIP 后恢复离线漫画页、收藏、阅读进度和主题，并确认保留原 ZIP。首设回归使用模拟文件选择器，WebDAV 使用本地测试服务。

## 0.19.2（构建 236）

- 下载管理会补齐仍有可读正文的旧小说下载记录，无需重新下载。删除章节或整部作品的下载时，同时清除对应的离线正文，保留目录与阅读历史。
- 一加 11 使用 0.19.1 复现了书架显示「已下载」而下载管理为空的问题。137 项定向回归、静态分析和 Windows 原生界面测试验证了修复。

## 0.19.1（构建 235）

- 小说阅读器支持左右滑动、卡片翻页、上下翻页和连续滚动。工具栏展开时正文仍可滑动；本地小说预读下一章，切换时保留正文直至新章就绪。
- 「小说 → 书架 → ＋」可选择文件，Android 与 Windows 也可递归导入文件夹中的 TXT、EPUB。长按本地书籍进入多选，可全选、批量移除；保留原文件和阅读历史。
- 78 项定向回归和静态分析通过。Android API 35 覆盖安装验证四种阅读模式、章尾回翻、系统目录选择、批量移除及重导续读，原文件哈希一致。Windows 原生集成验证手势、取消、滚动换章、递归导入、EPUB 插图及移除；目录选择结果由测试注入。AGY 分阶段审查及阻断复核通过。

## 0.19.0（构建 234，已发布）

- 下载与历史按追番、漫画、小说切换，各自搜索作品名并保留关键词。历史搜索覆盖更早的记录。
- 下载显示章节观看时间、漫画页码与小说阅读位置。已读章节与已读漫画书库标题淡化，操作按钮保留清晰显示。
- 已读状态和阅读进度随便携备份及 WebDAV 历史同步保留。旧记录继续显示已有位置。
- 同版包含下方已验收的 TXT、EPUB 本地小说及段间距设置。
- 修复较早设备的已读状态合并，保留较新的阅读位置；标为未读后的旧记录不会恢复已读状态。
- 322 项定向回归通过，改动范围静态分析无问题。覆盖旧版数据库升级、超过 50 条历史、中文及 `%_` 搜索、分类清理和备份／WebDAV 合并。
- Android API 35 与 Windows 原生界面均通过下载、历史三类切换、搜索词恢复、已读淡化和精确位置验收，保存 12 张截图。Windows 另通过 TXT／EPUB 离线阅读、切章及旧 PDF 隐藏验收。原生搜索验收使用测试输入连接，避免真实输入法和注入输入冲突。

[标签 CI](https://github.com/HyperionHXH/triomi/actions/runs/48979118536)与[正式发布流程](https://github.com/HyperionHXH/triomi/actions/runs/48980180552)均通过。[v0.19.0 发布附件](https://github.com/HyperionHXH/triomi/releases/tag/v0.19.0)已回下载核验：五个附件的大小和 SHA-256 与 GitHub 一致，四个载荷与发布校验表一致。APK 生产证书、v2 签名及 128 项 Mihon ABI 通过；Windows ZIP 内 466 个文件与更新清单一致，MSI 核验文件哈希，未执行安装。

## 本地小说与阅读排版（随 0.19.0 发布）

- 「小说 → 书架 → ＋」可多选 TXT、EPUB；导入后在「本地」阅读。Android 使用系统选档，Windows 支持选档和书架内拖放。按文件内容去重，保留原始文件；书籍文件缺失时可重选原件续读。
- TXT 支持自动识别 UTF-8、UTF-16、GB18030，打开章节只读对应字节区间。EPUB 支持可重排正文、目录、插图、粗体和斜体。导入上限：TXT 32 MiB；EPUB 256 MiB。
- 「文字样式」新增独立段间距，和现有字号、行高、页边距一同记忆。完整便携备份包含本地书籍文件；仅配置备份及 WebDAV 不上传原文件。
- PDF 仅存在于上一轮本地试用包，已移除导入、阅读器与渲染库。不删除原文件或已导入的试用数据，旧试用 PDF 不再出现在书架和历史中。
- 三架构 Android 试用 APK 从 146.8 MB 降至 125.2 MB，减少 21.6 MB；APK 与 Windows Release 均不含 PDFium。Android API 35 覆盖安装保留 TXT 续读与 EPUB 插图，并验证 PDF 不可选。Windows 原生集成通过 TXT/EPUB 阅读，定向回归 98 项、静态分析和 Android Mihon ABI 检查均通过。

## 0.18.28（构建 233）

- 漫画「浏览 → 本地来源」可扫描本地目录，自动识别封面，读取图片目录与 ZIP/CBZ，继续上次进度。
- 播放器弹幕密度改为贴合进度条的曲线。安装规则支持 Kazumi API 10 的现有格式；格式兼容不代表单站可播放。
- 番剧规则目录独立更新，不随客户端版本捆绑。本版不包含本地小说导入。

## 本地漫画文件夹来源（集成验收完成）

- 新增内置「本地来源」（`local-manga`），接入「漫画 → 浏览」列表顶部，并保留原「本地漫画库」手动复制导入与备份逻辑。
- 目录解析：优先读取本地漫画专属配置 `localManga.rootPath` 并直接作为作品根目录（不追加 `downloads/local`）；未设置时回退全局 `downloads.storageRootPath -> downloads/local`，仍未设置时 Android 默认使用应用专属外部存储 `Android/data/<包名>/files/downloads/local`（免额外权限，USB/非 root `adb` 验收已证明可放入；Android 11+ 普通文件管理器访问 `Android/data` 受限，系统任意目录仍使用现有「本地漫画库」SAF 导入；外部存储不可用时回退应用文档目录），桌面端默认使用应用文档目录 `downloads/local`。Windows 端来源页通过既有文件夹选择器写入/删除专属键 `localManga.rootPath`，完全不改动全局 `downloads.storageRootPath`；配置写入或恢复失败时界面给出提示并支持重试。每个直接子目录为一部作品；优先识别 `cover.{jpg,jpeg,png,webp,gif,avif}`，缺失时回退至首话首图，支持可选 `ComicInfo.xml` 与只读 `details.json`；子目录内每个图片目录或 `.zip`/`.cbz` 文件为一话，压缩包忽略目录与 `__MACOSX`/`._*` 仅读图片页，作品/章节/页均按自然序排序；下拉或菜单刷新即时重扫。
- 根目录创建/访问/类型失败、读取失败，以及达到条目数（20000）/单话页数（5000）/章节嵌套层级（4 层）上限时均抛出明确的 `SourceException`（不在来源页伪装成空目录，也不静默截断章节页数）；拒绝符号链接循环、目录穿越、加密/损坏/超大/高压缩比/CRC 失配压缩包，使用 `archive` 流式有界单页读取；`MediaCover` 仅对本地来源放行 `file://` 与 `triomi-local-zip://`。复用现有阅读器、进度、书签、书架与更新检测，本地来源隐藏网络下载并跳过自动下载。
- Windows 原生集成 `integration_test/local_manga_source_live_test.dart` 通过。Android 隔离试用包在 API 35 复验外部目录创建、放入作品后刷新浏览、自动封面、详情与 CBZ 阅读 `1/2 → 2/2`；保留原安装和应用数据。
- 便携备份不迁移设备专属 `localManga.rootPath`，导入保留目标设备配置。发布前定向回归 189 项通过，改动范围静态分析无问题。

## 播放进度条与规则兼容验收

- 弹幕密度使用贴合进度条的半透明曲线，开启或关闭弹幕时进度条位置一致。Android API 35 已在 Morevna 实播中验证横竖屏和拖动，Windows 原生播放器已通过本地 XML 密度测试。
- 客户端可安装和解析 Kazumi API 10 的现有规则。实网探测中，`bnl` 返回《葬送的芙莉莲》28 集。`xzh` 分集请求在客户端超时，回放本站实际响应可解析 56 个分集入口。两个来源的起播均待验证。`mutefun` 要求人工验证，`LMM` 的三个样本关键词无结果。其他已记录的失败包括证书校验和请求超时。
- Morevna 官方开放动画频道已加入 Triomi 规则仓库。Android 从在线目录安装后搜索 `Pepper`，首次分集请求遇到 TLS 握手中断，重试后《Pepper & Carrot》第 4 集起播并成功拖动。[规则同步](https://github.com/HyperionHXH/triomi-anime-rules/actions/runs/48535201545)
- 叽哔与海星自建规则已在 Android API 35 和 Windows 原生播放器实播并观察到播放时钟推进。叽哔实播画面包含来源方的 `40864.com` 博彩类赞助文案，属于视频画面内容，Triomi 无法从播放器控件移除；来源只在用户添加后可用，不作为无广告来源推荐。海星实播期间曾出现分片请求失败，线路稳定性仍取决于站点。

## 0.18.27：弹幕面板与番剧规则（构建 232，已发布）

- 播放器显示弹幕屏蔽类型及常用滑杆。关键词屏蔽、校准、匹配和本地 XML 集中在更多菜单。
- 「番剧规则与来源 → 添加插件来源」优先显示 [Triomi 番剧规则](https://github.com/HyperionHXH/triomi-anime-rules)。已有自定义仓库配置可在「管理仓库」添加 Triomi。已安装规则继续从原仓库更新。归档单独浏览，导入后默认停用。API 10 规则在本版仅展示。

规则同步任务已通过。目录含 13 条现役规则和 77 条归档。Android API 35 覆盖安装后实测目录、归档、Blender 来源安装与《HERO》播放。Windows 原生播放器用本地视频验证弹幕面板和菜单。定向回归 68 项通过，改动范围静态分析无问题。

标签构建与正式发布流程均通过。Android APK、Windows MSI、ZIP 和更新清单已回下载，SHA-256 均与发布清单一致。Android 版本为 0.18.27（232），签名证书与 0.18.26 一致，128 项 Mihon ABI 检查通过。Windows ZIP 内 466 个文件与更新清单一致。[标签构建](https://github.com/HyperionHXH/triomi/actions/runs/48491578264) · [正式发布流程](https://github.com/HyperionHXH/triomi/actions/runs/48493133982) · [正式附件](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.27)

## 0.18.26：小说界面、下载与可靠性（构建 231，已发布并完成公开核验）

0.18.24、0.18.25 为未发布候选。0.18.26 保留章节归属校验，并修正播放器换源及旧目录、备份场景的回归用例。

- 发现页使用紧凑站点与频道栏，书卡保留简介和可搜索标签；宽窗分两列，窄窗和大字保持单列。
- 书架保留「全部 / 已下载」；站点状态折叠，详情突出继续阅读，卷、章和下载操作分开。
- 阅读器直接打开目录、文字样式；同一行显示章节切换和进度，保留翻页、主题、字体与阅读位置。
- 小说下载在内置来源逐章间隔；收到来源限流后，同来源任务等待 `Retry-After` 或至少 30 秒，其他来源继续下载。账号、权限和锁定失败不作为限流重试。

验收：199 项定向回归通过，含旧版 8 项标签 CI 失败用例和模拟 429；静态分析零问题。Windows 原生集成验证发现双列、书架、目录与切章；Android API 35 覆盖安装后从本地夹具下载一卷 6 章，停止夹具服务后仍可打开第 2 章。夹具不代表真实站点账号已复验。

[标签 CI](https://github.com/HyperionHXH/triomi/actions/runs/48305438714)和[正式发布流程](https://github.com/HyperionHXH/triomi/actions/runs/48307512568)均通过。[Android 与 Windows 正式附件](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.26)共 5 个，已回下载核对大小与 SHA-256。APK 版本、生产证书及 128 项 Mihon ABI 通过；Windows ZIP 的 466 个文件与更新清单一致。MSI 仅校验文件，未执行安装。

### 同版可靠性修复

- **漫画 → 更新 → 更新策略**：新增可选的智能后台检查，默认关闭。启用后跳过还有未读章节的作品，近期有更新的作品维持 12 小时检查间隔，冷门作品延长至 72 小时。可查看跳过原因；手动检查不受智能策略影响。
- **复制诊断**：播放、下载、搜索失败时可手动复制故障类别、可公开的来源显示名、HTTP 状态和重试建议。不复制原始错误、链接或凭据。
- **来源配置**：新手设置、工作区和搜索空状态可进入对应内容的来源设置；从搜索返回时保留关键词，不自动安装或启用来源。
- **可靠性**：修复备份恢复和启动排程、章节及离线视频归属、下载重复入队和漫画自动补单、插件图片释放、字体导入及覆盖、JS 详情刷新、搜索并发取消和安全存储故障提示。

可靠性验收另覆盖 173 项功能回归、137 项边界回归和 26 项播放器回归。Android 实测竖屏复制诊断和重试恢复播放；移除未使用的 libmpv 后，验收 APK 约 118 MiB，Windows 解码库不变。

## 0.18.23：移动端双击跳转（构建 228，已发布并完成公开核验）

「我的 → 通用设置 → 播放偏好」可开启「双击两侧跳转 15 秒」。默认关闭；开启后，视频左侧 25% 后退、中间 50% 播放或暂停、右侧 25% 快进。跳转显示在音量提示条位置，并在触发侧短暂显示双箭头。桌面继续用方向键。

56 项定向测试通过，最终静态分析无问题。Android API 35 模拟器实测默认两侧双击播放／暂停，开启后竖屏及全屏横屏均在暂停状态验证 `1:40 → 1:25 → 1:40`。Windows 变体验证设置不显示、双击和方向键行为不变；iOS 通过 Flutter 平台变体测试，未跑真机。

[标签 CI](https://github.com/HyperionHXH/triomi/actions/runs/48067421474)和[正式发布流程](https://github.com/HyperionHXH/triomi/actions/runs/48069391075)均通过。[正式发布附件](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.23)已回下载并核对 SHA-256；Android APK 版本、生产签名和 128 项 Mihon ABI 通过，Windows ZIP 的 466 个文件与更新清单一致。MSI 已校验文件，未实际安装。

## 0.18.22：静默补全与直接进入播放器（构建 227，已发布并完成公开核验）

番剧详情保留首屏封面，后台补全资料，失败时下拉重试。选中站点作品立即进入播放器，剧集失败可在播放器内重试或换源，返回取消请求。漫画和小说详情保留已有章节，浏览刷新不清空已显示作品或叠加进度指示。

198 项定向回归及静态分析通过。Android API 35 原模拟器覆盖安装验收包并核对字节，实测《学生会也有洞！》从详情进入 7sefun 播放器、显示选集并恢复第 2 集。Windows 原生集成用本地 HLS 样本验证选源直达、画质切换及停用来源后的离线解码。

[标签 CI](https://github.com/HyperionHXH/triomi/actions/runs/47658399776)与[正式发布流程](https://github.com/HyperionHXH/triomi/actions/runs/47659606638)均通过。[发布附件](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.22)已回下载：五个附件的大小和 SHA-256 与 GitHub 一致，四个载荷与 `SHA256SUMS.txt` 一致。APK 版本、生产证书、v2 签名和 128 项 Mihon ABI 均通过。Windows ZIP 的 466 个文件与更新清单一致；MSI 已校验文件，未实际安装。

## 0.18.21：旧播放来源提示与工作区修复（构建 226，已发布并完成公开核验）

删除或停用曾用的番剧来源后，Bangumi 资料页不再自动显示恢复卡片；需要时用「更多 → 找回原播放来源」。观看历史、离线文件和当前可播放站点不变。番剧选源的站点重试不再保留过期结果，重复作品只显示一次；小说发现等来源刷新完成后再加载；漫画浏览中点停用来源打开操作菜单，不再跳到无法加载的目录。

84 项定向回归通过，静态分析无问题。Android API 35 原模拟器覆盖安装验收包并比对安装字节；复验《福音战士新剧场版：序》在 AGE 停用时概览不再报缺源，主动恢复仍能找到 AGE，「开始观看」可打开正常选源。Windows 原生集成用本地 HLS 样本验证选站直达、720p/1080p 切换、下载 184p 与停用来源后的离线解码。

[标签 CI](https://github.com/HyperionHXH/triomi/actions/runs/47651249249)与[正式发布流程](https://github.com/HyperionHXH/triomi/actions/runs/47652288587)均通过。[正式发布](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.21)的五个附件已回下载，大小与 SHA-256 和 GitHub 一致，四个载荷与 `SHA256SUMS.txt` 一致。Android APK 版本、生产证书、v2 签名与 128 项 Mihon ABI 通过；Windows ZIP 的 466 个文件与更新清单一致，MSI 仅校验文件，未执行安装。

## 0.18.20：选站后直接播放（构建 225，已发布并完成公开核验）

「开始观看」按作品名称检索播放来源，首个有结果的站点自动展开。不再显示全局搜索框和「最近使用」条目；单站别名、重试与人工验证保留在站点菜单。点击作品后直接进入播放器，继续本站上次观看的剧集或播放首个可用剧集。线路、选集和下载均在播放器内；返回仍是原作品资料页。

151 项定向回归及静态分析通过。Android API 35 原模拟器覆盖安装隔离验收包并核对已安装字节；实网选择 7sefun 的《学生会也有洞！》后直接续播，播放器内切集并打开当前线路的下载选择，返回原 Bangumi 资料页。Windows 原生集成使用本地重放的公开 HLS 样本验证选站直达、720p/1080p 切换、播放器内指定剧集及 184p 下载、停用来源后离线解码。

[标签 CI](https://github.com/HyperionHXH/triomi/actions/runs/47645236134)与[正式发布流程](https://github.com/HyperionHXH/triomi/actions/runs/47646145790)均通过。[正式发布](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.20)的五个附件已回下载，大小与 SHA-256 和 GitHub 一致；四个载荷也和 `SHA256SUMS.txt` 一致。APK 生产证书、v2 签名及 128 项 Mihon ABI 通过；Windows ZIP 的 466 个文件与更新清单一致，MSI 已核对文件，未执行安装。

## 0.18.19：番剧资料与播放来源分离（构建 224，已发布并完成公开核验）

Bangumi 作品页只展示资料及收藏。点「开始观看」选择站点作品，进入本站目录后再选播放列表、剧集或下载。最近使用不自动绑定作品页；停用、删除或更新规则后，不再从作品页使用旧目录。收藏、历史及下载保留；已完成的下载不依赖站点即可播放。

更换来源时各站独立显示搜索结果或失败原因，可单站重试，不必等全部站返回。番剧规则与来源中的「测试规则」依次检查关键词搜索、剧集目录和线路解析；解析成功不等于视频可播放。

AGE 实测发现 HTTPS 搜索页返回同站 HTTP 作品链接，会使整站解析失败。现在仅将同站、默认端口的目录链接升级至 HTTPS，仍拒绝跨站 HTTP 和降级重定向。

136 项追番、历史和下载回归通过；最后一次协议修复后的 44 项定向回归通过，静态分析无问题（两批有重叠）。Android API 35 隔离包实测 Bangumi 资料、跨站候选、AGE 三条播放列表、选集下载入口以及返回后不自动绑定；手动导入规则，从聚合结果选集并解码公开 MP4。AGE 另一作品目录仍出现 TLS 握手中断，未计作站点全量通过。Windows 原生集成从站点目录进入播放器，解码 720p/1080p，验证停用来源后离线下载仍可播放（本地重放的公开 HLS 样本）。

`v0.18.18` 标签 CI 发现站点作品收藏与缺失播放站恢复入口回归，未发布。`v0.18.19` 保留本站作品的收藏入口，Bangumi 资料页可恢复缺失的最近播放站；恢复入口不会载入旧剧集，也不会改变当前资料页的作品身份。

构建 224：99 项定向回归与静态分析通过。Android 隔离包覆盖安装并校验字节；站点作品可收藏、取消收藏并播放公开 MP4；停用 AGE 后 Bangumi 资料页显示恢复入口，重新启用后入口消失，未打开站点或旧目录。Windows 原生视频集成复验通过。

[标签 CI](https://github.com/HyperionHXH/triomi/actions/runs/47633552696)与[正式发布流程](https://github.com/HyperionHXH/triomi/actions/runs/47634430543)均通过。[正式发布](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.19)的五个附件已回下载并核对大小，四个载荷的 SHA-256 与 `SHA256SUMS.txt` 一致。APK 生产证书、v2 签名及 128 项 Mihon ABI 检查通过；Windows ZIP 的 466 个文件与更新清单一致，MSI 已核对校验和，未执行安装。

## 0.18.17：Bangumi 搜索和资料提速（构建 222，已发布并完成公开核验）

「公共网络加速」开启时，作品概览优先读取 Next，完整字段后台补齐。普通关键词优先请求官方 Next，后续查询优先近期成功的兼容线路。约 800 毫秒未得到有效结果时启动一条备用；慢请求取消，同一次搜索的后续分页固定使用首个有效响应的接口。年份、季度、首播日期排序及不兼容的评分筛选继续使用 v0。已有代理配置优先，不向第三方发送账号或镜像签名。

96 项定向回归全部通过，静态分析无问题。Android API 35 隔离验收包和 Windows 原生集成都从真实搜索打开《龙猫》并显示简介。最终样本搜索到结果分别约 2.94 秒、7.84 秒；独立的官方 Next ECH 直连 POST 分别约 0.70 秒、0.73 秒。两类计时不是同一路径，也不是性能承诺。官方 v0 直连在 Windows 样本成功、在 Android 测试网络仍有超时；不把它计为双端通过，依赖 v0 的筛选仍可能变慢。

[标签 CI](https://github.com/HyperionHXH/triomi/actions/runs/47612741093) 和[发布流程](https://github.com/HyperionHXH/triomi/actions/runs/47613674464) 均通过。[正式发布](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.17) 的五个文件已回下载核对大小和 SHA-256，四个载荷与 `SHA256SUMS.txt` 一致。APK 的构建号、生产证书、v2 签名和 Mihon ABI 128 项通过；Windows ZIP 的 466 个文件与更新清单逐项一致，MSI 已校验字节，未执行安装。

## 0.18.16：真实画质入口与 Bangumi 资料回退（构建 221，已发布并完成公开核验）

播放器顶栏仅在来源提供至少两档可独立播放的 HLS 分辨率时显示「画质」。在同一个选集页选择待下载的剧集和它们共有的画质；没有可选档时用来源默认。来源名称可直接点按切换，与「选择剧集下载」同一行。下载管理只在条目详情显示本地占用，离线 HLS 包含清单和分片。

本机直连及经代理访问 Bangumi v0 的作品详情和关键词搜索均观测到超时；`api.bgmapi.com` 首页还返回数据库连接错误。资料可回退至 Kazumi 使用的匿名缓存；普通关键词及兼容筛选可回退至 Bangumi Next。已实测 Next 返回真实动画结果；日期筛选、日期排序和 Next 不接受的评分边界仍走 v0，不偷偷删除筛选或换排序。分集 JSON 上游仍有故障，本轮不计为恢复。

KazumiRules 官方目录目前有 10 条现役、77 条已归档（73 条兼容、4 条保留具体失败记录）。启用了官方和旧镜像的用户默认进入官方目录，可自行切到归档；历史用户安装记录、镜像及随包规则快照不删除。

194 项定向回归通过，定向静态分析无问题。Windows 原生集成实测：720p／1080p 切换保留暂停和播放位置，可恢复自动；关闭来源后离线 184p 实际解码。Windows Release 构建通过。

Android API 35 保数据覆盖安装，安装字节与验收 APK 一致。使用本机提供的公开样片验证顶栏画质、同页选集、单档及混选不显示虚构档位；选择 720p 后确认实际请求了该档清单和分片，进度可继续。下载条目显示 720p，只在详情显示本地占用；离线实际解码为 720p。模拟器的 HTTP 代理截断了回环下载，停用代理后同任务完成，随后恢复原代理。应用内实测 Bangumi 搜索返回《小林家的龙女仆》；资料首次刷新遇到 TLS 握手中断，重试后不再出现资料错误。既有站点播放目录不算 Bangumi 分集 JSON 恢复。

`0.18.15` [标签 CI](https://github.com/HyperionHXH/triomi/actions/runs/47599123099) 因详情回归仍断言旧「播放来源」标题而未发包。新版本测试实际打开来源面板；应用功能与本轮双端验收版本相同。

[标签 CI](https://github.com/HyperionHXH/triomi/actions/runs/47602955928) 和[发布流程](https://github.com/HyperionHXH/triomi/actions/runs/47603670933) 均通过。[正式发布](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.16) 的五个文件已回下载核对 GitHub 大小和 SHA-256，四个载荷与 `SHA256SUMS.txt` 一致。APK 核对构建 221、生产证书、v2 签名及 Mihon ABI 128 项；Windows ZIP 的 466 个文件与更新清单逐项一致；MSI 核对字节，未执行安装。

## 0.18.14：番剧画质与下载列表（构建 219，已发布并完成公开核验）

多画质 HLS 播放可切换分辨率或恢复自动；单画质保留原视频。下载按批选择目标画质，初始 1080p，之后记住上次选择。没有同档时选最接近且不超过目标的档位，没有更低档时取最低档。下载管理显示已知的实际画质，不把目标画质当作结果；展开后只显示各集进度。

可在番剧规则管理手动导入 [Mux Open Movie](../integration_test/fixtures/mux_open_movie_rule.json)，通过播放来源搜索 `Big Buck Bunny` 验证多画质与单画质。样片版权 © 2008 Blender Foundation，采用 [CC BY 3.0](https://peach.blender.org/about/)；规则不随应用预装。

Android API 35 保数据安装后，通过聚合搜索打开公开样片，实测 1080p 解码及 720p 切换，不丢失暂停和时间位置。一次选择 720p 下载两集：多档样片离线解码为 720p，单档样片保留实际 480p；再次确认下载时仍预选 720p。已核对展开卡片不再同时显示作品进度条，两个离线文件的画质标签与实际解码一致。

170 项定向回归通过，静态分析无问题。Windows 原生集成实测选择 720p／1080p、恢复自动、240p 目标回退至样片实际 184p，并在停用来源后通过下载页播放 184p。最终闭环以本机回放公开 CDN 原始首段完成；另有公开 CDN 直连换档与整集下载观察，不把缓存回放当网络可达性验收。Windows 长路径离线 HLS、播放错误与重开回归通过。

`0.18.13` 标签未发包：CI 发现两份旧库测试夹具与当时的数据库结构不符。`0.18.14` 修正 v12/v13 夹具，生产迁移和画质行为不变。

[标签 CI](https://github.com/HyperionHXH/triomi/actions/runs/47546724949) 和[发布流程](https://github.com/HyperionHXH/triomi/actions/runs/47547857761) 均通过。[正式发布](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.14) 的全部五个文件已回下载核验大小和 SHA-256，四个载荷与 `SHA256SUMS.txt` 一致。APK 核对构建 219、生产证书、v2 签名和 Mihon ABI 128 项；Windows ZIP 的 466 个文件与更新清单逐项一致，MSI 已校验字节、未执行安装。


## iOS 0.18.12 / 217 修订 1：离线视频

从下载页播放只读取已下载的视频，不再回退在线播放。iOS 可播放已下载的 HLS 清单与分片，并在应用容器路径变化后查找仍在当前 Documents 下载目录中的文件。文件确实缺失时提示重新下载。主线版本和构建号仍为 `0.18.12+217`；独立修订不修改主线版本。

本地 95 项定向回归通过、1 项跳过；修正验收夹具后，21 项搜索与本地 HLS 回归、13 项夹具 HTTP 测试通过，FFmpeg 完整解码 HLS 样本。第一轮真机 HLS 样本不可解码，随后从同一 MP4 重新封装有效分片；截图回执超时也已修正。

[候选构建 47542646951](https://github.com/HyperionHXH/triomi/actions/runs/47542646951) 对应 `45595669668d8929a62cfc2e5eb5a445aff35333`。iPhone 6s Plus（iOS 15.8.3）USB 验收 461 项通过，零失败、零诊断。关闭测试视频服务后从下载页续播 MP4 和 HLS，HLS 从第二个分片继续；缺文件时明确报错，不回退在线。20 张场景图均可解码，实读了两张播放图和两张搜索图；结束帧没有拍到 PASS，以同轮设备报告为准。没有关闭手机的 Wi‑Fi，也未核验真实第三方视频站。验收 App 已卸载，手机上的修订 0 及其数据容器未动。

同一提交经[发布流水线 47544653616](https://github.com/HyperionHXH/triomi/actions/runs/47544653616) 发布 [v0.18.12-ios.217-r1](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.12-ios.217-r1)。公开 IPA、更新清单、校验和及元数据已回下载核验；正式 IPA 14,540,359 字节，SHA-256 `06ef60a3390aa20d4b4aad5c1d5ee4f5474ba50f714fb791187ca3dfdc089a90`。仓库 Latest 与修订 0 的 IPA 保持不变。

## iOS 主线同步：0.18.12 / 构建 217

同步 `44dab34..953f335`：下载完成的动画显示播放按钮，漫画和小说仍显示阅读按钮；「上下翻页」与「条漫滚动」只通过上下滑动移动正文，中间轻点仍可切换工具栏。

iOS「漫画设置 → 插件库 → 已安装 → 插件详情」直接打开当前插件支持的设置。拷贝保留官方 API 线路和网站设置；JM 与绅士漫画可选择已知官方镜像，JM 的 APP API 也可自动或手动选线。选择保存在本机，不改写书架、历史和已下载内容。没有设置的规则不显示设置按钮；iOS 不执行 APK，也不会自动取得 Android 插件独有的功能。

165 项定向 Flutter 回归通过。[候选构建 47531618187](https://github.com/HyperionHXH/triomi/actions/runs/47531618187) 静态分析、32 项 USB 工具测试和 11 项打包测试通过；iPhone 6s Plus（iOS 15.8.3）USB 独立验收 459 项通过、零失败、零诊断，包括拷贝设置入口、JM 选线和绅士漫画切线。18 张场景截图中两张番剧搜索图为重复黑帧，结束帧未显示 PASS，不计为视觉通过；真实第三方站点和本人账号不在本次验收范围。独立验收 App 已卸载，手机正式版仍为 0.18.3 / 208。

从同一源码 `91dfb6ecaa37d506daac1df62367093d994237dd` 通过[发布流水线 47533783542](https://github.com/HyperionHXH/triomi/actions/runs/47533783542) 发布 [v0.18.12-ios.217](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.12-ios.217)。IPA、更新清单、校验和及元数据均已匿名回下载核验；正式 IPA 为 14,533,711 字节，SHA-256 `5a9278e32793f1ea6f39ac4625752b7640d8c669704fd160286730a4bee399ec`。仓库 Latest 保持 `v0.18.12`。

## iOS 主线同步：0.18.11 / 构建 216

同步 `fc16c00..44dab34`：自动条漫、漫画目录定位、小说按书名或作者跨源搜索、从历史直达已缓存目录中的分集与章节、批量重试失败和等待重试的下载。播放器增加弹幕密度和本集匹配入口；iOS 保留原生播放、系统安全区、画中画、下载前后台边界和 IPA 交接。Windows 键鼠与窗口操作仅在对应平台启用。

Mac 静态分析无问题，287 项定向回归通过。USB iPhone（iOS 15.8.3）独立验收 456 项通过、零失败，覆盖历史章节定位和回退、原生播放与本集弹幕匹配、阅读手势及 IPA 身份校验。正式 IPA 在本地完成编译与包内身份核验，未覆盖手机上的正式 Triomi。

已从 `47ad9e95fd` 独立发布 [v0.18.11-ios.216](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.11-ios.216)。[GitHub Actions 47099224534](https://github.com/HyperionHXH/triomi/actions/runs/47099224534) 的编译和发布均通过。四项公开资产已重新下载核验；IPA 为 14,535,725 字节，SHA-256 `ef1ad0f34350471c9064de248a2b51a2211da24bb811c8e52d29aae17417ae5a`，与包内身份、版本、更新清单和校验和一致。70 个既有发布的资产未变。独立验收 App 已移除，手机上的正式版仍为 0.18.3 / 208。

## iOS 主线同步：0.18.7 / 构建 212

同步 `542914f..fc16c00`：按日期查看新漫画章节、按来源重试，精简播放器入口，统一在线弹幕匹配并支持从 iOS「文件」选择本集 XML。保留 AVPlayer、自动与手动画中画、后台音频和 IPA 交接。iOS 插件可检查同源的兼容 JS/API 规则更新，经确认后保留来源身份与启用状态，不执行 APK。

Mac 静态分析通过，定向 Flutter 回归 344 项通过、1 项按平台跳过，巡检工具 16 项通过。USB iPhone（iOS 15.8.3）独立应用 452 项通过、零失败，覆盖原生实播、连播与弹幕设置、漫画更新、插件更新确认及 IPA 身份核验。XML 文件读取边界在 Mac 上执行了生产 Swift 逻辑；本地模拟器因缺少 Swift WebKit 运行库未能启动 XCTest，不计为通过。未覆盖手机上的正式 Triomi。

已从 `772a21c3d4` 独立发布 [v0.18.7-ios.212](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.7-ios.212)。[GitHub Actions 46579233997](https://github.com/HyperionHXH/triomi/actions/runs/46579233997) 的编译和发布均通过。四项公开资产已重新下载核验，IPA 为 14,508,178 字节，SHA-256 `631210bacc4abdaa736d2d25a949f539ea4901500c6eb49b4fdb74b3e44e4b88`；包内身份、版本、更新清单和校验和一致，66 个既有发布的资产未变。独立验收 App 已移除，手机正式版仍为 0.18.3 / 208。

## iOS 主线同步：0.18.3 / 构建 208

合入主线 `b6b6df9..542914f`：统一 WebDAV 连接、收藏与历史同步和应用备份页面；补完路线独立同步；精简番剧概览、封面外观和应用更新。保留 iOS 原生播放、GitHub 限流回退、修订号比较和 IPA 核验后外部交接。

纳入已启用且未修改的四种官方 E-Hentai 旧规则自动迁移，仅按确切指纹原位升级到 1.2.0，保留来源身份及用户数据；不重装已移除项，不触碰停用、自定义规则。此变更不等同于排除任何特定网络的实网故障。

Mac 静态分析通过，Flutter 全量回归 2606 通过、27 项按平台跳过，iOS 巡检工具 43 项通过。前两轮触发漫画切章和缩放测试夹具在异步读盘完成前就断言；改为等待实际首屏就绪，保留原交互、页码和进度断言，未改生产手势逻辑。

解锁后复用构建 208 的独立验收包，在 USB iPhone（iOS 15.8.3）完成 441 项巡检，零失败。包含 WebDAV 同步与备份目标隔离、路线 WebDAV 条件写入、旧 E-Hentai 规则迁移、AVPlayer 实播和 IPA 原生身份校验。使用受控测试数据与独立应用身份，未覆盖手机上的正式 Triomi。

已从 `24dc2798f9` 独立发布 [v0.18.3-ios.208](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.3-ios.208)；[GitHub Actions 44529851195](https://github.com/HyperionHXH/triomi/actions/runs/44529851195) 的编译与发布均通过。四项公开资产已重新下载核验，IPA 14,358,472 字节，SHA-256 `1806b91e857e03a12daca6c09cdac8e0c91f1a4e078f01d5d11a5ed9868d47b5`，包内身份、版本、更新清单和校验和一致；62 个既有发布的资产未改动。独立验收 App 已移除，手机上的正式版仍为 0.18.1 / 206。

## iOS 主线同步：0.18.1 / 构建 206

同步 `9132fd7..b6b6df9`：漫画半页与全局布局、章节预读、小说详情和书架、跨媒体补完路线、Bangumi／聚合搜索分离及滚动分页、弹幕匹配。漫画详情标签按主线改为全源关键词；站内筛选仍由对应来源处理。保留 iOS AVPlayer、画中画、章节图片头与评论、更新限流回退和 IPA 外部交接。独立工作树不覆盖已有未提交内容。

发布前 Mac 静态分析无问题，Flutter 全量回归 2599 通过、27 项平台跳过；iOS 巡检工具测试 43 项通过。USB iPhone（iOS 15.8.3）以独立验收应用运行 436 项场景，0 失败，涵盖原生 AVPlayer 实际解码与弹幕、漫画四种方向的手势和夜间设置重开、补完路线创建、番剧两类搜索、图片失败重试和 IPA 暂存身份拒绝。来源与媒体样本使用受控夹具，不外推各站实网可达性；原应用及数据未覆盖。

独立 iOS 发布 [v0.18.1-ios.206](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.1-ios.206) 由 [GitHub Actions 44278592235](https://github.com/HyperionHXH/triomi/actions/runs/44278592235) 从 `61c40c908662c031360726741cd9d9729cf01d31` 编译发布。四项公开资产已重新下载核验：IPA 14,372,878 字节，SHA-256 `7f85fd1c3f3555c5f03ad26931282729d3d413052a9d141ccdb60598d5d609b3`，与更新清单、校验和、包内身份及版本一致。59 个既有发布的资产未改动。已卸载独立验收 App，手机原有 Triomi 仍为 0.16.1 / 构建 203。

## iOS 更新检查限流修复（0.16.1 / 构建203 / 修订1）

用户反馈 iOS 18.7 自动续签设备显示 GitHub 匿名发布 API 限流（HTTP 403）。截图对应发布列表查询，并非签名、IPA 下载或安装阶段；没有该设备的响应头，不能确定具体是主限流还是次级限流。开发机当次匿名 API 返回 200，未刻意耗尽公共配额。手动与启动检查在 iOS 收到限流信号后改读同一官方仓库的 Atom 发布订阅；普通 403 不走回退。订阅仅覆盖近期发布，不把缺少结果当作已是最新。

备用路径通过官方 HTTPS 读取发布元数据、校验和及清单，交叉核对版本、构建、修订、包名和 SHA-256；仍按原流程核验下载长度、完整 IPA 和包内身份后再交接。无 GitHub 登录或令牌。旧版若卡在 403，手动从独立修订发布下载 IPA，用原签名工具覆盖一次，不要先卸载。签名工具若改写应用身份，覆盖和数据保留取决于是否使用原身份。

Mac 定向更新回归 92 项通过、16 项平台条件跳过，覆盖 403/429、普通 403、备用结果的页面提示、元数据拒绝与现有 IPA 下载交接。iOS 18.7 自动续签工具不在本轮 USB 环境内，不声称验证了该工具的安装行为。

正常 `main.dart` 设备 Release 本地编译、打包与身份校验通过（`0.16.1/203/r1`，iOS 15+）；定向 analyze 无问题。

USB iPhone（iOS 15.8.3）允许独立测试 App 联网后，真实匿名 API 也返回限流 403。仅注入 API 403 的确定性测试在真机通过正常 TLS 读取真实官方 Atom、元数据及校验清单，4.738 秒返回已校验的公开 iOS203 候选；检查未下载 IPA，本轮未覆盖手机原有 Triomi。

## 当前请求：主线 9132fd7 同步 iOS（0.16.1 / 构建203，已发布并公开核验）

同步主线漫画缩放、全局夜间模式与双指优先仲裁，保留iOS原生视频/Keychain/安全暂存。更新问题以USB手机实测为准：旧正式0.15.5/199r1的API版本列表200（匿名余量57/56），但github.com清单请求20秒接收超时或12秒连接超时；系统代理返回DIRECT。旧更新器仅Windows接入系统代理，且检查时串行抓所有历史iOS清单，旧资产失败即可阻断当前检查，错误统一显示“GitHub可能限流”无法区分真正原因。新客户端接入显式应用HTTP代理/系统代理、只核验最新可更新候选、显示受限/超时的具体阶段，同时保留官方host、SHA256和Bundle/版本检查。

本轮新增IPA“用其他应用打开”及分享/保存文件备选，原生交接期间保留已核验文件，仍由TrollStore/原签名工具确认安装；不绕过签名或Touch ID。所有编译、更新实际下载/交接、漫画手势真机验收完成前不提交/推送/发布。既有docs/IOS_ADAPTATION.md用户未提交修改保留，不清手机数据。

本地进度：Mac analyze零问题；定向首轮229通过/19平台跳过/1个新增UI夹具失败，修复合法iOS标签及重进后文件身份断言后，该UI文件37项通过；正常main.dart Release/IPA校验通过（0.16.1/203/修订0/iOS15，SHA256 `6d6d8b81c02a35e4e9ba58efa80bcfc091c2d5e66775fe089498b6d09db57795`）。USB独立身份实跑缩放/双指优先/夜间Hive重开和原生更新身份拒绝场景均成功，报告runId `b97d45ddeb8e4aaa84d0ebb7e89c4d4e`，证据在`build/sync-next/`。

首次实际生产Bundle验收被Enable UI Automation的Touch ID挡住，用户暂不方便授权时已停止并恢复正式App；用户随后确认可继续，授权生效后XCTest已真正操作更新页面：系统路线本轮5.578秒、显式HTTP代理3.117秒均发现公开iOS200，完整下载14,260,972字节IPA，SHA256 `18afa12cf01a80557b36cb1d2bfcc08ae49783c42567d64ca470a6458a96c052`与官方清单一致。OpenIn列表实际包含TrollStore，选择后TrollStore解析出Triomi/0.15.6/原Bundle并显示安装确认；未点击安装，正常取消后返回。OpenIn取消再开、分享取消、保存文件取消及实际保存、最后显式移除暂存均通过，最终XCTest 1/1 passed（94.094秒）。实际从“文件”保存到本机后再通过USB取回，字节大小/SHA256与下载的公开原IPA精确一致，不把仅显示菜单冒称交接成功。

本轮验收使用临时普通Release入口（编译标记明确固定为旧版本以接收真实升级，未打开用户DB/Hive），随后恢复正常main.dart的0.16.1/203修订0，同原AppSync身份覆盖、未卸载。17张业务表逐行内容与验收前相同，Hive虽重写文件但46项设置值逐项相同，Keychain访问组不变。临时UI runner已删除，截图/报告位于`build/sync-next/ui/evidence`及`final-update-verification.json`；全部验证完成后才提交推送发布。

发布源码`24bd67de6ab3f59631d75e92303afb97727949c7`；仅编译发布[44068384696](https://github.com/HyperionHXH/triomi/actions/runs/44068384696)的build/publish均成功，未重复云端模拟器/旅程/实网测试。正式[v0.16.1-ios.203](https://github.com/HyperionHXH/triomi/releases/tag/v0.16.1-ios.203)四项公开资产已逐个下载回读：IPA 14,285,388字节，SHA256 `2e7cbfdcfce56b0e7ed1b3496cd919eb97b27a33da1ba5e4afcb4b0f1b5a4795`，manifest/校验和/metadata/包内Bundle、0.16.1/203/修订0/iOS15一致；54个原Release的资产ID/大小/摘要均保持。

精确公开IPA取回后按原AppSync身份重签覆盖手机，正常main入口0.16.1/203/修订0已启动并截图；不是通过TrollStore完成最终安装。17张业务表逐行相同，46项设置语义相同（Hive文件因重写字节不同），原entitlements完全一致；Documents仅余原有covers/fonts/Hive/SQLite，测试报告、导出IPA及UI runner均清理。原未提交IOS_ADAPTATION文档保持未纳入发布提交。

收尾已通过guest正常shutdown，宿主`vmrun list`确认运行虚拟机0台。临时测试代理已停止，私有设备快照仅留本地build目录，不提交或上传。

## 当前请求：主线 f83e590 同步 iOS（0.15.6+200 已发布）

本轮从已同步主线 `f3f08bb` 推进至 `f83e590`，保留 iOS 0.15.5+199 修订1与全部历史证据。同步漫画全局阅读设置持久化：基础设置沿用 `reader.mode/fit/background`，其余漫画设置统一使用 `reader.manga`，不再读取每作品覆盖；同步“离开应用自动画中画”持久开关，iOS 自动 PiP 与手动 PiP、后台音频及 AVPlayer 生命周期分别处理，不将 Android Home 行为直接当作 iOS 实现或验收。

首次本地提交 b603da5 仅验证 PiP 属性，未验证 Home 行为，验收不足。补充真实手机操作后复现关闭仍弹窗、首修后短暂缩窗；最终保留一个 PiP 控制器，关闭自动功能时解绑 contentSource，显式手动请求或重新启用时绑定，避免关闭闪动及反复创建控制器导致的手动PiP失效。用户已确认关闭状态无小窗、退出无闪动。另修复显式播放重新申请音频会话并解除中断暂停，自动PiP后台启动期间保留播放器直到原生回调完成。
最终普通 Release 测试 App 使用生产 IosVideoController/AVPlayer，XCTest 在 USB iPhone 上实际按 Home：关闭时进入后台且无 PiP 事件，开启时真实 PiP 启动且桌面小窗播放，关闭自动后手动进入 PiP 成功；最终 XCTest 1/1 passed（37.030秒），三个原生事件报告与系统截图保存在 `build/sync200-home/autonomous-*`。连续切换开关、后台音频与换源后手动 PiP 的永久原生回归也已真机通过（runId `98bc9bb48caf4340b40533c840d3d6bd`）。这不是属性回显或合成后台事件。Mac 最终 analyze 零问题、播放器相关25项通过，正常 main.dart Release/IPA校验通过：0.15.6+200/修订0/iOS15，SHA256 `871ce6d4b18e2b228978c0e65010d30dacea489718f5c7461b27404a1dc23570`。修复在本次手机验收后才补充提交；不推送、不发布、不覆盖正式手机。
本轮当前证据：`build/sync200/final-device-report.json`（USB独立身份，2项生产Widget/原生场景全通过）、`sync200-manga-global-settings.png`、`sync200-manga-restored-reader.png`、`sync200-auto-pip-enabled.png`、`sync200-auto-pip-disabled.png`。正常IPA内部0.15.6+200/修订0/iOS15，未发布、未覆盖正式手机。首次把桌面debug-only测试放入Release验收导致15项FlutterError，已保留失败证据并改为设备适用场景；第二轮通过。
下列 iOS199 修订1及主线 R193 发布记录均保留各自历史边界。

发布核验：[v0.15.6-ios.200](https://github.com/HyperionHXH/triomi/releases/tag/v0.15.6-ios.200)，源码 `86e2fb0015cf1c575efffd08e0266c896ac744eb`，[仅编译发布 43792814271](https://github.com/HyperionHXH/triomi/actions/runs/43792814271) 的 build/publish 均成功。公开 IPA **14,260,972 字节 / SHA256 `18afa12cf01a80557b36cb1d2bfcc08ae49783c42567d64ca470a6458a96c052`**；匿名完整下载、ZIP CRC、内部 Bundle / 0.15.6+200 / 修订0 / iOS15、更新清单及其 SHA256SUMS、GitHub digest、release-metadata 源码和 tag 精确指向均一致。发布前已有51个Release的208个资产ID/大小/摘要保持不变。以上未发布记录是本地验收阶段历史；用户随后明确授权推送编译发布，现已完成，未覆盖安装手机正式App。

## 当前请求：iOS 0.15.5+199 修订1（应用内更新下载修复）

手机应用内更新在“下载更新”后报“更新操作未完成”。USB 实测根因：iOS 应用容器位于 `/var/...`，而 `/var` 是系统指向 `/private/var` 的链接；`stageAppUpdateBytes` 把父目录真实路径与绝对路径逐字比较，判定为“路径别名”并拒绝写入 IPA（FileSystemException 又被页面兜底成通用提示）。修复只放行这一个系统别名（后缀完全相同、`/var` 实际解析为 `/private/var`），其他链接仍拒绝；下载任务与页面现在直接显示文件系统错误原文。原设备测试用 `File.writeAsBytes` 绕过了生产写入函数，现改为调用 `stageAppUpdateBytes`，并按已安装版本动态构造清单。版本保持 0.15.5+199，`TriomiIosRevision=1`，发布 tag `v0.15.5-ios.199-r1`。

已发布核验：[v0.15.5-ios.199-r1](https://github.com/HyperionHXH/triomi/releases/tag/v0.15.5-ios.199-r1)，源码 `ba48ca6`，[仅编译发布 43146901542](https://github.com/HyperionHXH/triomi/actions/runs/43146901542)；IPA **14,261,085 字节 / SHA256 `04eec067273ae073f1279790d6a4f7ac054323da4c1628e8f03416a6658d3102`**。USB 独立身份实跑 `ios_update_live_test` 通过（真实 `/var` 容器路径下用生产写入函数暂存，原生核验通过，未同意/篡改的交接被拒）。之前同一探针在修复前复现了暂存被拒。手机正式 Triomi 以原 AppSync 身份覆盖安装修订1：0.15.5+199 修订1、Keychain 访问组不变、未卸载；业务表数量不变，E-Hentai 174 条旧分段章节缓存被迁移删除，6 条历史改为整本身份并换算页位置。下一次有新版本时才能在手机上完整走一遍应用内下载→分享安装。

## 当前请求：iOS 0.15.5+199（E-Hentai 对齐安卓 1.6.36、漫画插件库）

E-Hentai 由 JS 规则改为 Dart 原生来源（规则 1.2.0，`requiresHost: ehentai.native.v1`），行为对齐主线安卓实际执行的 E-Hentai 1.6.36 插件：热门单页、最新首页游标分页、21 项筛选（收藏夹/关注标签/排行榜/分类/评分/语言/页数/高级）、图库 URL 直达、单章节 “Full Gallery”、按缩略图分页取完整页数、原图（需登录）、Android 退避重试与 `nl()` 换节点、ExHentai 及三 Cookie（仅存系统安全存储、只发往站点主机）。与安卓差异：SOCKS 代理不支持（iOS Dart HttpClient 只支持 HTTP CONNECT），图片重试上限 8 次。启动时一次性迁移旧 “Pages a-b” 分段章节到单章节绝对页位置；仅全部分段已读才标记整本已读，下载文件保留旧身份可继续离线阅读。

iOS「插件与来源管理」改为插件库：已安装规则插件（图标/版本/启停/可更新）、添加插件（离线目录+已启用仓库、语言/内容分级筛选与搜索）、仓库增删改（不卸载插件）、更新失败保留原版本、卸载保留书架/历史/下载。E-Hentai 账号入口打开 Cookie 设置，不再显示用户名密码。

验证：Mac analyze 零问题；全量 2528 通过 / 27 平台跳过，3 项阅读切章测试仅在并行负载下超时，单独重跑 12/12 通过；iOS Release 编译成功。USB iPhone（iOS 15.8.3，独立 `.acceptance` 身份，测完卸载，正式 Triomi 未动）实网对照 11/11 通过，详见 [对照清单 G 节](delivery/EHENTAI_ANDROID_PARITY.md)。未在真机覆盖：ExHentai/收藏夹/关注流（需用户 Cookie）、图片重试换节点、旧章节迁移与插件库界面（均有 Mac 测试）。发布顺序：先应用 0.15.5+199（`TriomiIosRevision` 重置为 0），再规则 1.2.0；旧版应用遇到新规则会提示更新应用。

已发布核验：[v0.15.5-ios.199](https://github.com/HyperionHXH/triomi/releases/tag/v0.15.5-ios.199)，源码 `925712b`，[仅编译发布 43138210176](https://github.com/HyperionHXH/triomi/actions/runs/43138210176) 成功；IPA **14,262,891 字节 / SHA256 `6b8d8fb08d016e5131cf5d6b8e1ca39170d8ef41b3c9d7502253d811378b518d`**，内部 `io.github.hyperionhxh.triomi` 0.15.5+199 / 修订 0 / iOS15，内置 E-Hentai 规则 1.2.0；匿名完整下载、manifest、SHA256SUMS、release-metadata 与 GitHub digest 一致，旧 `v0.15.4-ios.198-r1` 4 个资产保持。兼容仓库 `ec40801` 公开 E-Hentai 1.2.0（Security / Triomi catalog 两个 CI 成功，公开字节与 hash 匹配）。手机上的正式 Triomi 未被替换，仍为 0.15.4+198 修订1。

## 当前请求：手机来源实网标签复验与WN/JM规则修复

已在普通Triomi数据库中明确升级来源，并逐15个已安装来源实网检查；MangaDex Action、Copy愛情、Bangumi恋爱、轻之国度恋爱两页/抽查详情一致。哔咔/轻书架游客授权限制、播放源及部分漫画的关键词回退不计标签通过。沿用生产来源HTTP代理实际由手机发请求，不声称全局VPN成功；临时代理设置恢复，非来源业务表完整内容及来源启停保持。

本轮只修规则：WNACG1.0.3分类菜单同名“漢化”对应1/9/10，旧详情标签在宿主映射时抛歧义FormatException；分类显示名独立且带ID后，原分类ID/详情tag路径不变。USB已验证分类两页20/20、详情漢化两页20/20、原始标签/`tag:`显式标签结果相同、抽查详情含所选标签。JMComic1.0.3区分API`type:search`命名搜索入口与`type:slug`分类，保持分类字符约束，将搜索标签作为URI编码查询数据；同人分类USB两页80/80通过。JM中文第二页上游74549缺标题，`/album`和`/comic_read`也为空，无合法真名可恢复；不制造标题、不忽略作品，不冒称此查询通过。最终JM独立3D标签真机复验继续进行。

Mac最终JM回归16/16通过；WN/显式升级定向前轮通过（组合首轮34通过/1项测试计数断言失败，已改为实际请求端点边界而非固定刷新次数；不冒称组合初轮全绿）。主应用仍0.15.4+198修订1，来源更新不覆盖已发布IPA。手机系统“打开Clash Mi”确认框限制原生无遮挡截图，Flutter结果控件观察与实际API证据分开记录。

最终USB运行`2651df5c8c084ad7a9ed1e1e9291831a`完成：普通手机WN1.0.3精确重验、JM1.0.2→1.0.3严格升级。WN分类漢化20/20、详情漢化20/20、原始与显式tag结果一致；JM同人分类80/80、独立3D标签80/80且两页无重复、两页各抽查详情含3D。JM中文第二页仍以明确“列表作品标题缺失”失败（实际74549），最终报告保留该失败，3D成功未覆盖。两个生产SearchPage结果控件均观察到，系统确认框仍遮挡原生截图。临时代理恢复；最后覆盖回公开正式0.15.4+198修订1，更新规则保留。兼容规则仓库发布`f70eff9`，主应用IPA/版本无变更。

## 当前请求：iOS 0.15.4+198 修订1（插图、标签、更新下载与 TrollStore）

用户要求修复小说插图失败/缺少重试、漫画及动漫标签搜索，并补齐iOS应用内更新检查/下载/提示，修完统一测试发布。`pubspec.yaml`保持`0.15.4+198`；使用原生包内`TriomiIosRevision=1`及独立`v0.15.4-ios.198-r1`区分同版本修复，不覆盖原198标签或资产。更新器只接受官方独立iOS发布的已校验manifest/IPA、相符Bundle/版本/构建/修订；同版只允许更高修订。启动/回前台更新提示沿用现有应用内机制，不冒称有APNs服务或系统挂起后无限下载。

小说插图已确认丢失章节imageHeaders、错误升级HTTP和拆分签名查询、相对/lazy地址解析缺口；修正上下文并加入行内/全屏单张手动重试，错误保留排版与阅读位置，保存沿用同一请求头。不添加无限重试/代理/TLS豁免；过期的源站签名仍可通过章节重新加载刷新。定向插图/更新相关97通过/18明确平台跳过（Mac），原生及最终真机场景待完成。

安装路线改为设备既有TrollStore2.1.1正常导入确认/接管，而非installd/AppSync直接替换正式应用。已取私有本地Documents备份，不读取或输出Keychain内容；发布IPA在校验前仅附原有三项app/team/keychain身份的ad-hoc blob，无开发/JIT/private权限，以避免TrollStore对无entitlements输入选择默认TROLLTROLL.*而改变凭据访问组。它不是Apple有效签名；最终仍由TrollStore正常确认重签。设备自动化临时runner只服务UI操作，不进入正式IPA，生产安装完成后移除。

本轮Mac完整串行 **2510通过/27明确平台条件跳过**，1145.43秒，analyze零问题；Python工具164、兼容规则生成器28及凭据扫描通过。首轮USB已实际通过插图失败→重试解码、全屏/保存、漫画详情tag→MangaDex服务端结果、三规则旧安装/自定义→显式安全升级；427场景仍有三项失败保留：测试使用iOS无映射的物理键、原生WebKit异步结果未等到、Dart更新文件检查把系统`/var -> /private/var`别名当用户符号链接。修正为触控切章、等待可见服务器结果、仅放行该精确系统前缀且完整后缀不变；其他用户/子目录链接继续拒绝。修后17项定向通过、analyze零问题，最终USB复验和正常生产/原生编译继续进行。

正常设备Release和原生测试包已编译，本机修订1 IPA通过实际下载端的ZIP/Info.plist检查。USB后两轮各426/427：触控切章、原生IPA校验均通过；唯一失败的动漫标签场景实际已发出正确标签请求，WebKit异步回调中的测试断言与Flutter `pump` 发生Guarded function conflict。已将标签/关键词断言移到请求完成后的测试体，保留第二页真实渲染和切换Bangumi断言；最终真机复验前不发布。

最终USB运行`756b5a818a2745729c6873b6a7f8cb9a`：**427/427全部通过，零failure/diagnostic**。实际WebKit漫画/动漫标签查询、第二页及Bangumi切换、插图三模式重试/全屏/保存/迟到旧章、原生IPA身份/篡改拒绝与三规则显式升级均通过。Mac完整2510/27、最终定向17及标签2通过；正常生产IPA与原生测试包编译通过，实际生产IPA由下载端解析通过。新版本仍0.15.4+198/修订1；接下来仅编译发布、公开摘要核验与TrollStore正常接管安装。

已发布核验：[v0.15.4-ios.198-r1](https://github.com/HyperionHXH/triomi/releases/tag/v0.15.4-ios.198-r1)，精确`dbfff699d8ff3fac8eb6f0bf85920b86152f04b4` / [仅编译发布42931818607](https://github.com/HyperionHXH/triomi/actions/runs/42931818607)成功；IPA **14,169,884字节 / SHA256 `1474202eb71da0b40f787e2bbe0ce2633ca036922c786228d0fbffa4205ef684`**，内部0.15.4+198/修订1/iOS15，服务器与匿名完整下载、manifest/SHA256SUMS及源码身份一致。原47个Release资产ID/大小/摘要不变。兼容仓库`29019af`已公开Copy1.1.1、WN1.0.2、MD1.0.6，双CI成功、公开规则字节/hash匹配；用户已安装旧规则仍需在目录明确点更新，不静默改代码/信任/启用状态。

最终安装：TrollStore正常UI自动操作遇到系统Touch ID授权，用户不在设备旁，未代替或绕过认证。随后用户明确改授权“按之前安装”，因此将已核验公开修订1IPA按原AppSync身份重签并覆盖安装普通`io.github.hyperionhxh.triomi`，成功启动PID16036、实际漫画浏览页面已截图读取；设备API确认0.15.4+198/修订1，app/team/keychain权限与旧安装相同，私有备份数据库各原业务表数量保持，无卸载/清数据。未读取凭据、不冒称真实账号登录复验。临时Acceptance及DeviceInstall.xctrunner均已移除，不再留下测试应用冒充正式版；没有手改桌面布局。现有三个旧漫画规则保留，回设备后从漫画→浏览→JS/API漫画来源目录刷新并明确更新上述版本后使用完整标签修复。


## 当前交付：主线 f3f08bb 同步 iOS 0.15.4+198（本地验收＋云端仅编译，已发布核验）

本轮固定合并主线 `f3f08bb812c55aadcf96b3c0e294e970e2fd1661` 的22个提交，保留原工作树未提交文件。本地Mac/USB验收已完成。用户最新明确要求区分开发路线：本轮改用“本地验收→GitHub仅编译/校验IPA/发布”，不再以重复云端综合/巡检/实网为发布前置；原完整云端路线保留可手动运行，后文先前门槛/失败记录保留为历史，不冒称全部云端验收通过。

| 同步项 | iOS 实现与验收要求 |
| --- | --- |
| 0.15.3 封面与已安装图标持久化 | 复用CoverStore安全公开图片缓存；Mihon APK图标仅其支持平台执行，iOS兼容规则不新增APK/JVM |
| 0.15.4 番剧资料/播放源双模式搜索 | 保留不依赖规则注册表的公开Bangumi资料入口；播放源模式只查询启用的anime搜索来源，分页/重试/取消隔离，本站详情直接选集 |
| 播放生命周期与输入 | EOF/切集/线路选择按代次生效；iOS继续AVPlayer，不初始化桌面media_kit或Windows SMTC；触控/键盘操作共享语义 |
| 网页解析与下载上下文 | iOS继续WKWebView、精确requestId取消与Cookie域/路径/Secure隔离；接入新版下载resolver来源参数，不复制WebView2/COM修复 |
| 更新、后台检查与通知 | 主线Windows安装器/修订号/任务栏/进程租约仅Windows；iOS保留前台检查和系统挂起边界，不伪造无限后台任务或IPA自动安装 |
| 备份、文件、导出与图片保存 | 保留iOS系统选择器、安全作用域书签、Photos与数据身份；合入Windows文件能力时不得删除iOS入口或将目录路径冒称照片相册 |
| 共享调度/下载/阅读器修复 | 迁移所有共享调用契约，覆盖取消/暂停/删除屏障、进度恢复和旧数据；保留Keychain及应用Bundle ID |

现行路线：`feat/ios`代码推送仅触发`build-ios-local.yml`，产出IPA/校验文件/源码身份；手动运行并勾选publish才创建独立iOS Release，旧资产/其他平台不替换。`build-ios.yml`仍保留完整原生/综合/截图/实网验收，改为手动或原master/main/tag/PR触发，不再监听普通feat/ios推送。完整云端42828879635按用户要求取消；既有21原生（1跳过）/JSC3成功与综合搜索失败不抹去。本地受控场景不外推真实账号/全部来源/iCloud/锁屏硬件PiP。

分支已清理：五个`diagnostic/ios181-connectivity`、`diagnostic/ios182-connectivity`、`diagnostic/ios182-content-endpoints`、`diagnostic/pica181-auth-rejection`、`diagnostic/pica181-public-protocol`均为旧181/182一次性探测，无打开PR或工作树引用，已按用户授权删除远端及本地跟踪引用。远端仅保留`master`与`feat/ios`。集成本地`feat/ios-sync`已重命名`feat/ios`并跟踪同名远端；`ios-sync/`目录名不变。原master工作树和旧197 detached工作树保留，不删除其中未提交工作；两条workflow共用同一iOS分支，不新增长期分支。

新路线 [42831744567](https://github.com/HyperionHXH/triomi/actions/runs/42831744567) 实际成功，精确源码 `dd243f1a47043fdbed3b6c7d9192d9944b0d198c`，仅设备Release编译、IPA结构/版本/摘要、Artifact与显式发布，无模拟器/测试/截图/实网阶段。已公开 [v0.15.4-ios.198](https://github.com/HyperionHXH/triomi/releases/tag/v0.15.4-ios.198)，下载`Triomi-iOS-Unsigned.ipa`，版本0.15.4+198/iOS15+，**14,104,041字节**，SHA-256 **`7905fb399758a02a4694b8b073014726281cb1837364fa32382293d114bcd0cb`**。认证与匿名完整公开下载、内部Bundle/版本/最低系统/ZIP181成员/无夹具视频、SHA256SUMS、release-metadata源码身份与tag精确指向均一致；46个旧Release资产ID/尺寸/摘要全部未变，未改变全项目Latest。包未签名，安装仍需合法签名；覆盖升级不要卸载原应用。

本机Python工具164项通过；首轮Mac全量2437通过/26平台跳过/48失败，原结果保留。多数失败来自Darwin默认`/var`临时目录别名触发既有安全校验，改用真实`TMPDIR=$HOME/triomi-test-tmp`后相关文件/备份/缓存检查通过，不放宽生产路径校验。环回回归改为IPv4/IPv6两种系统实际支持的本地地址；来源身份回归显式注入测试FFI引擎、导入弹层夹具显式保存空仓库列表以排除真实网络。`flutter_js 0.8.7`的macOS FFI JSC双实例共享静态回调，实测30秒超时且固定包源码已核对；该QuickJS双实例检查不冒称Mac通过，另在实际iOS WebKit加入同时双会话header/结果隔离门槛。

独立审查发现并修复新增iOS系统媒体会话三项问题：旧路线仍存活的播放器周期更新可抢回新会话、PiP后台被Dart可见性误禁用、换集/线路解析开始未立即撤销旧会话。现按明确启用边沿取得原生owner，周期更新仅owner发布；页面覆盖/恢复与PiP控制授权，换源立即停用旧会话。生产PlayerPage的旧EOF/落库/媒体命令/PiP后台/覆盖路线恢复回归已通过；新增实际AVPlayer双owner XCTest待Apple原生门槛。不把通道回放称为硬件锁屏/PiP通过。

USB独立应用已成功编译并安装（iOS15.8.3，原Triomi不覆盖）；初始构建失败的verbose根因为SQLite/ECH浏览器下载拒绝/连接重置，不是Flutter通用提示中的签名要求。按锁定哈希预取SQLite三架构，复用原ECH已校验ZIP并由原hook再次核验后编译通过。AFC完整容器接口被AppSync应用拒绝，改用既有Documents文件共享路径；实际套件/截图验收继续进行，未以安装成功代替功能通过。

修正环境与隔离测试后，Mac完整串行Flutter **2484通过/27项明确平台条件跳过**，958.92秒，analyze零问题；27项含不在Mac提供的原生平台用例及上述FFI JSC双实例，实际iOS WebKit双实例已在USB首次套件成功。原生RunnerTests已用设备SDK/Release/ENABLE_TESTABILITY=YES编译成功（未在VM执行），原Swift/API弃用警告保留。首轮USB实际410场景中388成功/22失败，AVPlayer真实暂停/seek/弹幕/EOF/旧锚重播落库与同时双WebKit会话成功；失败集中在输入/搜索UI，release模式原`FlutterErrorDetails.toString()`丢诊断，已加原始exception/stack报告继续定位，不算套件通过，也未推送发布。Flutter截图不含原生AVPlayer层，改为USB屏幕截图握手取证，不用黑色平台层截图冒称视频画面通过。

USB二轮取得原始exception/stack后，22失败具体为：release `TestTextInput`未注册而发送client=-1，框架只在debug接受该特殊ID，故输入没有写入控制器；另两项沿用主机相对`File('assets/...')`，手机沙盒中不存在。仅USB测试binding显式注册测试输入客户端，云端原生键盘巡检保持不变；测试规则读取改用既有可移植asset helper，不改生产搜索/账号设置或放宽断言。实际USB截图握手已取得AVPlayer彩条测试图和弹幕叠层，旧Flutter截图黑层不是播放器不解码。

USB最终运行 `436be47e1d3b40aba236dabcf516d066`：iPhone8,2 / iOS15.8.3，**410场景全部成功，零failure/diagnostic**。五张实际USB屏幕图已逐张读取：两个原生视频/弹幕与三张双模式搜索/混合来源状态；search新增18项同时纳入GitHub实际iOS综合入口。当前Mac最终18项搜索回归通过，analyze零问题；完整2484/27为此前同生产代码基线。正常`lib/main.dart`设备Release及原IPA结构/12原生二进制/11framework/Bundle ID/iOS15/0.15.4+198已验证，本机SHA256 `8266d145df91562d1eeebf4483ce14582c22cfbef6078c8805477ffb459cd8e0`，不混作未来GitHub公开包摘要。打包工具原Python3.11限定的`file_digest`在VM3.9失败，改为同SHA256分块读取后正常打包通过。原设备Triomi及账号不变；下一步推送精确merge并执行原GitHub全部门槛，通过前不发布。

首推`21df54f` / [42818604108](https://github.com/HyperionHXH/triomi/actions/runs/42818604108)在SQLite预取元数据API收到明确`HTTP403 rate limit exceeded`，未进入应用构建，所有后续门槛按原策略跳过、未发布IPA。仅该步骤传入GitHub自动只读token，脚本限定官方HTTPS API且用unredirected header，签名CDN重定向不携带token；锁定摘要/大小/原hook复核保持。真实官方认证元数据与1,668,776字节arm64库下载并校验成功，真实本地HTTP重定向证明仅origin收到合成授权标记、下一跳无Authorization；3项完整性回归通过。不是换源、放宽TLS或重钉哈希，修正后另推精确提交继续原门槛。

`b1132ad` / [42819625270](https://github.com/HyperionHXH/triomi/actions/runs/42819625270)已通过认证预取、正常设备Release/IPA、原生21项（1项模拟器条件跳过）及JSC3项，新增实际AVPlayer双owner回归也通过。综合运行推进407项后，新并入的搜索viewport/三布局4项失败：输入helper没有像既有metadata测试那样先tap重连原生焦点，结果集合不存在；同套后续单站/双模式/取消路径继续通过，不能用USB的注册键盘通过外推原生键盘。仅helper补显式tap/pump、输入后精确controller文本断言，保留所有原UI/分页断言，不改生产搜索或扩大超时；失败截图为测试结束后的SpringBoard，原flutter/simulator日志保留。新提交继续全部门槛，不发布失败IPA。

## 历史记录（保留原失败与发布证据）

## 当前请求：主线0.15.2同步iOS197（验收中）

固定主线`c8090cbd1472d766cddece813cc2dab562406bc`（0.15.2），merge `fd3cb7b`保留两侧历史；键盘/安全区已实际iOS越过，恢复字段巡检修正后下一次推送递增至iOS193，沿用原Bundle ID、iOS15、Keychain、WebKit/AVPlayer及漫画宿主协议。不使用账号或Secrets；用户原禁用账号workflow已从精确Git对象恢复，私有草稿不提交。旧Release不覆盖。

本轮保留主线章节状态/历史重置时钟、备份合并、下载检查点/暂停/删除屏障、漫画来源布局和番剧/小说界面改进。资料搜索继续独立于插件记录，不能因规则注册表缺失或加载失败变成0来源；安装目录移除已废弃的独立AGE项与资料规则项，既存用户记录不自动删除。匿名元数据预检按descriptor ID选择实际来源，不再以相同媒体类型定位。

旧运行`42409916832`的Copy切章失败已定位：录屏730/750/770秒仍在两阶段章节预览，脚本把下一章标题当成已激活章节，漏点“继续阅读”。只修验收交互并保留下一章上游首图解码断言；12项阅读器切章回归通过。未修改生产阅读器、站点超时或TLS策略。资料搜索及仓库UI安装/更新44项通过，目录解析10项通过；一次组合命令因误写不存在的registry测试路径退出1，不计为完整通过。新增原生章节状态/真实文件SQLite重开/媒体备份恢复/部分下载消费验收和AVPlayer完成后重播持久化场景，实际Apple结果待本轮运行。

截图协议16项通过；首次analyze仅巡检import排序提示，修正与完整回归、原平台编译和精确提交云端验收继续进行中。测试、受控几何图与匿名元数据不代表本人账号或四源实网图片验收；不得把失败运行的IPA当交付包。
独立合并审查发现iOS旧EOF锚点重播误走Android条件分支，再访问未初始化桌面`_player`。新增iOS平台真实消费回归先出现`LateInitializationError`，改用`_useNativeVideo`及当前原生控制器后，与既有Android重开/进度回归2项通过。Windows实际解码器手动EOF重播及旧末秒锚点重开自动重播、时钟推进与进度落库均通过；实际时长30.023219秒，旧29秒夹具不在末一秒阈值内，改29.5秒而不放宽生产阈值，诊断日志已移除。实际AVPlayer执行尚待云端。Python工具全量160项通过（HTTP错误对象ResourceWarning保留）。

新增窄屏/大字生产UI回放进一步暴露保存搜索弹窗的真实生命周期错误：`showDialog`返回时反向动画仍挂载输入框，局部控制器已dispose导致重建崩溃。改为`TextFormField.initialValue/onChanged`，由字段生命周期持有内部控制器；保留保存/取消的动画中间帧及来源范围回归，不用延时规避。番剧六状态与同步取消、Bangumi内部项/Kazumi空目录已通过定向回放；四布局与保存搜索修正后的复验继续进行。

Windows真实程序已通过新增2项文件SQLite/生产路由阅读验收：倒序1→2切章确认、独立页锚、书签/未读重置、旧备份不复活重置历史、完整媒体备份恢复及删除原图片后解码；校验部分页面等待、增长后恢复待定页、显式翻页取消待定锚及显式离章不误标完成。4项新增生产UI回放全部通过，含320dp深色140%文字、四布局持久化、保存/取消弹窗反向动画无异常、来源筛选恢复。analyze零问题；这些Windows证据不冒称实际iOS通过。

最终独立静态复核未发现保存搜索生命周期修复或原生重播dispatch的剩余可行动问题；这是限定改动范围的代码审查，不等于实际iOS或全仓安全保证。最终完整串行Flutter **2438通过/6项既有平台条件跳过**，866秒；格式化后analyze零问题，Python160通过，编码零错误。文档漂移扫描零错误/零警告；交付历史模板扫描零错误/35条既有缺段警告保留，不为本轮改写旧记录。正常main的Windows/Android编译正在严格串行进行，不触碰原设备或应用数据。

正常main的Windows debug（34.7秒）与Android debug（63.1秒）均已编译成功；Android仅对子进程使用既有SDK路径，无安装、清数据或设备操作。NuGet发现提示、webview_windows既有CMake开发警告、插件KGP未来兼容及Java8源/目标弃用警告保留。精确本地证据`release_ios/mainline-sync189/platform-builds.log`；下一步提交并完成实际macOS验收，成功前不发布IPA。

`db2dc73/42447372197`实际设备Release/原生桥（20项、1项模拟器条件跳过）/JSC3项、综合验收、Copy实网、旧17源既有喵趣403政策与四源几何阅读均通过。主巡检25/87图后在859行全局输入框定位报`Too many elements`；已实际读取第25图，生产来源页正常、xkcd已安装。仅修巡检：等待目录BottomSheet真正unmount，限定SourcesPage可点击搜索框及恢复字段，保留87图/异常/去重门槛。最后匿名元数据检查因用户催办后的主动取消未完成，不伪称成功；失败IPA未上传/发布。

延误来自失败截图原排在所有后续实网检查之后上传，且只监听总job结束。下一次190将原截图上传步骤提前到主巡检结束后，发布门槛不变；保留用户禁用账号草稿，提交仅包含公开流水线部分。先取失败现场再修，不再等无效后续阶段结束。旧运行证据`release_ios/42447372197/`保留。

`fed5adc/42453683812`主巡检13图后保存搜索时出现真实负键盘viewInsets，`Dialog`的AnimatedPadding断言及根Scaffold浮动SnackBar出屏；即时监听/上传已生效，现场一出即取证并取消后续。生产根`TriomiApp`在Navigator/Scaffold上方统一把非法负遮挡尺寸归零，正常非负值直接透传，不改正文、键盘避让或吞掉异常。新回归先复现相同`padding.isNonNegative`，修复后47项根布局/来源/目录/哔咔/弹幕消费回归与静态分析通过；实际Windows程序弹窗输入→正遮挡→负帧→保存/可见提示→正遮挡再次避让通过，临时入口已移除。旧2438/6全量为189基线，不冒称191完整全量。

191将后续实网阶段设为前置成功才启动，失败现场仍always上传；成功发布要求的所有门槛原样保留。失败运行不再执行无效后续检查，用户数据/禁用账号草稿不变。

191/dac13aa本地全量2439通过/6既有跳过，正常Windows/Android编译通过；实际iOS42457998615证明Dialog负padding断言已消失，但根shell仍报浮动SnackBar出屏。现场树确认NavigationBar所属根Scaffold，继续最小复现发现负viewInsets同时伴随派生padding被放大：底栏高度变900px。192在归零负遮挡时同步按`max(viewPadding-viewInsets,0)`重算派生padding，保留物理安全区；正常非负帧仍原样透传。新扩展回归先红900px、后绿正常底栏且提示条可见，13项根/来源及实际Windows程序同一帧序列通过；无异常抑制或修改Snackbar样式。

192/8ec283c全量2439通过/6既有跳过、正常Windows/Android编译通过、限定静态复核无新问题。实际iOS42462287250已越过全部键盘/保存搜索故障点，截图`03_manga_saved_search.png`实际读取确认提示条、底栏与搜索结果正常；主巡检25图后返回来源页读取恢复字段时命中新旧过渡页面而`Too many elements`。193只修巡检定位：限定SourcesPage所属ModalRoute为current且入场animation完成，语言/内容/输入均从同一页读取，不用first随取。实际Windows生产TriomiApp+AppRouter来源→漫画→来源烟测恢复精确查询并唯一命中当前页通过；修改文件analyze零问题。一次全巡检Windows回放因首屏封面不解码提前失败，未冒称本地全巡检通过；临时回放和专用smoke入口均已移除。失败运行不交付IPA。

193/3f5de8a的42466128639在设备Release就失败，Flutter仅显示通用Development Team/Provisioning提示，实际命令仍`--no-codesign`，本轮未改Runner工程签名。先前同工程多次unsigned成功，不能据此要求账号或乱改身份；194只为原build增加verbose以取得被隐藏的Xcode target/原始原因，成功条件及签名禁用保持。通过既有主机代理取回诊断日志，不改应用网络/TLS。

194/cd62dd8实际unsigned设备编译/IPA结构成功；42466751682模拟器host失败明确为sqlite3-3.6.0下载摘要不匹配。独立实取官方浏览器资产URL返回HTTP504、92字节HTML，其SHA256恰为日志`bef140a1...`；官方资产API返回1,714,976B真二进制，摘要精确匹配包钉死的`1218e774...`，否定“需要Apple账号”判断。195在CI先从官方GitHub资产API预取两个arm64设备/模拟器库，期望摘要仍从锁定包读取、官方服务器digest/大小双核对、8MiB上限/原子落盘，原包hook再次校验；无重钉哈希/升级依赖/TLS放宽。三项完整性回归及真实API预取两个库通过；没有将504文件加入产物。193签名通用提示根因仍未直接证实，不把194成功外推为已根治该提示。

195/f00fcf7的42467785685已证实两个arm64预取/设备编译通过，模拟器是universal构建还需要x64库，同一504错误页阻塞。196补齐实际需要的x64 simulator资产，官方API实取并精确匹配包内`c41f725b...`，三个库全部验证通过；不移除x64架构或绕过校验。早期原生host失败后的所有模拟器/解码器setup也统一success门槛，诊断仍always上传。

196/648e405的42468991179已通过所有原生准备/设备打包/桥/JSC/综合验收，官方API预取三个架构闭合下载故障。主巡检仍在恢复输入断言失败，但新严格输出已证明第二个EditableText是来源网址SelectableText内部的readOnly控件，不是先前判断的新旧路由；该判断纠正。197限定为TextFormField内部编辑控件。补本地夹具baseUrl使同一SelectableText真实出现，先红精确复现Too many elements、改定位后4项生产UI回归全通过且analyze零问题；生产页面/数据/网络不改。保留87图和严格唯一断言，不用first绕过。

## 0.18.11：漫画条漫、续看与下载重试（构建 216，已发布并完成公开核验）

自动识别的条漫按长条显示，Windows 支持滚轮滚动。桌面漫画与小说阅读器支持全屏，小说宽窗口正文居中，启动窗口不越出显示器工作区。小说跨源结果共用一个滚动列表，详情可按书名或作者重搜。

历史记录可直达有缓存目录的分集与章节；无匹配目录时仍打开详情。下载页可批量重试失败、重试耗尽或等待重试的任务，主动暂停的任务不受影响。

Windows 原生播放器与小说实窗验收已通过，核对了小说正文居中及全屏退出。Android API 35 模拟器已实测历史直接续播和小说作者跨源搜索入口。

`0.18.10` 标签因旧的 HTTP 429 重试耗尽断言未通过 CI，未发布安装包。`0.18.11` 校正该回归，48 项下载相关测试通过，Android 与 Windows Release 构建通过；Android 最终验收包完成保数据覆盖安装、哈希核对和历史续播实测。

[标签 CI](https://github.com/HyperionHXH/triomi/actions/runs/47044495712) 四项通过，[发布流水线](https://github.com/HyperionHXH/triomi/actions/runs/47045961797) 三项通过，发布提交为 [`0d55c622d4`](https://github.com/HyperionHXH/triomi/commit/0d55c622d4ac78a1badecc73ef627dd8677b3161)。[0.18.11](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.11) 的五个公开文件均已回下载；大小和 SHA-256 与 GitHub 一致，四个载荷匹配 `SHA256SUMS.txt`。Android APK 通过版本码 216、生产证书、v2 签名和 Mihon ABI 128 项验证；Windows ZIP 的 466 个文件逐项匹配更新清单，MSI 核验字节、未安装。iOS 未更新。

## 0.18.9：恢复 Android 横屏控制栏（构建 214，已发布并完成公开核验）

取消上一版新增的横屏挖孔与手势边距，恢复原有控制栏布局和底部安全区。视频比例和画中画不变；弹幕密度与来源匹配、漫画目录定位、Windows 键鼠操作均保留。

定向静态分析无问题，播放器相关回归 45 项、Windows 原生播放器集成测试及 Release 构建均通过。Android API35 保数据覆盖验收包，核对了设备 APK 的 SHA-256；实播确认横屏控件恢复宽度，且能正常退出全屏。

[标签 CI](https://github.com/HyperionHXH/triomi/actions/runs/46919631335) 四项通过，[发布流水线](https://github.com/HyperionHXH/triomi/actions/runs/46921767484) 三项通过，发布提交为 [`5d96f209d3`](https://github.com/HyperionHXH/triomi/commit/5d96f209d35af194bb5df35baa3766d357e76de7)。[0.18.9](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.9) 五个公开文件的大小与 SHA-256 均与 GitHub 一致，四个载荷也匹配 `SHA256SUMS.txt`。正式 APK 通过包名、版本码 214、生产证书、v2 签名及 Mihon ABI 128 项核验；Windows ZIP 的 466 个文件与更新清单匹配，MSI 完成字节核验、未安装。iOS 未更新。

## 0.18.8：横屏控制与阅读操作（构建 213，已发布并完成公开核验）

Android 横屏全屏时，视频保持铺满，顶栏和底栏按系统报告的挖孔与手势边距内移。Windows 播放器支持 `Esc` 逐级关闭浮层或退出全屏、`F` 全屏、`M` 静音、视频区域滚轮调音量。Windows 小说支持滚轮翻页和键盘按屏滚动，漫画目录打开定位当前章，筛选固定在顶部。

进度条显示已加载弹幕的密度，不额外联网。全局弹幕来源匹配优先列出最近播放集，匹配页只保留来源与分集操作；播放器快捷面板可直达本集匹配，三点菜单不重复提供入口。

定向静态分析无问题，103 项回归及 Windows 原生播放器集成测试通过。Windows Release 构建为 `0.18.8+213`。Android API35 覆盖安装本地验收包，已核对设备 APK 哈希和实播进度；手势导航与模拟角挖孔下，横屏播放按钮均在安全边缘内。挖孔设置已恢复，未覆盖物理设备矩阵。

[标签 CI](https://github.com/HyperionHXH/triomi/actions/runs/46908244480) 四项通过，[正式发布流水线](https://github.com/HyperionHXH/triomi/actions/runs/46910823767) 的 Android、Windows 和发布任务均通过，发布提交为 [`2a419adecc`](https://github.com/HyperionHXH/triomi/commit/2a419adecc62569e9427e59df2ba38694b470df8)。[0.18.8](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.8) 五个公开文件回下载后，大小与 SHA-256 均与 GitHub 一致，四个载荷也与 `SHA256SUMS.txt` 一致。Android 正式 APK 的包名、版本码 213、生产证书、v2 签名及 Mihon ABI 128 项通过核验；Windows ZIP 的 466 个文件与更新清单逐项匹配，MSI 核对了文件字节、未安装。iOS 本次未更新。

## 0.18.7：播放控制与弹幕匹配（构建 212，已发布并完成公开核验）

「通用设置 → 弹幕设置」统一管理来源及分集匹配；「播放偏好」保留自动小窗、后台音频和长按倍速。播放器顶栏使用自动连播替代评论快捷键，评论仍在选集区；三点菜单不再重复列出倍速、比例、选集和弹幕。移除只做本机预览的输入框；本集 XML 和时间校准留在弹幕快捷设置。快捷设置使用紧凑的两项分段标签，倍速、比例、线路和字幕使用小弹层。合并共享的 WebDAV 入口，保留「我的」中的入口；移除小说下载、漫画插件管理和番剧观看历史的同范围重复入口。

三路自动匹配共享的 Bangumi 资料镜像返回 HTTP 502。作品与分集 JSON 在镜像 HTTP 502／503／504 时改读官方同一路径；Animeko 的分集 JSON 仍遇网关故障时，读同作品的 Bangumi 官方分集页，不猜测分集 ID 或特别篇集号。原 Android API35 最终验收包从设置匹配《小林家的龙女仆》第 1 集，读到 B 站 5442 条、Animeko 26 条。Gamer 对该样本未找到分集；另一已知视频 ID 的官方接口返回 1388 条，不计为应用内匹配通过。

定向回归 121 项通过，变更范围静态分析无问题。原 Android API35 保数据安装，实播验证自动连播开关、横屏精简菜单和弹幕设置；关闭自动小窗后按 Home 无小窗，开启后同一应用进入系统画中画。Windows 原生播放器集成测试实播本地媒体，验证倍速即刻生效、连播持久化、菜单与弹幕快捷设置、退出面板不换解码器；Windows Release 的 EXE 版本为 `0.18.7+212`。

[标签 CI](https://github.com/HyperionHXH/triomi/actions/runs/46363422021) 四项通过；[正式发布流水线](https://github.com/HyperionHXH/triomi/actions/runs/46364606788) 的 Android、Windows 和发布任务全部通过，源码为 [`fe01d1686b`](https://github.com/HyperionHXH/triomi/commit/fe01d1686b764eda33f5942ef9c96c78012bf093)。[0.18.7](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.7) 五个公开文件回下载后，大小和 SHA-256 与 GitHub 一致，四个载荷与 `SHA256SUMS.txt` 一致。正式 APK 的包名、版本码 212、原生产证书、v2 签名及 Mihon ABI 128 项均通过核对；Windows ZIP 的 466 个文件与更新清单逐项匹配，MSI 完成字节核验、未安装。iOS 未更新。

## 0.18.6：弹幕界面与本地 XML（构建 211，已发布并完成公开核验）

按用户的两张截图及 [Kazumi 文档](https://kazumi.app/docs/intro/module-details) 对齐弹幕入口：底栏相邻开关、设置和宽屏本机预览；右上角菜单打开「弹幕切换」；播放内设置分「外观／播放」，全局设置按「来源／屏蔽／显示／样式」排列。保留倍速、快进、上一集与已有分集纠正。预览仅在本机显示，不发布弹幕。

来源调研：[Animeko](https://animeko.org/wiki/faq) 的独立弹幕池、BiliBili 和 Gamer 已接入；[弹弹play](https://doc.dandanplay.com/open) 有独立弹幕池，但官方接入需申请应用凭据，不借用其他应用的凭据。[弹弹play](https://doc.dandanplay.com/faq/load-danmaku.html) 和 [DanmuTV](https://github.com/hsq1820/DanmuTV) 支持本地 XML；本版采用此兼容方式，文件只在当前播放集生效，可校准或移除。[Jellyfin Danmu](https://github.com/cxfksword/jellyfin-plugin-danmu)、[danmu_api](https://github.com/huangxd-/danmu_api) 可由用户自建，列有优酷、爱奇艺、腾讯视频、芒果 TV 等来源；项目开源不代表其上游提供通用公开接口，不将这些站或默认代理内置为新弹幕池。

弹幕、播放器定向回归 111 项通过；亮画面底栏、横屏快捷面板调整后，播放器及菜单 18 项复验通过，静态分析无问题。最终 Android 验收 APK 保数据覆盖安装到原 API35，设备文件 SHA-256 `f74ca2bc17256eab2a239d323823fb5b1736f37faf67e1a7c9625a32c7038d37`。真实视频验证横屏弹幕开关、快捷设置、时间校准入口、系统选择器导入并渲染 XML；换集不串入本地弹幕，最终包复验导入 6 条及移除。试播时部分在线来源返回 HTTP 502，不计为在线来源可用性通过。

[标签 CI](https://github.com/HyperionHXH/triomi/actions/runs/46334433047) 四个任务成功，Flutter 测试 2039 项通过、1 项跳过，静态分析无问题。[正式发布流水线](https://github.com/HyperionHXH/triomi/actions/runs/46335557732) 的 Android、Windows 和发布任务全部成功，源码为 `6c8ab39f083a3287ae439f903aa7b016a74f42fd`。[0.18.6](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.6) 五个公开文件均完整回下载，大小及 SHA-256 与 GitHub 一致，四个载荷与 `SHA256SUMS.txt` 一致。Android 包名、211 版本码、原生产证书、v2 签名及 Mihon ABI 128 项通过核对；Windows ZIP 的 466 个文件逐项匹配更新清单，MSI 完成字节核验、未安装。iOS 未更新。

## 0.18.5：漫画更新与插件升级（构建 210，已发布并完成公开核验）

参考 Komikku 的日期分组和章节行，漫画更新页展示最近发现的章节，并提供封面、未读状态、阅读和单章下载。章节记录与最近一次检查结果分开保存，重复检查无新增时保留原记录。待检查和失败项在底部面板按来源归组，可只重试该来源。插件库可检查已配置仓库，按已安装版本号和发布者签名筛选更新，用户确认后沿用原安装校验。

漫画更新、插件管理和数据库迁移定向回归共 81 项通过，变更范围静态分析无问题。原 API35 设备保数据覆盖安装首份试用包，APK 的设备 SHA-256 与本机一致（`42b2e8ed2c93b2b8e30f7a547dfbc6b1eff7db5514e83520501caabcde27f6a1`）。真实重试 MangaDex 开放 API 后，待检查项消失，最近检查时间刷新，本次没有新章节。

原 API35 设备已通过插件库添加 Keiyoushi 公开仓库。首次索引请求遇到 TLS 握手中断，随后由应用内检查成功读取仓库。MangaFire 从 1.6.34 检出 1.6.39，取消后仍是旧版本，重新确认后下载安装并加载 7 个来源。强停重开后仍是 1.6.39，同仓库复查时 MangaFire 更新按钮消失，其他待更新插件仍在列表。

MangaDex 的旧安装缺少独立的安装列表记录，原检查因此漏报。回归先复现缺少更新按钮，修正后根据宿主记录的版本号和签名筛选，测试通过，变更范围静态分析无问题。修正版试用包保数据覆盖安装，设备 SHA-256 与本机一致（`96a12d1c0ac0479d2e638320fb2a18d7f83f9969fb28bc3724919f0859f98399`）。应用从同一仓库检出 MangaDex 1.6.5（106005），测试时在界面确认后，从 1.6.0（106000）升级，宿主加载 62 个来源。强停重开后两个插件均保留新版本，复查时其更新按钮消失，Webtoons 与 xkcd 仍显示可升级。用户已确认发布 Android 和 Windows 补丁版本。

`v0.18.4` 的标签 CI 有一项迁移测试失败。旧测试固定断言 schema 15，本次迁移后为 16。删除冗余的版本数字断言，保留从旧库迁移、重开及读取原缓存和阅读状态的断言。保留原标签记录，正式发布使用 `v0.18.5`。

冻结发布源码 `b97a33594bf125f8d26d530fb670aa5a5514722a`。[标签 CI](https://github.com/HyperionHXH/triomi/actions/runs/45107754862) 四项任务成功，Flutter 测试 2037 项通过、1 项跳过，静态分析无问题。[Android／Windows 正式发布流程](https://github.com/HyperionHXH/triomi/actions/runs/45108935486) 三项任务成功，[0.18.5 已公开发布](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.5)。

五项公开资产完整回下载，字节数和 SHA-256 与 GitHub 资产信息一致，四个载荷与 `SHA256SUMS.txt` 一致。Android APK 核验原包名、版本 0.18.5／210、原生产证书、v2 签名和 Mihon ABI 128 项；Windows ZIP 的 466 个文件逐一匹配更新清单，MSI 核对字节和摘要，未执行安装。独立 iOS 发布未改。

## 0.18.3：设置优化与 WebDAV 单页（已发布并完成公开核验）

更新页以版本资格判断控制下载入口，已安装或不可用的发布仅供查看；同版本的较新 Windows 修订仍可更新。更新内容默认最多五行，完整说明在弹窗展示同一份文字。移除发布卡的构建比较和独立安装身份区，保留安装前校验与确认。封面与外观改用通用设置的分组卡片与行分隔。

WebDAV 合并为单一页面：共用连接、收藏与历史同步、应用备份分别成组。同步继续使用原收藏与历史文档，备份继续使用独立的快照与恢复流程；保留旧版追番收藏导入和备份确认。

WebDAV 定向验证 7 项通过：统一入口可达、HTTP 风险确认保留，手动同步和备份使用不同远端目标，取消备份确认不上传。

当前 Android 试用 APK 已在原 API35 模拟器保数据覆盖安装，设备文件 SHA-256 `0ce4af748f59b6d0a32aca942d96c044f4e9493c7a71e61a43f9836713260a26` 与本机一致。合并后的应用页可打开，累计 61 项相关定向测试通过。试用交接时模拟器离线且收藏与历史自动同步关闭；未读取用户凭据、未触发真实远端写入。正式构建和发布以用户填写后验收通过为前提。

实际 WebDAV 验收仅使用新建的专用目录，未使用原日常同步和备份目录。连接通过，备份上传后可拉回并进入恢复预览，取消后未应用到本机。真实手动同步曾在发送前拒绝收藏记录；负章节号回归复现了同一校验错误。同步仅将书架摘要的负进度归零，章节号与精确阅读位置继续按原值传输，远端输入校验不放宽。两文件 26 项回归通过；修复 APK 保数据安装后在同一专用目录真实手动同步成功。自动同步保持关闭。

冻结发布源码 `a2cdf923b848fba51d6ebe63d55e36d967a825a9`，构建号 208。修复版试用 APK 的设备文件 SHA-256 `c531974a894292e22ef5e3216aaf563ded6fa245d84024851646a093a2341f4b` 与本机一致。标签 [CI](https://github.com/HyperionHXH/triomi/actions/runs/44443677713) 通过：2036 项通过、1 项跳过，静态分析无问题。

[0.18.3 正式发布](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.3)，[Android／Windows 发布流程](https://github.com/HyperionHXH/triomi/actions/runs/44445017086)成功。五个公开文件完整回下载，大小与 SHA-256 匹配 GitHub 资产信息，四个载荷与 `SHA256SUMS.txt` 一致。Android 原生产证书、v2 签名、版本 0.18.3／208、Mihon ABI 128 项已核对；Windows ZIP 的 466 个成员与更新清单逐一匹配，MSI 核对字节和摘要，未执行安装。未修改独立 iOS 发布。

## 0.18.2：补完路线同步与番剧概览精简（已发布并完成公开核验）

开发约定：新增功能不在界面堆叠说明或重复入口；设计依据与行为约定写入开发日志，只在界面保留操作所需信息、可行动的错误与必要的风险确认。此约定也记录在 `AGENTS.md`。

补完路线删除重复说明，保留进度、备注、下一项与必要操作。云朵图标手动同步，复用已配置的 WebDAV 连接，独立文件 `completion-routes.v1.json`；确认前只读，按路线时间合并，传播删除记录，条件写入防止覆盖并发版本，不同步书架、历史、下载或登录信息。番剧概览参考 Kazumi，仅呈现简介、标签作为资料正文；评分留在作品头部，评论、角色、关联与制作人员各在原栏，分集资料移到更多菜单。保留播放来源及选集功能。

本机全量 2028 通过、5 跳过，静态分析无问题。实际 Dio 回环 WebDAV 双客户端验证取消零写入、首次发布、拉取、删除传播及 ETag 竞争拒绝；不使用用户真实 WebDAV 数据。原 API35 保数据覆盖试用包，设备 SHA-256 `153c2688c253866fc79814ddf3fed9c6300e98ff918b8f673037967d6008278f` 与本机一致；实见独立云同步、导入和导出按钮，实际番剧详情仅有一处评论入口、简介和标签，更多菜单保留分集资料。

冻结源码 `9726e063b5ec9c854ac6be22af300b6fe3ba8ccb`，标签 `v0.18.2`。标签 [CI](https://github.com/HyperionHXH/triomi/actions/runs/44320557815) 四项成功：2032 通过、1 跳过，静态分析无问题；[正式发布流程](https://github.com/HyperionHXH/triomi/actions/runs/44322604247) 使用既有 Android 签名与 Windows 打包流程，公开字节另核。

[正式发布](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.2) 的 Android、Windows 和发布任务均成功。五个公开文件全部回下载，字节长度和 SHA-256 与 GitHub 资产信息一致，四个载荷与 `SHA256SUMS.txt` 一致。Android APK 实读版本 0.18.2／207、原单一 RSA4096 生产证书、v2 签名和 Mihon ABI 128 项；Windows ZIP 的 466 个成员逐一核对大小及哈希，MSI 只读核对产品版本 `0.18.207` 和原升级标识，未执行安装。未修改独立 iOS 发布。

## R198：番剧搜索、滚动加载与小说详情（0.18.1 已发布，公开产物已核验）

番剧保留「Bangumi 搜索／聚合搜索」双入口。Bangumi 独享资料筛选，依据上游偏移和 `hasMore` 自动分页；聚合只显示启用播放源的少量预览，以「全部／有结果」切换显示，点来源进入独立完整列表并滚动续页。推荐、漫画站内目录、小说发现、作品评论和 LK 消息等改为接近末尾自动加载；网络失败仍可单独重试。作品详情、漫画更新、合并目录和部分小说账户列表使用下拉刷新，不把显式同步、应用更新和错误重试当作普通刷新移除。

参照本地 Mixn `SourceBookScreen.kt` 和两张截图：小说封面旁排列阅读、收藏与路线／下载操作，下方分「简介／评论／章节」；默认进入章节，卷条目同一行显示章节数、下载图标和展开箭头。保留原阅读锚点、缓存目录及下载权限边界。

`flutter analyze --no-pub` 零问题，11 个相关测试文件 **144 项通过**。原 API35 保数据 `install -r`，候选 `Triomi-R198-emulator-acceptance.apk` SHA-256 `37560f22cb052b378f6bbf4ad926d99a96484105f11105b144ff0b60e4935b32` 与设备安装字节一致。实测 `Conan` 从 Bangumi 首屏滑到「已经到底了」；在聚合中切「有结果」、打开 7sefun 完整列表并返回；原缓存《年度最垃圾伪圣女》可切三栏并展开 169 章。该小说在线资料及收藏读取失败，缓存仍可看；未将外站失败记为通过。等待用户试用确认，不提交、推送或发布。

书架试用修订：保留封面、书名、作者、来源、简介及标签，移除卡片下方的下载状态、阅读进度和快捷操作。点卡片仍进详情；上游返回空目录时保留本地已下载章节。27 项定向回归通过，修订 APK `Triomi-R198-shelf-preview-acceptance.apk` 已保数据覆盖原 API35，安装 SHA-256 `8a9c60d28f8476d2774af1901ab29d0fb630561e04562b00dc369f299b7b9614` 一致，实际打开《年度最垃圾伪圣女》详情确认续读及下载入口仍在。未发布，等待试用确认。

用户通过模拟器试用后批准发布。对外版本 `0.18.1`，安装比较构建号 206；走现有 Android／Windows 正式发布流程，不改独立 iOS 发布。正式产物与试用 APK 分开核验。

[0.18.1 公开发布](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.1)，冻结源码 `72c2786eebd734707a0aea19fbbf3ce86bba11f2`。正式发布 [44262705927](https://github.com/HyperionHXH/triomi/actions/runs/44262705927) 的 Android、Windows 原生播放回归和发布均通过。五个公开文件完整回下载，原始字节 SHA-256 与 GitHub 摘要及 `SHA256SUMS.txt` 一致；官方 CDN 分段传输中的超时已续传恢复。

APK **163410020 字节**／`1574a27c6d7fd404ebb7fe51f644a142eae2a6ed547e0393e0ab2446a968ad96`，核对原包名、版本 `0.18.1`／206、原单一 RSA4096 生产证书 `731ecd30238ecc5b58ab739df0022eb9e1d8ed9a8c30b731fc9409baf8adf309`、v2 签名和 Mihon ABI 128 项。Windows ZIP **290325291 字节**／`257d7cca7167033cf155271a824b93a600b717e3e574581177ebe0b0d5dd0dec`，466 成员逐一符合更新清单；MSI **272850968 字节**／`6ddf5de82cbd49ba17ec8c99e80e281569f8210c65b0e3e5fe5842b3dc3d6acf`，只读核对 `0.18.206` 及原升级标识，未执行安装。APK／ZIP 已知凭据值和私钥／调试文件名扫描零命中；44 个独立 iOS 资产 ID、大小及摘要不变。

标签 CI [44262705039](https://github.com/HyperionHXH/triomi/actions/runs/44262705039) 为 **2029 通过／2 失败／1 跳过**：远端书架和漫画更新测试尝试点击已移除的刷新按钮。`902728f6db` 仅将两处测试改为实际下拉手势，保留请求、等待状态及失败恢复断言；两文件 12 项通过。主分支 [复跑 CI](https://github.com/HyperionHXH/triomi/actions/runs/44264986890) 四个任务全部成功，**2031 通过／1 跳过**，静态分析无问题。发布标签与正式文件未改。

## 当前请求：R197 阅读与聚合搜索精简（0.18.0 已发布并完成公开文件核验）

对照用户两张截图及本地 Komikku `ReaderSettingsDialog`、`HttpPageLoader`、`ReaderViewModel`、`MangaScreen` 和 `SearchScreenModel`：阅读器改为紧凑的「阅读模式／通用／滤镜」三页签；漫画不再设置屏幕方向或固定预读张数。打开正文立即自动逐页预读后续章节，随换章推进，48 MiB 会话图片预算，保留靠前页，取消旧任务；不写进度，不替代离线下载。小说底栏仅保留前后章操作图标，目录与文字样式通过右上角菜单进入。

聚合搜索对所有启用且支持搜索的同媒体来源发送普通关键词；漫画标题、作者及标签均走该入口，不强制插件识别题材 ID。Komikku 的聚合搜索也用普通查询和来源默认筛选；站内原生筛选是独立入口，各站仍自行决定可搜索字段。移除范围选择、漫画题材按钮及重复 Bangumi 标题；「全部／有结果」只改变显示，番剧资料筛选迁入搜索。Mihon 原始状态保留给扩展，界面显示可识别的连载状态，不输出未知数字。

移除来源诊断中心及其路由和实现；移除漫画详情上的重复路线、资料编辑、复制、追踪绑定及同步预览菜单，保留独立管理入口及既有数据。三类详情正文内直接选路线；路线的添加入口选择媒体后复用全源搜索，详情预览不自动添加，返回保留结果，独立加号确认。精简通用设置、各模块设置和阅读菜单重复说明，重要操作确认不删。

本机 analyze 零问题、全量 **2027 通过／5 跳过**（含真实路由栈预览再添加、两章顺序预读且切章复用数据）；Android 验收构建保数据覆盖原 API35，MangaDex 实搜《烙印勇士》，详情实见「连载中」，打开 1/88 并切换三个阅读设置页签。Windows Release 本机构建成功；当前会话无专用桌面接口，不将构建或 widget 回归记为 Windows 实点验收。正式双端构建及公开核验另记。

版本 `0.18.0+205` 的 Android 验收 APK 在原 API35 上 `install -r` 成功，安装文件与本机包 SHA256 均为 `ed7f37f5aa6df1f620b594935fa6ce6dfff18b98d5f58cd50711155fbb6dee99`，不是生产签名发布包。Windows 对应构建 `triomi.exe` SHA256 `f4c710c32d0e2378ff72994356d98619e3e97eab27d4722427b8ebb71e7c0395`。按授权走现有 Android/Windows 发布工作流，不改 iOS 标签或资产。

[0.18.0 公开发布](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.0)，冻结源码 `aa98ac020c683b6e6f39839204c8b25bb9c2654c`。标签 CI [44248941174](https://github.com/HyperionHXH/triomi/actions/runs/44248941174) 全部成功，**2031 通过／1 跳过**、analyze 无问题；正式发布 [44248944500](https://github.com/HyperionHXH/triomi/actions/runs/44248944500) 的 Android、Windows 原生播放回归和发布均通过。40 个独立 iOS 资产的 ID、大小及摘要未变。

五个公开文件均已完整回下载，原发布传输较慢时改用校验 `Content-Range` 的官方 CDN 分段续传；按原始字节计算 SHA-256，全部与 GitHub 摘要及 `SHA256SUMS.txt` 一致。Android APK **163475556 字节**／`81dc032f3d938feb94d8258fa42230b49eb5f0cd8e7f5d5574f374d5a73ff993`，实读包名 `io.github.hyperionhxh.triomi`、版本 `0.18.0`／205、原单一 RSA4096 生产证书 `731ecd30238ecc5b58ab739df0022eb9e1d8ed9a8c30b731fc9409baf8adf309`、v2 签名及 Mihon ABI 128 项通过。Windows ZIP **290327367 字节**／`7f41539f80e7d5f5b1f6500a99c99b7256f6696fc2e8660561a61181e7381ba8`，466 成员大小与摘要逐一符合更新清单；MSI **272826392 字节**／`204048c410faa1e916e1060aff90f3f125243420ab8b0800275655d7d2b4269b`，只读验证产品版本 `0.18.205` 和原升级标识，未执行安装。APK 626 成员及 ZIP 466 成员的已知凭据值、私钥文件名与调试文件名均零命中。最终 API35 验收包上，《烙印勇士》标题和 `Adventure` 标签均实际发起聚合关键词搜索并返回作品；「资料筛选」只在番剧搜索中打开。此处不把 Windows 原生播放回归记为本轮桌面 UI 实点验收。

## 当前请求：R196 全局漫画阅读、补完路线、来源诊断与弹幕优化（0.17.0 已发布并完成公开核验）

漫画阅读新增可选宽页拆半/顺序、旋转、封面单页/双页交换、宽图放大与起点、条漫宽度/留白/间距、点按布局/反转、章节筛选及跳过、电子墨水闪屏、全屏/刘海/常亮、长按操作、竖向滑杆和自定义颜色混合。全部沿用全局 `reader.manga`，不恢复每作品覆盖；夜间遮罩算法与已确认的双指阈值不改。原图页码不变，SQLite v15独立 `mangaPart` 记录半页，旧记录按方向恢复；备份携带该字段，WebDAV仅含半页锚点时使用协议v2，让旧客户端拒绝而非静默丢失。尺寸晚到按原图/半页重映射，捏合期间延后布局更新；最后原图第一半不提前标整章已读。

新增“我的 → 跨媒体补完路线 / 来源诊断中心”，作品详情可加入路线；路线以来源/远端ID/媒体类型区分，独立完成标记、排序、下一项、导入预览和删除墓碑，不改书架或阅读进度。来源诊断仅显式单来源搜索，无自动探测；结构化错误分类、取消丢弃迟到结果、有限历史，导出不含关键词、原始URL/错误/凭据，来源ID摘要化。

验证：首轮阅读/路线/诊断整合87通过、4失败；失败原因分别为重复文案断言、旧组件key及同毫秒测试时序，已修为消费者结果与可控时钟，12项定向复验全通过；布局/缩放/恢复/备份42项、半页双设备同步与v13文件迁移24项通过。此阶段analyze零问题。弹幕完整来源/匹配/设置/菜单84项通过，保留真实季度身份与唯一集号条件，新增无数字元数据时仅识别完整“第02集 / EP02 / 02”标签，不猜季度、特别篇或同号版本；播放器栏增加来源/匹配直达入口。后续章节筛选接线的定向与最新整包验证继续，不把前述结果写成最终全量通过。

原API35验收AVD按既有数据启动；首轮Android验收包163806704字节、SHA256 `ed8dd84f648f2af959592527f81d11b24d411723e80ef5ff57e5677309be2211`，仅 `install -r` 成功，已实际进入“我的”看到两个新入口。该包早于弹幕与目录筛选收尾，不称当前最终字节。当前工具清单无专用Windows桌面控制接口，尚不能完成要求的Windows实际界面验收；不使用替代桌面自动化绕过，不提交/推送/发布，保留0.16.1已发布资产不变。

R196最终源码验证：全量 **2040通过 / 5平台条件跳过 / 0失败**，analyze零问题。前轮2023/5/17失败保留：旧库夹具未移除新 `histories.manga_part` 或缺失历史表、尺寸晚到在手指未离开时重建缩放层、资料页测试未等滚动完成。已修历史夹具与实际消费者，尺寸只在宽窄分类真正改变布局时重排，并等待全部手指离开且不在放大状态；不修改已确认阈值。修后迁移/手势/恢复32项、profile导航5项、目录筛选与连续阅读2项通过，随后全量通过。

最新验收APK **163806812字节 / SHA256 `d62ac4457fa9f35d218e9b61579fedcb1c713b11ea6dc8c17f04ba85e36a02a4`**，原API35 `install -r`、设备安装hash一致，单debug验收证书/v2验证；不是生产签名发布。Windows最新release构建成功，triomi.exe 485376字节 / `6f7be3e8828c3ca080803d536e4b9de8807c1dee8610a35d9fd36b091272dd04`；同时跑测试时sqlite3.dll占用导致的一次构建失败保留，测试退出后串行构建成功。源码1377文件/APK626成员/Windows467文件已知账号值及编码扫描零命中；本机没有生产签名秘密，未声称扫描不可取得的密钥。

Android实际普通入口补验：原MangaDex漫画真图、原生双指放大/还原保持1/23，按原RTL方向滑动到2/23；全局分页拆分开关独立强停重启保持。系统选择器导入1章2张标注图片的CBZ，真实像素先显示 **2/2·右半 RIGHT HALF** 再 **2/2·左半 LEFT HALF**，不增加来源页数；独立强停后书架继续准确恢复左半。路线临时创建→加入原未收藏缓存漫画→独立完成→强停保留1/1完成，随后只删临时路线；诊断中心显式匿名Bangumi搜索1次实际2条/687ms，真实导出解析成功且不含关键词，随后仅清本次诊断历史。临时本地导入通过UI完整移除、主机/设备CBZ删除、拆分开关还原关闭，原夜间设置不动。截图和结构化证据见[R196验收记录](delivery/evidence/R196-reader-routes-diagnostics.json)。

发布门槛仍 **partial**：缺专用Windows桌面控制接口，不能完成桌面真实读图/路线/诊断/新弹幕栏旅程；Android新弹幕栏真实视频和更广模式组合也未冒称通过。保持未提交、未推送、未打标签、未发布；现有0.16.1公开资产与独立iOS工作区不变。上述源码与构建通过不等于全部平台验收通过。

R196继续实播发现并修复：7sefun两条各28集列表的同号剧集被旧全目录判重当成歧义，导致弹幕只要求手选；现只在当前来源/当前播放列表内判唯一，列表内真重复继续拒绝。新增消费者回归及播放器恢复16项通过，改动文件analyze零问题，Android/Windows重建成功；前述2040/5全量发生在该最终小修前，不混写为最终小修全量。最新验收APK163823196字节/hash `ff6495710def1679375875cb3a53e8ea51a144f6a2f476c661e0309654e866d7`，保数据安装、设备hash与单debug/v2证书一致；Windows AOT app.so17597320字节/hash `d759b8d6bc97f856bb3f331a19bea1a99871f786ba6b0cd2de9de77d4576ac3f`，不是旧构建。

Android最新包真实普通入口7sefun《葬送的芙莉莲》列表4第01集恢复6:05/25:59，自动B站7408条/Animeko83条，真实视频上多色弹幕目视；切第02集自动B站5700条/Animeko30条。关B站保留Animeko83条，再启用还原原全部来源。Gamer实际超时独立保留，视频不受阻；新栏入口竖屏可用，横屏真视频右侧面板可滚动并关闭，退出恢复普通竖屏。此前“Android新弹幕栏未验”已被本条补齐，不再列为阻塞；Windows专用桌面接口缺失仍使双端门槛未通过，因此保持不提交推送发布，证据统一追加至R196 JSON。

用户已选择“恢复专用桌面控制接口后由助手继续实际操作验收”，未授权跳过Windows验收或改为仅构建通过。当前会话可用工具仍未提供该接口，助手不能自行恢复外部桌面工具会话；继续保留两项发布待办，不以待办提醒替代真实验收。接口恢复后从当前Windows最新Release继续，不需要重新开发或改已验证的Android参数。

R196 Windows专用接口已由用户恢复，实际验收已执行：7sefun单次诊断真实2条/433ms、脱敏导出无关键词、仅清本次历史；跨媒体路线加入原缓存番剧与漫画、漫画上移/独立完成、下一项切回番剧，正常关闭重开仍1/2完成及原排序，下一项准确打开对应详情，临时路线已删除。真实导入4张标注图CBZ，Windows显示2/4左半→右半，新进程继续准确右半；双页实见第3/4张并排，宽图关闭拆分后整屏。临时导入与源CBZ已移除，拆分/双页/封面对齐还原，不改夜间模式。一次窗口在重启后书架阶段消失原因不明，重开恢复成功，不隐去该观察。

Windows最新Release真实播放DM84旧非零检查点及7sefun第一季列表4第01集；画面与多色弹幕目视，新栏直达右侧匹配面板。自动B站7412条/Animeko83条/Gamer3001条，关B站另两池保持，再启用还原原全部来源；关闭应用并释放桌面控制。此前“Windows接口缺失”状态由本条取代，双端本轮主要用户旅程门槛已通过，不等于所有硬件/全站/所有设置组合穷举。按原授权进入共享点版本 **0.17.0**（安装比较构建204）提交推送与远端正式签名构建，独立iOS工作区/已发布资产不改；公开字节尚待发布后核验，不提前称发布完成。

0.17.0已冻结并推送源码 `534c11f43a2b520e112b1f07916604b15a100d71`，标签 `v0.17.0`；正式release任务 `44225846344` 与常规CI `44225844010` 正在执行。APK生产签名仅远端既有凭据，不借本机验收debug身份；公开产物大小/摘要/生产证书/Windows成员清单将在真实下载后记录，尚未称通过。

0.17.0正式交付核验完成：冻结源码常规CI `44225844010` 全部成功，**2045项通过 / 1项平台条件跳过**，analyze零问题；正式release `44225846344` Android原生产签名、Windows原生播放回归/ZIP/MSI及publish全部成功。五项公开文件完整回下载，大小/GitHub digest/SHA256SUMS载荷摘要一致；第一次1800秒下载超时保留为传输记录，官方CDN续传每段Content-Range及最终完整SHA校验通过，未替换公开资产或版本标签。

公开Android APK **163836448字节 / SHA256 `05f6941b47672132902a1d8e763080962e8903420fa63bf3553f01418d954f81`**，正式包名/名称、0.17.0/204、原RSA4096生产证书 `731ecd30…`、单签名/v2及Mihon ABI128均实读验证；本机副本 `D:/noval_and_manga/Triomi-0.17.0-android.apk`。Windows ZIP **290370856字节 / `eee5957b7da04d36f2d604fe79be851cc06e09c72a2e571a9c0134293366f1d3`**，466成员逐一大小/SHA与更新清单一致；MSI **272883736字节 / `cd9e4aeda39c4b0996025cbca275281afd0dd47101d11e4fefe47e6f7bc60b48`**，仅核验完整容器，不冒称安装生命周期通过。公开APK626成员/ZIP466成员已知账号值/编码与私钥/debug名称扫描零命中；38个已记录独立iOS资产ID/大小/digest保持，发布列表翻页边界另查精确tag确认。旧版本资产保留。[下载0.17.0](https://github.com/HyperionHXH/triomi/releases/tag/v0.17.0)，[完整证据](delivery/evidence/R196-reader-routes-diagnostics.json)。以上收口替代前述待发布状态，不扩大为所有硬件、站点、设置组合穷举通过。

## 当前请求：R195 双指缩放仲裁修复（0.16.1，手机验证通过，已发布并完成公开核验）

用户确认夜间模式可用，本轮不修改其实现；用户报告0.16.0首次双指捏合仍容易拖出相邻页，优先级高于R194验收结论。新增真实两指逐次移动回归后，旧实现失败（比例仍为1倍）；原测试偏重双击后平移，没有覆盖从1倍开始的手势竞争。

详细对照Komikku锁定的[SSIV 66e0db195d源码](https://github.com/tachiyomiorg/subsampling-scale-image-view/blob/66e0db195d/library/src/main/java/com/davemorrissey/labs/subscaleview/SubsamplingScaleImageView.java)：按下时`requestDisallowInterceptTouchEvent(true)`，双指中心/跨度变化超过5屏幕像素进入缩放，单指平移阈值`density*5`（5dp），第二指抬起后转为剩余指平移。Triomi改为可见视口外侧唯一手势仲裁层（跨左右双页/条漫图片共享），单指5dp识别后代理真实`ScrollPosition.drag`和原生ballistic，不与父级drag竞争；第二指按下立即独占，中止并撤回先前轻微翻页偏移；缩至1倍也保持当前序列为图片操作，直至最后一指离开；最小缩放基准动态重设，避免收缩过量后的反向张开死区。仲裁层放在Scrollable外侧，避免Flutter `DragScrollActivity.shouldIgnorePointer`阻止第二指命中。

验证：相关76项回归通过，reader及新增测试analyze零问题；包含LTR/RTL/上下翻页/条漫、第一指先动第二指后落、缩小到1倍后的剩余指、取消与恢复单指、跨双页。原API35 AVD安装独立试用包、普通入口打开MangaDex第1话，独立原生Instrumentation注入两指事件，已观察截图放大与还原，原图/还原页码均1/23，剩余指拖动不翻页；新单指滑动正常到2/23。不是用户手机手感验收，仍等反馈。

电脑文件`D:/noval_and_manga/Triomi-manga-pinch-trial.apk`，162937612字节，SHA256 `4dee94ac7beaf4111b7602ef035b519f104456baa585de064d393f6d255537ed`。版本`0.16.0-reader-trial`/202，独立ID `io.github.hyperionhxh.triomi.readertrial`、桌面名「Triomi 缩放试用」，使用本地debug证书（SHA256 `0b70a330…`）签名，v2验签及Mihon ABI128通过。本机没有生产私钥，不借远端发布任务取得签名；故独立包与正式版共存，不覆盖/清除正式数据。`triomiReaderTrial=true`为显式构建参数，普通构建ID/名称不变。没有提交、推送、建标签或发布，pubspec正式版本不变；用户确认后再走正式构建发布。

用户已安装上述试用APK并明确反馈「这个手感对了」，授权编译、推送、发布。本次保留手机验证通过的手势源码和夜间模式，不再调参数；Android/Windows共用修复，以点版本`0.16.1`（内部构建203）正式发布。正式任务不传`triomiReaderTrial`/`triomiAcceptanceSigning`，继续原包名、名称和生产证书；试用包保留不删除，独立iOS发布不改。以下新增正式检查与产物核验结果完成后补录。

正式发布前全量2009项通过、5项平台条件跳过，analyze零问题；文本编码、UI文档漂移和交付一致性检查均零错误（交付一致性保留35项历史模板警告）。源码1512文件及原试用APK已知账号值/编码扫描零命中。已冻结经用户确认的两份手势源码SHA256，正式发布只变版本与生产身份，不变阅读操作。

冻结源码`9132fd7`已推送并创建`v0.16.1`；常规CI44018980820四项job全部成功，正式发布44018987067的Android、Windows原生回归/打包及publish全部成功。公开回下载首次因本机传输缓慢超时，未将未完成的文件算作摘要通过；正在保留已有文件并按HTTP Content-Range校验分段续传，最终生产签名/五项完整摘要/Windows成员清单完成后再补录，不改发布文件或版本标签。

公开Android APK已完整回下载并匹配GitHub摘要：162950828字节，SHA256 `977eb0e64e73caa9c6a6caaa8b44f0d425a50e3b8e2749eff799f675e8cf6f2d`，实读原正式包名/0.16.1/203，原生产证书验签通过，Mihon ABI128通过，626成员已知账号值扫描零命中；电脑副本`D:/noval_and_manga/Triomi-0.16.1-android.apk`。Windows完整字节核验继续，Android通过不等于双端全部通过。

最终核验全部完成：五项公开文件完整回下载，文件大小/GitHub digest/SHA256SUMS三方一致，Windows ZIP466成员逐一匹配更新清单。ZIP290245903字节/SHA256 `aee3c6ba9e91456fa919c75e186d6ff974e63c94a897b08621e7a1b867fc87a5`；MSI272785432字节/`105728beb768b62e894faec0f07496561a2ea7fd9dd0caebe2d95e69b0239065`。16个独立iOS发布资产ID/大小/digest未变；源码1512文件、公开APK626成员及ZIP466成员已知账号值/编码扫描零命中，无私钥/debug产物名称。Android原生产证书、正式包名/名称和ABI128通过，无readertrial身份。MSI仅核验完整容器字节，未执行安装生命周期。首轮下载超时保留为传输限制，经官方CDN分段续传完成，不改公开产物、冻结标签或经用户确认的源码。[下载0.16.1](https://github.com/HyperionHXH/triomi/releases/tag/v0.16.1)，[最终证据](delivery/evidence/R195-pinch-production.json)。

## 当前请求：R194 漫画缩放手势与夜间亮度（0.16.0+201，已发布并核验）

按用户反馈重做阅读内缩放：原先只有 `InteractiveViewer`，与翻页抢手势，双击无法放大、放大后拖动会把整页滑走、也不好缩回。现改为每页独立缩放层（`MangaZoomView`），对齐 Komikku 的操作——双击放大到设定倍数、再双击回到原始大小，捏合保持手指焦点缩放，上限 5 倍，平移被限制在图片边界内不露底色。放大期间翻页手势明确让位（`PageView`/条漫列表改用不可滚动约束），单指拖动只平移图片；点按左右区域先平移，到边界才翻页，翻页后放大状态自动复位，不会把倍数带到下一页。设置面板新增「缩放与双击」：允许放大、双击开关、1.5–4 倍、无/快/标准/慢四档动画。

新增全局漫画夜间模式：开关 + 100/80/60/40/20/10% 预设与 5–100% 滑块，全部写入既有全局 `reader.manga`。实现方式是阅读画面上方的黑色遮罩，因此可以压到低于设备最暗亮度仍保留可辨识度，且**完全不修改系统亮度**——退出阅读不需要恢复，也不会残留；不做蓝光色偏，与图像滤镜互不影响。

版本策略调整为：跨 Android 与 Windows 的更新只用点版本（本轮 `0.16.0`）；只有单端单独改进才追加 `+N` 构建号，`pubspec` 仍保留单调递增的构建号供 Android/Windows 安装器比较。
真实设备（`triomi_r174_network_volume_storage`，`install -r` 保数据）已在正式入口验证：MangaDex 第1话第1/23页双击放大，隐藏控制条后页面band由432–1965变为放大后可移动范围，再双击回到完全相同的432–1965；放大后拖动使页面band移动而页码仍停在1/23（没有误翻页）；默认从右到左模式下，未放大时点左边缘由1/23到2/23。夜间模式20%把同一页同一位置的画面均值由154.6压到30.9（比率0.20，与80%黑色遮罩一致），而 `settings get system screen_brightness` 全程保持102；`force-stop` 后重启仍保留夜间模式与20%预设。测量来自截图解码与无障碍节点，不冒充人眼像素验收，也不声称其它页面/来源同结论。证据见[R194 JSON](delivery/evidence/R194-manga-zoom-night.json)。

[发布43998450696](https://github.com/HyperionHXH/triomi/actions/runs/43998450696)的 Android、Windows 与 publish 全部成功，[v0.16.0](https://github.com/HyperionHXH/triomi/releases/tag/v0.16.0) 为正式非草稿版本，冻结源码 `dfdd23b` 未移动（附注标签已解析回该提交再核对）。五项公开文件完整回下载，大小/GitHub digest/公共 SHA256 三方一致，Windows ZIP 466 成员与清单逐项一致；APK 实读 `0.16.0`/构建 201、原生产证书 `731ecd30…` 验签及 Mihon ABI 128 通过，15 个独立 iOS 发布资产逐一保持。公开 APK 162,950,828 字节/`25ae9f8c`，ZIP 290,246,135 字节/`cee104fa`，MSI 272,756,760 字节/`3312df51`。已知账号值与编码扫描：源码 1511 文件、APK 626 成员、ZIP 466 成员零命中。MSI 仅验证容器字节，未执行安装生命周期。


## 当前请求：R193 新issue与漫画全局阅读体验（0.15.6+200，已发布并核验，#9已解决）

最新[#9](https://github.com/HyperionHXH/triomi/issues/9)要求Android按Home不必强制弹小窗。播放设置的「播放偏好」新增“离开应用自动画中画”，默认保留旧行为；关闭写入既有`player.controls`，后续进入/设置修改仍保留，`videoPolicy.pip`消费真实保存值。手动画中画独立保留；关闭自动小窗且后台音频未启用时，继续按已有原生生命周期暂停。

漫画阅读器原入口写每作品覆盖，现阅读模式/图片适配/背景统一写既有全局`reader.mode/fit/background`，其他方向/触摸区/裁边/双页/音量键/滤镜/自动滚动/预载/缓存统一写`reader.manga`；所有章节/作品读取同一提供者。移除生产每作品API和覆盖入口，旧`reader.work.*`记录不再读取、也不自动猜哪部作品代表全局。用户可能需在新全局面板重新选择一次旧作品专用偏好，此后不随换书还原；旧数据未清理，小说与界面外观设置不被改写。

本机完整Flutter1981项通过/5平台条件跳过；首轮相关75项、增补全局换章/重进/另一作品和原生播放器策略断言通过，真实Hive关闭重开验证全部12项设置通过。助手独立API35 AVD `triomi_r174_network_volume_storage`上，生产MangaReaderPage真实本地PNG/磁盘Hive场景和生产PlayerPage实际Media3解码后菜单修改通过：关闭自动PiP按Home无pinned，重新进入仍关闭；开启再Home确有pinned。全程显式`install -r`，未运行connected任务/卸载/清数据；临时入口和媒体已移除。此为隔离真实运行，不冒称普通发布包或像素目视已验。最终正常构建、签名、公开下载与issue状态完成后补录，见[R193证据](delivery/evidence/R193-global-reader-pip.json)。

正常Windows Release及Android验收Release已构建，最终analyze零问题、Mihon release ABI128项通过；验收APK实读0.15.6/200并在5556保数据覆盖安装、普通主入口启动。此前`--no-pub`继承了临时integration_test生成注册项，正常Flutter release模式重生成后已通过，不手改生产插件列表。源码1506文件及APK626成员的现有账号值/编码扫描零命中，无私钥/debug名称；本机没有正式私钥，正式签名将由既有远端Secrets产生并核对原证书。

源码`50fc035`和`v0.15.6`已推送；常规CI43721426058全部通过，首轮正式发布43721427382的Android成功，但Windows原生WebView2首次controller-create返回`0x800700AA`，发布门槛正确阻止上传。双端release流程遗漏了既有release-windows/常规测试使用的短临时目录，现复用相同`RUNNER_TEMP/triomi-test-temp`配置，再执行原测试；不移动版本标签、不修改已冻结源码、不跳过原生回归。此错误码本身不唯一证明路径原因，修后远端结果仍须确认。

最终[发布43722621727](https://github.com/HyperionHXH/triomi/actions/runs/43722621727)的Android、Windows原生回归/打包和publish全部成功；[v0.15.6](https://github.com/HyperionHXH/triomi/releases/tag/v0.15.6)为正式非草稿版本，冻结源码`50fc035`未移动。五项公开文件已完整下载，大小/GitHub digest/公共SHA256一致，Windows ZIP466成员与清单逐项一致；APK实读0.15.6/200、原生产证书`731ecd30…`验签及Mihon ABI128通过。公开APK162852528字节/SHA256 `0e61fc9acbceb8690bcb300903d218845d86807f48f49c9cc941f977b85a26f9`，ZIP290238811字节/`a42247169e149e3ea9f1941425cc1ef0488d4495dbb9b323fd4ddce4b72f8ac0`，MSI272773144字节/`2b4d1e8b4e2e250d1b26661d8b29156d768e594128e1a7f2db778edf53f2400d`。MSI曾HTTP/2中断，原公开URL以HTTP/1.1续传后摘要通过；不将容器验证冒称MSI安装生命周期。

源码1506文件、公开APK626/ZIP466成员已知账号值/编码扫描零命中，无私钥/debug名称；15个独立iOS发布资产ID/大小/digest逐一保持。完成公开核验后才[回写并关闭#9](https://github.com/HyperionHXH/triomi/issues/9#issuecomment-6896051812)，API已确认closed/completed。实际AndroidUI与正式APK的验证边界均保留在R193证据，不声称所有手机厂商或网站已验收；本次后续证据提交不重打或替换公开资产。

## 当前请求：R192 完整修复桌面播放后再解决issue（Windows修订2，已发布并核验，#8已解决）

本轮不把网站错误直接排除：原生与独立Chromium、相同播放页/媒体、直连与现有系统代理分层对照，另以普通主程序真实画面验证。客户端已定位并修复四项根因：

- **COM所有权**：旧2023版libmpv的WASAPI热插拔在读取音频设备列表的线程初始化COM，却在销毁线程无条件释放，破坏主平台STA。独立STA进程旧DLL失败、新DLL八轮保持STA；原生五Player销毁后新来源浏览器回归修前复现`0x800401F0`、修后通过。改为SHA256固定的shinchiro Windows x64 `20261110/a61f6c3abd`，含上游[4dfee616](https://github.com/mpv-player/mpv/commit/4dfee616d0fd278b5f488726c3c13e524ebf354e)；不再依赖旧pub解码包或Flutter未来将移除的独立UI线程措施。Android Media3与iOS独立工作区不变。
- **入口导航竞争**：真实MXdm捕获旧`nav=2`失败时当前已`nav=3`；只过滤旧事件仍能遇到站点跳转与宿主DOMContentLoaded链接竞争。现按当前NavigationId处理失败，入口当前文档成功完成后只进入播放页一次；取消/真实404继续报错，不吞当前导航失败。回归覆盖入口脚本/meta跳转、取消与来源隔离。
- **Referrer策略**：Chromium页面不提供有效`document.referrerPolicy`时旧代码默认补Referer，违背meta `no-referrer`；按页面策略保留空Referer，DM84《芙莉莲》从准备超时恢复完整26:00媒体，未绕TLS或站点权限。
- **无后缀HLS**：AGE清单真实183段/1395秒，旧路径却按普通播放列表只播约8秒。将解析出的HLS MIME传到每次DesktopPlaybackSession.open，限定本次解复用格式，下一媒体清除；永久原生回归验证跨片推进及随后普通WAV仍8秒，不把首段解码算整集通过。

普通`lib/main.dart` Release（0.15.4+190/Windows修订2）已实际操作：AGE《境界触发者》第1集0:43/23:15，同窗口切第2集0:29/23:16；7sefun原列表4第53集实际画面、+80秒、暂停2:05保持，关闭应用后独立PID恢复2:05/22:43；DM84《芙莉莲》第1集真实动画/双语字幕0:34→4:04/26:00，全屏2560×1600再恢复原窗口持续播放。原设置倍速1.0x保留，原数据不清。仅主程序重启，不重启系统或工具宿主。

MXdm样本另有外部路线限制：同一旧集CDN直连HTTP200、现有127.0.0.1:7890代理HTTP403，另一个最新集CDN同代理403；独立Chromium也在0:00/readyState0并报媒体`net::ERR_FAILED`。这证明本机既有路线上的媒体访问限制，不证明整站永久失效，也不将它归咎用户网络或用偷偷切代理/放宽TLS掩盖。修后7sefun、AGE、DM84三条真实来源已恢复；不承诺任意网站、地区、账号或未来失效媒体均可播放。

本机原生生命周期两项通过（含COM/HLS/导航/no-referrer/真实失败）、播放消费者73项通过；最终全量1978通过/5平台条件跳过、analyze零问题、Python118项、编码/文档漂移零错误。正常Release与完整ZIP/MSI已构建，467成员逐项匹配，旧解码插件无残留，源码1501文件及ZIP账号值/编码扫描零命中；本机无签名私钥，MSI仅原始容器扫描。最终包独立重开《芙莉莲》4:50→5:37/26:00真帧续播通过。

远端首轮被测试缺花括号的analyze info挡住，已修测试语法；第二轮通过全量/打包后，更新器真进程回归暴露退出前DELETE打开运行中EXE的旧缺陷。预检改只读校验，替换权限仍在精确父进程退出并获得writer锁后取得；本机独立原生工具已验证成功等待/替换重启、hash拒绝、锁文件拒绝、真实中途回滚、原生失败窗口和writer争用，不跳过门槛。用户明确授权最终验证后仅发布Windows修订2并解决#8；公开字节未完成核验前不称已交付，原Android、10个iOS发布和v0.15.4标签保持。详见[R191持续综合证据](delivery/evidence/R191-windows-playback-investigation.json)的R192追加部分。

最终[Windows单端发布42786677377](https://github.com/HyperionHXH/triomi/actions/runs/42786677377)全部成功，源码`f2f0d3a3cab34e0222a0d0f5cdeea3fc352c8290`；远端Flutter1982通过/1平台条件跳过、原生播放/浏览器2项、更新器完整锁保护/回滚、analyze与118工具测试通过。[公开v0.15.4](https://github.com/HyperionHXH/triomi/releases/tag/v0.15.4)的Windows修订2五项文件完整核对，ZIP/MSI通过原资产API下载，Android复用先前已核对的相同公开字节并再次哈希；全部大小、GitHub digest和公共SHA256一致，ZIP466成员逐项匹配更新清单，固定解码DLL哈希正确、无旧插件。ZIP **290238420字节 / `3c36ba76e433fdfb5884908c70b6f798e33b7e1b66eddf76c3a310ac83fa6ecb`**，MSI **272764953字节 / `59b4ccfaa6890d3c70156f34c6b3236139c81a555a5892300c62c4c1f8e33cef`**；不把本机先前467成员包的摘要混作公开包。

实际公开ZIP完整解压后普通启动，原历史/设置保留，《芙莉莲》5:55续播并推进7:20/26:00，真实人物/石桥场景及双语字幕已目视、正常退出。公开ZIP466成员账号值/编码扫描零命中，无私钥/debug名称；MSI仅原始容器，未冒称压缩成员审计或MSI安装生命周期。原Android资产ID/大小/摘要、10个iOS发布及v0.15.4标签逐一确认未变。完成上述验证后才[回写并关闭#8](https://github.com/HyperionHXH/triomi/issues/8#issuecomment-6763796376)，状态`closed/completed`已由GitHub API确认；未宣称任意站点或报告者机器已远程验收。后续仅提交证据文档，不移动标签或重发资产。

## 当前请求：R191 桌面播放根因复查（0.15.4+190，Windows修订1，已发布）

[#8](https://github.com/HyperionHXH/triomi/issues/8)截图实际错误是`Windows source browser is unavailable`，发生在WebView2网页解析器创建、尚未进入解码。旧原生`Failed`把环境、控制器、脚本、Cookie错误统一折叠，无法从旧截图追溯用户机器的原始HRESULT；不能无证据归咎网络或宣称所有重试失败同一原因。

本机真实WebView2反馈链路：普通短目录35次连续/4次并发/10次初始化中取消重开通过；冷的较深Unicode来源目录首次controller-create失败`0x80080005`，只缩短中间路径便通过，证明本机路径依赖故障。初版同目录8.3别名在本机有效但远端仍失败，不能跨磁盘依赖短名；现改为原目录的Windows扩展路径`\\?\`（UNC相应转换），隔离比较去前缀再展开原身份。创建前检查目录属性及实际写入，不移动/清空Cookie、不换公共目录、不使用junction，不放宽TLS。按规范化来源目录共享一个environment并合并并发创建，单次解析controller仍独立，取消不关闭登录或下载。保留安全stage/HRESULT，浏览器进程退出可在重试时重建。任意路径与系统策略是否支持仍按实际错误报告，不假造成功。

审查同时确认：原`VideoController.waitUntilFirstFrameRendered`是controller生命期一次性Future，不能证明后续每集准备好；线路切换只推进resolve代次但外层用load代次发布，旧线路失败可能覆盖新线路；切集在查本地历史期间没有立即取消旧浏览器。现在`DesktopPlaybackSession`统一串行stop/open、每媒体就绪/取消和致命错误；切集立即撤销解析，线路sheet及异步进度保存按当前代次生效。Android仍为Media3，不新增解码器。

对照只读Kazumi `02afdabf72af7eee04a7403786ee60236701086c`：WebViewVideoSourceService复用浏览器、串行解析、取消旧请求；VideoPageController以AsyncSession隔离过期结果，PlayerErrorMapper不把所有日志当故障。学习所有权/阶段分离，不复制其1500MiB默认缓存、窄字符串错误匹配或全局会话；Triomi保留128MiB有界缓存和来源隔离。Microsoft[进程模型](https://learn.microsoft.com/en-us/microsoft-edge/webview2/concepts/process-model)确认同目录环境共享浏览器进程且配置须一致。

实际生产PlayerPage受控实跑通过：深层独立来源目录→真实WebView2网页→视频解码1625ms→同页下一集→真实404显示失败→退出独立重开3次继续解码。永久原生测试覆盖深路径、连续/并发/初始化取消、实际Dart resolver、Cookie保留/来源隔离、失败阶段，以及第二媒体等待自身HTTP字节、取消旧open、暂停/正常EOF/真实坏媒体。仅本机受控网页与媒体，不冒称用户具体站点或环境已远程验收；未访问用户账号配置。完整全量、编译与Windows单端发布继续执行。

用户现场看到Edge“无法读取和写入数据目录”的弹窗，路径包含测试专用`NOT-A~`：来自本轮刻意创建“路径是普通文件”的负例，不是用户播放站。初版检查把ERROR_FILE_EXISTS当目录有效，Edge再弹原生UI；已停止自有测试宿主，生产预检改为确认目录属性及独占临时写入可用，非法路径不调用WebView2。测试不通过自动点击掩盖窗口。超时/替换回归也暴露采样idle状态可能早于新媒体载入，现依据原生on_load/on_unload顺序绑定本次媒体终止，不凭旧日志或上一文件路径猜状态。

本轮全量1978通过/5平台条件跳过；最终有序事件/超时收口后41项播放/续播/解析/媒体键/更新相关消费者通过，analyze零问题，实际原生生命周期2项通过。Python工具118项、UTF-8及文档漂移通过。此前测试同时启动多个Windows集成入口产生第二宿主启动失败，现合并单入口原生套件，不并发启动多个profile writer。正常WindowsRelease/ZIP/MSI编译成功记录将以最终源码与发布校验更新。

正常main的WindowsRelease与完整ZIP/MSI打包已通过；1482个源码/证据文件和本地ZIP468成员的现有账号值/编码扫描零命中，无私钥/调试文件名。MSI只扫描原始容器，本机无正式签名私钥，不扩大安全审计结论。本轮使用Windows单端servicing修订1，语义版本/构建号仍0.15.4+190，原Android/iOS文件和既有tag不移动；公开字节及远端原生回归另记。

[Windows单端发布](https://github.com/HyperionHXH/triomi/actions/runs/42646419110)第二次作业已全部成功，包含完整回归、正常编译/打包、真实更新器、浏览器与原生播放生命周期。当前源码`0d6e0cc763867a86d945e7f02b4e15ab14427fe3`，Windows修订1已替换原发布下载，不移动tag或Android文件。#8已[回写根因、修复与下载地址](https://github.com/HyperionHXH/triomi/issues/8#issuecomment-6754962594)，保留打开等待报告者用新包确认；不以本机夹具代替其机器验收。

公开产物收尾已完成：通过GitHub原资产API续下ZIP/MSI，五项完整公开文件的实际大小、SHA256均与当前GitHub digest及SHA256SUMS一致。Windows ZIP 255558311字节、SHA256=`e3b65896a04d58d7b8c3a5c15902dc8cfc6d7689f1c60a667b3bb9072c318e65`，全部467成员重算并匹配更新清单；MSI 244240585字节、SHA256=`8ac2af7aa214f98f9f067e5cea7475f458100bef3bfe087897b1c52f11828ca3`。清单版本190/修订1/源码均一致；Android资产仍ID724382293、162852724字节及原`eb0982e4…`摘要，实际完整字节不变，10个iOS发布资产及原tag身份保持不变。1482个源码/证据文件、公开APK626成员和ZIP467成员的现有账号值/编码扫描零命中，无私钥/调试文件名；MSI仅原始容器扫描，不声称检查其压缩成员。此前回下载TLS超时/重置的缺口现已清除，详见[最终R191证据](delivery/evidence/R191-windows-playback-investigation.json)。
### 追加：公开包真实多番剧复查，发现COM引用耗尽（本地修复，尚未发布）

本轮实际运行下载的修订1普通主程序，不是受控夹具：DM84《境界触发者》第一季第1集真实画面/字幕及时间0:00→2:13/23:15；退出重进恢复3:47；同页下一集最终1:20/23:16。7sefun第53集与AGE第1集播放页失败，DM84《葬送的芙莉莲》第1集准备超时、MXdm同作品播放页失败，全部保留，不把打开目录或0:00当播放成功。

连续退出播放器后，MXdm新来源实际报`environment-create (0x800401F0)`。原生调用栈证明主窗口线程原为STA，libmpv销毁却在该线程执行无对应成功初始化的`CoUninitialize`；多次销毁后只剩隐式MTA。永久原生回归加入五个真实Player销毁并等待依赖的延迟释放，再创建新来源浏览器，修前第1次解析确定复现同一错误。`windows/runner/main.cpp`明确选择独立Dart UI线程，隔离mpv与平台STA；不增加COM引用掩盖泄漏、不吞异常、不重试。当前固定Flutter3.47.5支持此策略，但引擎已标明未来会移除独立线程；后续升级Flutter前必须重新处理libmpv线程/COM所有权并保留此回归，不能无检查移回合并线程。

修后正常Release已构建并实际运行：DM84《海贼王》1180集真实画面0:24/23:36，独立退出重启恢复1:30并推进到1:47、动画草地/人物真实显示。MXdm《海贼王》两条线路仍失败；补保留WebView2导航状态，最终实读`9 = CONNECTION_RESET`，与COM失败分开，不无证宣称整站失效、网络无问题或全部修好。原生浏览器/解码两项专项已通过，覆盖销毁后的35连续/4并发/10取消重开；最新诊断增补的最终专项结果见综合证据。

按用户最新要求，修好并充分实播前不提交/回写issue修复结论，不关闭#8、不提交源码、不推送或替换公开资产。当前公开下载仍为上文修订1；本地修改不是已发布修复。原用户数据、Cookie、凭据、Android/iOS资产保持，不清数据。截图及结果见[R191综合证据](delivery/evidence/R191-windows-playback-investigation.json)的`postPublicationLiveVerification`。






## 正式发布：主线0.13.1同步iOS183

[v0.13.1-ios.183](https://github.com/HyperionHXH/triomi/releases/tag/v0.13.1-ios.183)已公开为Latest，精确指向`b1b119c80995eb47a54ac3e1caea3212f1e9cd92`；实际iOS[42196937964](https://github.com/HyperionHXH/triomi/actions/runs/42196937964)全部发布门槛通过：设备Release、原生桥/JSC、403项综合、70主巡检/Copy11/阅读9共90图全部哈希核验并通过8张联系表实际读取；三录像完整解码2053/579/537帧，时长886.811667/673.856667/687.713333秒，未完整观看。ffprobe实际计帧无解码错误；ffmpeg null输出另有时间戳取整重复警告，未据此声称逐帧观看。

原始IPA **13,928,194字节**，SHA-256 `e4400b203dd33b0a2378347732f534ee98dab0c8fe7d47f27b06b6e691c71b1c`，内部0.13.1+183/iOS15+/原Bundle ID，五规则与精确提交LF字节一致。GitHub服务器摘要及无认证公开browser资产完整回读一致；匿名资产API先遇403限流，改用公开下载链接成功。178—182旧Release说明及资产ID/尺寸/摘要复核未变；标签触发重复构建42214173231已请求取消，交付只依据原成功运行。证据`release_ios/42196937964/acceptance-review.json`。

Copy真实旧新章/翻页/下一章/评论及搜索三张封面本轮可见；旧17源16通过，喵趣原403继续按既有精确政策单列，未绕过验证或扩豁免。匿名JM80/80、WN20/24、EH68/25；哔咔无账号零请求，合成阅读不替代本人账号或四源图片实网。真机签名安装、第三方iCloud提供程序、锁屏/PiP及120Hz未验。主线备份/检查点/下载卡片/浅深主题/新手配置已接入，iOS无无限后台下载承诺。以下为准备与失败修复历史，不覆盖本次交付状态。


已取远端主线`1d0ac489eae89e027a1fa7b3f413757e072fe925`，相对iOS182新增4提交：便携完整备份/校验部分下载恢复、章节下载检查点/有限重试/请求取消隔离、作品级下载卡片与浅深主题、首次安装引导、正式语义版本更新器及UTF-8诊断修正。使用真实merge保留两侧历史，不逐项漏拣；版本0.13.1+183，原Bundle ID、iOS15、WebKit/AVPlayer、Keychain和现有规则能力不回退。Android前台服务不移植成iOS无限后台承诺，iOS离开前台暂停并恢复未被手动暂停的工作。

新增备份目录协议已接iOS安全作用域书签、协调读写、原文件摘要确认删除与临时租约：未选择/旧裸路径必须重新授权，不将沙盒Documents冒称卸载后保留。目录仅存`ios-bookmark:`，外部ZIP原文件仅用进程内`ios-backup:`能力；释放临时快照不删除原ZIP，删除需SHA-256及文件身份复核。原Android备份的APK成员仍校验CRC/SHA/manifest，但iOS不抽取、暂存或运行APK；书架/媒体/部分下载仍可预览恢复。Windows外部目录与最小化下载保留，iOS仍前台有界恢复。用户已有禁用账号workflow及3个私有草稿保留、不执行不提交。

验收计划：本地完整回归/analyze/Python及原平台编译，独立网络/更新器与备份/文件能力漏洞审查；真实macOS设备Release、原生桥/JSC、iOS综合与新增下载/便携备份场景、扩展主巡检截图录屏。失败必须取现场修复；最终同提交IPA下载、逐图读取、媒体解码及公开摘要一致后才发布独立iOS Release，旧资产保留。下方182交付为历史基线，不外推到本轮。

独立漏洞审查发现并修复：直接/变体HLS清单原用整包文本请求绕过2MiB预算，改为全路径流式累计已解码字节并及时关闭；泛MIME的HTML/JSON错误页原可标为完整视频，现先检查有界1KiB文件头，断点续传拼接原部分文件的头而非检查Range响应中段。真实HTTP回归先7失败、修复后通过；审查再发现resume绕过并先红后绿补齐，原正常Range暂停恢复仍通过。iOS两处备份复制原Int64.max可在验证前耗尽磁盘，改为16GiB元数据预检+流式上限；稀疏超限与书签/符号链接/原文件变化原生回归已加入，实际XCTest待云端。

本地第一轮定向备份/下载/阅读/搜索遇2条搜索夹具失败：merge后原生资料搜索已独立于规则，旧夹具仍注入规则而未注入公开客户端；同时同一tag回归被两侧重复保留。清理重复并复用相同公开客户端注入后10项搜索通过，不放宽生产取消/跨来源断言。Dart3.13.4实际允许`this._onClose`对外`onClose:`命名参数，撤回静态审查的构造器误报，不为误报改API。Python128项通过；全量Flutter运行中。

最终静态复审补充2个P2：显式重选暂停章节被`_stopped`卡住、首批部分页面公开早于评论/图片元数据缓存。两条消费回归先失败（队列不结束/评论null）后通过；显式入队复用停止任务收尾语义，章节元数据提前到首批manifest之前保存。网络安全、原生文件能力和这两处合并正确性复审无剩余可行动高中问题（仅静态范围，不承诺零漏洞）。本地初轮全量2160通过/6平台跳过/5失败，4项是主线已删除播放站搜索tab的旧合同、1项为HLS夹具仍把清单当分片字节；删除过时tab用例而保留查询取消/详情选站，并迁移真实清单流式夹具，最终全量及原平台编译正在串行复验。

最新完整串行Flutter **2163通过/6平台条件跳过**（620秒），analyze零问题、Python128通过、编码零错误；Windows debug实际编译通过（现有NuGet提示和webview_windows CMake开发警告保留）。Android初次因进程未注入SDK变量停在工具发现阶段，现按已有`android/local.properties`的`C:\Android\sdk`仅给构建子进程设置ANDROID_HOME重编译，不修改系统设置、不安装设备。新增7项iOS实际IO集成和11张主巡检截图已登记，最终Apple编译/执行和发布仍待。

Android debug随后使用已有SDK编译通过（81秒，ARM/ARM64/x64原生桥均编译；既有插件KGP未来兼容提示保留），没有安装或操作原设备数据。

首轮d94eba6/42060939231实际设备Release编译和IPA结构通过，Copy11/阅读9状态与旧17源16成功/喵趣403精确政策通过；原生测试失败阻止综合集成，主巡检23图后失败，未交付IPA。超限备份原生回归真实发现URL.resourceValues缓存旧尺寸，16GiB+1稀疏文件预检未抛且流式中途才拒绝；修正为打开O_NOFOLLOW描述符后fstat实时尺寸、原ZIP用lstat，保留原超限断言。小说“文字样式/阅读设置”菜单与底栏同文导致全页唯一断言失败，定位改弹框ListTile而不降低唯一性。修正后analyze零问题、12项生产小说交互通过；实际Apple修正待新run。

后续`37b16a6/42140100409`设备Release、原生桥/JSC、综合iOS集成、Copy11状态及四源合成/匿名元数据门槛通过；主巡检在第二个弹幕分集弹层截图前读取到此前积累的12px RenderFlex溢出，旧17源另有喵趣403和咚漫图片连接超时，整体失败且未上传交付IPA。Windows重放完整播放器→来源面板→偏移键盘→下一个分集弹层未复现溢出，仅证实键盘会压缩底层Scaffold，不能将此直接认作根因或无证禁止缩放。巡检保留原异常门槛并补充原始FlutterError布局诊断，下一次原生复现据具体RenderFlex修复；旧失败现场保留在`release_ios/42140100409/`。

诊断提交`9d20037/42153860275`实际通过原生桥/JSC、综合集成、Copy及四源门槛，原17源16通过/喵趣403保持；主巡检三组分集/偏移交互均已越过，未再次报12px溢出，具体根因仍未证实。第44张下载截图被去重协议拒绝：菜单关闭后与刚拍的展开队列画面相同，属于新增巡检状态设计重复，不是下载失败。现将原`07_downloads_settings`改拍真实漫画范围下载页并断言标题和原任务存在，保留全部70状态、原截图名、重复帧拒绝和异常门槛；Python截图协议14项通过，实际原生修正待新运行。旧运行失败不交付IPA；直连获取诊断超时后经本机既有系统代理取回完整产物，不改应用代理或TLS。

`2461001/42158824680`确认漫画范围下载图通过，主巡检到59张后又被备份授权前截图重复拒绝；`scrollUntilVisible`在“选择目录”本就可见时不滚动，画面仍与本地备份空态一致。现改为把真实“备份保存目录”明确对齐视口15%处，不模拟系统授权、不改截图去重；定向analyze零问题。该运行原生/综合/Copy/四源通过，旧17源仍为15通过、喵趣403与咚漫同一首图20秒连接超时，失败保留；不存在额外放宽网络或账号策略。

`b1996c2/42169366909`备份15%对齐仍受列表最大滚动量钳制而重复，实际空态图已读取：目录区域位于最大滚动量附近，不能继续向上对齐。改为回滚到原空态滚动量一半并检查实际offset改变；仍要求选择目录可点击。综合402通过/1失败来自测试启动按钮y=0点击未命中、设置弹窗未打开；夹具入口加SafeArea/Center和打开前命中断言，生产未改，本地保存/取消及负键盘4项通过。原运行设备Release/原生桥/JSC与Copy/四源门槛通过，但失败IPA仍不交付。

`6c90a1f/42182017321`综合iOS重新通过，备份两图与恢复预览及新手三步共67图通过；最后完成设置后350ms断言路由已销毁时仍找到OnboardingPage，尚不能区分异步保存与原生退出过渡。实际生产组件本地完成/持久化/返回回归通过；巡检改为有界等待该路由真正离场后再检查主题与后续3图，未改生产导航、存储或缩短覆盖。







## 正式发布：iOS182 资料搜索、哔咔浏览与来源恢复管理（2026-11-05）

[v0.12.0-ios.182](https://github.com/HyperionHXH/triomi/releases/tag/v0.12.0-ios.182)已公开并设为Latest，标签精确指向`a60e0fd1e9f1bf2c5d12865260b203e4330940d4`。实际iOS[42023559330](https://github.com/HyperionHXH/triomi/actions/runs/42023559330)首次完整成功：设备Release/IPA、原生桥/JavaScriptCore、398项综合集成通过；主巡检59/Copy11/阅读9共79张截图全部核验并通过七张联系表实际读取。三录像完整解码1935帧/596.943333秒、470帧/381.233333秒、538帧/351.891667秒，未完整观看录像。资料搜索不依赖插件行，搜索→详情→选播放站→选集实跑；恢复/补装/删除与大目录分页回归通过。长条快速滑动停2/176并保留重试区域，未跳底。

Copy真实API/目录/旧新章/翻页/下一章通过，搜索第二项封面仍占位，主作品和第三项、详情与正文正常。旧17源16通过/喵趣原HTTP403失败保留，仅沿用既有精确发布政策。匿名元数据JM80/80、WN20/24、EH38/25；哔咔无账号零请求。本轮没有读取或使用此前账号、Secrets或真实四源图片；分页及合成阅读通过不等于本人账号下列表和图片实网通过，真机低内存/120Hz未验。

原IPA13,823,088字节，SHA-256 `4164b4e38386b3852f551f7cec795bb83014d3e9d72069df4eed366a9c814ff9`，内部0.12.0+182/iOS15+/原Bundle ID，四规则与Git提交逐字节一致，有限私钥/GitHub-token模式扫描零命中（不等同完整凭据审计）。GitHub服务器摘要及无认证公开资产API完整回读均匹配；178—181原说明、目标和资产ID/大小/摘要未变。标签触发重复构建42036437670已请求取消，交付依据始终42023559330的原字节。未签名IPA仍需合法签名安装；先更新182，再从原兼容仓库更新哔咔1.0.4/account.v3；JM1.0.1/WN1.0.1/EH1.1.1保持。

本地完整2020通过/4既有跳过，最终面板操作39项通过、analyze零问题、截图协议14项通过；前序Python128/插件42及Windows/Android debug编译通过，无设备安装。插件7c6b7db/1.0.4已公开、目录与安全CI通过。旧41987931791网络失败保留；42014043954输入连接与双选集器定位两处测试问题均先红后绿修正后取消；中间42020446096资料9项通过，唯一Copy用例在执行规则前WebContent进程未启动、触发30秒load超时，保留该失败，不扩大超时/豁免或修改进程池。最终运行同一用例通过，具体模拟器调度原因仍未证实。证据`release_ios/42023559330/acceptance-review.json`及`release182-published-verification.json`。下方准备/候选章节为历史记录。

## 新增请求：番剧资料搜索0来源（2026-11-05，合并验收中）

云端接续：c98a67f已推送并启动42020446096，输入修正相关39项及全量2020通过/4既有跳过。旧42014043954的三张新增资料流程图已捕获，但第20张后清理时按类型查找选集器遇详情页内联与弹窗两个实例而失败；生产流程本地精确复现Too many elements。仅将巡检清理限定BottomSheet内唯一选集器，等待该弹窗消失；扩展生产UI回归确认详情及内联选集器仍在、滚动可点击第二集后真实播放器参数与资料身份保持，39项/analyze/review通过。旧运行完成视觉诊断上传后取消，避免重复实网，失败不能算通过；最终提交需包含该清理修正，实际验收仍待完成。证据`release_ios/42014043954/episode-sheet-*`。

对照只读主线`triomi-main@19554d6`确认不是iOS专用分支遗漏：两边资料搜索均依赖已启用的`bangumi-anime`规则行，而推荐和资料详情已使用独立公开客户端。规则缺失、停用或备份恢复仅有来源信息时，搜索过滤得到0来源；生产SearchPage隔离先红确认HTTP请求为0。现资料搜索复用推荐/详情的`bangumiPublicClientProvider`，保持资料身份、公开网络路由、筛选和取消；播放站仍限制为同媒体已启用的content来源，用户进入详情后才选站和剧集，不从资料推导视频地址。来源页说明资料搜索独立于规则启停/移除。

新增9项生产UI与既有搜索/详情共30项通过，完整本地2011通过/4既有跳过，静态review无可行动新问题。无账号单次默认镜像POST返回HTTP200/20条动画资料，只证明该次上游可用。原生Windows集成8通过/关键词变更1失败保留，原生重跑遇用户运行的主线实例而安全停止本测试，未关闭用户应用或绕过单实例。c567606已推送，iOS42014043954实际397通过/1失败：第二次测试输入仍发old而非new。按集成绑定registerTestTextInput=false本地精确复现；搜索正常unfocus后测试绑定缓存同一Editable，直接enterText未重建连接，延长等待无效。仅修测试操作先点击输入框、泵帧并断言焦点/控制器文字，保留old/new顺序、取消及迟到响应断言；新增独立未注册输入绑定回归，相关39项通过、analyze零问题、review无新问题。生产搜索无需额外变更；实际修正iOS仍待验收，失败运行不交付IPA。资料结果/详情/选站后选集3个必须原生截图已接入。证据`release_ios/42014043954/`及`release_ios/reader-ports/host182-fixes/anime-*`。

原182/a045ca8云端41987931791第一次389集成及视觉通过、WN发现连接20秒超时失败；单次同URL正常TLS诊断41997744274返回200后才同提交重跑一次。第二次实际389项综合及主视觉通过，旧17源15通过/喵趣既有403与咚漫章节20秒接收超时2失败；Copy在已读旧/新章后请求下一章时network失败，6图完成。四源匿名元数据WN20/24、JM80/80、EH57/25通过，哔咔零请求。精确失败报告保留于`release_ios/41987931791-attempt2/`，没有交付IPA或再重跑旧提交。单次macOS诊断42012383089对咚漫原失败章节及Copy下一章数据/评论各GET一次，均HTTP200、Copy两接口APIcode200；不据此冒称旧运行通过，也未修改超时/TLS或新增豁免。按用户要求先完成本地修复/测试才推送c567606及编译；Windows/Android debug构建通过且不安装。182尚未发布，正式客户端仍181；插件1.0.4已公开。

## 当前请求：182哔咔浏览与来源备份恢复/删除修复（2026-11-05，验证中）

用户确认181可登录，但discover失败；另报告恢复后旧插件不可用且无法删除。未重复登录或请求漫画图片。生产规则隔离回放确认单页目录也走`slice`的总页数200限制，普通大型目录在第一页即失败。哔咔1.0.4将单页分页结构校验与全量章节/图片遍历预算分离，仍保留200页/20,000项全量额度、错误页号和非法数据拒绝；原account.v3契约保持，181亦可使用规则更新。大目录discover/收藏/search和失败路径通过生产JS回归。

来源备份默认已不含代码，仅显式选择才导出；恢复默认不导入代码且不覆盖本机已有规则。本轮保留这套主线语义，新增requiresHost兼容预览与明示跳过不支持的规则代码，书库/进度/历史仍恢复。真正堵点是无代码的来源元数据保留旧版本号，目录安装器既按版本拒绝同版本/旧标签，又把空规则当原生适配器拒绝；现允许经目录校验、显式安装补全非原生占位，保留CAS/类型/摘要/宿主检查、已安装代码仍禁止降级。iOS不提供APK执行/恢复开关。失败来源有独立移除按钮与确认，保留书库历史下载；真实原生适配器不可删除，随包JSON可删除且不自动复活，删除成功才释放JS实例。

应用升0.12.0+182，插件1.0.4，定向43+39通过；目录占位六项修前失败日志保留。本地完整2002通过/4既有跳过、analyze零问题、Python128通过、Windows/Android debug编译通过且未安装设备。代码review未发现可行动新问题。新增实际iOS备份恢复/目录补装/删除界面4项集成，哔咔11项新分页用例沿用实际WebKit路径；云端及182发布仍待实际结果。插件7c6b7db已推送，42项Python、目录41987446969/安全41987446961双CI通过，公开1.0.4字节SHA-256 `6ba2566413083b0421020a30c40ac851df97018d9fe97c01685d79d763ff7311`与目录匹配。首次插件41987242090因本机CRLF/Git LF摘要差异失败，已按提交LF字节重生成索引修正，不改规则版本或冒称失败通过。既有私有账号草稿保留不执行、不提交，未读取账号或使用Secrets。证据`release_ios/reader-ports/host182-fixes/`。

主线对照为只读`triomi-main`提交19554d6：同样默认不含规则代码、恢复后建立停用来源元数据且不覆盖本机；但其空占位补装与失败项移除也有缺口。因此本轮保留主线数据语义，在iOS上补齐兼容恢复、重新安装与删除操作，不承诺任意历史插件代码自动兼容。

## 181发布后：授权测试账号登录通过（2026-11-05）

用户提供并授权一次实际账号验收。直接测试进程到官方接口连接超时、未收到HTTP；无凭据HEAD检查发现本机已有Windows系统代理可以收到官方响应后，使用该既有代理调用未修改的181生产`PicacomicClient`/`DioSourceHttpClient`，一次登录HTTP200且有效会话写入纯内存存储，另一实例内存恢复成功，带认证分类GET为HTTP200/47项。随后logout清空内存存储和一次性回环凭据，测试进程退出；没有把账号、密码、token写入文件、日志、GitHub Secrets或证据，没有设备安装或应用数据变更。临时测试入口删除，只保留固定字段脱敏结果。

这是Windows隔离环境的真实账号/官方接口证据，确认181在本次既有代理网络路径可登录；不是实际iOS Keychain、用户原设备网络或四源真实图片验收，也不能反推原设备400具体原因。无需新增应用/插件版本或重复构建。公开交付仍为181/哔咔1.0.3；下面发布当时“真实账号未验”为历史状态，以本次有限实际验证补充。脱敏证据`release_ios/reader-ports/host181-fixes/private-account/sanitized-os-proxy-result.json`，直连超时另记`sanitized-result.json`。

## 正式发布：iOS181 哔咔登录协议与错误诊断更新（2026-11-05）

[v0.12.0-ios.181](https://github.com/HyperionHXH/triomi/releases/tag/v0.12.0-ios.181)已公开并设为Latest，标签精确指向`fc47a2a0becdbc6a7c1c4182c2b5af178e265f6d`。[41949380542第2次尝试](https://github.com/HyperionHXH/triomi/actions/runs/41949380542/attempts/2)成功：设备Release/IPA、原生桥/JSC、374项实际iOS集成通过；56主巡检、Copy11、阅读9张截图共76张全部核验并实际读取。三录像完整解码2089帧/225.84秒、461帧/163.005秒、694帧/168.015秒，未完整观看。Copy搜索封面本轮显示，长条快速fling停2/176未跳底。原17源16通过，喵趣原HTTP403失败保留、仅沿用既有精确政策；匿名元数据WN20/24、JM80/80、EH67/25，哔咔未登录零请求。真实哔咔账号恢复及其HTTP400根因仍未证实。

第1次尝试因快看搜索、咚漫图片连接超时失败，未交付其IPA。隔离macOS运行41960619660对两个原失败URL各一次GET均HTTP200后，才重跑同提交失败任务一次；未修改代码、超时或新增豁免。标签自动触发的重复构建41965763809已取消，交付依据始终为上述成功尝试。

直接公开该成功尝试原IPA：13,818,695字节，SHA-256 `358905e4d3b81bba3d7335ce3a367d4c266c421e3e55a2431bb70af7924beddc`。GitHub服务器摘要和无认证公开资产API完整回读均匹配，内部0.12.0+181/iOS15+/原Bundle ID、四份规则与提交逐字节一致。117成员有限私钥/GitHub-token模式扫描零命中，不等同完整凭据审计。178/179/180原Release说明、目标、资产ID/大小/摘要未变。未签名，普通iPhone仍需合法签名安装；先更新应用181，再在原仓库更新哔咔1.0.3/account.v3，只在应用内输入账号。证据`release_ios/41949380542-attempt2/acceptance-review.json`及`release181-published-verification.json`。

用户报告180哔咔登录仍为HTTP400、Copy可以，按已发生事实处理，未重复本人账号请求。完整生产Dio→系统代理→IO→真实回环socket检查确认精确Content-Type、JSON字段、UTF-8长度和签名没有被改写；独立Python登录HMAC向量匹配。两个独立参考（本地Keiyoushi及PicaComic公开提交155cf0c）登录都发送空Authorization，而180省略该头。181最小对齐此差异，不更换分流、DNS或TLS策略。它是已证实的协议差异，但随后隔离云端对照（41950070065/41950830022）表明：缺头/空头的匿名目录均401，reserved.invalid合成账号登录均400且固定分类invalidCredentials。空头未改变这组拒绝，不能认定它是用户400根因。所测正常协议能到达账号校验阶段；真实账号接受仍未验，不称登录故障已确认修复。当前交付定位为协议对齐与安全错误诊断更新。

400只将有界JSON中的已知英文错误映射为固定本地分类（账号、协议、时间）；未知JSON、非JSON及超长响应保留HTTP400失败，不回显远端message/detail或附加原始cause。成功仍要求合法token和安全存储完成，失败不写登录状态，不自动重试密码或追随重定向。应用0.12.0+181，随包/公开哔咔1.0.3要求picacomic.account.v3；179/180拒绝新版规则，须先升级应用。

先红后绿：wire旧实现6失败，修正后含真实socket的200/400/401/302及Pica生产脚本/设置/宿主共50项通过。代码和安全只读审查未发现新增可行动问题。本地完整1970通过/4既有跳过、analyze零问题、Python128通过、Windows和Android debug编译通过，未安装或改用户数据。插件8d5ed84已推送，42项Python及目录41949156021/安全41949155918双CI通过，Pica公开规则SHA-256 13c31da849375596e8926c3a031000c17050673422a9a3dcdd15c60355071e30。新增socket用例已在本次实际iOS综合测试通过，不以夹具成功冒充真实登录成功。既有私有账号workflow/relay/test草稿保留未提交、不执行、不使用Secrets。诊断证据目录release_ios/reader-ports/host181-fixes/。

## 正式发布：iOS180 与哔咔1.0.2（2026-11-04）

[v0.12.0-ios.180](https://github.com/HyperionHXH/triomi/releases/tag/v0.12.0-ios.180)已公开并设为Latest；标签精确指向`d063668fd3a906c1519963317280ce639835c504`。实际iOS运行[41837502600](https://github.com/HyperionHXH/triomi/actions/runs/41837502600)全部成功：设备Release编译/IPA结构、原生桥/JSC、364项综合集成、56状态主巡检、Copy11状态及四源/长条9状态、匿名元数据。76张截图清单/尺寸/哈希全部核验并通过联系表逐张实际读取；未见新增溢出、弹窗错误或几何图错序。Copy搜索封面仍为占位，详情/正文正常，不称全部封面网络通过。三录像分别完整解码1761帧/779.725秒、481帧/495.42秒、705帧/562.837秒，未完整观看视频。长条快速fling后截图停2/176，失败保留页面高度与重试；本地先红50请求/后绿有界请求，不能外推真机低内存/120Hz稳定性。

匿名元数据WN20/24、JM80/80、EH81/25；哔咔未登录且零请求。原17源16通过，喵趣HTTP403验证墙原始失败保留，仅沿用既有精确政策、无新增豁免。四源合成图片不冒充真实上游图片/本人账号验收。Pica精确Content-Type真实Dio adapter成功及400/401安全失败路径已在实际iOS运行；真实账号服务端接受仍未验。

插件原仓库`49e33665c69d942f6ccc67f9fb754fb475c79f9a`已公开，42项Python及目录CI41836395260/安全CI41836395394通过；22唯一ID，哔咔1.0.2/account.v2公开字节SHA-256 `2a0bfd3965c9b3d2bddae14309a1691532d8bd136618a6d05e2e9dd2a55a9898`匹配。应用本地1960通过/4既有跳过、analyze零问题、Python128通过、Windows/Android debug编译通过，无安装。

公开IPA直接取该成功run原产物：`release_ios/41837502600/triomi-ios-unsigned/Triomi-iOS-Unsigned.ipa`，13,819,502字节，SHA-256 `7d2e49d2bbeadc283c4a46628c99abbee3d5ca5be2b7d4988111ff1990310ea9`，0.12.0+180/iOS15+/原Bundle ID。GitHub服务器摘要及无认证公开资产API完整下载回读的大小/摘要/内部180版本全部匹配。IPA四规则与标签提交逐字节一致；117成员有限私钥/GitHub-token模式扫描零命中，不等同完整凭据审计。未签名，普通iPhone仍需合法签名安装。178/179原说明、目标和资产ID/大小/摘要均核对未变。

先更新应用，再在原兼容仓库更新哔咔1.0.2并在应用内登录；179缺v2会明确拒绝新规则。调试ID在客户端目录和生成器均拒绝，旧数据库/用户下载不删除。私有账号workflow/relay草稿保留未提交，没有读取/使用账号Secrets。6408806的运行41836626307因捕获请求缺少明确长度在本地发现后主动取消，修正d063668的3个真实回环握手200后重新完整验收；失败不算通过。标签触发重复构建41858741045已取消，交付依据始终41837502600。详见忽略证据目录的`acceptance-review.json`和`release180-published-verification.json`。以下179与候选描述是历史记录。

## 当前请求：iOS180 登录、长条阅读和目录修复（待云端验收）

用户报告的失败按已发生处理，没有重复真实账号登录或设备崩溃操作。隔离生产调用复现：Dio 同时收到精确 `application/json; charset=UTF-8` 请求头和冲突的 JSON contentType；长条 176 页在未知尺寸时挂载 50 个图片请求；目录按仓库条目而非唯一 ID 计数，外部调试 ID 可进入目录和安装器。当前远端 22 唯一来源，加随包 6 个重复漫画条目为 28 条报价；历史 26 不能从现有状态精确还原，不把推断当复现。

最小修复：保留显式媒体类型；长条加载/失败保留屏幕高度，已知尺寸重试保留比例；目录区分唯一来源和仓库条目，正式目录拒绝四个开发 ID（下载/执行/写库前）。xkcd 是正式编号/URL 搜索源，标题搜索明确报错，未冒充调试源删除。应用升 `0.12.0+180`，哔咔 `1.0.2` 要求 `picacomic.account.v2`，179 会提示升级宿主；JM 保留原契约。

已取得先红后绿证据：reader 初始 50 请求及目录 3 项失败保留于 `release_ios/reader-ports/host180-fixes/`；HTTP wire 成功/400/401 与既有账号共 16 项通过；目录/安装/筛选/xkcd/宿主 60 项通过；四阅读方式的晚到图片/解码失败/快速 fling 与四源生产 UI 5 项通过；独立图片失败/重试几何通过。新增 iOS 综合测试及长条三个原生截图状态，待完整回归和实际 macOS 构建验收后才发布 180。本地全量 1960 通过 / 4 跳过（543 秒）、analyze 零问题、Python 128 通过、Windows/Android debug 构建通过且未安装。公开插件 `49e3366` 已推送（哔咔字节与 `04576dd` 相同），42 项 Python 通过，新增生成器拒绝开发 ID 的先红后绿门槛；公开 22 唯一 ID / 哔咔 1.0.2 的 SHA-256 `2a0bfd3965c9b3d2bddae14309a1691532d8bd136618a6d05e2e9dd2a55a9898` 实取匹配。真实账号、低内存真机及 120Hz 帧率尚未验收，不宣称全插件永久实网可用。保留私有账号草稿，不提交或使用账号 Secrets，不改旧 Release。

## 正式发布：iOS179 Release（2026-11-04）

用户明确要求公开Release，已发布并设为Latest：[v0.12.0-ios.179](https://github.com/HyperionHXH/triomi/releases/tag/v0.12.0-ios.179)。标签精确指向已验收源码`2a25ab045a7f36b1fa15138a9eb1eef94c84731b`；直接上传成功运行41761181957的原IPA，不重新编译替换字节。资产`Triomi-iOS-Unsigned.ipa`为13,820,120字节，GitHub服务器SHA-256与本机一致：`0372ad5ccfeb057dd642e0931af44c026173b46dd1578917180fb341e23bd2e7`，另附`SHA256SUMS.txt`及安装/来源更新/验收限制说明。仍为未签名IPA，需合法签名安装。178原Release说明、目标提交和原资产ID/摘要/尺寸均核对未变。

发布标签自动触发的重复构建41812120934已取消，避免重新编译不同字节后尝试附加同名资产；成功验收依据仍为41761181957，不把取消运行称为验收成功。下方“不发布Release”为先前阶段历史，已由本次用户明确授权取代。

公开回读核验：本机直连github.com下载地址超时；随后不带账号认证，从GitHub官方公开资产API重定向CDN下载完整IPA，13,820,120字节/SHA-256及内部179版本均一致。未改TLS/代理，不把本机直连超时误报为资产缺失；证据`release_ios/41761181957/release179-published-verification.json`。

## 最新交付：R179阅读修复与原生网关候选已验收（2026-11-04）

应用源码`2a25ab045a7f36b1fa15138a9eb1eef94c84731b`已推送`feat/ios`，[实际iOS41761181957](https://github.com/HyperionHXH/triomi/actions/runs/41761181957)成功：设备Release编译/IPA打包、原生桥/JSC压力、354项综合集成（含哔咔保存/取消与负键盘尺寸回归）、原56状态、Copy11状态、四源6状态合成巡检及匿名元数据门槛通过。原17源16通过/喵趣403验证墙仍保留原始失败，仅沿用既有精确发布政策；咚漫本轮通过，没有修改规则/超时或新增豁免。

四源匿名实网：WN20/24、JM80/80、EH65/25，哔咔未登录且零请求。WN1.0.1完整列表、EH随包1.0.1合法H@H端口、JM正确还原均实际iOS合成回归；不冒称真实站点图片或本人账号通过。原仓库插件`ef7e075`的WN1.0.1/EH通用1.1.1/JM与哔咔1.0.1已公开；旧178能更新WN/EH，JM/哔咔仍需新网关宿主。

同run产物下载至`release_ios/41761181957/`：73张截图逐张尺寸/哈希验证并全部联系表实际读取，四源几何图和JM还原无错序/错误条。Copy搜索截图封面仍为占位，详情封面及正文正常，不称所有封面网络加载通过。三录像完整解码1802帧/650.695秒、328帧/584.41秒、544帧/559.725秒，未完整观看视频。IPA四规则逐字节匹配上述Git提交；有限私钥/GitHub token模式包扫描零命中，不读取真实凭据、不等同完整凭据审计。

可交付未签名IPA：`release_ios/41761181957/triomi-ios-unsigned/Triomi-iOS-Unsigned.ipa`，13,820,120字节，SHA-256 `0372ad5ccfeb057dd642e0931af44c026173b46dd1578917180fb341e23bd2e7`；0.12.0+179、iOS15+、原Bundle ID、arm64。Actions产物名`triomi-ios-unsigned`；普通iPhone仍需合法签名安装，未做真机安装或发布/覆盖Release。原178正式包保留。修复后本地1948通过/4跳过、analyze零问题、Python128通过，Windows/Android debug再次构建通过且不安装；已有私人账号草稿仍留本地、不提交执行。机器核验与视觉边界见同目录`acceptance-review.json`。

## 最新接续：修复真实阅读页漏图与H@H端口误拒绝（2026-11-04）

用户实测WNACG每章只有一页、EH每章提示图片地址超出HTTPS范围。已先复现6项失败：WN真实`document.writeln`包裹的imglist内含`[0001]`标题，旧非贪婪正则在第一处`]`结束；EH通用JS及原生图片解析器错误拒绝H@H的4443/8443等合法HTTPS端口。直接取公开HTML留于忽略证据目录，不请求/展示任意站点漫画图片、不运行网站JS。

WNACG1.0.1按静态字符串数据解包（兼容原始制表符）、引号/转义感知的平衡数组扫描，完整保留页序并剔除精确的站点收藏推广图。原始真实页面回放38个漫画图片字段全部返回，不再只返回1页；失败/重复/过大/动态表达式仍明确拒绝。EH通用JS1.1.1及随包1.0.1原生解析器只对`.hath.network`允许1..65535有效HTTPS端口；保留HTTP/账号凭据/本地地址/伪造后缀/额度/验证拒绝，TLS校验不变。五份真实图片页HTML回放通过，其中包括4443/8443。

定向回归84项全部通过：23页WN包裹/裸数组、EH23页跨10/10/3章节与端口/安全拒绝、JM37页完整顺序、哔咔3页API返回6张图，以及四源生产下载/保存/离线闭环。模拟几何夹具改为相同WN包裹/标题括号及EH4443模式，实际iOS会重跑这些模式，不再只覆盖简单数组和443地址。JM/哔咔当前未复现同类截断；哔咔仍不使用真实账号Secrets。

最终本地完整Flutter回归1946通过/4跳过，analyze零问题、Python宿主工具128通过；Windows/Android debug构建通过且未安装。提取的正式178原宿主对最新通用规则12项通过。应用修复已推送`6488305`至`feat/ios`，公开插件已推送`ef7e075`至原仓库`main`；四源公开字节/SHA-256复核一致，插件41项测试、目录CI41754561659与安全CI41754561772通过。

iOS41754509531完整运行失败，诊断已下载：四源合成巡检与匿名元数据均通过（WN20/24、JM80/80、EH58/25、哔咔未登录零请求）；六张截图已全部实际读取，修正JM几何还原正确。综合集成351通过/1失败，准确失败为哔咔设置输入后的`AnimatedPadding padding.isNonNegative`。本地正负键盘尺寸注入先复现保存/取消两项失败，现局部钳制负viewInsets为零，保留正常键盘避让与数据语义，4项全部通过；修复后全量1948通过/4跳过（605秒）、analyze零问题、Python128通过。旧17源15通过/喵趣403和咚漫CDN20秒连接超时2失败；本机同址HTTPS HEAD200，保留云端失败、不新增豁免。待新提交重新iOS验证，不上传失败候选IPA，不用本地通过替代云端验收。

前次179提交`1e87054`的iOS运行41662518366失败：真机Release/IPA结构、原生桥/JSC压力、综合集成、56状态、Copy与四源合成巡检通过；四源公开元数据中JM搜索源站HTTP500导致硬门槛失败，未上传可交付IPA。原始失败保留，不改成通过、不新增网络豁免；本轮修复将以新提交重新完整编译验收。

证据：`release_ios/reader-ports/reading-bugs-20261104/`的`repro-red.log`、`second-green.log`，及`tools/reader_payload_replay_probe.dart`。已下载失败运行的四源诊断；真实站点图片/本人账号验收不由HTML回放替代。旧下载的一页离线文件不自动删除，更新规则后应重新打开在线章节；离线内容需用户自行选择重新下载。

## 最新请求：R179内置受限原生网关，规则继续仓库安装（编译验收中）

用户明确授权补齐应用中的JM/哔咔网关，提交推送并编译，取代上一轮“不推新IPA”的边界。已有`67ce2cd`实现不是空预留：JM匿名API解密和图片还原、哔咔只读API签名/安全账号存储及生产设置入口已接线。本轮升至0.12.0+179，增加版本化`requiresHost`能力契约：`jmcomic.api.v1`、`jmcomic.image.v1`、`picacomic.account.v1`，目录安装、手工导入、来源加载与JS初始化检查；未知能力拒绝，目录显示缺少网关并禁用安装，防止未来JSON误装。兼容原无声明的JM/哔咔身份，JSON声明不会授予跨站账号或任意原生执行能力。

JM/哔咔随包规则1.0.1声明所需能力，仍由用户显式安装、不默认启用；原来源身份/章节/书库保留。后续HTML/目录/解析变更可更新JSON，原生加密/签名/像素契约改变仍需更新应用。哔咔凭据只在支持的客户端输入，Keychain保存且不进入JS。没有创建/读取/使用GitHub账号Secrets；私人relay/账号测试及禁用workflow草稿留在本地、不纳入提交。合成测试不冒充真实账号或站点图片验收。

本轮本地定向45项已通过，包含缺失宿主/目录隐瞒依赖/手工未知能力拒绝及无落库副作用；全量复验与iOS流水线结果随后补记。本轮仅分支提交构建，不移动旧Tag或覆盖既有Release。下方插件发布和旧候选记录保留历史。

## 最新请求：四源已发布原插件仓库，不推新IPA（2026-11-03）

用户最新明确要求“JM和哔咔都要发，可以提交并推送”，取代此前排除两者/待授权方案。插件仓库 `HyperionHXH/Mihon-Extensions` 的 `main` 已提交并推送 `ba207926d89ae81a0f75ff6583e71695fe933d6c`：原18条加WNACG1.0.0、E-Hentai1.1.0、JMComic1.0.0、哔咔1.0.0，共22条。原38份规则与Android索引哈希不变；公开匿名HTTPS逐项实取22条，身份/版本/SHA-256和本地分发字节全部一致。目录CI41657109247及安全CI41657109014均成功。

**兼容边界：** 正式iOS178源码`0c27925`只支持前两条；JM需原生API解密/图片还原，哔咔需原生安全账号/签名网关。已有源码`67ce2cd`候选包含这些实现，但与正式包同为0.12.0+178，不能只凭版本号判断。两条名称显式标注“需原生网关宿主”，目录和归属记录包含`hostRequirements`；旧客户端会忽略该说明字段，**并不会阻止安装**。上传JSON不补齐原生能力，不能称旧178已可读。

生产Dart HTTPS→公开目录/规则→SHA-256安装→隔离数据库→当前生产来源factory→QuickJS与合成图片读取，四条全部通过；JM输出像素与标准几何图一致，哔咔未登录调用零API请求、仅模拟账号夹具登录。旧178完整原宿主通用安装/顺序/危险图片/额度/验证拒绝8项再次通过；插件Python39项、生成检查与包含未跟踪文件的125份前瞻凭据扫描通过，两个Dart探针analyze零问题。没有把合成图片/Windows执行外推真实站点或实际iOS阅读。

应用内操作：漫画→浏览→JS / API漫画来源目录→管理兼容仓库，沿用原网址 `https://raw.githubusercontent.com/HyperionHXH/Mihon-Extensions/main/repo/triomi/index.json`，返回刷新后明确安装；四条保留NSFW，排除NSFW筛选时不可见。哔咔真实账号验收未做，不创建/读取/使用GitHub账号Secrets，不将账号或协议签名常量放入规则。本轮没有构建/发布新IPA，没有提交推送应用仓库；已有未提交工作全部保留。

探针：`tools/catalog_reader_native_probe.dart`（`TRIOMI_PUBLIC_CATALOG=1`仅下载GitHub目录/规则，站点/账号/图片仍合成）、`tools/legacy_reader_catalog_probe.dart`。证据：`release_ios/reader-ports/catalog-only-20261103/public-four-reader-catalog.json`、`public-catalog-native-factory.log`、`published-four-reader-acceptance.json`。下方记录保留为阶段历史，不再作为待发布清单。

## 最新接续：四源本地复验与哔咔账号安全边界（2026-11-03）

用户允许不使用涉及 GitHub Secrets 的哔咔账号验收。本轮不创建、读取或消费账号 Secrets；保留已有未提交的 relay/账号集成测试草稿，但不执行。工作流草稿的 `picacomic-account` 任务已硬禁用，移除其手动入口与凭据绑定；匿名登录门槛、合成协议/设置/阅读器测试保留，不冒称本人账号通过。无自动提交、推送、新 Actions 触发或发布，已交付 Copy178 与旧产物不变。

接续重新完整串行 Flutter 回归 **1926通过/4跳过**（504秒），`flutter analyze --no-pub` 零问题；按仓库 requirements 在项目忽略目录隔离安装 Python 测试依赖，最终宿主工具 **128通过**。新增元数据报告失败关闭校验：必须四个唯一来源、三源 metadata_passed、哔咔 blocked_account 且零网络请求、明确不宣称图片/iOS阅读验收；新增测试先失败后通过。通用私钥/GitHub token 模式扫描无未审查命中，不读取私人凭据文件，不等同于完整凭据审计。日志在 `release_ios/reader-ports/resume-20261103/`。

本轮 Windows debug（25.3秒）和 Android debug（20.9秒）再次构建通过，未安装到任何设备；原有 CMake policy/Kotlin迁移警告保留。编码检查零错误，diff检查无空白错误。

已存在的四源候选 `67ce2cd4b9b9c0a87dcf556d0eb3aa9951634da2` 的[iOS运行41627388664](https://github.com/HyperionHXH/triomi/actions/runs/41627388664)已成功结束，不含哔咔Secrets草稿；真机Release编译/打包、原生桥、JavaScriptCore压力、**333项实际iOS综合集成**、原56状态、Copy11状态与四源6状态合成巡检通过。生产WebKit/Dio匿名元数据WNACG20/24、JM80/80、EH62/25；哔咔blocked_account且零请求。旧17源仍16通过/喵趣403原始失败，沿用既有精确例外，无新增豁免。

全部同run产物已下载至 `release_ios/41627388664/`，73张PNG逐张manifest哈希/尺寸/集合验证并通过联系表全部实际读取；三录像完整解码2085帧/623.05秒、681帧/631.398333秒、542帧/589.818333秒（不是完整观看）。IPA为13811237字节，SHA256 `309a7fec28a825c885a4f98d594e84c3cca18be7518071f627c9572a1dfcb6bc`，0.12.0+178/iOS15+/原bundle ID，四规则逐字节匹配候选Git blob。未发布新Release、未安装到真机；旧178不覆盖。

实际看图发现JM合成截图被再次切片：测试adapter返回未打乱原图，随后生产还原器正常执行导致几何图错序。新增原始RGBA逐像素断言先失败，改为adapter预先逆置乱后四源下载/保存/离线、生产UI及JM还原共12项通过；没有改生产协议/规则。**该夹具修复仅本地，云端原JM图不作为正确还原视觉通过；修正后的iOS截图仍待新候选复验。**真实安全样本站点图片阅读/本人账号仍未完成，不称四源全面可在线阅读。下方为历史过程，最新边界见本节及 `docs/handoff/reader-ports-acceptance.md`。

夹具修复后再次完整串行 **1926通过/4跳过（530秒）**，最终analyze零问题（9.4秒）；前一轮504秒全量与12项定向分别保留，不合并计数。此轮未提交修改仅测试/工具/工作流/文档，生产实现与现有云端候选不变。云端核验结论见 `release_ios/41627388664/acceptance-review.json`；不覆盖原178正式发布。

## 当前请求：哔咔 / 绅士漫画 / JMComic / E-Hentai 移植验收（进行中）

用户确认 omp 已完成，允许继续验收；沿用本地 `ios-without-device` 技能，保留已接受 Copy178 与历史产物。四源原本地合成回归182通过，不代表实站/iOS可读。本轮新匿名生产 `SourceRegistry → QuickJS → Dio HTTPS` 元数据预检：JM远程加密服务器列表200、发现80条和搜索80条；哔咔空安全存储正确要求登录且未发网络请求，明确记录 blocked_account。绅士漫画默认wn07.cfd读取超时、公开E-Hentai连接超时，原失败证据保留，不假设解析成功或全站不可达。

新增不记录凭据、远程标题、响应体或图片的 `tools/live_reader_ports_probe.dart`；原始报告在忽略目录 `release_ios/reader-ports/`。正在做独立普通HTTPS与上游域名列表对照，并把已有四源便携契约接入综合iOS入口；尚未提交推送、触发云端或发布新包。本轮已询问提交/推送/Actions授权，Release与公开目录发布另行授权。细节见 `docs/handoff/reader-ports-acceptance.md`；账号、真实图片/离线闭环与实际iOS均未完成。

追加本机实网修复：官方域名列表实取为wnacg.buzz/site，默认更新至.buzz，生产Dart直连发现20条/搜索24条均200，数字身份不变。EH直连仍超时；本机已有系统代理的独立普通HTTPS200，显式选择同一路线后的生产Dart发现66条/搜索25条均200。过程中确证并修复强制inline_set触发302和搜索导航javascript跳转控件被误当URL两处缺陷，不允许自动重定向、不执行站点脚本。新增哔咔设置保存/取消真实UI测试先复现退场动画disposed TextEditingController，现等待DialogRoute.completed后释放，原断言通过。

本轮完整Flutter回归1916通过/4跳过（追加修复前），最终四源定向106通过/0跳过、Python iOS宿主工具32通过、最终analyze零问题。两轮计数分别保留，不合并冒称最终全量。四源契约/注册表/账号网关/设置UI已接入综合iOS入口；实网元数据另有独立入口。原平台debug构建正在串行执行；实际iOS、真实账号/图片/离线阅读仍待验，不发布或外推通过。

用户在提交/推送/Actions询问后要求继续，本轮候选提交与云端验收获授权，仍不发Release/公开规则仓库。Windows与Android普通debug均构建通过；Android使用已有SDK的进程环境变量，不安装到设备。追加四源生产下载/manifest/Save Image/断网本地解码合成闭环4项、生产UI四阅读器与哔咔设置1项全部通过。Python宿主工具35通过，最新analyze零问题。工作流保留旧门槛，新增六状态几何夹具截图/录屏及独立真实元数据审计；不以合成图片代替真实站点阅读，也不豁免新源失败。正在准备确切候选与最终全量复测。

## 当前请求：当前 Android Copy 协议移植与实际 iOS 验收（R178，已交付）

**最终交付：** 源码`0c27925277588952711ad6c5a16d36dd175c51db`的[macOS/iOS41600804216](https://github.com/HyperionHXH/triomi/actions/runs/41600804216)发布门槛通过：真机Release IPA、原生桥/JavaScriptCore压力、222项实际iOS综合集成、56状态原生产巡检、Copy真实搜索/完整490章/旧章205页与新章14页/翻页下一章/文字吐槽/设置账号入口11状态。67张PNG按manifest逐张哈希校验并全部联系表实际读取；两段H.264录屏本机完整解码2016帧/853.258333秒与470帧/736.11秒，1206×2622；不是完整观看视频。所有实际产物保留在`release_ios/41600804216/`。

已发布独立[iOS178 Release](https://github.com/HyperionHXH/triomi/releases/tag/v0.12.0-ios.178)，原始`Triomi-iOS-Unsigned.ipa`为13756231字节，SHA-256 **`bfc790667166b6716ecb0d24a0f021f91483cd64451b74a156d2284cd35f6fc3`**。公开匿名下载HTTP200与接受产物字节摘要一致；IPA元数据0.12.0+178、iPhoneOS、最低iOS15、`io.github.hyperionhxh.triomi`，包内Copy规则摘要与验收一致。未签名，不代表实体iPhone已安装或本人账号验收。

原兼容仓库`f37db58`已发布Copy1.1.0、Komiic/漫画柜/WEBTOON繁中1.0.1，18条公开索引及逐条规则版本/身份/SHA-256全部实取一致；四条与接受源码逐字节一致，生产Dart HTTPS→CatalogInstaller→真实QuickJS→数据库安装/启用四条通过，插件35项测试/生成检查/凭据扫描及[目录CI41612960879](https://github.com/HyperionHXH/Mihon-Extensions/actions/runs/41612960879)通过。网址不变，旧规则更新；Copy设置/账号/吐槽及图片上下文修复需要新178宿主。旧iOS和Android资产保留。

**明确外部边界：** 最终旧17源实网16通过，喵趣云端HTTP403/Cloudflare验证页仍失败；原报告status=failed保留，用户授权的release_policy仅对这一精确外部阻塞接受，其余16项必须complete。没有跳过测试、伪造成功、验证绕过或全网络承诺。并行哔咔源码未提交进本包，也不扩大为哔咔/JM/绅士漫画已交付。下面是修复过程历史，不作为未完成清单。


此前Copy1.0.0是网页适配而非当前APK协议，已确认不能以仓库安装成功交付为可读。现已下载并反编译实际1.4.85 APK（SHA-256 `0a208f10b4f8fa3f3f0fae7704935e1a487c6ee342722c7e7818a02ad8c8dd6a`），对照ApiRepo、DTO、拦截器、登录与设置；旧1.4.55 smali不足以代表当前实现。实际默认API为`api.copy4000.com`，必需的公开协议头含Version2026.08.21、Origin/Region/Webp和platform参数。按当前协议生产`JsSource + QuickJS + Dart HTTPS`发现、搜索、490章完整分组分页、正文和首图解码已通过，消除此前网页空目录路径；这仍不是iOS验收。

规则1.1.0移除旧网页AES实现，保留既有source/漫画/章节身份，改为原生App API、21条列表/100章分页、words页序、图片分辨率、真实筛选/榜单/主题、只读收藏、章节隐藏和总评/吐槽。Triomi目录按各分组index升序适配阅读器前进语义；原Android宿主使用降序，不机械照搬其列表方向。新宿主178增加Copy独立非秘密设置、系统安全存储账号、可选网站Cookie登录与原生文字吐槽，不生成伪图片URL。匿名阅读不需要登录；无真实账号凭据，不宣称已完成本人账号远端验收。

此前17条来源正在按真实iOS网络重新检查；历史13条Windows首图通过不能外推iOS。发现宿主确实丢失图片Referer/UA等上下文，旧烟测手工带头掩盖了生产阅读器差异；现修正ChapterContent安全公共imageHeaders、真实图片加载/缓存键、阅读器预载、下载及长按保存传递。不会持久化Authorization/Cookie。用户已确认dpsk停止工作，不再排除任何此前来源。

新增真实iOS Copy全链路及17条旧源实网门槛，沿用固定SDK、Xcode真机/模拟器构建、原生桥/JavaScriptCore压力、生产56状态巡检；Copy新增实际11状态原生截图与录屏。前三轮失败诊断均保留，最终发布只接受上方41600804216的相同字节；唯一喵趣403按用户明确授权单独列外部阻塞。

候选源码`6426971fe18c0e6c0231a5930024086b6cf076d6`的[macOS/iOS运行41564359308](https://github.com/HyperionHXH/triomi/actions/runs/41564359308)已结束：真机Release编译/IPA结构、原生桥、JavaScriptCore压力、iOS集成及真实Copy生产阅读通过；原56状态巡检与17源门槛失败，IPA上传和发布按门槛阻止。诊断产物已下载至`release_ios/41564359308/`。该提交本地完整Flutter1780通过/4跳过、Python116项及Android/Windows debug编译通过，不代表后续追加修复的相同字节。

追加旧源修复：Komiic1.0.1采用Android/官网支持的komiic.cc镜像，规范作品/章节网址与ID仍保留.com，封面及图片按官方映射改为.cc并保留章节Referer。实际生产Dart/QuickJS发现30条、搜索香格里拉命中1050、291章、首章68页及970×1392首图解码通过；独立普通HTTPS首/中/末图也完整解码，遵守quota1/300→4/300，无需tickets或新秘密Header。漫画柜1.0.1补齐四个官方镜像输入/明确baseUrl路由，不做403重试；原签名未过期的三图带精确章节Referer均HTTP200，证明共享请求头修复有效，但四个官方站点新阅读页仍连接拒绝/403/DNS失败，不能称其已完成新章节读取。两条规则新增便携真实JS契约，已纳入下轮实际iOS执行；移除纯文案断言后两源及图片加载/保存回归共56项通过，最新analyze无问题。

追加直接网络对照：MangaDex烟测原硬编码旧作品ID，修正为与iOS同一普通作品Yotsuba/四叶妹妹标题核对后，生产Dart发现20条、搜索2条、92章、57页及3104×2601首图解码通过，规则本体未改。WEBTOON本机生产Dart仍在discover明确失败；同机Python默认Windows系统代理返回53265字节真实繁中排行，显式禁用代理则返回905字节停止页，增加普通locale Cookie仍失败。因此不是全站停机，不能把换章节列表API当作阅读修复；未自动新增代理或Cookie。证据见`release_ios/source-ports/webtoon-current-diagnosis.json`。云端41564359308已通过原生桥/JavaScriptCore压力/iOS集成，但原56状态巡检失败；需取回日志定位，未发布候选IPA。

上述镜像与便携契约合并后的完整串行Flutter复验 **1793通过/4跳过**（492秒），非只跑定向用例；最新analyze零问题。此结果仍不替代尚未取回的真实iOS阅读/视觉日志。

41564359308实际旧源记录完整17条，12通过/5失败：WEBTOON详情623章HTML分页超过30秒；BH3真实HTTP接收超时；喵趣HTTP403验证页；咚漫首图CDN连接超时；Webmota搜索返回无后缀ID而验收夹具预期规范带后缀ID。漫画柜与Komiic原.com在云端已实际首/中/末图通过，不能用本机直连失败外推云端。另纠正MangaDex过宽“四叶”标题正则曾选中其他作品，改为本机实取四叶妹妹稳定ID；Webmota明确分别核对搜索ID与详情规范ID，不删除身份断言。

Copy的11张截图已全部按manifest校验哈希并实际联系表读取，旧章205页、新章14页、翻到第二页和下一章、真实文字吐槽、设置及账号入口可见；首张搜索图仍处于搜索中，原断言误匹配查询框文本，现改等真实MediaItemCard身份后再截图。原56状态失败为新增Copy后“安装”出现两处，改用已有`catalog-offer:builtin|mangadex`条目定位，不放宽安装/启用验证。WEBTOON1.0.1改用官方公开mobile episodes API（本机直连623条、nextCursor0已观察），不改发现/搜索/阅读页权限边界。

iOS桥跨错误Zone回归已先失败（2秒Future不完成）后通过：宿主Future原在调用Zone创建却在MethodChannel Zone捕获，网络超时/403错误逃逸后伪装成JS30秒超时。现宿主执行、await、取消竞争与错误编码均在捕获Zone内完成；保留真实timeout/auth分类，不提高超时、不绕过验证。新回归与WEBTOON27项契约合计28通过。所有追加修复等待新提交的云端复验，未发布候选IPA。

最新桥/目录API/验收修复合并后完整Flutter **1814通过/4跳过**（481秒）、analyze零问题、编码零错误。首轮Copy录屏实取ffprobe解码607帧、603.765秒、1206×2622 H.264，与云端manifest一致；ffmpeg空输出复用器报告时间戳舍入非单调，不能称视频所有时间戳无异常。用户已明确授权本任务提交推送、持续云端验收及通过后的原仓库更新/独立iOS Release，保留旧资产。

追加[859d9ef / iOS41579235687](https://github.com/HyperionHXH/triomi/actions/runs/41579235687)：原56状态生产视觉巡检已通过；旧17源实网 **16通过/1失败**，WEBTOON623章、BH3、咚漫和Webmota均恢复真实阅读。唯一喵趣在云端HTTP403/Just a moment，桥现1189ms正确返回auth，不再JS超时。Komiic的旧单项原生夹具漏改.com、参数化空列表名称转换XCTest重复，导致221通过/1失败；已改镜像夹具和可区分名称。宿主编译+222场景整体超15分钟而实际Dart用时4分10秒，整体构建执行预算改20分钟/外层23分钟，来源与JS超时不改。

第二轮Copy在实际全目录/新旧页序及图解码后失败于搜索截图等待：录屏650秒帧实见搜索已完成11条、首屏均相似衍生作品，主作品位于横向懒列表外。修正为等真实结果、实际滚动到主作品ID、断言hitTestable后截图，不回退查询框文本。用户明确选择把喵趣外部403阻塞与已验收修复分开交付：17项测试仍全执行、原失败报告保留；发布策略仅接受其余16条全部complete且唯一失败为喵趣discover的HTTP403验证页，其他失败/缺项/重复项/超时一律阻止。策略对实际未修改16/1报告已烟测接受，7项边界测试通过。

最新工作区出现用户并行哔咔新增源码和接线，保留且不纳入本次Copy修复提交；全仓analyze的9项诊断均在其新增文件，当前本任务3个改动Dart文件定向analyze无问题。

52dd86e的41590776064：旧17源报告依然16通过/喵趣403，授权发布策略如实保留失败并通过门槛；Dart集成222项全部通过但XCTest又发现漫画柜两条URL仅标点不同归一化重名，现用有意义的风险名称，74条便携用例实际执行且归一化名称零碰撞。Copy搜索实际滚动误选全页多个横向Scrollable，现限定已出现MediaItemCard的祖先结果列表。原56状态此次在屏蔽编辑页发现真正iOS负键盘边距崩溃；新增相同`padding.isNonNegative`失败回归，弹框入口按既有播放器模式规范化四边viewInsets后15项通过，保留原巡检断言。最新4个任务文件定向analyze无问题，未动并行哔咔源码。










## 当前请求：Copy 漫画 iOS 规则移植

新增 `assets/rules/copymanga-js.json`：复用现有 JS/API 安装、来源与阅读器，独立实现公开网页列表/搜索、分组章节目录及 AES-128-CBC/PKCS7 图片列表解码；不执行下载网页脚本，不增加原生插件或运行时。随包来源目录和既有 iOS WebKit 契约入口已接线，无新增说明弹窗。

最终 Copy 与目录/安装/schema 回归 87 项通过，`flutter analyze --no-pub` 零问题。最终规则按网站实际 XHR 传递公开 `dnts` 字段，正文只请求 canonical URL。真实生产 `JsSource + QuickJS + Dart HTTPS` 发现 50 条、搜索 11 条；主作品 `yiquanchaoren` 目录实际返回空分组，另一搜索结果 `yiquanchaorenmaoer` 返回一章但正文为空，两条均明确记为失败。独立普通 HTTPS 曾取得 305+185 章、205 张图片地址，并取回首张 200681 字节、1100×1659 JPEG；这不能代替当前应用的实网阅读验收。真实 Chromium 使用网页自身 XHR 也得到空目录，现有系统代理路线的生产烟测同样失败，未用重试、换域或关闭 TLS 隐藏结果。

追加诊断已取得明确反证：隔离未登录 Chromium 页面显示登录/注册，但章节 XHR 无 Cookie/Authorization，主动 `credentials:omit` 也返回完整目录；同一份当前规则解码为 305+185 章，排除“普通目录必须登录”和“规则解码丢章节”。canonical 首卷205张、最新第286话14张及首图均由游客实际取得。原插件公开smali阅读使用初始化空token的apiHeaders且禁用Cookie，账号token只在可选登录搜索链获取，不能把阅读空响应归因于未登录。同步原生 HTTP/Bun/Dart 请求返回可成功解密的空数组；完整普通请求头重放、单独使用HTTP/2也未消除差异。准确边界是上游对浏览器/原生连接返回不同数据；具体TLS分类、出口或服务器选择条件仍未证明，不强加登录。完整对照见 `release_ios/source-ports/copymanga-guest-diagnosis.json`。


原iOS兼容仓库已发布提交 `b2c5c8c6293e7ed21870d7545ba66f80cb4bf1f2`，原网址不变，共18条；原17条规则版本/URL/SHA-256完全不变。Copy 1.0.0为19179字节、SHA-256 `6494a4929d5eb0a4653827fd3a1363776c38befa24afe1568843b45b7c8e56bf`；公开匿名HTTPS实取一致。本地生成器21项、`--check`与凭据扫描通过，[目录CI41467289746](https://github.com/HyperionHXH/Mihon-Extensions/actions/runs/41467289746)成功。真实 `CatalogRepositoryLoader → HTTPS CatalogInstaller → SHA-256/身份/能力校验 → 隔离SQLite启用 → QuickJS注册`从原公开网址安装通过；直连raw文件首次超时证据单独保留，使用本机已有系统代理路线后完成，不改系统代理。证据：`public-copy-catalog-verification.json`、`public-copy-catalog-install.json`及`public-copy-catalog-install-direct.json`，均位于`release_ios/source-ports/`。现有176/177客户端刷新原目录即可安装Copy，无需为纯规则更新重装IPA。

本机恢复固定 Flutter 3.47.5/Dart 3.13.4 后可执行测试；Windows Developer Mode 未启用使 pub get 的平台插件链接步骤报错，但 Dart 依赖解析、原生测试桥编译及上述测试实际运行。应用仓库本轮未提交/推送，iOS编译/模拟器未运行，也未发布新IPA；规则仓库发布与站点正文读取验收分开，不将浏览器成功或目录安装成功冒称Dart/iOS实站阅读已通过。


## 当前请求：同一兼容仓库扩展一般中文漫画来源

沿用已发布0.12.0+176的仓库管理协议；新增规则从原`repo/triomi/index.json`刷新安装，不要求另填网址或重装APK。Android元数据内中文语言包62个，原仓库标记SAFE21、MIXED22、NSFW19；本轮逐项评估21个SAFE来源的公开协议，不自动转换全库，也不制作成人内容检索/阅读插件。既有Komiic、MangaDex、漫画柜和WEBTOON繁中保留原能力及网络边界。

本轮将12条一般中文规则写入原仓库目录，合计17条：BH3、泰拉/塔卫二、快看、MH1234、瓜子、喵趣（仅浏览）、爱奇艺叭嗒、咚漫简中、包子漫画+/Webmota、GoDa/包子漫画、再漫画、杂志迷。每条独立列出实际能力，目录/搜索/章节/页面边界有128项桌面QuickJS契约；同一契约接入iOS集成测试，用真实WKWebView/JSCore运行，云端结果以实际运行记录为准。不宣称所有网络、登录态或付费章节均可用。

插件仓库最终已推送`5986b9e`，兼容目录CI运行`40881127408`通过；35项插件工具测试、目录`--check`与凭据扫描通过。原公开HTTPS索引实取17条，逐条取回JSON、身份、版本和SHA-256全部一致，包含五条1.0.1修正，证据留在`release_ios/chinese-ports/public-catalog-verification.json`。Android1571包/下载地址不变，17包明确映射，1554仍需人工移植；21个SAFE来源中9个受访问验证、连接/证书、账号或二进制图片变换阻塞而不发布。另查DM5/漫画人所需的章节专属图片Referer，目前宿主图片与离线缓存协议不能保持，不发布半成品。喵趣因搜索404只提供浏览/详情/章节，生成器不再强迫规则宣称不存在的搜索。

本地最终analyze零问题、177完整串行Flutter1732项通过/4跳过（含全部128项新增规则契约及仓库键盘回归），应用Python工具112项、插件Python35项通过；177 Windows debug EXE与Android debug APK均已重新编译，未安装或操作现有设备。完整Flutter前两轮均1717项成功、4跳过、1项既有订阅排序失败；最小真实数据库复现100个不同订阅只产生89个唯一ID，证实原`microsecondsSinceEpoch`碰撞会覆盖前一行。新建订阅改为128位系统安全随机ID，已有ID、同条件复用、墓碑恢复和备份身份不改；新增失败前/修复后回归及原订阅9项通过，最终全量已证明不再复现。

生产`JsSource + QuickJS + Dart HTTPS`实网：11个新增来源已完成发现、所声明的搜索、章节、首图真实Flutter解码；Webmota只有独立Python公开章节与首末图成功，Windows Dart TLS握手终止，不能冒称应用实网通过。全部规则对应的字节哈希/页数/解码摘要保存在`release_ios/chinese-ports/production-live-summary.json`和`release_ios/source-ports/runtime-<id>.json`。实网补抓MH1234/咚漫的root-relative最终响应URL、普通网页内Cloudflare jsd脚本误判、杂志迷空搜索与带空格目录；五条规则增至1.0.1并保留原拒绝域名/付费/真实验证限制，未关闭TLS。杂志迷需按刊名如25ans搜索。

源码`60c6882`的macOS运行`40881165945`真机Release构建、原生桥/JavaScriptCore压力门槛及实际iOS集成136项全部通过，包含全部128项新增规则契约。但视觉巡检在录入仓库后收起键盘时失败：iOS回报`viewInsets.bottom=-50748567689.9`，`CatalogRepositoriesSheet`将其直接加到padding触发`isNonNegative`断言，随后出现级联paint错误。已下载失败录屏/截图/完整日志到`release_ios/40881165945/`，未当作最终通过或发布。新增相同尺寸/异常值的真实输入→保存→收起键盘→关闭弹层回归先失败；生产沿用已有`math.max(0, keyboardInset)`边界，正向键盘边距保留，修复后仓库管理14项及analyze通过。此宿主修正采用独立0.12.0+177，不覆盖既有176资产。

最终接受源码`0227cf6a90f70237313905ac4eab28a4dfc3bbbe`的[macOS运行40890601599](https://github.com/HyperionHXH/triomi/actions/runs/40890601599)全部通过：真机Release IPA、原生桥与JavaScriptCore门槛、实际iOS集成136项（含全部128项新增规则契约）、56状态生产视觉巡检。最终IPA、56张PNG、完整录屏/manifest/原生诊断均已下载到`release_ios/40890601599/`，逐图读取14份联系表内全部56图，并原图复核仓库管理与小说书架；未见异常弹窗、黄黑溢出、页面白屏或明显错位，小说首页没有账号登录状态。PNG尺寸/字节/哈希全匹配manifest，录屏250.383333秒、本地全帧解码2054帧与云端一致；录屏包含模拟器启动的短暂白色过渡，随后进入已填充主页，不冒称真机冷启动性能。报告为`local-review/visual-review.json`。

已发布独立[iOS v0.12.0-ios.177](https://github.com/HyperionHXH/triomi/releases/tag/v0.12.0-ios.177)，保持原176及其他平台Release资产不变。Assets中的`Triomi-iOS-Unsigned.ipa`为本次接受的原始字节、iOS15+、Bundle ID不变；公开匿名HTTPS重新下载13696709字节，与本地接受产物及GitHub资产digest的SHA-256 `1e0b24d6dc03905411d9eb8bac62a8da0bce1826043b0f58917392bf0829a554`一致，tag精确指向接受源码。公开复取及比对见`release_ios/40890601599/local-review/release-verification.json`。176支持同一仓库协议，但建议更新177以获得键盘/订阅ID修复；原网址刷新后安装新增来源、更新五条1.0.1即可。真实账号、WebDAV远端写入及实体iPhone侧载/锁屏/PiP/相册/120Hz仍不由模拟器与桌面实网替代。

## 当前请求：iOS Release、单网址兼容规则仓库与常用来源移植（R176）

已将验收运行40814487463的原始IPA发布为 `v0.12.0-ios.175`，公开资产下载回本地与云端SHA-256 `f609e9d0f76ae7702138c704e0924d7c4a57b90ac4d6a38d2941af4d42c8474b` 一致。该历史包不包含下面的新仓库管理功能，新增功能的最终包采用0.12.0+176，避免同版不同内容。

R176新增持久兼容仓库管理：用户粘贴一个HTTPS兼容索引，或添加明确声明`triomi.indexUrl`的原Android现代仓库索引；按仓库独立加载/显示错误，离线随包目录保持。浏览仅取元数据，不执行规则；安装沿用SHA-256、身份/版本/能力校验和事务写入，跨仓库同ID需显式选定，失败不替换原版本，仓库移除不删规则/书库/历史。320宽/200%字体验证暴露来源筛选下拉溢出，已夹紧并允许换行；现有安装安全测试保留并滚动实际触达按钮。

用户自有 `HyperionHXH/Mihon-Extensions` 提交 `f6cca30` 已发布独立 `repo/triomi/index.json` 和5条可移植规则，保留原1571个APK及原签名/下载路径。明确映射5包、1566包仍需手动移植，不声称全库转换或功能完全对等。规则生成器离线检查、逐字节哈希和授权来源，`--check`拒绝陈旧输出；插件仓库33项Python及凭据扫描通过，云端兼容目录运行40826270439通过，公共HTTPS实际取回5规则并校验SHA-256一致。每周APK刷新仍重建/保留兼容目录；本次不为JSON变更刷新全APK镜像。

真实网络证据：生产JsSource/QuickJS + Dart HTTPS运行MangaDex发现20部、Berserk搜索1部、211章/88页及首张3072×1600 JPEG解码通过；xkcd最近20部、编号1搜索和577×311首图解码通过。Komiic公开GraphQL、额度和JPEG单图取回通过，但Windows Dart TLS握手失败，不能用Python成功冒称应用网络通过；漫画柜公开reader安全解码及WebP取回通过，但当前主机部分DNS/TLS/搜索请求失败；WEBTOON繁中规则协议测试通过，实网viewer返回停机页/TLS错误，未证明在线阅读。拷贝漫画API210要求官方App解除限制且网页无可读章节，本次没有发布半成品规则。实际网络与各站账号/额度限制明确保留。

本地analyze零问题，完整Flutter1602通过/4跳过，Windows debug EXE及Android debug APK已编译（Android显式C:/Android/sdk）；新增目录/移植规则定向87项通过，Python工具112项通过、编码零错误。新增56状态视觉巡检包含录入仓库、从逻辑HTTPS严格映射loopback的目录/规则下载、真实iOS WebKit初始化与启用；新增Komiic/xkcd实际WebKit协议集成。最终接受源码`8d621b2863f2e8fbfa9e246a63460f48fe0411b9`的[macOS运行40831538368](https://github.com/HyperionHXH/triomi/actions/runs/40831538368)全部门槛通过：真机Release、17项原生检查（仅硬件亮度1跳过）、3项JavaScriptCore压力、实际iOS集成和56状态生产视觉巡检全绿。

首次云端40826842065真机IPA构建和新增仓库录入/下载/启用截图通过，但新增Komiic协议夹具详情遗漏必填`imageUrl`；视觉巡检快进断言读取了timeline tap后尚未重建的旧暂停位置。下载完整日志和录屏观察到原生画面确已跳至12秒，独立视频集成同轮seek通过。现补齐真实详情字段，并在timeline tap后pump、弹幕切换后读取快进基准，不修改生产seek/规则解析、不放宽原断言；该失败候选不发布，等待完整复跑。

最终IPA、56张PNG、manifest、546.326667秒H.264录屏与原生诊断已下载到`release_ios/40831538368/`。逐图联系表读取全部56图，未见白屏、异常弹窗、黄黑溢出或明显错位；小说书架无登录状态，新增兼容仓库/远程安装链路可见。PNG字节/像素/哈希逐项匹配manifest，录屏完整解码1892帧与云端相同。该模拟器/loopback验收不替代真实账号、上游网络、实体iPhone锁屏音频/PiP/相册/120Hz与WebDAV远端写入。

已发布独立[Release v0.12.0-ios.176](https://github.com/HyperionHXH/triomi/releases/tag/v0.12.0-ios.176)，上传同一接受IPA，不重建；公开下载回`release_ios/40831538368/public-release/`，13,652,314字节，SHA-256`b3fbac2b9be463acecb72aad2f1e7e71c5972c865e57a0e52c8e9660dd30b651`，与云端打包日志、GitHub资产digest完全一致，ZIP CRC/Bundle ID/0.12.0+176/iPhoneOS/iOS15元数据通过。使用说明见`IOS_ADAPTATION.md`；规则仓库只需一个HTTPS网址，5条移植不冒称1571包全兼容。最后仅证据文档提交`[skip ci]`不改变接受生产代码。

## 当前请求：同步主线 R175 与 iOS 规则来源一键安装体验（已验收）

已将 `origin/master` `19554d6`（0.12.0+175）完整合入 `feat/ios`，包含跨设备收藏/进度自动同步、来源迁移恢复、Bangumi 独立选择及分块 WebDAV 完整备份。APK 安全路径在主线变更基础上保留 iOS `/var`→`/private/var` 合法系统别名。

用户反馈的失效路径已证实：iOS“漫画扩展与仓库”原先把用户带到只有“返回”的 APK/DEX 说明页，真正的 JS/API 目录虽已存在，却藏在另一个菜单项。iOS 现在从漫画来源入口直接进入 Triomi 内规则目录；设置页和漫画工作区不再显示 APK 插件入口；历史缺源恢复也导向兼容规则目录。MangaDex 以随包规则离线安装并在目录操作后显示于来源列表；不下载外部 App、不请求 JIT，也不声称可自动转换 Komikku APK。

本地 `flutter analyze --no-pub` 零问题；完整 `flutter test --no-pub` 1545 通过 / 4 跳过；Python 工具 111 项通过。新增负 `viewInsets` 弹幕偏移对话框回归通过。Android debug APK、Windows debug EXE 编译通过。

最终源码 `ac4ca8f` 的 [macOS 运行 40814487463](https://github.com/HyperionHXH/triomi/actions/runs/40814487463) 全绿：真机 Release 无签名 IPA 校验、17项原生 XCTest（16通过/1仅因模拟器不支持硬件亮度修改而跳过）、3项独立 JavaScriptCore 取消/替换压力测试、真实 iOS JS/持久化/视频/弹幕集成和 53 状态生产视觉巡检均通过。全部产物下载到 `release_ios/40814487463/`；IPA `ipa/Triomi-iOS-Unsigned.ipa` 为13,610,827字节，SHA-256 `f609e9d0f76ae7702138c704e0924d7c4a57b90ac4d6a38d2941af4d42c8474b`，与云端打包日志一致，本地 ZIP CRC 与 iPhoneOS / 0.12.0+175 / iOS15 元数据校验通过。分支推送按设计不执行 Release 发布；该包仍需合法签名或设备支持的安装处理。

模拟器视觉证据使用生产 `TriomiApp`、隔离数据和 loopback 视频/弹幕夹具；不能替代实体 iPhone 的真实账号、第三方网络、相册授权、锁屏后台音频、PiP、硬件高刷和 WebDAV 远端写入验收。iOS 使用方法及 APK/DEX 不可执行的边界见 [`docs/IOS_ADAPTATION.md`](IOS_ADAPTATION.md)。

复跑 `40809357299` 的 Release 与生产视觉巡检通过，但原生 Cookie 用例在没有 WKWebView 的临时规则 store 上等待 Set-Cookie 超时，故未上传候选 IPA。生产规则 jar 实际为持久 `.default()`，此用例改为相同 store、随机测试 host 和定向清理，仍验证 HttpOnly、路径/域、Secure 前缀和播放 jar 隔离；不改生产 Cookie 行为、不跳过用例。最终运行 `40814487463` 该用例0.051秒通过，全链路全绿；原先临时 store 的 WebKit 未回调底层原因未证明。

已把本轮53张PNG逐张置于带原文件名的六图联系表目视，文件尺寸/像素/SHA-256全部匹配manifest，未见白屏、黄黑溢出条、异常弹窗或明显错位；小说书架无登录状态，漫画目录有MangaDex安装卡，夜间正文/返回图标可见，R175 WebDAV新入口正常。H.264录屏816.49秒，本地完整解码1653帧，与云端相同；包含构建/启动等待与切换阶段，不将这些帧误称已渲染页面。逐图清单和边界见本地 `release_ios/40814487463/VISUAL_ACCEPTANCE.md`。最终仅文档证据提交使用 `[skip ci]`，不改变已验收生产代码或测试。

## 历史请求：主线174同步、逐图验收与独立iOS Release

发布前主线又推进至`6cf55e4`（0.12.0+174），因此追加合并公共网络加速/ECH、更新空间分类与系统音量，不把173候选当作最新包发布。保留iOS AVPlayer/PiP、WebKit JS、下载生命周期、持久沙盒与小说书架账号入口边界。最终云端运行、公开Release与本地逐图验收证据在完成后记录于本节。

最终接受提交`5e86f62`（合入主线`6cf55e4`）本地`flutter analyze --no-pub`零问题、Flutter1474通过/4跳过、Python111通过；Android普通debug APK和Windows debug EXE编译成功，Windows生产PlayerPage实际解码loopback视频、播放/暂停/seek/恢复及独立弹幕烟测通过。`tools/run_ios_visual_tour.py`先前对工作流已明确选定的UDID重复执行全局`simctl list devices`，在云端CoreSimulator负载期间两次均超时；现改用有界`simctl getenv <UDID> SIMULATOR_UDID`精准探测，增加UUID匹配及非全局枚举回归。该修复后云端通过，非放宽巡检或取消截图验证。

最终macOS [运行40256534946](https://github.com/HyperionHXH/triomi/actions/runs/40256534946)全绿：真机Release arm64原生库包装校验，20项原生XCTest（含1项仅因模拟器无硬件亮度能力而跳过），Dart集成包含iOS原生HTTP FFI边界、WKWebView源解析、真实AVPlayer解码/弹幕与持久化，以及53状态生产UI巡检。IPA、53张截图、manifest、Flutter日志和录屏下载到`release_ios/40256534946/`。manifest `passed`、53图各自尺寸/SHA-256校验匹配；H.264录屏198.02秒，本机OpenCV完整解码1925帧，与云端ffprobe计数相同。逐张读取全部53 PNG及录屏样帧：夜间小说阅读器返回/菜单图标为高亮浅色，黑色正文/工具栏对比正常；来源管理显示Kazumi api1–9和iOS APK/DEX降级；追番设置无旧弹弹play凭据/发送文案；公共网络加速开关及缓存/下载/账号入口均正常。未见白屏、异常弹窗、黄黑溢出条或明显布局错位。场景数据/视频/三池弹幕是隔离loopback夹具、账号未登录；UI目视仅来自模拟器，不能据此声称真实站点内容与全设备体验验证。

未签名IPA发布为[GitHub Release `v0.12.0-ios.174`](https://github.com/HyperionHXH/triomi/releases/tag/v0.12.0-ios.174)，基于同一接受提交；该Tag运行40259477167完整重建、模拟器全验收、发布上传全部成功。公开下载资产`Triomi-iOS-Unsigned.ipa`为13,429,552字节，SHA-256 `a0758a5b8e385b9bb623f3267a7e1b5f00b123623e50d89f50ddf522ec702706`，与云端打包日志及GitHub Release API资产摘要一致；已从公开Release下载到`release_ios/40256534946/public-release/`独立校验ZIP CRC、设备Payload、Bundle ID `io.github.hyperionhxh.triomi`、版本`0.12.0+174`、iOS最低15、arm64真机SDK声明。IPA未签名，不能直接安装；AltStore Classic / SideStore需由用户自己的合法签名身份签名，TrollStore仅在官方支持系统版本使用。该Release只有iOS IPA，不更改Android/Windows版发布Tag。

最终巡检逐图记录见[`release_ios/40256534946/VISUAL_ACCEPTANCE.md`](../release_ios/40256534946/VISUAL_ACCEPTANCE.md)，公开IPA摘要也记于该目录。真机锁屏/后台音频、PiP、音量实体键/真实输出路由、相册授权、120Hz、第三方账号与WebDAV远端实写仍未实体iPhone验收；模拟器和本地夹具不能替代这些检查。

运行40201264057全部门槛通过并下载53图逐张检查后，发现夜间顶部返回/菜单图标仍黑色，故未发布；提交`f7c60f3`补齐图标前景色与实际字形对比度断言。运行40203374882的真机Release、20项原生检查和6个真实集成场景通过，夜间原图已确认图标浅色；视觉巡检在第30张后保存弹幕偏移时遇到`RenderPadding value.isNonNegative`，未上传/发布IPA。生产面板的键盘空间直接使用`20 + viewInsets.bottom`；本地注入正/负键盘边界转换复现同一断言，现仅把视图外的键盘空间按零处理，正值保持原语义。底层iOS键盘指标为什么在该帧越界未确认；不吞异常、不跳过弹幕交互或放松53图门槛。

键盘边界修复`81c6150`本地analyze零问题、Flutter1474通过/4跳过、Python109通过，Android/Windows重新编译成功；同时修复导出回归按固定800ms猜测真实IO完成的等待逻辑，改为有界等待实际SnackBar，原有成功/路径/文件断言保留。运行40207969571的集成启动因新增诊断参数`--track-widget-creation`不被`flutter build ios`支持而失败，没有页面验收产物；已移除该参数，恢复前一轮已实际运行的构建命令，不改验收内容。

173候选`9f62e8b`的[运行40194653535](https://github.com/HyperionHXH/triomi/actions/runs/40194653535)全部通过：原生19项（18通过/1硬件亮度跳过）、真实JS/存储/视频集成与53状态巡检；本地Flutter1438通过/3跳过、Python109通过。下载53张PNG逐张读取后发现夜间小说状态栏对比不足、追番设置仍残留旧弹弹play凭据/发送说明，已修正并加状态栏切换回归。该候选未发布，不用它替代174的最终验收。

模拟器集成现使用官方`FLTIntegrationTestRunner`原生XCTest结果通道，不再依赖宿主VM Service发现；原生压力测试、Dart集成、视觉巡检各用隔离的一次性模拟器。仅模拟器XCTest启用ad-hoc签名以实际访问Keychain；真机Release保持`--no-codesign`。语义开关在测试基线前开启并最终还原，不跳过语义泄漏断言或凭据真实读写。

## 当前请求：同步主线173并视觉验收后发布iOS

主线同步基准为 `origin/master` 的 `945a0a8`（0.12.0+173），包含R169–R173默认仓库、Kazumi API9/无后缀HLS解析、MixN近期同步/阅读跟手、缓存治理、紧凑菜单/评论和三源只读弹幕。保留iOS AVPlayer/PiP、WebKit JS、持久数据与下载常亮/回前台恢复，以及小说书架不展示登录状态的既有修正。

iOS补齐系统代理/PAC的Dart网络桥、HLS格式与省略Cookie语义、原生真实缓冲进度、三源弹幕和菜单。WebKit公共API不提供缓存准确字节数，页面明确未知并允许只清HTTP响应的手动确认；不删除Cookie/DOM/下载或伪称容量自动治理。AVPlayer预载由系统调度，没有严格128MiB预算保证。

巡检覆盖扩展为53个独立页面/交互状态，包含新菜单/倍速/比例、三源分集/偏移/显示屏蔽、阅读目录与夜间滚动、缓存分类/确认面板。弹幕目录与内容是隔离loopback客户端，生产会话/渲染和AVPlayer真实运行；不冒称线上匹配或实体设备通过。当前本地/云端验证与最终公开IPA结果完成后追加，旧run不得作为本轮通过证据。

本轮本地回归：`flutter analyze --no-pub`零问题；完整Flutter1437通过/3跳过，新增播放器平台菜单/迟到弹幕与iOS缓存确认测试均通过；Python工具109通过。Android普通debug APK与Windows debug EXE编译成功，未安装或操作用户设备。保留插件KGP、webview_windows CMake及Nuget提示；文档扫描零错误/35历史模板warning，编码零错误。iOS原生编译、53截图验收与公开Release仍需本轮云端证据，不借用历史结果。

候选合并提交`d4e20b0`已推送，运行40165612383在Release Xcode编译发现当前SDK的PAC回调CFArray非Optional，不能强制解包；改用受检桥接并保留错误返回，未跳过PAC原生行为测试。编译失败前没有启动模拟器，工作流现仅在已有明确UDID时运行视觉诊断。Windows生产PlayerPage实际解码30秒loopback视频、进度/暂停/跳转/三源弹幕开关/恢复烟测通过；这不是iOS或线上来源证据。

运行40166444123（`4ba1263`）真机Release打包与模拟器编译成功，CFNetwork PAC/IPv6与MIME/Cookie桥原生用例已实际通过。原生两项失败来自测试动作把Promise/postMessage返回值交给`evaluateJavaScript`桥接；以函数封装并返回null，保留脚本错误及消息结果全部断言。视觉已拍5张后停在Kazumi：主线默认仓库与旧空仓库夹具不一致，巡检独立偏好现显式空列表，不改生产默认策略、不接触真实账号。完整原生/集成/53状态门槛保持，未上传或发布失败候选IPA。

## 当前请求：同步主干 R168 与小说书架去除登录状态

在干净的 `feat/ios` 工作树拉取并合并 `origin/master` 的 `129eba7`（远程无 `origin/main`）。保留主干分集评论、评分编辑与新播放器输入，同时保留 iOS AVPlayer/PiP、WebKit JS、持久存储、下载生命周期及云端巡检。播放器冲突采用主干统一拖动预览/提交路径，真正 seek、音量和倍速仍派发至当前平台控制器；补齐 iOS 系统亮度读取，避免新手势仅在 Android 可用。

小说书架不再显示未登录状态或站点账号按钮；账号管理继续位于右上角工作区设置。保留站点收藏同步、会话撤销/迟到响应保护、同步失败提示和本机离线数据。空书架使用普通收藏引导。新增无本地收藏/有本地收藏两项回归，均先观察到登录提示而失败，修复后通过；巡检在 `01_novel_shelf.png` 截图前断言无登录提示/按钮。

本地 `release_ios/merge-39588164872/` 保存本次云端原产物：release IPA、35张截图、清单、日志和129.308秒H.264录屏（1047帧完整解码）。iPhone17Pro模拟器运行39588164872（提交`dbe7b39`）原生XCTest 11项、包含JS/存储/视频的真实集成场景、全量视觉巡检及IPA上传全部成功；截图1206×2622，manifest `status=passed`、errors为空。直接目视 `01_novel_shelf.png`：书架无登录提示/账号按钮，右上角设置齿轮保留；免责声明中的“登录账号”字样只在夹具说明卡内。

Android 普通调试 APK 合并后编译成功，未安装或操作设备；构建显式使用本机 `C:/Android/sdk`，保留既有 KGP/Java8 弃用警告。文档漂移与编码扫描零错误，交付一致性扫描仅35项历史模板 warning。


## 当前请求：iOS 全页面视觉巡检与本地证据闭环

本轮生产页面巡检已闭环：源码 `9d4a5ff11b2a827e799de8db921b393b83fd3b70` 的 [macOS 运行39547378733](https://github.com/HyperionHXH/triomi/actions/runs/39547378733) 于2026-10-21全部通过，原生XCTest 10/10、真实JS/存储/视频集成5/5、35个页面状态及IPA上传均成功。已将IPA、35张PNG、录屏及日志下载到 `release_ios/`，逐张打开PNG后未发现白屏、错误弹窗、黄黑溢出条或明显布局错位；账号页保持未登录，内容为明确标注的隔离夹具，不外推真实账号、所有页面或实体设备验收。

当前工程的 Flutter Pod 最低要求 iOS 15.0，保留可构建的15而非表面改14；Bitcode关闭、系统权限、系统AVPlayer/PiP、WebKit JS、持久目录排除备份与独立常亮/续传沿用已接入路径。独立原生常亮 owner 不能改为与阅读/播放互相覆盖的全局 wakelock 开关。初读 `MediaItem` 时怀疑私有命名初始化参数不兼容，经项目实际Dart分析确认属于当前SDK支持语法，模型保持原实现，不做无证据的生产改动。

首次视觉巡检运行39534843007已完成Release IPA打包和原生XCTest，但Flutter集成入口在Xcode构建完成后40分钟无测试输出，已主动取消，尚未产生页面截图。宿主补齐15分钟期限、完整verbose日志及失败现场截图；即使前置验收失败也继续采集视觉诊断，IPA上传仍要求两组验收全部通过，不降低门槛。

运行39541010026已进入真实生产书架，但截图握手因Dart默认chunked请求被宿主Content-Length边界拒绝；现显式发送UTF-8字节长度。前置集成详细日志确认卡在Waiting for VM Service，失败截图为空白启动面；在XCTest与Flutter集成之间重启一次性模拟器以隔离原生测试进程，保持应用数据与全部断言不变，等待新云端运行验证。

运行39543941072保存了6张真实页面截图和可解码H.264录屏，发现生产规则导入面板在退出动画期间提前释放文本控制器，云端与本地回归均复现。控制器现由面板State持有并随真正卸载释放，异步剪贴板返回也检查mounted。模拟器重启未解决前置VM Service等待，移除无效重启，并补采Runner系统日志继续定位；未将部分截图记为全量通过。

最终本地：analyze零问题、完整Flutter1279通过/3跳过、Python109通过。`release_ios/ipa/Triomi-iOS-Unsigned.ipa` 为0.11.0+167、11,971,333字节，SHA-256 `cacfaaf55fc133aec2b0c6e28e7143e20e10621ad0dfabcd4dc01ab693a8c47b` 与云端日志一致；ZIP完整性和Info.plist关键声明核验通过。35张截图逐项大小/哈希匹配manifest，`release_ios/visual-tour/ios_ui_tour.mp4` 为191.021667秒H.264，本地完整解码1041帧与云端ffprobe相同。逐张结论、修复过程及限制见本地 `release_ios/VISUAL_ACCEPTANCE.md`。VM Service等待在最终运行未复现，但内部根因未证实，不将无效重启或单次成功称为确定性根治。

## 当前请求：feat/ios 完整适配、后台播放与推送构建

工作区 `D:\noval_and_manga\triomi-ios`，分支 `feat/ios` 跟踪 `origin/feat/ios`；本轮已获用户明确授权提交和推送，不移动既有发布 Tag、不覆盖旧资产。Bundle ID 与图标保持既有工程一致。最低 iOS 保留 15.0：固定 Flutter 3.47.5 自带 Flutter Pod 明确要求 15.0，单改 Podfile 为 14.0 不可构建；没有借此降级 Android/Windows 共用 SDK。

iOS 播放器已切换系统 AVPlayer/AVPlayerLayer，内嵌、后台音频与 `AVPictureInPictureController` 共用同一个播放器，不再加载 iOS libmpv。支持 HTTP/本地媒体、初始进度、播放/暂停、倍速、音量、画幅、字幕、原生 PiP 入口及中断/前后台意图恢复；音频用 `.playback/.moviePlayback` 和所有者租约，不使用该类别不允许的录音选项。PiP 不含 Flutter 弹幕，系统格式范围不等同 libmpv；锁屏、蓝牙、实体设备 PiP 仍需真机证据。

Documents/Application Support 根目录排除 iCloud 备份，持久业务数据不移到临时目录。活跃下载持有独立常亮 owner，完成/暂停/后台/销毁释放，不影响阅读器/播放器常亮。回前台与冷启动自动恢复生命周期中断记录，停止屏障竞态不复活手动暂停、完成或停用来源任务；系统挂起期间不伪装为持续下载。APK/DEX 管理在 iOS 显示仅支持 JS/API 的降级页，恢复的旧 APK 状态不会变成可执行来源。

弹幕入口、来源加载、开关、设置与本人凭据的官方匹配/发送恢复。切集清空并撤销旧请求归属，迟到响应不能覆盖新剧集；来源弹幕失败不终止视频，播放设置可重试。不借用或提取其他应用私有 AppSecret；[弹幕说明](DANMAKU.md) 和 [iOS 指南](IOS_ADAPTATION.md) 已更新。

工作流显式监听 `feat/ios`，macos-latest 构建 release no-codesign，校验 arm64/版本/框架后按标准 Payload 打包。模拟器跑原生 XCTest、JS、持久化与生产 PlayerPage 实际视频/弹幕烟测，再上传 `Triomi-iOS-Unsigned.ipa`；Tag 发布仅附加新资产。云端运行39547378733已完成全部门槛并上传最终 IPA 与视觉证据；详见本节首段和本地报告，不将模拟器/夹具结果外推为实体设备或真实账号验收。

本地最新：`flutter analyze --no-pub` 零问题；完整 Flutter 1279 通过/3 跳过，Python 工具 109 通过。Windows 生产播放器实际编译启动，loopback HTTP 解码 30 秒 MP4，位置推进、暂停保持、跳转、来源弹幕开关与恢复播放通过；桌面屏幕捕获被其他窗口遮挡，不记为目视视频验收。Android 普通调试 APK 本轮编译成功，未安装/操作设备；现存 KGP/CMake warning 保留。上轮 Documents/SQLite/Hive/凭据/备份互斥烟测保留其原范围。真实账号远端实写和 iPhone 实体设备不冒称通过。

首次源码提交 `380cfd9` 已推送到 origin/feat/ios，[macOS 运行39444028381](https://github.com/HyperionHXH/triomi/actions/runs/39444028381)已实际执行 SDK/CocoaPods 步骤，在 Xcode 阶段因备份锁 Swift 文件缺 Runner Sources 成员而失败，未生成 IPA。已补齐该成员、JS XCTest 文件定义和存储配置类型调用，后续构建结果另记；不把失败运行标为通过。

第二次 [macOS 运行39445216095](https://github.com/HyperionHXH/triomi/actions/runs/39445216095)已通过 release 真机架构编译、IPA 校验打包和模拟器应用编译；XCTest 因测试文件缺 `import WebKit` 而停止，后续行为烟测及产物上传未执行。已补该测试导入；不能把已打包但未上传、未过烟测的中间文件当最终产物。

第三次 [macOS 运行39446688364](https://github.com/HyperionHXH/triomi/actions/runs/39446688364)实际执行10项原生测试，其中8项通过：JS取消/超时/超限重载、Cookie域隔离与持久会话、flock、AVAudioSession、存储排除。导出和常亮两项因夹具向未启动的 FlutterEngine 注册通道触发断言，已改为运行中引擎的独立测试通道；没有跳过失败用例或放松产物门槛。

第四次 [macOS 运行39449835099](https://github.com/HyperionHXH/triomi/actions/runs/39449835099)原生 XCTest 10/10 通过，真实 Dart JS 超时重载通过。HTTP/选择器用例在取标题时误传 baseUrl，触发现有共享宿主的 URL 解析而断言失败；本地主机对相同宿主复现一致。已移除夹具取文本时多传的 baseUrl，保留原始标题断言，不修改 Android/Windows 选择器契约。CI 合并三组真实集成场景到一次模拟器启动，未删除用例或放松断言。

第五次 [macOS 运行39453571279](https://github.com/HyperionHXH/triomi/actions/runs/39453571279)（提交 d25f796）全部通过：原生 XCTest、合并后的 JS/存储/视频真实集成用例、未签名 IPA 校验打包与上传（triomi-ios-unsigned 11.4 MB）。feat/ios 的 iOS 适配、后台播放与无签名构建闭环完成，可从该 Run 的 Artifacts 下载 IPA 侧载。
## 当前请求：R190 动漫双模式搜索与桌面播放误报修复（0.15.4+190，双端已发布核验）

保留Bangumi资料搜索，恢复并列“播放源检索”，按名称查询已启用动画来源并分别展示结果、进度、错误、单站重试和分页。来源专属入口默认本站；可切回资料模式。切模式取消旧请求，晚到结果不覆盖当前查询，资料标签不泄漏到播放站。作品直接以原(sourceId,remoteId)进入本站详情、列表和选集，不依赖Bangumi收录、不按标题自动关联。

[#7](https://github.com/HyperionHXH/triomi/issues/7)：media_kit把FFmpeg网络诊断日志送入error流，旧页面立即显示致命失败，即使视频仍推进。已用实际Windows解码器回放截图同一`tcp: ffurl_read returned 0xffffff76`事件失败前复现；修后以当前媒体引擎idle+错误诊断为终止失败，活动/暂停/正常EOF不误报，真正404仍显示错误，重试可恢复。Android保留Media3原生错误语义。永久原生回归覆盖播放、暂停、缺失媒体、重开和正常EOF。

受控双端实跑使用生产SearchPage→DeclarativeSource/真实loopback HTTP→DetailPage→PlayerPage，不打开用户配置。Bangumi返回空结果，来源返回独有作品，两端均选第1集原生播放；Android实际时间`0:02 / 0:45`，Windows1125→3625ms，诊断不遮挡、真实404报错、重试恢复及暂停诊断通过。原API35只install-r保留数据，回环验收暂取消旧代理后已恢复`10.0.2.2:7890`。受控夹具不冒称外部所有站点播放通过；临时入口与视频资源已移除，最终正常入口构建/全量回归/签名和公开产物另记。按用户要求，issue修复及双端验证完成后才进入提交发布阶段；iOS独立工作区不变。

最终本机Flutter **1978通过/5平台条件跳过**，analyze零问题，Python **118项通过**，UTF-8与UI/文档漂移零错误；1481个源码/证据文件现有账号值/编码扫描零命中，本机无正式签名私钥，不冒称已扫描私钥。保留永久原生错误回归，双端loopback临时入口和视频已删除。正常WindowsRelease、Android正常入口Release验收包均已编译，Mihon ABI **128项通过**，原API35 install-r保数据恢复到正常入口。Android首次遭本地生成插件注册文件夹带integration_test，刷新生产入口/插件生成后已重建通过，未修改生产插件列表或跳过编译。最终签名与公开发布证据继续更新于[R190记录](delivery/evidence/R190-anime-source-search-acceptance.json)。

[v0.15.4正式发布](https://github.com/HyperionHXH/triomi/releases/tag/v0.15.4)已完成，[Android/Windows/publish三任务](https://github.com/HyperionHXH/triomi/actions/runs/42495342379)全部成功，源码`70734b20a543872f4ec8b1dd58fa841d85214457`。远端真实mpv回归将测试输出固定null以支持无音频设备runner，仍执行真实解码、播放时钟、可恢复诊断及缺失主媒体失败，不跳过测试、不修改生产输出。

五项公开资产均完整下载且GitHub digest/公共SHA256一致：APK **162852724字节 / `eb0982e46c9629419608cfac4250140c7a7c2c2346b84e5f6fcc768225066732`**；Windows ZIP **255557001字节 / `9d65be10c71682f201ce689728f0c0ef387b1c68a8881e04ae687b8135220497`**；MSI **244228297字节 / `26db6eb6c7ed7b808c4345b1f1a839f6bffc63a2aa1307ed8e021b0852e99eed`**。ZIP全部467成员匹配清单；APK实际版本0.15.4/190、原生产证书`731ecd30238ecc5b58ab739df0022eb9e1d8ed9a8c30b731fc9409baf8adf309`验签及ABI128通过。公开APK626成员与ZIP467成员账号值扫描零命中、无私钥/调试文件名；MSI仅原始容器扫描，不冒称压缩成员检查。10个既有iOS发布资产身份不变。#7已[回写验证及下载地址并关闭](https://github.com/HyperionHXH/triomi/issues/7#issuecomment-6723585460)。



## 当前请求：W189 Windows/Android功能对齐（版本保持0.15.3+188，Windows修订1，已发布并核验）

实际差距以[平台能力盘点](PLATFORM_DEPENDENCY_AUDIT.md)当前W189段为准，不沿用旧“没有Windows构建工具/不支持文件选择”的历史结论。Windows原有启动检查不是缺失，但下载后只打开ZIP而无安装交接；本轮补齐独立修订发现、完整核验后安装/回滚/重启、待安装恢复与空间维护，版本和Android构建号不变。

其余已接入：字体/图片/本地漫画COM选择器、插图保存到实际Pictures目录、小说选目录导出、独立常亮/执行租约、任务栏下载进度、SMTC后台媒体/媒体键、来源隔离WebView2登录态解析、追番/漫画Task Scheduler与前台协同检查及通知。已保留原有备份/字幕/规则更新/独立插件信任与账号边界，原设备数据不清。旧Windows客户端首次更新仍可能需要手动下载安装，因为旧版不会识别同版本修订。

本地完整Flutter **1975通过/5平台条件跳过**，analyze零问题，Python **118项通过**，编码零错误、UI/文档漂移零错误。正常main的WindowsRelease与ZIP/MSI打包成功；实际Windows Installer只读会话验证10个修订/卸载条件：修订2/10不能降至1，卸载仍允许；UI与执行序列分别使用合法的CostInitialize/InstallValidate锚点。原生helper独立进程smoke通过父进程等待、真实替换/重启、servicing注册表写入/较高修订保留、SHA拒绝、文件锁拒绝、中途回滚、失败窗口的具体结果路径、配置writer互斥与安全路径拒绝；注册表smoke仅用0.0.0+0独立键并还原。

实际原生集成在独立应用目录完成：真实TTF导入注册、本地漫画保留原文件、图片落盘、同名导出避让、任务栏API、SMTC和播放/暂停媒体键、按来源隔离的WebView2合成会话及精确媒体Cookie。当前用户计划任务的注册/两个开关与原任务恢复已证；隐藏后台Flutter进程实际运行两类空书架更新，独立重启读回完成时间。两条原生通知均收到Windows串行呈现确认。未打开用户配置、未登录真实站点、未发送远端账号写入。临时原生入口已删除。

限制：没有把powercfg未观察到的常亮请求写成通过；物理媒体硬件、文件选择对话框的人机操作、像素视觉、真实第三方账号仍未验收。1477个源码/证据文件及公开ZIP的467个成员现有账号值/编码扫描零命中，无私钥/调试文件名；MSI只扫描原始容器，不宣称检查其压缩成员；本机无签名私钥文件。完整证据见[W189记录](delivery/evidence/W189-windows-parity-acceptance.json)。

[Windows单端CI与发布](https://github.com/HyperionHXH/triomi/actions/runs/42470185658)全部通过；[原v0.15.3发布](https://github.com/HyperionHXH/triomi/releases/tag/v0.15.3)仅替换Windows ZIP/MSI/更新清单及公共摘要。源码固定`d840b7e41d6b85dea7251df19c596f677f605b01`；公开ZIP **255551354字节 / SHA256 `8369b3a70b7f4ab8e2fb28cd5ded7280cb17d5d4bf63073712ed08da6063b447`**，MSI **244216009字节 / SHA256 `c9cf3d675f879bf825017bd1f283702357069fa368cca21d99938ac6d9d1c11e`**。已实际下载全部公开资产，摘要与GitHub digest匹配，ZIP全部467成员与更新清单一致；执行公开包内helper的独立回归通过，公开MSI的10个条件与编译后动作顺序通过。原标签仍指向`481c964a9815fff5082dcb6c3715a93b768798f3`，未移动。

Android资产仍为ID **722895661**、162754436字节、SHA256 `cda8f7705114feadb17949fe087a074ac45628e29bb5dadd63bc3287354bf75d`，身份及实际下载字节均与发布前一致；10个既有iOS发布的全部资产ID/大小/digest保持不变。首次CI的工具链路径、上游下载504/摘要拒绝及提权runner测试夹具owner已修正：用vswhere找工具链、同源API下载原pin且保留独立校验、仅测试进程设当前用户默认owner；未绕过生产安全检查或重发其他平台。

## 当前请求：0.15.3（构建188）插件图标持久化、番剧封面与全屏空格暂停（已发布并核验）

已安装漫画插件的图标随可信安装下载、实际解码后保存为应用支持目录中的独立PNG；旧安装按可见图标惰性补齐，未安装目录仍可现场加载。图标不是插件执行/签名凭据，下载或解码失败不撤销可信安装、不替换旧有效图标；卸载只清本包图标。仓库刷新只修复URL元数据，不在全局安装事务内逐个等待网络图标；同URL更新后已挂载图标重新解析新文件。

[#5](https://github.com/HyperionHXH/triomi/issues/5)：番剧在线封面原先只读既有CoverStore而不写入，内存淘汰后需重取。现在仅对原有严格白名单的匿名Bangumi公开图片，在成功解码后按原URL写入同一存储；滚回、销毁重建及离线重开可复用。私有/签名/任意来源URL不共享此缓存，改变网络客户端仍隔离在途请求，损坏缓存按读取字节匹配移除后修复。

[#6](https://github.com/HyperionHXH/triomi/issues/6)：播放器输入层原只处理方向键，现空格按下只切换一次播放并消费重复/释放，优先于聚焦的全屏按钮；编辑框、修饰键、其他路由及停用状态不抢键。设置菜单打开时暂停播放器快捷键处理，稳定控制层身份避免菜单随手势层隐藏被重建。实际Windows生产PlayerPage解码30秒媒体，原生全屏2560×1600、焦点留全屏按钮时空格暂停、长按仅恢复一次、还原窗口后暂停均通过；真实菜单选项聚焦后Space打开倍速子页且视频继续。键盘由Flutter集成绑定注入，不冒称物理OS键盘验证。

发布前保护iOS：其merge `fd3cb7b`已固定合入旧主线`c8090cbd1472d766cddecec813cc2dab562406bc`，后续`c0de54e`等独立提交和当前文档明确仍以0.15.2为基线；本轮不修改iOS工作区、不让其自动合入0.15.3。实际最终状态与公开资产核验另记。

本地完整Flutter **1940通过/4平台条件跳过**，analyze零问题，Python117项通过、编码零错误、UI/文档漂移零错误；交付扫描零错误/35条历史模板警告保留。真实仓库MangaDex图标96×96/4282字节、公开番剧封面560×800/104716字节持久保存后，结束进程；第二原生进程用拒绝网络的客户端仍渲染两生产图片控件，网络请求0。安装信任与图标失败/更新/卸载由消费者回归验证，未为烟测重装第三方可执行插件。原设备数据未改；临时入口已删除。1451个源码/证据文件账号值及编码扫描零命中；本机无签名私钥文件，不声称已扫描私钥。正常main的WindowsRelease、Android验收Release及128项Mihon ABI通过；Android首轮依赖下载超时后只补入SHA完全匹配的既有缓存，未改源码/TLS。

正式[v0.15.3](https://github.com/HyperionHXH/triomi/releases/tag/v0.15.3)固定提交`481c964a9815fff5082dcb6c3715a93b768798f3`；[完整远端检查42446962575](https://github.com/HyperionHXH/triomi/actions/runs/42446962575)全部成功，Flutter **1943通过/1跳过**、analyze无问题，双端打包及Python检查成功。[生产签名发布42446979609](https://github.com/HyperionHXH/triomi/actions/runs/42446979609)成功，稳定更新渠道已指向本版本。自行触发的同提交重复Tag检查已取消，不冒称该取消运行通过。

五个公开文件已完整下载并核对GitHub摘要及SHA256SUMS；Windows ZIP467成员与更新清单逐项相符，MSI版本0.15.188；APK0.15.3+188、原生产证书`731ecd30…`、128项Mihon ABI通过。两包26个规则JSON与不可变标签Git字节完全一致；首次检查误对照本机11份遗留CRLF副本，已改为精确标签字节，不修改或归一化已发布资产。公开APK626成员、ZIP467成员、MSI及清单账号值/编码与私钥文件名扫描零命中。生产更新服务匿名发现本版本及5项摘要，未安装公开包；旧v0.15.2资产尺寸/摘要未变，issue #5/#6已关闭。完整证据见[R188验收](delivery/evidence/R188-image-playback-acceptance.json)。


## 当前请求：0.15.2（构建187）来源身份、追番与漫画阅读体验（已发布并完成核验）

Bangumi 改为隐藏、不可移除的内置资料/搜索能力，加载时恢复旧版删除、停用或替换造成的缺失；不作为可观看插件。新装只保留官方 Kazumi AGE；旧默认 AGE 与新规则的作品/分集 ID 不同，不按名称强行迁移。无引用的原始旧规则事务退役；有收藏、目录、下载、历史或播放关联的旧引擎保留原 ID，并在 AGE 的旧记录来源管理中处理；用户编辑规则不自动删除。

本机 Windows Kazumi 原始规则文件实际保存37条，官方活动目录18条，交集17条、本机独有20条、官方新增xfdmnext一条。20条并非仓库删除，而是官方定义标记`deprecated:true`后从活动索引排除；Kazumi保留了既有安装。现有“当前规则/已归档规则”分离，归档目录从官方仓库动态发现，单项明确确认、默认停用，不进入一键补齐。匿名观察中anime7、skr、yishijie取得搜索与目录DOM；WYDM只确认搜索，其他有DNS/连接失败、迁站/停放、SPA或挑战，不把这些称为全球失效或播放成功。[官方索引](https://raw.githubusercontent.com/Predidit/KazumiRules/main/index.json)、[索引生成排除归档](https://github.com/Predidit/KazumiRules/blob/main/script/update_index.dart)。aafun和moonci同域但机制不同，不能因此删用户规则。

追番提供全部/在看/想看/看过/搁置/抛弃；明确显示“已看N集/共M集”或“总集数未知”。稀疏资料不清已有封面，公共资料取得后持久补全；失败可显式重试。Bangumi状态同步移到收藏夹，独立选择WebDAV收藏、Bangumi状态、回传WebDAV及冲突策略；取消不能启动排队任务或永久关闭自动监听。推荐/时间表不再显示重复来源/状态小字。

漫画来源提供松散网格、全景松散网格、紧凑网格、带封面列表；常规窄屏两列，宽屏按完整宽度等分，字号增大时降低列数。外部设置移除无操作的阅读器提示入口，实际作品设置仍在阅读器。目录长按/桌面右键多选，支持书签、已读/未读、此前章节已读、删除所选下载；下载勾选、部分页码、已读淡化独立。SQLite增量v14持久逐章状态；显式未读有独立重置时钟，旧备份或旧设备历史不能复活末页。完整备份保留状态与书签，不因已移除目录的孤立状态生成不可恢复包。

阅读顺序独立于目录显示倒序；原始3、2、1的第1话进入第2话，中间显示当前/下一话过渡页。已确认多源/同源多作品合并顺序不重排，未完成下载的手动跳章与等待缺页分离。双端独立验收库实际观察对称布局、倒序1→过渡→2、页码、书签、已读淡化和同步对话框；Android另证独立强停重启保留及下载/删除，Windows另证右键操作栏。数据使用HTTP回环真实图片，不扩大为第三方站点阅读兼容；正式发布资产另记。

R187集成实证：正常main的Android0.15.2+187在原emulator-5554保数据install-r，SQLite11→14，6收藏/19历史/6下载关键字段逐行一致；4081章节身份、正文、标题/URL/排序保留，仅2条MangaDex原-1号识别为76.2/76.1。实际Conan匿名搜索1/1来源返回20结果及封面。正常WindowsRelease在原桌面库11→14后29作品/4293章节/8历史/10下载数量保留，真实推荐/追番/设置与同步对话框已观察。独立验收库双端实操4布局、1→2过渡、右键/长按书签、部分页码、已读淡化、未读重置及删除下载，临时入口已移除。

最终完整Flutter **1913通过/4平台跳过**（最后数字作品名与小数章节边界修正后再次全量通过），Python117通过、analyze零问题；UI/文档漂移零错误，交付一致性零错误/35条历史文档模板警告保留。最后review补充作品86的Chapter86.5被错误识别成5，失败前实证后修正，插件/顺序13项通过。归档真实HTTP中部分raw连接重置、一次官方索引超时、沿现有显式代理另遇TLS握手中断；失败保留，不换证书验证或冒称全归档播放可用。缺本机旧签名私钥前提的精确签名秘密扫描不宣称通过；实际账号值及编码表示扫描1189个源码/证据文件零命中。正式签名使用既有CI秘密，公开包下载、摘要及证书核验将在发布后完成。

正式[v0.15.2](https://github.com/HyperionHXH/triomi/releases/tag/v0.15.2)由259be590构建，签名发布42337843245成功。五个公开下载摘要与GitHub/清单匹配；Windows467成员逐项核验，MSI0.15.187；APK0.15.2+187、原生产证书731ecd30…及128项Mihon ABI通过，两端规则LF固定摘要一致。实际匿名应用更新接口取得本版本及五项摘要，公开包未在本轮安装。账号值及编码扫描公开APK626成员、ZIP467成员及MSI/清单零命中，无私有签名文件名或调试文件。

远端master/tag的打包和Python均成功，但两份已在本机全量通过的测试清理修正`detail_chapter_range_test.dart`、`detail_download_selection_test.dart`漏入259be590提交，导致远端仍在旧FakeAsync/数据库监听关闭路径挂起。已终止旧两运行42337839899/42337841940读取失败日志，不把它们记为成功。本次仅补测试和发布证据，不修改lib、原生、资产、依赖或版本；保持v0.15.2标签和已发布字节不变，补提交完整检查另记。

补提交1315492bf925a212442eb56bc0a706d74744f6dc的[完整远端检查42340371571](https://github.com/HyperionHXH/triomi/actions/runs/42340371571)全部成功：Windows **1916通过/1跳过**、analyze无问题，Android/Windows打包及Python工具检查成功。619个非测试/文档文件Git对象摘要与发布标签259be590完全一致。旧两个取消记录如实保留，不冒称标签流水线全绿。最终公开字节、实际更新发现、签名、原设备升级与review证据见[R187综合证据](delivery/evidence/R187-experience-acceptance.json)；发布版保持0.15.2+187，不为测试/文档补交生成另一安装包。




## 发布收尾：0.15.1（构建186）规则字节跨平台一致性

0.15.0/185功能提交2678440已推送，但发布前review发现Windows的autocrlf检出可改变随包规则字节，使固定摘要的公开协议头证明失效，进而影响默认完整备份。已停止185正式发布流水线42275247566，未交付其Windows资产；不重写标签或替换字节。本次以`.gitattributes`将规则JSON及官方目录固定为LF，不放宽备份凭据校验；Git在`core.autocrlf=true`下重新检出xfdmnext的实际文件仍为1927字节、零CRLF、SHA256为44aedb07ba77c822835f2f3e09fe18eeda82ee46cb3c69624fe39cca0db5c176。按每次推送新Release约定递增0.15.1+186；功能与185已实测行为相同，重新跑正式签名和完整远端检查。

## 当前请求：0.15.0 目录下载、完整番剧规则与后台更新（构建185，验收中）

漫画、小说目录提供逐章下载图标：等待/下载中可暂停，暂停/失败可继续，完成后直接打开对应章。原入口改为可选批量菜单：全部与未读；未读按当前作品的来源限定章节历史判断。小说参考[MixN当前分卷卡片](https://github.com/HyperionHXH/lightnovel-android-aggregator/blob/e0ef4f43cca2fd3864fe026ff49042ea3fc1e351/app/src/main/java/io/github/jiangyuyi/lightnovel/feature/sources/SourceBookScreen.kt)，默认收起、一次展开一卷，卷标题下可直接下载本卷；批量未读按卷组织实际未读章节，跳过已读及锁定项。原番剧播放列表选集下载保持不变，LNS逐章权限/专用字体及独立官方文件下载边界保留。

对照Kazumi `7265274fac136a0cfe6ee32ea37f32f06ea57672` 的规则管理、仓库和更新反馈，随包纳入KazumiRules `2967d7babafffa92dbf35fbcb69d0fd964139e63` 当前18条官方规则。生产安全加载器实网检查18条名称/版本/网址均成功；原mutefun的XPath自节点“.”被误拒已修，并保留人工验证流程。新装提供18条，升级保留既有启停、编辑及删除选择；旧安装想补齐来源可在“添加插件来源”执行“安装本仓库未安装插件”。已安装来源提供网址、版本、检查更新、单项更新及全部更新，更新按真实原仓库刷新、逐源报告失败并保留旧字节。番剧来源和仓库去掉搜索、语言与内容筛选，取消无效下载图标，保留明确安装/更新按钮。

应用更新下载由应用级单任务持有，离开页面/切换模块可继续，重入恢复进度、结果与显式取消；核验后仍需人工安装确认。Android独立dataSync前台服务、通知取消及传输CPU锁，不干扰原内容队列；不承诺强制停止/系统杀进程后继续。真实HTTP170187995字节调试APK在Home前接收44564480字节、Home后完整接收并完成原生签名检查，单次请求；服务结束后Wake Locks为0。该同版本包判为alreadyInstalled，未伪装可升级或启动安装器。

独立review修正暂停行停标记、源限定未读碰撞、快速点击丢请求、提交后离页继续、更新候选/安装器租约、取消收尾及Explorer已交接文件保护。官方xfdmnext含公开API协议头，备份只对完整固定字节SHA、来源ID/版本/类型及官方URL同时匹配的已发布定义作窄范围证明；任一私有修改仍拒绝，18源可完整备份/停用恢复。最终双端实操、完整回归和公开发布核验另记。

双端实跑发现GitCode规则镜像仍为17条、AGE1.5，现取消第三方规则镜像：始终优先官方raw，只有带原始请求头证明且无凭据的传输超时可转GitHub官方内容API；未知流超时/TLS错误不换主机。最终Android及Windows均显示当前18条/AGE1.6。相同版本仅JSON空白/对象键顺序变化不再误报更新失败，字段、类型、数组顺序变化仍拒绝覆盖；原字节及启停保持。实际全部更新已观察“已核验，规则未变化”。

Windows真实255470056字节公开ZIP在离页并最小化后完成整包/451成员清单核验，单次传输；实际旧包判downgrade，未安装。双端漫画未读批量仅chapter1–7完成，读过0与锁定8未入队；小说整卷0–3完成。Android真实前台服务Home/CPU保留及取消释放两项原生测试通过；两倍字号卷标题与下载本卷可见。完整记录见[R185验收证据](delivery/evidence/R185-experience-acceptance.json)。

最终Flutter全量 **1775通过、4项平台跳过**；更新器定向66通过/1跳过，下载目录定向49通过；Python工具117通过。首轮全量仅旧“番剧搜索筛选”测试仍要求已取消的栏，改为无筛选及漫画/小说独立状态行为后完整通过。Android原生Home/CPU/取消/代际与内容队列隔离2项通过。原生验收入口已移除，正常main构建、正式签名及发布资产另记。

移除临时验收入口后，`flutter analyze --no-pub`零问题，正常main Windows Profile与Android x64 Debug构建成功，实际DEX128项Mihon ABI通过。未改生产签名/安装确认。旧私密交付扫描脚本因本机缺少其硬编码signing.properties前提未运行完成，不宣称该扫描通过；本次未读取账号或向规则加入私密凭据。版本0.15.0+185将使用现有正式CI签名发布，公开产物核验另记。


## 当前请求：0.14.4 issue修复与漫画筛选合并（构建184，验证与发布中）

保留并合入此前Codex未提交的漫画书库/来源筛选精简；本次用户重新授权将这些改动与issue修复一起编译推送。取消的0.14.3/183不复用，递增为0.14.4+184。保留已提交的明确防盗版错误分类，不宣传绕过站点210。

- [#2 Windows全屏](https://github.com/HyperionHXH/triomi/issues/2)：原先只有移动端SystemChrome调用，未切换原生窗口。新增Win32当前显示器rcMonitor无边框全屏，保存并恢复窗口样式、位置和最大化状态；异常返回不伪装成功，退出播放器无条件尝试恢复原窗口。
- [#3 搜索视口](https://github.com/HyperionHXH/triomi/issues/3)：复现1000px页面中结果在608px结束。番剧搜索改为占满可用高度的单一懒构建列表/网格，来源信息、错误重试和下一页同一滚动面；不改漫画/小说搜索协议。
- [#4 完成后重播](https://github.com/HyperionHXH/triomi/issues/4)：原先完整看完仍保存总时长。完成后历史保留剧集身份与已看进度，但恢复秒数为0；定时、退出及自动下一集不再写回EOF。旧末秒锚点在解码器结束回调中回到开头，正常中途进度继续精确恢复；通知/蓝牙原生重播开始后重新保存实际秒数。

三组review补齐保存搜索结构校验、窗口show-state还原顺序、失败进入后的清理和原生MediaSession重播锚点边界。保存搜索只有通过当前来源筛选结构验证才写来源偏好，旧不兼容快照不再覆盖有效条件。实际Windows2560×1600显示器已观察全屏覆盖任务栏而非2560×1528工作区，普通/最大化还原；真实“境界”搜索20条填满窗口并可滚动。隔离Android生产播放器以本地30秒媒体完成两集后旧集从132ms重新播放，18秒时仍在该集。受控媒体不扩算为全部网站可播，多显示器/混合DPI未实测。最终回归、正常main构建与公开发布门槛另记。

最终本机Flutter完整回归 **1731通过、4项平台跳过**，`flutter analyze --no-pub`零问题，Python工具 **117通过**，UTF-8/媒体夹具/文档漂移检查通过。原生验收临时入口已移除。证据见[R184问题修复](delivery/evidence/R184-issue-fixes.json)。远端正式编译、生产签名、ABI与公开产物核验另记，不把Profile/Debug验收包称为正式安装包。

移除临时入口后的正常main Windows Profile、Android x64 Debug构建成功，Android实际DEX保留128项Mihon ABI门禁通过。正式Release签名及远端编译继续使用现有workflow，不替换生产签名、不启用验收开关。

## 当前请求：漫画书库与来源筛选精简（本地修改，不编译或推送）

漫画书库及独立书库搜索的“书库选项”移除管理区，包括本地漫画库、管理书架分类、
历史、下载及迁移入口；管理功能统一通过现有漫画设置进入，不删除用户本地数据。
书库筛选保留过滤、排序、显示、分组四个横向页签，下载及完结条件采用换行标签，
面板按当前内容收缩高度。漫画筛选修改即时保存，独立搜索返回后同步外层，面板重置
及空结果“清空筛选”均保存清空结果。

来源独立搜索、全局搜索进入来源及搜索深链不再显示热门、最近更新或浏览频道行。
来源筛选移除保存已应用搜索、取消及应用按钮，底部仅保留横排重置和完成；有效修改
按完整来源身份即时保存，关闭、遮罩及系统返回均保留条件，关闭后统一刷新一次。
不同来源条件隔离，热门和最近更新不携带搜索筛选。显式保存搜索快照继续优先，
未修改的搜索子页返回不覆盖原快照，来源筛选结构变化仍要求重置后再修改。

本轮仅在本地保留源码与测试，不增加版本、不生成安装包、不提交或推送。界面验证
使用真实 Flutter 控件和中文字体，覆盖320/480/1200宽度及320宽两倍字号，未安装
新APK或通过模拟器验证本轮界面。针对性62项及截图渲染8项通过，analyze零问题；
此前183构建与发布取消状态保持不变。

## 当前请求：0.14.3 拷贝访问限制与重试分类（构建183，仅保留源码修正，编译发布已取消）

用户补充HTTP210间歇出现、换代理节点可恢复。原始CopyManga1.4.85在本轮未改
域名、platform、UA或账号即恢复：电脑默认API链取得6章节、43阅读页及521309字节
图片解码1426×2048；Android模拟器直连DNS失败，通过临时CONNECT保持端到端TLS
恢复网络后，原始APK取得热门21项、6章节、16阅读页及402342字节图片解码1114×1600。
没有触发验证码，当前200不能证明绕过210，更不能证明永久解除IP或站点限制。
模拟器原有宿主记录、权限、源偏好、代理和探针已精确恢复；本轮不读取用户账号。

确认客户端可修问题：原插件将防盗版210包装为普通异常，MihonSource将其误归为
network，后台下载会按暂态网络错误排入自动重试。共享适配层现将明确“防盗版”或
“防盜版”错误归为permission，保留完整插件提示，不伪造HTTP状态元数据，下载队列
失败后不再安排自动重试。普通断线继续有限重试；不修改插件字节、平台参数或域名。

原插件API限流间隔100毫秒，章节方法内部会再取详情并按每100章分页，这些行为来自
插件本身。本轮未用大量请求刻意触发限制，未验证限流参数能避免共享IP被封；不会
发布“永久绕过”承诺。定向29项通过；本机全量Flutter1710通过/4平台跳过、analyze零问题、
Python117项通过。用户要求没有有效绕过改动就不用编译，本轮仅保留错误分类修正，
已取消183三条编译/发布流水线，未发布v0.14.3。当前正式版本仍为v0.14.2。
后续仅在有明确修复需要时编译，不把该分类修正宣传成绕过210。详见
[R183证据](delivery/evidence/R183-copymanga-retry.json)。

## 当前请求：0.14.2 漫画搜索与加载体验（构建182，已发布并核验公开产物）

漫画来源内、已安装插件库及添加插件的搜索均改为独立页面，保留来源筛选、分页和
返回后的浏览状态。漫画详情移除独立的补全资料/资料失败区域及网站相关推荐，
保留简介、标签、作者、状态与来源资料。来源菜单删除重复设置和浏览器等入口，
插件详情与来源设置各保留单一入口。

章节加载从进入详情开始保持等待，详情返回后使用最新插件 memo/隐藏字段读取章节，
详情失败仍可尝试原作品目录；只有成功的空列表显示无章节，格式错误和真实异常
显示失败与重试。来源内搜索/筛选及全局 Mihon 搜索给予150秒总预算，其他全局搜索
与小说发现给予60秒；底层网络错误、主动取消和过期响应检查仍然有效。

来源筛选的多选与三态分组采用横向换行标签，小型单选采用横排；三态保留不限、
包含和排除，原始筛选树位置与空排序不变。来源、插件库和插件详情显示仓库图标；
从已有索引为同版本旧安装补齐缺失图标，不改信任、启用或执行状态。不含仓库图标
资料的本地插件仍显示备用图标，未扩展 Android APK 原生图标提取。

拷贝漫画原始1.4.85 APK在隔离Android模拟器默认参数下取得搜索、热门21条、详情、
6章节及16阅读页；随后实际捕获HTTP210，站点JSON提示防盗版限制。同模拟器安装
完全相同APK的Komikku也返回相同HTTP210。原插件自身拦截器改写站点提示，两应用
保留相同插件错误；未发现可证实的宿主适配缺陷，不声称本轮解除站点限制。
单张阅读图片未完成解码，本结论不能扩展为阅读全链通过。

定向测试、真实中文字体的320dp/200%字号与480/1200dp筛选截图已检查；图标截图
使用受控图片证明网络图片组件接线，不能代替全部仓库图标实测。Flutter全量1706项
通过、4项平台条件跳过，analyze零问题，Python117项通过。Android182保数据升级后
三个搜索独立页、返回、精简菜单与真实加载/失败状态已观察；仓库连接20秒超时，
未重新通过Android界面安装JM，不把旧原生登记当作本轮界面安装验收。Windows
原始JM通过搜索48项、1章296页、图片1280×1646解码及阅读第3页绘制；真实详情
无被删除区域且目录正常结束。AndroidRelease及ABI128项、Windows普通Release
构建通过。版本0.14.2+182已推送并发布为[v0.14.2](https://github.com/HyperionHXH/triomi/releases/tag/v0.14.2)，
远端build/release流水线均成功，远端Flutter1709通过/1跳过、analyze零问题、Python117通过；
公开APK版本、v2签名、与原发布证书一致及128项
DEX ABI通过，全部公开下载哈希与Windows更新清单逐文件核验通过。详见
[R182证据](delivery/evidence/R182-manga-experience.json)。

## 当前请求：0.14.1 Komikku 插件兼容修复（构建181，已发布并核验公开产物）

原始 Jinman Tiantang 1.6.64 APK 在 Android 180 的搜索入口因缺少
`FilterList(List)` 立即失败，尚未请求站点；另缺 `HttpException(int)` 与
`getCode()`。这是 Android 宿主接口差异，与 iOS 规则实现无关。本轮按用户选择
对齐 Komikku 核心插件接口，并扩大至实际插件仓库依赖审计及 Windows 独立宿主。

已对齐模型、Rx/suspend 桥接、网络帮助接口、HTML/Rx 工具与 Injekt NetworkHelper。
插件 memo 原始 JSON 及来源快照通过 schema13 独立列保存，覆盖书架、历史、下载、
备份、WebDAV 和持久换源计划；本地标题覆盖不改插件原始状态。现代仓库支持
`repo.json` 指向的 Protobuf/gzip 索引和精确 JAR 资源；过期 GitHub tag 仅恢复同仓库
同文件名资源，不降级版本或以 APK 静默代替声明的 JAR。

Android 最终 R8 APK 已在隔离 API35 模拟器执行8组运行时检查及原始JM完整链路：
搜索48项、1章296页、85325字节图片解码1280×876。38项原生回归和debug/release
各128个实际DEX描述符门禁通过。冻结3070条APK仓库记录，2224个不同原始APK全部
通过签名/身份、加载及筛选检查，覆盖3056条记录、4081次来源执行；14个精确旧版
未取得，历史Kavita单独验收，不冒充直接库存通过。静态审计1720922个引用，剩余
70个可选modern decoder引用保留缺失状态；4个原插件辅助解码路径通过像素验证，
Webtoon内联路径和16KB页设备未实测，不将这些限制隐藏成绿色结果。

Windows 原始 JM 配套 JAR 已在最终代码上通过生产安装器、原生通道、隔离运行时、
真实网络和Flutter阅读器验收：搜索48项、296页、图片解码及第3页绘制成功。
3065个原生JAR URL中3014个安装/来源身份/GraphQL筛选通过，覆盖2221个不同SHA；
其余51个精确旧版实际返回404，不能计为通过。五个仅APK插件的转换加载/筛选单独
记录。Tenkaiscan原插件图像拦截器的翻转/反色链通过；MangaDex显式空排序经真实
插件URL构造验证，嵌套分组采用保留null的schema适配器，24条Java集成断言通过。
两个MangaCloud条目仍有非阻断ActivityThread反射日志，其相关懒加载路径未验证。
正式Windows普通Release构建成功；验收开关已恢复OFF，Release禁止开启。

完整Flutter回归1693通过、4项平台条件跳过；后续空排序增量37项定向回归通过，
analyze零问题，Python工具117通过。批量通过仅证明记录中的加载/筛选层级，不能
等同于所有站点的搜索、登录、验证码或阅读均已实测。版本0.14.1+181已推送并
发布为[v0.14.1](https://github.com/HyperionHXH/triomi/releases/tag/v0.14.1)。普通远端
build与正式release流水线均成功，最终远端Flutter全量1697通过、1项跳过，analyze
零问题、Python117通过；公开APK与v0.14.0签名证书一致，v2签名、版本和
128项DEX ABI通过。全部公开下载SHA-256与清单一致，Windows更新清单逐文件核验
通过，普通Release未包含隔离验收入口。设备阅读证据仍按本地验收版本单独记录。
具体身份、哈希、阶段与限制见
[R181证据](delivery/evidence/R181-jm-compatibility.json)及
[兼容决策](adr/ADR-2026-11-06-mihon-core-api-compatibility.md)。

## 当前请求：0.14.0 界面精简与插件库导航（构建180）

追番推荐保留完整筛选；搜索去掉重复筛选栏并保留关键词/分页，时间表仅保留季度与星期。旧时间表题材/评分等筛选不再暗中过滤结果。漫画浏览合并为一个“插件与来源管理”入口；插件库全宽展示名称/版本，右上角加号独立进入当前仓库推荐与搜索，搜索按钮按需展开顶栏输入框，仓库和规则来源移入更多菜单。推荐按实际配置仓库的名称顺序显示，不伪造热度或自动添加仓库。Komikku 固定参考与导航约束见[工作区 ADR](adr/ADR-2026-10-16-four-independent-workspaces.md#用户操作)。

全应用精简重复防御说明、冗余标题与副标题；保留真实错误、账号授权、备份删除、APK/JAR指纹与安装确认。小说发现、书架和搜索结果复用带明确描边的标签卡片，长标签按可用宽度省略并提供完整提示，更多标签菜单保留。独立review发现并修复规则设置返回后的插件状态过期覆盖，以及收藏确认中误导的“仅影响本机”说法。

实际Windows Profile与隔离只读Android模拟器已观察全宽插件列表、独立添加页、真实1601项公开仓库搜索结果18Manhua/1.6.4；小说标签浅深主题、320dp/200%字号可见描边且无Flutter异常。安卓真实Bangumi关键词搜索Frieren返回2条资料，筛选栏已移除。受控小说及插件状态仅用于界面验收，未执行伪装插件或访问用户账号，不冒称所有插件安装/来源网站可用；最终完整回归和远端编译结果另记。

最终完整Flutter回归 **1652通过、4项平台条件跳过**，Python工具 **87通过**，媒体夹具/文档漂移/UTF-8检查通过；旧历史交付模板仍有35条非阻断警告。首轮全量4项失败为3处已删除说明的旧文案断言、1处新测试选中行菜单而非顶栏菜单，分别删除过时断言并校正菜单范围，相关32项及最终全量均已通过。原生烟测入口已移除，正常main双端构建和远端发布门槛另记。详见[本轮原生证据](delivery/evidence/R180-ui-acceptance.json)。

临时入口移除后的`flutter analyze --no-pub`零问题，正常main Windows Profile与Android x64 Debug构建成功；Android普通入口实际完成欢迎页跳过并进入推荐首页，推荐筛选仍可见。Windows原生资产构建曾与测试进程争用sqlite3.dll，串行重建后成功；未以忽略构建错误交付。版本为`0.14.0+180`，按既定约定推送并创建正式`v0.14.0`，远端流水线及公开产物核验不混作本机实测。


## 发布补丁：0.13.1（构建179）

0.13.0源码`efde0a2`与正式发布流水线`42043192741`成功；同提交Windows、Android及Flutter测试/analyze均通过，但Linux Python检查发现新提交证据内网页前缀按字节截断后含Unicode替换字符。先前本机Python和编码检查发生在该证据加入git索引前，只覆盖当时已跟踪文件，不能扩算为最终提交全绿。现仅将该引用缩短到完整HTML标题，不改探测结论或应用业务；按用户“每次推送建新Release”约定递增为`0.13.1+179`、标签`v0.13.1`，不覆盖0.13.0标签/资产。正式版本兼容与真实包身份检查不变，重新核验全部已跟踪文本与公开资产。

## 当前请求：0.13.0 下载界面、来源兼容与主要界面一致性（构建178，本机验收完成）

参考 [Kazumi 下载作品卡片](https://github.com/Predidit/Kazumi/blob/02afdabf72af7eee04a7403786ee60236701086c/lib/pages/download/download_widgets.dart)及同提交的下载页、分集操作：作品为主要层级，默认收起章节，暂停、继续、重试使用带辅助说明的图标；具体剧集、漫画已下载页数和离线打开仍保留。WiFi、排序及批量操作集中到下载菜单，完整错误和字节信息按需查看，不静默隐藏失败。

共享卡片原描边位于 Ink 背景，可能被内部不透明 Material 遮挡；改为前景描边，并统一浅色/深色标签的未选、选中、禁用和焦点状态。小说长标签保留完整提示。番剧全局搜索仅查资料，不再显示播放站切换；详情内的选站播放、独立来源库和缺源迁移搜索不移除。

正式版本改用 `v0.13.0`，应用包为 `0.13.0+178`，后续修复用补丁版本递增。更新器识别正式语义版本与历史测试标签，以下载后真实包版本/构建号及平台校验作安装依据，不从语义版本虚构构建号。旧177及以前的更新器无法识别纯正式标签，首次升级需从 Releases 手动下载安装；不为兼容另发用户已取消的测试版本。

真实HTTP旧新差分复现：旧下载器把无后缀重定向HLS清单、HTTP200验证HTML保存为`video.mp4`并报告完成；修复后识别实际MIME、按最终响应URL获取相对分片并保留精确请求头，HTML/JSON错误明确拒绝。gzip清单不再把压缩长度作为解码后字节数；超大清单和错误响应通过请求独有连接关闭，不取消同客户端的其他传输。原生Windows实测还复现根Navigator上下文无Overlay导致下载网页解析直接空值失败；修正后生产浏览器已取得受控HLS与93字节响应，同样公开7sefun页面解析得到QQ媒体URL但请求404。Android公开页面解析超时；MXdm/DM84生产搜索连接超时、MangaDex返回站点challenge。上述均不冒称已可下载，见[来源诊断](delivery/evidence/R178-source-download-diagnostics.json)及[支持矩阵](SOURCE_CAPABILITY_MATRIX.md#0130-下载诊断补充)。

两组独立review修复gzip、失败响应释放、窄屏标题和打开菜单期间状态变化丢操作；原生实测再修正展开章节左右对齐，并将部分漫画打开也改为图标。最终全量Flutter **1645通过、4项平台条件跳过**，Python发布工具 **87通过**，`flutter analyze --no-pub`零问题。像素回归初次受FakeAsync阻塞，改为真实异步捕获后通过；Windows根导航回归已观察修复前`No Overlay widget found`与修复后完整后台解析/精确Cookie关闭屏障通过，不隐藏初轮失败。

隔离Windows Profile与Android x64 Debug实际观察浅深主题作品描边、展开章节/打开第二章、漫画暂停前缀的真实PNG、小说长标签、个人/设置分组、漫画书库及公开番剧资料搜索5条。Android320dp/200%字号标题与重试图标可见，无Flutter异常。两端真实受控漫画每章5页完成，Android Home与Windows最小化后3章HLS全部完成，未操作的作品仍暂停；Android作品重试只恢复失败第12项而保留暂停第10/11项。受控媒体不扩大为正片解码或全部站点可用，未做iOS真机验收，详细状态见[原生证据](delivery/evidence/R178-native-ui-download-acceptance.json)。临时验收入口已删除，正常main构建与最终公开资产核验另记。

## 已发布：R176/R177 插件语言筛选、完整本地备份与后台下载（0.12.0+177）

插件浏览真正应用持久语言筛选，区分全部语言与多语言扩展。108Read 的旧 Keiyoushi 发布资源已404，同版本新资源有效；自有仓库沿用完整生成和校验流程，刷新频率改为每日。云仓库提交 `5cb6eff` 已推送，1601项APK地址全量可达；公网生产客户端重新解析全部索引并下载108Read APK/JAR，大小与独立SHA-256一致。Android实际宿主安装并启用108Read，未将下载成功等同于全部站点可用。

本地完整备份默认携带下载漫画/番剧、已验证的部分下载、小说正文、封面及漫画APK与独立桌面JAR；元数据备份保留为明确替代项。Android使用系统SAF授权外部目录，拒绝卸载所属的Android/data、obb及本应用media目录；Windows默认文档目录，也支持真实文件夹选择器。恢复先预览与校验，成功后询问是否删除原ZIP，取消或失败不删；凭据、设备目录及插件信任不迁移。缺少原插件的提示、全来源搜索和人工核对迁移继续沿用既有WebDAV协议，日常同步不上传离线媒体。

下载按类型/来源/作品/章节分别保存，旧路径继续识别。作品展开显示每集/章状态、速度、实际漫画页数和打开入口；已校验漫画页可立即阅读并追加后续页面。串行队列支持逐项暂停、继续、调整待下载顺序，临时网络错误有限退避重试并尊重Retry-After，耗尽后暂停而非清空；验证、登录与付费限制不自动重试。Android使用私有dataSync前台服务与按需通知授权，等待网络/退避时释放CPU锁，恢复传输时重新取得；Windows网页解析下载不因最小化自动取消。不承诺系统强制停止/杀进程后仍继续。

首次安装提供主题和外部备份位置引导，已有数据升级不自动弹出，可从设置重新进入。漫画阅读修正空章节、加载期间切章、双页旋转、已下载前缀与保存位置的边界；完整离线章节不维持无用的下载订阅。Windows全SHA目录以扩展长度路径执行文件操作，URI保留普通文件格式。

实际验收已观察：Android普通main完成首次外观/SAF设置且重启不重播；三类受控真实HTTP内容在Home后台完成。Windows隔离实际界面最小化完成6作品12章，每类型2作品4章目录隔离，生产播放器打开超过260字符路径的视频并显示画面。Android实际导出4,267,881字节完整ZIP，Windows真实文件选择器读取、预览、合并成功并显示删除原备份选择；保留分支保留原ZIP。WindowsUnicode外部目录选择和十二章完整导出已观察。原生通知拒绝/CPU等待/真实Home/取消与备份目录20项通过，通知授权后进度/暂停另1项通过；完整Flutter仍在回归修复中，未将中间测试或受控夹具扩大为所有网站、网盘、iOS真机验收。

补充实操：Windows导出16,949,778字节十二章备份后，Android通过真实SAF预览12章并恢复成功；明确删除分支只删除`windows-full.zip`，原Android备份仍保留。Android LTR/RTL分页及垂直/条漫切换、快速手势后保持可操作；iOS没有物理设备，不冒称真机复现/验证。桌面插件下载与静态签名/JAR确认已观察，隔离Dart存储宿主因原生固定应用目录保护而拒绝发布运行时状态，未放宽保护来伪造整条安装验收。

收尾验证：移除所有临时验收入口后，最终Flutter全量1618通过、4项平台条件跳过；Python发布工具87通过，`flutter analyze --no-pub`零问题。正常main的Windows Profile和Android x64 Debug构建成功，最终APK冷启动实际显示紫色主题及正常推荐主界面，无临时工具栏。原生测试初轮受ActivityScenario独立测试Activity缺类/全局空闲等待阻塞影响，改为真实Activity启动、Home/STOPPED和有限生命周期等待后20项完成；不把旧测试进程崩溃当最终应用崩溃。审查复核备份保留、队列竞争/CPU锁/流取消、阅读器保存锚点与顺序没有剩余P1/P2。发布与公开资产证据另记。

176源码`81a38eb`已推送并启动正式发布。远端CI在格式化展开后的58处多行if要求显式大括号，Android/Windows构建通过但测试job止于静态检查；本机先前零问题检查发生在该次格式化前，不扩大为该提交远端全绿。补齐大括号后以177新构建发布，不重写176标签或替换其字节。两版本功能相同，177用于闭合最终提交的CI要求。
## 当前请求：R175 无感同步、连接状态与完整备份（0.12.0+175，发布验收中）

对照Kazumi固定源码57d13399，保留WebDAV精确进度与Bangumi收藏的不同职责。启动/恢复前台、收藏或历史变动后自动合并，10秒静默、30秒最大等待、3分钟前台探测；手动同步加入同一任务。同步页及个人页展示真实连接检测、成功时间与失败原因，Bangumi独立选择并单独报告失败。认证PROPFIND验证有效DAV目录，不把已保存或文件404当连通。取消收藏不会被旧Bangumi收藏重新加入，上传期间本地修改保留并再次提交。

完整备份仍由用户确认，与日常自动同步分开。封面4并发、JSON/压缩/ZIP独立isolate、逐项文件句柄；分阶段数量/字节进度、取消清理、换页继续与活动超时。上传v2清单使用最多64MiB对象并按剩余大小分配，减少重复目录请求，复用对象流式核验，ETag CAS保留。兼容读取旧v1；旧客户端不能读新v2云备份，跨设备恢复前请升级，普通ZIP格式仍兼容。

本轮真实坚果云：两份独立磁盘SQLite自动交换19→5页与取消收藏，启动/本地变化/恢复前台均无需手动上传；3,147,528B含下载媒体的完整备份上传、下载和完整性验证通过，9个阶段可观察。只使用隔离远端验收目录，完成后DELETE204；本机Kazumi配置文件摘要前后相同，未写其资料或现有备份。Windows Profile实际界面显示连接正常、自动同步与成功时间；API35隔离Android实际触摸上传完成并显示书架8条。未操作用户手机或声称全部网盘、iOS真机已验。

最终Flutter全量1522通过、4项平台条件跳过；备份流水线15项真实HTTP回归及同步/授权/调度33项通过。全量首轮3项壳界面失败来自旧测试未注入安全存储，补齐后相关33项及最终全量通过。临时验收入口已移除，隔离窗口正常退出0、自有模拟器关闭；本轮按用户要求包含上一轮审查与跨设备同步改动一起提交发布。正式发布资产结果另记。

## 上轮请求：审查修复与漫画/番剧 WebDAV 跨设备同步（纳入R175发布）

研究 [Kazumi 同步实现](https://github.com/Predidit/Kazumi/blob/57d13399df3f34641a1b3100822671e8c545cf30/lib/services/sync/webdav.dart)、[Komikku 迁移搜索](https://github.com/komikku-app/komikku/blob/master/app/src/main/java/eu/kanade/tachiyomi/ui/browse/migration/search/MigrateSearchScreenModel.kt)与[Mihon 备份说明](https://mihon.app/docs/guides/backups/)后，沿用 WebDAV 而不引入额外同步服务器。统一 `library.v1.json` 覆盖漫画/番剧收藏与取消收藏、未收藏作品的普通逐章历史、精确页码/秒数、续读章节和人工确认的番剧播放站关联。收藏与阅读时钟分离，支持即时回退、删除传播和同秒连续操作；历史清空不被旧设备复活。源 ID、插件包名与仓库信息保留为提示，缺源不丢记录、不自动安装/信任/启用。旧追番文档只读迁移一次，完整应用备份继续独立。协议约束、隐私边界与调研链接见[工作区 ADR](adr/ADR-2026-10-16-four-independent-workspaces.md#webdav-内容同步与来源恢复)。

缺源界面区分未安装、已停用与安装异常；漫画进入带包名/名称搜索的插件库，缺失播放站提示针对实际播放来源而非 Bangumi 资料源。来源不存在时可主动并发搜索所有已启用同类来源，最多四站，单站失败不阻断已返回结果；核对目标作品及章节后复制，保留原记录，跨来源从所选章开头继续。历史未收藏作品也能迁移且不新增收藏。实际桌面检查补上独立插件库返回按钮，并折叠冗长同步范围说明，窄屏可正常滚动。

审查修复：Android 规则 Cookie 以明确保存的来源 ID/主机授权隔离；追踪令牌/WebDAV 密码仅安全存储，旧 Hive 只在安全写成功后移除；远端 HTTP 需逐地址确认，DAV 凭据请求禁重定向；镜像切换保留来源注册表与活动 JS；Activity 关闭释放下载中安装包租约而保护安装器交接；Bangumi 非 2xx 不报告成功，状态同步不降低已有远端进度，公开分集分页有完整性/数量边界。播放器本地选集、作品进度及历史同事务，保存失败非阻断提示且保留周期重试。

验证：Flutter 全量 **1493 通过、4 跳过**；`dart analyze lib test` **No issues found**。真实 loopback WebDAV 与两份磁盘 SQLite 完成26次请求、5次修订，漫画19→5页、番剧543秒、准确选集关联、取消收藏和重开数据库均通过。Windows 隔离实际界面运行，检查宽屏/窄屏同步页、缺源对话框、插件库包名搜索及返回。API35只读隔离模拟器原生回归24项通过：首次22项通过，另两项缺少已有真实APK夹具，补齐后2项通过；包含新增跨源Cookie拒绝和incoming关闭/安装器保护。未操作用户手机，也未声明真实远端网盘或 iOS 真机验证。

上轮只生成本地原生测试包与隔离Windows烟测程序用于行为验证，未提交；本轮用户已明确授权合并修复、提交、推送并发布R175。以后每次推送仍须递增版本并创建新Release。
## 当前请求：Android 系统音量、公共网络加速与更新空间（已推送，0.12.0+174发布中）

用户手机报告总占用约903MB、应用支持目录758.6MB；无法读取该手机目录，不将报告改写为本机实测，也不把所有空间归因于视频缓存。源码确认 `AppUpdateHost.discard` 对已交给安装器的APK返回成功但永久保留 `filesDir/app-update/install` 副本；正常Dart finally只清理下载中间文件，进程被结束仍可能遗留。现改为独立的 incoming/install 留存策略：安装交接期间保留、安装结果回调释放，启动维护清理已安装/过期/孤儿文件，显式清理只删明确可回收项；不触碰下载、备份、账号或用户手动文件。

本轮对照Kazumi HEAD `7c708fa3f688a1ea709c7c2947bf7aaa13af9558`及10月23日 `b2bd7ae0d0b7e65616298847a1fce42e53664eb1`，迁移可选规则镜像、共享ECH匿名传输、连接释放以及既有持续缓冲/紧凑播放器体验，不复制需要签名的私有评论镜像。Bangumi官方v0与Next评论在本机无代理直连超时；公开镜像可达。设置新增“公共网络加速”，只作用于公开元数据、封面、规则和官方Next评论，账号、私有请求、原始视频及自定义仓库保持原路由；关闭后仍走官方直连，失败会真实显示，不伪造空成功。

隔离API35 Android无代理实际验证：subject=400602、subject评论20条、episode评论282条、搜索3条、热门3条、规则17条均成功；关闭加速后官方直连请求按超时显示错误。Windows生产烟测使用DIRECT ECH适配器，同样获得上述公开数据；Windows未宣称完成真实鼠标菜单点击。Android生产播放器实际读写系统 `STREAM_MUSIC`：5/15→按键6/15→手势7/15，换集及重开保持；桌面仍保留原应用音量增益，未被系统轮询覆盖。

收尾审查修复公共加速切换误销毁下载连接池：通用传输保持实例、每请求读取当前策略，公共资料消费者独立刷新；真实loopback在切换前后保持同一下载流并成功读取后续请求。ECH的DoH引导复用普通适配器，按完整DoH URL执行系统PAC，不套用Next域名的DIRECT决定；本地代理实际收到DNS CONNECT。更新候选的显式删除失败保留页面所有权，页面销毁则只放弃所有权而保护安装器读取；同路径交接可在进程重启后重试，未知旧租约不阻止清理本进程新建候选。

本轮日常验证：应用内更新留存、Android媒体音量原生测试共19项通过；Flutter全量测试1453项通过、4项跳过，`flutter analyze --no-pub`零问题。Android Debug APK与Windows Profile构建成功。源码提交`ddc6823`已推送；发布版本元数据`0.12.0+174`提交`4b9eaec`与标签`v0.12.0-test.174`已推送，正式签名Android及Windows ZIP/MSI流水线[40182350865](https://github.com/HyperionHXH/triomi/actions/runs/40182350865)正在构建并发布。发布资产完成后再补核验结果。

交付约定：用户要求此后每次推送都创建新Release。自0.13.0起使用不带`test`后缀的正式语义版本标签，Android build number继续单调递增；运行`.github/workflows/release.yml`并核验Android APK、Windows ZIP/MSI、更新清单及校验和；不得把“已推送提交”称作“已发布”。
## 当前请求：R173 菜单、评论与三源弹幕（已发布0.12.0+173）

用户要求菜单/评论修复后研究弹幕，选择B站＋Animeko并追加非B站覆盖与Kazumi功能；后续明确本轮只做观看与设置、不做发送。现新增Gamer动画疯，三源独立组合，双端实网可见；修复提交`531cd92`与标签`v0.12.0-test.173`已推送，[173预发布](https://github.com/HyperionHXH/triomi/releases/tag/v0.12.0-test.173)五项资产已完整核验。

- 菜单参考Kazumi `1e3e111553b74c07f4412fa8a0e7959821caa789` 的锚定分组选项，改为最多296逻辑像素的圆角浮层，同一面板内切换倍速/比例/偏好；实际安全留白、短屏滚动、系统大字号、外点/Escape/返回与旋转均有行为回归。菜单与异步动作保持控制条，设置立即应用并保存，不重建媒体。
- 评论共同失败的本机根因是连接路由：直连 `next.bgm.tv` TCP超时，系统已启用代理但Dart来源层未继承；显式走该系统路由后两个匿名接口均HTTP200且符合现有Next数据结构。Kazumi镜像匿名401，不复制其签名凭据。现显式应用代理优先，否则Windows WinHTTP及Android ProxySelector解析用户系统路由；保留协议/排除、每URL PAC、取消、TLS与错误，不启用代理、不扫描端口、不改系统设置。两评论面板在客户端替换时取消旧请求并独立重载，旧内容保留。
- 评论/菜单阶段完整Flutter1365项通过/3项跳过，Android原生系统代理行为3项通过；纯IO无Binding时只在可用messenger上解析系统代理，不创建UI Binding，无宿主DIRECT，真实平台错误仍保留。257MiB WebDAV真实流式loopback、清单CAS及无Binding回归通过。新增弹幕后最终回归结果另记，旧数量不扩算。
- 真实Windows Profile Flutter引擎打开生产PlayerPage并播放自建六分钟测试媒体，鼠标实际展开新菜单、选择1.5倍并见选中态；Android新建API35 `emulator-5590` 同样打开/触摸选择。两端均通过生产客户端显示subject400602真实公开短评和episode1227087真实讨论/嵌套回复；Android长短评在与生产详情相同的外层滚动约束下可完整滚动。仅Android临时设备配置系统代理作为网络前提，未触碰用户手机、账号或资料，未进行远端发表/编辑验收，不能声称任意网络可达。
- 初轮菜单安全区与测试调度/POST303问题均已修并回归。临时UI宿主曾误把embedded评论直接放入有界容器，产生长文溢出；修正宿主为生产滚动契约后实跑无此溢出，未向生产加入嵌套滚动。两次模拟器宿主图形进程崩溃，换host GPU后完成剩余验收；不冒称物理手机或全部设备矩阵。临时Dart入口、专用模拟器已清理，用户原工作区及设备不变。
- 生产双源采集、精确映射、分段与预算、独立状态/重试、手动分集/链接纠正与秒数偏移已接线；删除旧弹弹play凭据/登录/发送客户端，不主动清除旧安全存储。协议中的旧弹幕URL只保留序列化兼容，不再被播放器消费。
- 实网生产客户端：芙莉莲subject400602→md21087073→ss46089→ep779775，整集protobuf7361条，末条1559.658秒；Animeko ep1227087为83条。实际Windows播放器显示7359＋83条、Android7357＋83条且可见远端弹幕；公共计数随时间变化。Android触摸切单源/关闭/恢复双源，切第2集立即清屏并重新显示5688＋30条，B站本集+2.5秒偏移真实键盘输入保存，Animeko仍0秒。
- Hybrid与Gamer各自内存TTL5分钟、最多16项/2MiB，合计4MiB；手工绑定按作品＋章节最多128项，不自动下载或持久缓存视频/弹幕。B站分段不完整整源报错，CN/global同池不叠加，关闭单源不清另一源。严格区分空结果、未匹配与网络错误，保留地区/TLS/账号限制；播放倍速、暂停、seek和迟到加载有时间轴回归。

操作入口、固定上游源码、五集研究及当前B方案边界见[弹幕说明](DANMAKU.md)。Android/Windows真实引擎验收均使用独立临时资料与自建六分钟媒体、真实远端弹幕，不冒充真实站点视频全链路或全部物理设备；用户资料与账号未动。临时Dart入口、自有窗口、专用AVD和端口转发已清理；正常main双端最终集成构建与发布资产验签结果另记。

新增非B站实证：bangumi-data固定94ea82be的subject381666《百合是我的工作！》无任何B站地区映射；Gamer ACG128544→anime113239→video33254，全12集身份验证。真实生产客户端首集985条、0–1420秒、三种模式；Windows和Android实际面板均显示B站无匹配、Animeko4条、Gamer985条，自动续播第2集后为3＋726条。官方JS的geo=TW,HK是“弹幕来源显示”池筛选而非客户端所在地；缺参数400的初判已纠正，不更网络地区或绕过权限。

Kazumi观看设置已补：即时显示区域、字号/字重/行高/透明度、彩色/描边、停留与倍速跟随、碰撞或海量预算、5秒去重、OpenCC简繁、关键词与安全正则的启停/编辑/删除/导入/导出、保留屏蔽规则的恢复默认。桌面/横屏右侧面板、手机滚动底部面板；弹幕目录筛选/集号定位/长目录分段，附加OP/ED正确可选。Windows半屏区域立即保存；Android半屏、去重、输入spoiler规则最终Prefs读回0.5/true/规则。绘制复用排版缓存，不逐帧排版。发送与聊天室按用户选择不做，不承诺所有番剧或网络都有弹幕。

最终Flutter **1421通过/3跳过**，Python工具 **87通过**，`flutter analyze --no-pub`零问题，编码零错误，交付引用零error（历史35条模板warning保留）；旧弹弹play开发登录/发送端点及无生产消费者测试已删除。独立审查修复PAC第九路由误关活跃流、零超时语义、重定向体长度及跨源Cookie2头，12项真实IO回归通过；B站附加section的主题曲ep780514可纠正。第三源/设置定向78项通过，最终正常main的Windows Profile、Android x64 Debug均构建成功，临时宿主已清理。本地未存生产签名文件，正式构建使用既有Actions密钥、不生成替代证书；独立扫描1257源码文件已知私密账号值命中0（不冒称覆盖不可读取的签名密码），公开资产验签另记。

发布：[正式流水线40105980056](https://github.com/HyperionHXH/triomi/actions/runs/40105980056)的正式签名Android、Windows ZIP/MSI及publish均成功；[同提交CI40105934796](https://github.com/HyperionHXH/triomi/actions/runs/40105934796)四任务全绿，远端analyze零问题及Flutter测试通过。五项公开下载完整读取，大小/SHA-256与GitHub摘要和SHA256SUMS一致；Windows450文件与更新清单逐成员一致，EXE0.12.0+173、MSI0.12.173只读确认。APK包名io.github.hyperionhxh.triomi、versionName0.12.0、versionCode173，apksigner验证通过，生产证书SHA256仍为`731ecd30238ecc5b58ab739df0022eb9e1d8ed9a8c30b731fc9409baf8adf309`，166及之后同签名正式版可覆盖，不需卸载/清数据。

173公开APK SHA256=`cf1bbf6b68a472a3d085f3af3791333cf252e403f2a43c81012be288e2aa8915`；ZIP=`d26101e6d50261c04cbff601198b56a09ab6640121d891ad619888b31213c644`；MSI=`6f46964ea7094f8a4d7c52adaf55b4364df3d682e74dfe0f32bab5205ad36414`。APK601成员与Windows450成员扫描已知账号值命中0、未含私钥/签名properties/调试日志文件。首轮下载超时后按原公开URL断点续传，最终字节重算正常；未替换发布资产或标签。没有向用户手机安装、卸载或清数据，也未用最终公开APK宣称物理设备全来源验收；修复阶段双端生产组件和真实远端数据的准确范围见上。

## 当前请求：R172 MixN近期同步、紧凑提示与缓存控制（已发布0.12.0+172）

用户追加要求推送编译后，修复提交`99aab0e`与标签`v0.12.0-test.172`已推送；[正式发布流水线39795109827](https://github.com/HyperionHXH/triomi/actions/runs/39795109827)成功，Android正式签名、Windows ZIP/MSI与publish任务完成。[172公开预发布](https://github.com/HyperionHXH/triomi/releases/tag/v0.12.0-test.172)提供五项资产，公开字节验证结果另记。本轮对照的MixN近期改动不在主分支，而在`feature/multi-source-foundation`：`89cbfe40d1d240fbd266bbb3ae120b407e788d65`（2026-10-22 12:35:51 +08:00，分页及作者搜索）及`d8a23c0e5c40026f44d796344618e4cf8c63429d`（16:08:08 +08:00，作者补全与有界缓存）；10月21日没有该窗口内的上游提交。另对齐10月15日账号成长/签到`253079fba2d492e29909a54ed300120ca75d16e9`与成功路由优先思路`f178c1a44a5c7f76d06b4177e147d006db8f78e3`。

- LNS标题/作者组合搜索使用官方引号模式，去掉把上传者`UserName`误作作者的回退；发现/书架/搜索按需补全真实作者与简介，原卡片身份和已显示内容不丢。详情/目录/列表共享有界缓存（64项、512 Ki字符、5分钟、四并发、8秒期限）及在途合并；官方文件下载权限仍独立实时读取。正文专用字体改成原子返回`{family,data}`，编码副本32 MiB/128项LRU；Flutter原生字体无法安全卸载，不把编码缓存上限冒称引擎字体总内存上限。
- LK/LNS显示站点真实等级/经验，区分成长等级和访问等级；签到后读回权威资料，轻书架奖励只使用前后差值，无法读回就显示未知，不伪造零奖励。小说左右分页与卡片均跟随手指，取消回弹而不保存目标页，原点击/键盘/章节边界不变。内置小说站连接只在当前DNS答案内优先上次成功地址，不替换URL/Host/SNI，不添加旧IP或绕过TLS/代理。
- 视频退进反馈200逻辑像素宽、约42像素高，顶部显示；控制栏显示时避开48像素标题栏。原音量/亮度/长按倍速提示保留。
- 两端持续向本集结尾预载，不再由短时间窗停止；Windows明确关闭mpv磁盘缓存、压缩包前向内存128 MiB，Android为应用堆上限1/8且最多128 MiB，回看缓存0。达到字节预算后随播放释放继续补充；高码率整集可能超过预算，不能承诺全部整集常驻。没有新增自动离线下载。
- 网页HTTP响应缓存按全局128 MiB/最早写入7天策略在冷启动后维护；设置提供实际用量、确认清理及清理后重测。只调用Android `WebView.clearCache(true)`与WebView2 `ClearBrowsingData(DISK_CACHE)`，不删Cookies/DOM、下载/续传、正文/字体、账号、来源、备份及待安装更新。存储扫描可取消，不完整统计不显示为完整用量。Windows原生清理使用独立固定WebView2 SDK 1.0.3537.50，不修改Pub插件缓存。
- 通用设置增加“启动时检查应用更新”，既有安装默认开启；关闭时不创建启动网络客户端，进行中关闭会取消并阻止晚到弹窗，手动检查保持独立。不会自动下载或安装。

空间调查与实际证据：普通在线小说阅读不调用`saveChapterContent`，持久正文来自显式下载或备份恢复，不能据空间增长自动删除。171桌面450文件固定安装负载341,099,361B，其中扩展运行时250,278,794B，不属于逐集视频缓存；私有JAR首次重建后校验复用。media_kit默认`cache-on-disk=yes`是mpv文档描述的潜在追加磁盘缓存风险，但本机六分钟HLS对照只观察到报告写入221B/220B、可见临时文件0B，没有复现视频负载写盘，不能认定它就是用户历史增长的唯一根因。

实际烟测使用独立临时资料与新建API35模拟器，未写入/清除用户资料：18,266,832B六分钟动态HLS，Android暂停在2879ms后继续缓冲到360000ms（约19.7秒），Windows暂停2500ms时缓冲359916ms/总360000ms；均为生产内核加自建媒体，不冒充真实站点测速。Android持久目录中85,348 KiB为调试`flutter_assets`固定负载，播放后HTTP缓存仅188 KiB，没有新增18 MiB视频文件。真实2 MiB网页响应烟测：Windows HTTP类别2,953,608→819,592B、Android2,098,497→168B，双端合成HttpOnly Cookie前后保持；Windows烟测先显式关闭第三方Webview后宿主正常退出0，直接带活跃插件销毁的临时入口曾异常退出，未把该入口失败冒充生产缓存页面故障。


参考：[Kazumi固定版本缓存策略](https://github.com/Predidit/Kazumi/blob/b935bd448a9c80f91062871781d74a93b51586a0/lib/services/player/playback_cache_policy.dart)默认1500 MiB、低内存模式2 MiB，并随计费网络/低内存设置调整；[图片缓存统计与清理](https://github.com/Predidit/Kazumi/blob/b935bd448a9c80f91062871781d74a93b51586a0/lib/services/storage/image_cache_service.dart)。本项目Android为Java堆内Media3，不直接照搬1500 MiB以免OOM；持续预载与容量保护是两层独立约束。[mpv缓存语义](https://mpv.io/manual/master/)、[WebView clearCache](https://developer.android.com/reference/android/webkit/WebView#clearCache(boolean))与[WebView2选择性清理](https://learn.microsoft.com/en-us/microsoft-edge/webview2/reference/win32/icorewebview2profile2?view=webview2-1.0.3537.50)用于核对磁盘/内存及会话保护边界。
普通应用实际巡检覆盖Windows公开推荐/时间表/番剧详情/轻之国度发现、Android推荐/时间表/小说公开列表及滚动；桌面真实鼠标拖动阅读器从1/10到2/10，短拖回弹与原位置保持。Android真实视频拖动和Windows键盘跳转的小提示均在顶部。不使用调试模拟器帧耗时证明发布版零卡顿；未用真实账号执行签到/付费/整书下载，也没有所有来源或全手机矩阵的可达/流畅承诺。

修复阶段验证：Flutter **1340通过/3跳过**（跳过仍为OS文件链接权限等平台限制），`flutter analyze --no-pub` **零问题**，Python工具 **89通过**，编码检查零错误、文档扫描无error。独立API35设备通过 **21项** Media3缓冲预算/释放后继续加载、原生表面生命周期及网页解析回归；没有使用`connectedAndroidTest`操作用户设备。Windows普通主入口Profile与Android普通主入口Debug均构建成功；Android正常`main`在自有模拟器实际载入公开推荐/封面、启动维护无未处理异常。三个临时Dart入口、六分钟媒体夹具及自有服务/模拟器已清理。随后按用户追加指令把版本升至172并通过正式发布流水线；本地修复阶段实操不扩算成最终公开APK在所有设备的完整验收。

172发布字节核验完成：五项公开资产全部完整下载，本地大小/SHA-256与GitHub资产摘要及`SHA256SUMS.txt`逐项一致；Windows ZIP的450成员全部重算与更新清单一致，解压总字节341,188,369B。APK包名`io.github.hyperionhxh.triomi`、versionName=`0.12.0`、versionCode=`172`，`apksigner verify`通过，签名证书SHA-256仍为`731ecd30238ecc5b58ab739df0022eb9e1d8ed9a8c30b731fc9409baf8adf309`，可覆盖166及之后同签名正式版，不需卸载/清数据。APK SHA-256=`d272d00874c3e0cdc60c7d954b81442b9cf2d5ffcdd78c97e74fe3c6b2a17f3d`；Windows ZIP=`21ae3fc6c36bfae3850d2f23267f1ac57ed666b7a4153d26310195eb6abb89c1`、MSI=`150cf5ba4e51ed19fb385461b7918130eba587d84ee65212ecf62aa370f9b6c1`。本次未对用户手机安装、清数据或卸载，最终实机体验由用户随后试用。


## 当前请求：R171 双击交互及 Kazumi 获取/播放兼容（0.12.0+171）

取消左右各四分之一双击退进15秒；空白画面任何位置双击均暂停/继续，键盘跳转、横拖和可调跳过按钮不变。回归覆盖左右及中间位置，不再发出 seek。

本轮对照 Kazumi `184f8db535f9b4098ada763fcefea8e602126dc7` 与官方规则 `ba8e10b35b0c3a56bbb6032a12356b0473844c64`，发现的是规则协议与网页媒体提取差异，未发现需要整体替换解码器的证据，因此针对获取/解析链路修复：

- 当前官方17条中 dalvdm、giriGiriLove、LMM、mgnacg、moonci、mutefun 六条已采用 API9；旧上限8会在导入前拒绝。现支持兼容1–9子集并回放17条规则，不宣称全站可播放。
- API9 `searchApiConfig.sourceTemplate` 将搜索ID变为真实详情页；补齐带前缀及重复 `@source`、编码和HTTPS校验、API搜索/XPath目录混合模式。公开单次请求中 dalvdm/LMM/moonci 旧数值路径为404，规则模板路径为200；这不是首帧延迟或全部网络性能基准。
- ezdmw 的相邻节点 XPath 联合播放列表及 `useLegacyParser` 规则字段沿获取链路保留。旧式 iframe 地址提取按规则开关执行，保留完整签名查询，不全局扫描任意字符串。
- Windows 保留真实父页链接导航以遵守 Referer，但在 DOM 就绪时前进，不等图片完成；受控慢图夹具 DOM约17ms、完整load约4013ms，说明旧逻辑有额外等待，不冒充真实网站普遍提速。
- 两端根据响应MIME和有界清单前缀识别无后缀HLS，兼容fetch/XHR二进制消费，不消耗播放器原响应。观测到的流类型传到Media3及下载器，避免清单被当成MP4；Media3使用其自身HLS MIME常量。Android旧WebView在开始/进度阶段安装回退脚本，过期回调与重入取消均有归属检查。

最终验证：完整Flutter **1305项通过/3项跳过**，`flutter analyze --no-pub`零问题，Python工具 **89项通过**，编码零错误、文档扫描无错误。独立新建API35模拟器的最终网页解析/Media3生命周期回归 **19项通过**，未使用或清理用户设备。Windows真实WebView2从含3秒慢图的父页进入播放页，578ms取得无后缀HLS，media_kit实际显示320×180动态测试图，位置3000ms、缓冲11958ms；Android实际解析同一HLS并显示动态真帧，缓冲推进到12000ms，左右双击依次暂停/恢复（2723ms→3163ms），两次切换、零seek。均是生产组件加自建媒体夹具，不冒充真实站点首帧或完整手机矩阵。临时烟测入口及自有HTTP服务已清理。

独立复核补齐四处消费边界：空video不再把当前HTML页面误认为视频；DOM source的HLS类型保留；真实父页重定向以原生顶层URL验证；fetch省略凭据的策略一直传到下载，禁止重新附加Cookie。提前离开父页产生的原生ConnectionAborted仅在仍指向已确认父文档时忽略，目的页证书/网络失败仍报错；回归同时覆盖父页取消与TLS失败。

边界：不把GiriGiriLove挑战HTML、HTTP200入口或兼容导入等同于可播放，不添加验证绕过，也没有“所有来源与Kazumi同速”的证据。额外生产Dart公开API9探针在下载固定官方规则快照阶段遇到网络异常，独立读取raw.githubusercontent.com也超时，未进入搜索/目录链路，未记为在线成功；前述三站详情路径比较是另一次公开HTTP观测，不能合并冒称整条应用实网成功。

修复提交 `e443f04` 已推送master，标签 `v0.12.0-test.171`；[正式流水线39715302611](https://github.com/HyperionHXH/triomi/actions/runs/39715302611)的Android、Windows、publish三任务均成功，[公开预发布171](https://github.com/HyperionHXH/triomi/releases/tag/v0.12.0-test.171)含APK、完整ZIP、MSI、更新清单及SHA256SUMS。五项公开资产全部完整下载，大小、GitHub SHA-256及SHA256SUMS逐项一致，Windows更新清单450个成员重算后完全一致。公开EXE ProductVersion=`0.12.0+171`，MSI只读ProductVersion=`0.12.171`；未安装MSI或启动公开Windows主程序访问用户资料。

公开APK包名 `io.github.hyperionhxh.triomi`、versionName=`0.12.0`、versionCode=`171`，apksigner验签通过，生产证书SHA-256仍为 `731ecd30238ecc5b58ab739df0022eb9e1d8ed9a8c30b731fc9409baf8adf309`，可覆盖166之后同签名正式版。APK SHA-256=`d99008acc70f7dc6dc62e97fca339c2b02af2a70d1cca8ffc5b9bcd2e0f2053f`，ZIP=`d0dfd46b2b1699f8f1cc9d931642f3aff59324094e4161b8bf34e1a85da70bfa`，MSI=`dbb220b137d94509b9fe277fb1f5386a0251b33e34b801742017abcabf54a6b3`。独立临时API35移除自有debug验收包后安装最终公开APK，普通主入口实际载入推荐、三列真实封面，系统包信息读取171；不是物理手机或全部来源播放验收，原用户设备与资料不变。



## 当前请求：紧凑音量/亮度手势提示（源码0.12.0+170）

滑动调亮度/音量 HUD 参照 Kazumi `player_adjustment_hud.dart`：顶部居中200px宽胶囊，32px图标圆底、实时百分比和细进度条；保留原调节步进、音量持久化及亮度可用平台边界。跳转HUD、长按倍速HUD和双端播放器交互未改。参考图已按要求读取后删除。

回归状态：尺寸回归在360×640手机与1280×720桌面均通过，检查胶囊宽度≤200、总高≤48、距顶部约25、位于垂直中心以上；同时操作实际触摸手势并断言音量/亮度数值更新、进度一致、松手后音量保存。Flutter播放器交互及续播专项14项通过，完整Flutter静态分析零问题。Windows隔离Flutter引擎分别在360px与720px容器渲染亮度与音量手势反馈截图，均更新到目标百分比并正常退出；未打开应用个人存储，也未触碰运行中的应用实例。

版本提升至 `0.12.0+170`；本轮只提交并推送源码，不构建、不改发 `v0.11.0-test.169` 公开包。两张项目根目录参考图片已删除。


## R169：默认番剧仓库、缓冲进度与可选启动更新（0.11.0+169）

番剧规则仓库首次打开会在没有保存设置时启用官方 KazumiRules `index.json`；已有自定义列表及显式清空状态不被默认值覆盖，漫画 Mihon 仓库不变。Android 原生 Media3 通过 `bufferedPosition`、Windows media_kit 通过播放器 `stream.buffer` 更新进度条次级轨道，显示当前网络已缓冲位置。

Kazumi 参考实现桌面 mpv 缓冲上限为 1.5 GiB，media_kit 当前默认是 32 MiB；Triomi 桌面播放器使用有界 128 MiB 预算，不照搬可能占用过多内存的 Kazumi 上限。Android Media3 原有 LoadControl 未改。来源网页解析、站点响应和视频传输是不同延迟阶段；没有跨来源同网络基准时，不宣称所有来源卡顿已被根治。

播放失败界面改为限宽响应式卡片，保留错误详情、重新加载及选择其他集/线路。Android/Windows 发布版启动后检查官方版本，筛选支持当前平台且资产/校验清单完整的较新版本；“稍后”按平台记住当前 tag，出现更新版本时再提示。“查看更新”进入现有下载、核验与二次安装确认流程，不自动下载或安装。更新检查网络失败不阻塞首页。

回归状态：全量 Flutter 1297 项通过、3 项跳过；播放器续播/缓冲条、默认 Kazumi 仓库及用户移除行为、更新版本筛选与启动弹窗双尺寸测试通过。首轮暴露的调试模式启动检查计时器问题已修复后重跑全量通过。

`flutter analyze --no-pub` 零问题；Python 工具89项通过。Windows release 和 Android 验收 release 均编译成功，APK 包名及版本码169已核对。Android 验收构建显式设置 SDK 环境及 `--android-project-arg=triomiAcceptanceSigning=true`，不作为正式签名包发布。正式包通过 GitHub 既有生产签名 Secrets 构建，不读取或输出密值。本机未连接 Android 设备，未做真机播放验收；Windows 本机 MSI 打包受缺少 .NET SDK 限制，正式打包由带 .NET 10 SDK 的既有发布工作流完成。

真实 Windows Flutter 引擎隔离烟测已完成：1100px 桌面与360px手机宽度分别渲染更新弹窗，中文字体/内容/双按钮截图无溢出，关闭后的返回意图符合预期；不打开 Hive/SQLite、不影响现有实例。正常实例启动因已有用户实例而按单写者保护返回32，未强杀用户进程；改用临时无资料 UI 入口的独立引擎渲染，完成后删除入口，不将其称为 Android 真机或整个应用旅程验收。参考源码：[Kazumi缓冲进度条](https://github.com/Predidit/Kazumi/blob/main/lib/pages/player/player_progress_bar.dart)、[缓存策略](https://github.com/Predidit/Kazumi/blob/main/lib/services/player/playback_cache_policy.dart)、[启动检查](https://github.com/Predidit/Kazumi/blob/main/lib/services/update/startup_update_check.dart)。

已推送修复提交 `c4bb696`（包含此前顶部紧凑倍速提示提交），标签 `v0.11.0-test.169`；[正式发布流水线39609802212](https://github.com/HyperionHXH/triomi/actions/runs/39609802212) 的 Android、Windows、publish 三任务成功，[公开预发布169](https://github.com/HyperionHXH/triomi/releases/tag/v0.11.0-test.169) 已发布，五项资产完整下载后大小、GitHub SHA-256及SHA256SUMS全部匹配，Windows更新清单450成员逐项核验一致。APK包名正确、versionCode169，apksigner验签通过且生产证书指纹仍为 `731ecd30238ecc5b58ab739df0022eb9e1d8ed9a8c30b731fc9409baf8adf309`。公开Windows EXE ProductVersion=`0.11.0+169`、MSI只读检查ProductVersion=`0.11.169`，未安装MSI、不影响现有实例。APK SHA-256=`6d4604541981fd1d1ecd74ea7e5e9aa3366dbc31fd15d450f61faf089286ebbd`，ZIP=`67b7c190deb569bc2971b5da4f16836245f12db8a34ed42f8a2bd0f0938fb91b`，MSI=`3b12bbab6777dfb66c630409b839db90314404e90941ce0fc22b22ecd2d607e2`。

发布后对当前源码额外复核：四项相关回归文件共68项通过。使用生产 `KazumiSource + DioSourceHttpClient`、与当前官方索引相同版本的规则，对三站公开搜索“葬送的芙莉莲”进行单轮实际网络探测（独立主机无账户/浏览器Cookie桥，不绕过验证）；三站均得到搜索、目录和HTTP200播放入口：

| 来源/规则版本 | 搜索含网络(ms) | 目录含网络(ms) | 本地内容分类(ms) | 首个播放页HTTP(ms) | 目录集数 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 7sefun 1.3 | 897 | 804 | 0 | 616 | 20 |
| MXdm 2.4 | 816 | 264 | 0 | 253 | 40 |
| sorani 1.0 | 977 | 314 | 0 | 1941 | 28 |

这轮可见的耗时主要在站点网络/播放页而不是本地播放链接分类；三站都仍需网页JS解析，因此不能把HTTP200当视频首帧/稳定播放成功。首次独立探针还观察到raw.githubusercontent.com两次12秒规则下载超时，随后一次1.35秒成功；该现象发生在仓库分发阶段，不是已装来源的播放卡顿原因。未拿不同网络的快照比较冒充同条件Kazumi基准，也未宣称缓存扩容能修复远端慢站。失败交互另参考[VLC Android固定版本的`encounteredError`](https://code.videolan.org/videolan/vlc-android/-/blob/fe2833f50e526e9f5367b5e2b7ec23074a80b437/application/vlc-android/src/org/videolan/vlc/gui/video/VideoPlayerActivity.kt)：其单确认按钮直接离开播放器；本应用保留观看上下文并提供重试/选集线路，错误说明置于深色视频卡片，不照搬退出式对话框。



## 当前请求：长按倍速提示缩小（未构建）

按用户反馈修复长按倍速提示过大：不再复用居中230px通用进度HUD，改为视频顶部居中94px宽的单行小标签（小速度图标与当前倍速），位置参照Kazumi `PlayerSpeedHud` 的顶部25px；亮度、音量和进度反馈不变，长按及释放恢复倍速逻辑不变。现有鼠标长按回归新增尺寸和顶部位置断言，修改前实测宽230px失败，修复后交互专项12项通过、局部静态分析零问题；360/720px双尺寸触摸/鼠标临时渲染烟测通过并已移除，截图确认位置及占用范围，测试字体为占位字形，不冒称真机字体视觉验收。按要求只提交源码，不编译Android/Windows包、不触发发布，当前公开168包不包含此后续修复。
## 当前请求：R168 评论入口、手机手势与桌面输入（0.11.0+168）

用户澄清后的核心是**观看页内与视频并行的分集讨论**，不是仅在详情外面增加作品短评。对照 Kazumi `video_page.dart` 的选集/评论页签以及 `queryBangumiEpisodeCommentsByID`，观看页在竖屏视频下方提供选集/评论，横屏与桌面通过顶部评论入口按需打开同一选集/评论侧面板，不恢复常驻右栏。分集目录来自 Bangumi v0，讨论与楼中楼来自官方 Next `/p1/episodes/{id}/comments`，与作品评分/短评接口分开。只自动匹配唯一的同编号正片；SP 等特别篇、编号不明或歧义时明确选择 Bangumi 分集，不拿播放站 ID 猜测。

评论请求、刷新、排序、分集选择与视频状态完全独立；未关联条目有明确说明，错误可单独重试，刷新失败保留已有讨论，换集/换关联取消旧结果。分集评论当前提供匿名阅读及嵌套回复展示，不提供分集回复投稿；下述详情评分编辑不能冒充观看页分集回复功能。

番剧详情增加置顶「概览 / 评论·吐槽 / 角色 / 关联 / 制作人员」分区，公开短评匿名读取，播放站条目仅使用已确认的 Bangumi 季度关联。个人评分与吐槽使用用户自己的 Bangumi 会话：先读取已有评分、正文和可见性，再只 PATCH 评分/正文/可见性；新收藏必须明确选择状态。提交后读回确认，账号切换阻断旧草稿；不借用 Kazumi 私有凭据、不向真实账号写入测试评论。对齐 Bangumi 服务端的 trim/NFC 正文规范化以及「想看」不能保存评分的约束，保留收藏状态、标签和观看进度。

播放器输入统一在原有解码视图外处理：空白画面横向拖动预览目标时间与偏移，松手才提交；全宽对应 180 秒，夹在当前视频时长内，取消不提交也不保存预览为续读。左侧上下滑动调亮度、右侧调应用内音量，显示图标、百分比和条形反馈。桌面左右键单次 15 秒；长按重复步长 20、25、30 秒并封顶，每秒最多接受五次，松手/失焦/离开页面重置。上下键以 10% 调应用内音量，不改系统音量。鼠标/触摸长按使用已保存的长按倍速（默认 2x），松手、取消或后台恢复原倍速，不擅自恢复暂停播放。

已观察的隔离生产组件烟测：Windows 真实解码六分钟自建视频，方向键显示 +15 秒、音量 90% 及反馈条，鼠标长按状态实际进入并在释放后退出；独立 API35 模拟器真实解码，空白拖动显示目标 1:28 / +71 秒，亮度 71%、音量 70% 和默认长按 2.0x 均有可见反馈。Android 旋转后原生 viewId 仍为 0、播放序列仍为 1，进度持续前进。此前作品短评通过显式本地 HTTP 代理载入真实 Bangumi 作者、评分及正文；它不是分集讨论实网成功证据。同机当轮访问分集链路出现超时/TLS连接中断，不冒称线上讨论已加载。

Review 已发现并修正：原始指针取消时 Flutter 仍可能发送拖动结束，需先撤销预览；拖动时音量快捷键不能清空待提交 seek；Bangumi 正文规范化和「想看」评分会导致原始输入严格比较误报失败。手势取消与快捷键冲突的回归先失败后通过，Bangumi 服务端语义有契约回归覆盖。依赖解析就绪后的阶段性完整 Flutter 为 1287 项通过 / 3 项跳过；最终完整回归为 **1295 项通过 / 3 项跳过**，静态分析零问题。最终普通 `lib/main.dart` Windows 与 Android 调试构建成功，真实主界面两端启动。

用户澄清后新增的观看页分集讨论专项为 21 项通过。Review 捕获并修复竖屏重复挂载评论面板（回归先观察到两个实例）及 SP2 错配正片 2；按实际布局约束只挂载一套面板，特别篇改为明确选择。真实 Windows 与 Android 窗口已观察视频和本集评论区域并行、评论网络错误可独立重试时播放仍为 true 且 loadSeq 保持 1，Android viewId 保持 0。由于本机当轮分集链路 TLS/连接失败，正文、楼中楼、排序、刷新与独立选择讨论分集的视觉验收使用明确标记「本地协议验收（非线上评论）」的临时响应；不将它称作线上评论载入成功。临时入口已删除，最终普通应用不含这些响应或测试账号。

实际详情烟测还发现置顶 header 声明64但实际子高52，造成无效 Sliver 几何及正文空白；强制子高匹配声明后，生产主题回归和真实 Windows 概览/评论入口均恢复。

源码 `55263a7` 与标签 `v0.11.0-test.168` 已推送；[源码 CI 39535692298](https://github.com/HyperionHXH/triomi/actions/runs/39535692298) 成功，[正式发布构建 39535698172](https://github.com/HyperionHXH/triomi/actions/runs/39535698172) 的 Android、Windows、publish 全部成功。[Release](https://github.com/HyperionHXH/triomi/releases/tag/v0.11.0-test.168) 已公开，沿用既有正式签名 Secrets。公开下载的全部五个资产大小及 SHA-256 与 GitHub digest 一致，SHA256SUMS 四项匹配；Windows ZIP 中 **450** 个文件的集合、大小和逐项 SHA-256 与更新清单完全一致。APK 132,471,216 字节，SHA-256 `38997896fdd61874c4f2a255aba2b979fe451e9c6cd73dd05c490a9575476840`；ZIP `0696aba36a8337b8c5a7c1d949247b77967567d99be6f5ef59e0436c68091ba2`；MSI `b0b25de34abd44edf437ceda4f6000b14bc9f5a87a64e5316d87c6ecb9cac13f`。

公开 APK 经 apksigner 验签，证书 SHA-256 `731ecd30238ecc5b58ab739df0022eb9e1d8ed9a8c30b731fc9409baf8adf309` 与166/167一致，包名正确、versionCode=168。独立临时 API35 模拟器安装旧正式167并设置深色主题，再以 `install -r` 覆盖正式168，安装成功、读到168、原深色偏好保留；不触及常用设备数据。公开 Windows 完整 ZIP 解压后的 EXE ProductVersion 为 `0.11.0+168`，实际主界面启动、正常关闭。MSI完成字节校验，未执行安装验收。临时入口、协议样本服务、ADB转发及本轮临时模拟器均已移除，模拟器列表只余原 `noval_api35`；Windows原安装版正常恢复。iOS分支和另一对话工作树未改动。

## 当前请求：R167移除本机可选xkcd并正式推送发布（0.11.0+167）

用户明确要求推送发布，版本递增为0.11.0+167，沿用166正式Android签名与现有手动release工作流；不生成替代密钥，不修改旧标签或资产。源码`2a0f6ea`和标签`v0.11.0-test.167`已推送，正式[构建39401127876](https://github.com/HyperionHXH/triomi/actions/runs/39401127876)的Android、Windows和publish全部成功；[Release](https://github.com/HyperionHXH/triomi/releases/tag/v0.11.0-test.167)已公开，非草稿预发布。

xkcd是可选的科普/程序员题材漫画网站，不是Mihon/Suwayomi运行时，也不是应用必需内置组件。已按用户授权在本机普通主程序中通过「插件管理→卸载→确认」移除`eu.kanade.tachiyomi.extension.all.xkcd`，实际观察已安装列表为空、漫画浏览页仍保留MangaDex且五语言xkcd来源消失；卸载保留书架、历史、下载及来源设置，不删除通用插件实现、不屏蔽用户以后自行安装。

本次发布包含下述播放器/评论、真实画幅、Windows可见失焦解析和缺失扩展原件修复。源码已有完整Flutter1268通过/3跳过、analyze零问题、双端普通主入口调试构建与真实交互证据；发布前更新契约69项通过。公开五项资产均完整下载，大小、GitHub SHA-256与SHA256SUMS逐项匹配，Windows更新清单450成员逐项重算一致。APK摘要`7de6d80a…`、ZIP`545fb473…`、MSI`093dd825…`；APK验签通过，证书SHA-256仍为`731ecd30238ecc5b58ab739df0022eb9e1d8ed9a8c30b731fc9409baf8adf309`，实际版本0.11.0/167。Windows实际EXE为0.11.0+167，MSI为0.11.167，公开完整ZIP已解压并真实启动，仍仅显示MangaDex且xkcd未重现；本轮未重新安装MSI。

独立API35旧正式166设备实际通过更新页匿名检查识别167、展示「166→167可更新」及真实125.7MiB APK；应用内下载校验信息请求随后发生HTTPS失败，本轮不称应用内完整下载/安装通过。公开APK已由正常Release下载完成，在同一独立设备显式`adb -s emulator-5566 install -r`覆盖成功，未卸载/清数据，普通冷启动成功，先前保存的深色偏好和「我的」工作区保留，更新页实读构建167。没有操作用户手机或保数据设备的connected测试，验收结束只关闭此独立设备并恢复原Windows安装版。

源码1227文件与公开APK/ZIP成员的已知账号秘密扫描零命中，无私钥、签名属性或调试材料；旧扫描器固定本机签名路径已不存在，远端GitHub签名Secret不可读，故不冒称其精确秘密值扫描。正式签名完整性由公开APK证书核对与166同签名覆盖升级证明。后续文档提交不移动167标签、不重建或覆盖这些公开资产。

## R167实现与验收记录：Kazumi式播放器视觉、可调跳过与直接评论入口

已实际打开本机Kazumi MSIX2.3.9.0的番剧详情、吐槽和桌面播放器，对照只读参考源码`_refs/kazumi/lib/pages/player/player_item_panel.dart`、`info_comments_view.dart`。观察到圆头进度、较大圆形拖动点、专用80秒跳过按钮，以及直接可选的匿名吐槽页；按其交互独立实现，不复制私有凭据。

播放器改为4px圆头轨道、8px半径圆形拖动点，按钮使用圆润图标及胶囊/圆形按压区域。底部左侧集中上一集、播放/暂停、下一集与跳过，右侧只保留视频比例、选集、倍速、全屏；字幕、画中画、线路及原播放选项移到顶部播放设置，未删除原能力。跳过默认80秒，长按或桌面右键可改1–3600秒，播放设置也可进入；保存在原`player.controls`中，旧配置自然继承80秒。单击仍只显隐控制层，外侧各四分之一双击退/进15秒，中间一半双击暂停/继续，跳转夹到当前时长且不擅自恢复播放；Android比例选择直接应用到原生视图，不重开媒体。

旧吐槽已存在但藏在目录下方，且传入作品并直接指定吐槽时跳过首载。现详情标题卡直接提供「评论 / 吐槽」，复用原独立分区和官方Next匿名接口，按实际`data`结构展示作者、头像、相对时间、五星评分、正文与分隔。播放站作品只读取已确认的canonical关联，无关联明确禁用，不猜ID、不解析播放；修复切条目迟到响应、失败页offset重试、缓存页替换及无需先加载概览的独立缓存。此轮是公开评论阅读，不新增发表评论或借用Kazumi认证。

已观察的隔离生产组件烟测：Windows真实解码240秒本地视频，暂停0:44→跳过80秒到2:04，修改为30秒后3:24→3:54，窄窗边缘双击退15秒到3:39；Android独立新建API35设备真实解码，中间双击暂停2:35→左侧双击2:20→右侧双击2:35，旋转仍保留2:35暂停画面，默认跳过到3:55，长按保存20秒后返回重进仍显示+20s。双端真实官方评论均通过普通本地HTTP代理载入，Windows从第一页底部继续实际加载下一页；并非全网直连或全部实体设备验收。无改动原用户账号/收藏配置，未在保数据设备运行connected任务。

首轮定向播放器/番剧详情10项通过、完整Flutter1258项通过/3跳过，`flutter analyze`零问题、编码零错误。独立Review找到720×320横屏比例菜单溢出，回归先复现92px底部溢出，改为滚动受控弹层后通过，并在独立API35真实720×320逻辑横屏完整展示当时三项、实际点选后重进确认选择保留，未重建原生view/重开媒体；该发现已闭合。普通Android主程序从推荐→FX战士久留美→顶部评论按钮实际载入真实评论；普通Windows入口已启动，未把外网加载等待当作真实评论通过。临时组件入口/构建脚本均删除，桌面原安装版已正常恢复，独立设备已关闭。公开166资产与签名未改变；此为发布前阶段记录，最终R167发布结果见顶部。

### 追加：Windows来源诊断与真实画幅（已包含于R167）

画幅改为原始比例、16:9、4:3、16:10、21:9、1:1；统一受约束的居中画面边界，仍保留两端各自解码后端。旧`fit`只迁移画幅为原始比例，其他控制设置保留。Review发现media_kit_video2.0.1的nullable参数不能清空已缓存比例，改为外层控制画幅、内部contain/fill，不向依赖传nullable比例。实际Android暂停画面切换曾暴露仅改TextureView矩阵不可见的问题；新增原生表面几何回归先得到2.25而非1.6，再以原有平台视图受约束布局修复，保持view与媒体打开计数不变。Windows真实暂停视频已观察4:3→原始比例立即恢复；Android真实暂停末帧已观察原始→4:3→16:10→原始，画面宽度随之变化、仍暂停且原生viewId保持0，非菜单文字验收。

同机生产HTTP适配器按相同查询「海贼王」对比7sefun1.3、MXdm2.4、DM841.4，直连和本地HTTP代理的搜索、目录、播放页均HTTP200且解析结果相同，样本没有搜索规则或TLS失败。独立双端生产播放器实播同一MXdm页面成功；DM84同一页面Android已解码，Windows可见但失焦时错误取消解析。Windows原实现把inactive也当后台，回归先复现取消，再改为仅hidden/paused/detached取消；修复后未获焦点的可见Windows窗口已真实解码DM84。不能据此声称全部来源或所有线路均修复。

7sefun样本两端均未成功播放：Windows捕获到的groupvideo.photo.qq.com视频直连229ms及本地代理925ms均HTTP404，Android播放页未返回有效地址。只确认该候选失效，不外推整站失效、不加入猜测的域名黑名单或关闭TLS验证。外网时效、网络和来源兼容性仍须分别判断。

漫画Windows原档只读副本显示xkcd1.6.0的历史`executable=true`，但mihon-desktop原安装目录缺失，不能把它当当前可用状态。独立Java21/Suwayomi实测同一APK转换HTTP500并报VerifyError；原生JAR安装成功，英文3312章节、2页及真实JPEG读取成功，另四语言来源可响应；MangaDex生产Dio搜索、章节、at-home与真实JPEG也成功。因此不是统一的网站或Java缺失问题，APK的Android字节码不保证可转为桌面JVM。安装500现区分APK转换/原生JAR加载阶段，保留认证与传输异常。扩展管理只读检查本机状态、APK/JAR原件及运行时文件；缺失恢复同版本重新安装入口，不自动下载、启用或恢复信任。最新重装错误优先展示，避免被旧缺失提示遮蔽。

实际Windows隔离UI已观察缺失提示、禁用开关、同版本重新下载及独立JAR来源/指纹信任确认。其临时路径不满足生产原子发布的真实应用支持目录绑定，确认后的安装被安全拒绝，详情正确显示该新错误而非旧缺失提示；这是隔离烟测边界，不冒称完整应用重装成功，也未放宽原子发布路径校验。原生JAR的真实宿主执行/章节图片证据来自前述独立JVM烟测。

追加专项78项通过，最终完整Flutter1268项通过/3跳过；两端调试构建成功，专项Review发现的原始比例回切与重装错误遮蔽均已闭合。不将临时组件包当正式更新包；随后已按用户要求推送发布R167，最终正式资产及升级证据见顶部。

收尾补验：Windows真实暂停画面16:10→原始比例也已观察；最终普通`lib/main.dart`的Windows/Android调试构建均成功，Android普通主入口已实际启动。移除遗留诊断Dart脚本后`flutter analyze --no-pub`零问题，文本编码零错误。所有本轮临时入口、探针脚本及五个临时Windows支持目录已清理；仅关闭本轮自建API35设备并移除其端口转发，桌面原安装版已恢复，未安装到用户手机、未改写其账号收藏，也未改动公开166下载资产。

## 当前请求：R166 播放器交互与手动扩展仓库（0.11.0+166，双端已发布）

本轮按用户要求收口播放器与Windows漫画扩展管理，不改写下方R165历史发布记录。播放器页面来源在后台解析真实视频，不再要求用户通过地址确认对话框继续播放；解析失败仍展示错误、重试及返回操作。选集仅由按钮按需打开抽屉，不常驻占用视频宽度。单击画面切换控制层，双击暂停/继续，不再按左右区域点击跳转进度；紧凑控制层保留显式进度操作。

Android旋转复用原生视频视图与解码器，不因横竖屏布局切换重新打开媒体；播放错误时保留可操作控制层。这里不承诺所有网页都能提取视频、所有网络可达，或所有设备旋转完全无卡顿。

Kazumi与Mihon仓库在全新配置中均为空，必须手动添加；升级沿用用户已经保存的仓库、启用状态、已安装插件与原数据，不自动删除原设置。Windows漫画扩展页保留可见搜索输入，可手动添加/移除仓库、发现并安装插件、管理启用状态。Mihon保留用户输入的原仓库URL作为身份，按实际索引位置解析相对元数据及下载地址，不将其悄悄换成内置仓库。手动添加不代表自动信任：APK发布者核验与用户确认仍然有效，桌面JAR代码另行展示来源及SHA-256并明确确认，APK签名不为JAR背书。

已观察的有限烟测：Windows隔离入口使用生产PlayerPage，从本机`/watch`页面静默解析并由真实解码器显示视频，观察到悬停控制层、按需选集抽屉及HTTP404错误下控制层/返回退出。Android生产原生Media3路径在样本视频中，竖屏3.792秒到横屏6.125秒持续播放，`/sample.mp4`请求计数保持23；暂停于1.625秒后旋转保留同一帧。模拟器SwiftShader曾显示陈旧原生图层，后续host GPU观察到真实视频，不能把该渲染现象外推为所有实体设备表现。

实际Android补验发现中心手势区域高度为零，边缘单击回归未覆盖该区域；改为整行拉伸后，生产原生播放器在中心双击真实暂停于1.500秒，按需选集抽屉展开，404错误控制栏及返回退出均已观察。原生设备7项instrumentation通过，覆盖Surface替换、播放/暂停意图、后台/PiP边界以及未知扩展启用拒绝与幂等卸载；它们不替代真实解码画面。

Windows使用临时Hive/内存数据库，但未伪造扩展宿主：手动输入用户的公开`HyperionHXH/Mihon-Extensions/main/repo/index.json`→常驻搜索xkcd→下载当前1.6.0 APK/JAR→显示独立代码信任确认→显式启用→五语言来源详情和实际插件PreferenceScreen→停用→卸载→编辑/移除仓库→重新打开仍无仓库，全部实操通过。本机直连raw连接重置，验收临时配置了用户已有的本地HTTP代理；不把此轮结果称为无代理全网成功。原Windows偏好/书架/历史未改写，测试前宿主状态目录为空，测试后宿主登记恢复为空。

验收操作事故：本轮`connectedDebugAndroidTest`在结束时由Gradle自动卸载了`emulator-5560`的目标应用，原验收模拟器的应用私有数据随之丢失；并非产品升级逻辑或手机设备操作。已检查既有SQLite/导出备份和AVD快照，没有该模拟器完整的近期备份，不能声称原数据已保留或完整恢复。后续只以显式`adb install -r`恢复普通应用，停止在保数据设备上运行connected任务；实体手机和Windows数据不受此次模拟器清理影响。

最终源码回归：完整Flutter1252项通过/3项跳过，`flutter analyze`零问题，Python工具89项通过，文本编码零错误。播放器/解析器、扩展交互和原生生命周期/卸载专项Review已闭合；并发安装/卸载事务、仓库切换期间的发布者确认归属和重定向资源地址均有消费者回归。最终包及公开下载结果在构建并验收后追加，不将隔离入口或原生回调测试冒称正式包完整设备矩阵。

Windows最终完整ZIP的451成员大小/SHA-256与更新清单逐项一致，完整解压后真实启动并正常退出；普通最终应用仍显示原番剧774/335/210秒、xkcd第2页及小说/漫画历史。MSI已构建0.11.166，本轮未重跑安装生命周期。ZIP`f27e4437…`、MSI`aeee8f00…`。源码1226文件和ZIP451成员的现有账号凭据扫描零命中，ZIP无签名私钥/调试材料；原签名材料不可用，不能声称检查了它的精确秘密值。

Android普通验收包已构建并实读0.11.0/166，显式install-r安装后实际显示推荐三列与四工作区；摘要`ed1fbc9f…`。它不是正式签名产物。初次正式构建因原私钥缺失而停止，其他项目证书不匹配Triomi原`9b474750…`。随后用户明确授权生成新正式签名；新专用证书SHA-256为`731ecd30238ecc5b58ab739df0022eb9e1d8ed9a8c30b731fc9409baf8adf309`，私钥与属性保存在仓库外的限权目录，四项GitHub构建Secrets已配置。公开证书不能恢复旧私钥，新证书不能覆盖旧签名安装。

源码`9b22b1d`及标签`v0.11.0-test.166`已推送，[Release](https://github.com/HyperionHXH/triomi/releases/tag/v0.11.0-test.166)为非草稿预发布；先公开的Windows完整ZIP/MSI、更新清单、SHA256SUMS四项已全部完整下载，大小/SHA-256逐项匹配本地和GitHub摘要。没有发布Android验收APK充当正式产物；新正式签名APK单独验签和安装验收后追加，不改动Windows包。远端构建和回归由[CI39372383100](https://github.com/HyperionHXH/triomi/actions/runs/39372383100)执行。

远端源码`9b22b1d`的CI已完成，四个job全部成功：Windows完整ZIP/MSI打包、Android验收APK构建、Python/文档/编码检查、analyze与完整Flutter测试。CI Android仍为明确的验收证书，不是恢复正式签名；未用Actions验收包覆盖或替换已公开Windows资产。后续发布记录仅文档变更，不移动166标签、不改变已核对的公开字节。

Android签名迁移要求：先在旧版导出本地备份到应用私有目录之外，下载媒体需要明确包含，并复制到安全位置；确认备份可读取后，才由用户自行卸载旧签名版本、安装新正式包、恢复备份及重新登录。不得把此次换签名描述为保数据覆盖升级；未备份请勿卸载。本轮新签名验收使用独立新建AVD，不卸载或清除现有设备应用。后续继续使用此专用正式证书。

新正式签名APK实读版本`0.11.0/166`，`apksigner verify --verbose --print-certs`通过，RSA4096、证书指纹与新私钥导出的证书一致，APK摘要`2ae827d8c3afd17edd96d6a146b5ab69dd7e0eca32b991237936cd443effd367`。独立新建API35 AVD中普通安装Success，冷启动Status ok，实际切换漫画工作区并进入漫画扩展，观察到常驻搜索和未添加仓库空态；推荐请求显示网络异常，不把该模拟器此次首屏算全网推荐成功。源码1405文件及APK601成员的现有账号/新签名秘密值扫描零命中，无私钥、签名属性或调试文件。正式包已补发同一Release；公开下载核对结果另记。

补发后Release五项资产均为公开uploaded状态。已完整下载新APK及更新后的SHA256SUMS，并重新核对全部五项下载文件：大小、本地SHA-256、GitHub资产digest一致，四个负载文件同时与公开校验文本一致；Windows ZIP/MSI/清单字节未变。新版Android证书是用户授权的新身份，不能用于覆盖原165签名，也未借测试操作卸载现有用户设备。发布说明和README已置顶迁移风险；本轮临时签名构建脚本已移除，密钥未进入源码或发布资产。

## 当前请求：R165 Windows/Android一致性与桌面漫画扩展（0.11.0+165）

对照R153–R164历史修复及Suwayomi v2.4.2366：Windows不再多出独立「设置」导航，与Android统一四个工作区，通用设置只从我的进入；短窗口侧栏可滚动。时间表当前周仍一次取完整七天，换星期/筛选回到第一部，消除沿用上一天尾部滚动位置的错觉；网格只做视口懒构建，不截成三部或要求加载更多。回归覆盖599/600/1239/1240/1600宽度及显式列表，每天45部从首部滚动到末部；桌面右键复用漫画/小说长按。

Windows新增随完整包分发的私有Suwayomi/Java21兼容运行时，原Android宿主不变。APK静态apksig验签，原生桌面JAR独立展示来源URL/SHA-256并确认；不能把APK签名当作JAR签名。实际观察当前xkcd APK转换报VerifyError，而仓库声明的原生JAR可执行，因此优先配套JAR，不关闭Java验证。上游固定JAR182952426字节以64MiB分片分发并流式重建校验，更新器原128MiB单成员上限不放宽；运行时额外安装负载250278794字节，另在应用数据目录重建服务器原件。

真实Windows原生通道烟测（不是mock）已走通静态核验、安装、显式启用、5语言来源、xkcd发现、3311章、两页目录及215560字节实际图片；真实偏好返回1项。停止私有JVM后6路并发请求自动恢复，配置普通本地CONNECT代理后重新取得3311章，代理实际观察2次xkcd.com连接，无TLS解密；结束恢复直连并停用自建样本。关闭应用后已观察所持JVM进程退出。静态核验进程独立受Job拥有并有45秒期限，主JVM仅随机本地回环/每次新认证，无WebUI/KCEF/自动打开浏览器。

两组Review闭合：内容寻址上传名防跨包冲突、实际执行JAR指纹核对、安装失败先终止不确定上游协程再恢复、未登记JAR隔离、共享重启与状态发布队列；恢复下载携带所属作品、章节按作品与来源限定、Android筛选快照兼容、完结状态规范化、封面调用来源与刷新修订、移除桌面不支持的会话动作。实际运行发现MoveFileEx被目标检查句柄阻止，临时文件复现ERROR_ACCESS_DENIED(5)，释放该句柄后成功，未删除旧状态绕过失败。来源HTTP代理在备份恢复完成后配置，修改代理会停止旧实例并按新配置重启。

网络差分已确认不是自定义TLS连接器造成：生产Dio、默认Dio和默认Dart HttpClient访问raw索引/GitHub下载入口均约20秒超时；同机生产Dio无认证读取GitHub官方contents raw-media接口返回当前1616157字节索引（7.6秒），官方release tag/asset接口按原声明地址精确匹配后取得APK82713字节（1.65秒）和JAR103319字节（0.94秒），摘要分别为`c3eb9851…`与`83a15b61…`。这些仅是当前主机单次样本，不代表所有网络。仓库链接和版本并未失效：旧归档xkcd仍是1.4.17，不能用它冒充当前1.6.0。应用现已接入限定GitHub公共地址的官方API回退，保留原仓库来源与独立信任，不改TLS、不使用第三方代理或私有GitHub令牌；显式代理、认证、TLS错误、取消和无法确定边界的qualified refs不切换路径。桌面JAR仍是第三方可执行代码，不是权限沙箱；恢复依赖原URL在来源搜索或热门目录中可解析；不承诺全仓库、网页挑战或所有来源账号兼容。

API35原设备已保数据覆盖165，实际观察追番三列、时间表滚动到周一后部→周二回首部、我的四工作区与通用设置进入/返回。部分封面显示网络占位，不把缓存/错误算全网在线成功；正式APK和模拟器验收包证书不同。原正式证书APK已构建并验签`9b474750…`，未卸载或清除原数据。完整回归、最终公开包与发布记录在下文补充，未以构建成功代替界面验收。
最终集成回归：完整Flutter1209项通过/3项跳过，`flutter analyze`零问题，Python工具89项通过、文本编码零错误。包含APK和JAR响应头之后中途超时的实际安装器消费者回归：关闭旧写句柄、从字节零截断恢复，不拼接残留前缀，API流失败不再递归回退；两项追加Review已闭合。普通Windows主程序1920px及620逻辑像素窗口已实际观察完整周一→滚动尾部「本周作品已加载」→切换周二回首部；小说发现真实简介、卡片分界可见，MangaDex JS来源真实返回20部，鼠标右键《烙印勇士》打开本地操作菜单并取消。窄窗我的→通用设置和返回正常。
加入官方API回退的普通Windows主程序已实际走通：浏览仓库加载xkcd→下载原APK/JAR→显示原仓库URL、实际APK发布者和独立JAR指纹→确认→手动启用→五语言来源详情；英文真实Organization Method同值保存后返回重进仍为Single manga。目录真实返回3311章，封面正常，打开3312章实际显示第1/2页漫画，方向键切到第2/2页来源生成的文字图。此轮使用源码中流式中途失败修正前的普通包；后续修正另以边界回归和最终包验收记录，不混用字节范围。
最终公开格式Windows ZIP已验证全部451成员的大小/SHA-256与更新清单逐项一致，并完整解压后真实启动：保留原小说/番剧/漫画历史，xkcd历史经详情继续阅读在新私有JVM中恢复第2/2页实际文字图，最后将自建验证插件停用并正常退出（退出码0）。最终Android验收包再次保数据覆盖并实际打开我的，原正式证书APK再次验签通过；Android正式包和验收包仍不混称。最终APK`e403d733…`、ZIP`e1f469e2…`、MSI`2ce8d69f…`；MSI本轮只完成0.11.165构建，不重复声称安装生命周期验收。源码1404文件、APK601成员及ZIP451成员秘密/私钥/调试材料扫描零命中。

R165发布：源码`5d2644d`与标签`v0.11.0-test.165`已推送，[Release](https://github.com/HyperionHXH/triomi/releases/tag/v0.11.0-test.165)为非草稿预发布，原证书APK、完整Windows ZIP/MSI、更新清单和SHA256SUMS共五项资产已全部公开并完整下载；大小及SHA-256逐项同时匹配本地和GitHub摘要，不仅核对上传元数据。

发布后核查远端CI，首次Windows打包失败定位为`windows-latest`漂移到VS2026/MSVC14.51，`webview_windows`依赖的实验协程触发STL1011；本机VS2022最终包此前已成功构建并实跑。普通打包及Release job统一固定受支持的`windows-2022`/VS2022，不屏蔽诊断或替换已发布字节。Linux工具检查同时发现C110历史说明将未提交的本机local.properties误写为仓库文件引用，现明确为本机配置，不生成或提交该文件；修正不改变应用行为，远端后续结果另记。

CI修正提交`8586818`的[远端运行](https://github.com/HyperionHXH/triomi/actions/runs/39243690834)：Android验收APK、Windows完整ZIP/MSI、Python工具及全部文档/编码检查均成功，analyze成功；Flutter首次远端全量为1119通过/93失败，不能称CI全绿。主要失败是runner临时目录使用`RUNNER~1`别名，严格真实路径检查按设计拒绝；测试job改用runner独立长路径临时目录，不放宽生产路径/链接检查。两处16GiB边界夹具在NTFS上先显式标记稀疏，避免实际分配；DNS回归不再假定本机80端口空闲，改用动态关闭端口。以上只调整测试/构建环境，不改变165应用字节。

最终CI补验：`e779747`的[远端运行39247680801](https://github.com/HyperionHXH/triomi/actions/runs/39247680801)四个job全部成功：Windows ZIP/MSI、Android验收APK、Python工具及文档/编码扫描、analyze与完整Flutter测试；GitHub测试报告为`1212 tests passed`，analyze为`No issues found`。本机修正后的四组Windows真实文件/回环边界40项通过；干净Git副本不带local.properties仍通过89项Python。远端验收签名APK不替换正式证书Release资产，构建成功也不代替前述实际UI和阅读验收；发布标签与五项资产均保持原字节。




## 当前请求：R164 手机本地漫画库与弹幕替代路径调查（0.11.0+164）

已启动本机`triomi_api35_clean`（API35，`emulator-5560`），在320dp宽度真实复现用户截图中的空状态贴边换行。复用统一`EmptyStateView`，拆开图标、居中标题与说明；说明、进度、结果及漫画列表共用可滚动页面，保留底部96dp操作空间。短横屏或200%字号可以滚动到完整提示，不声称有限高度能同时展示全部大字号内容。

模拟器使用匹配原安装证书的验收包保数据覆盖到164，未卸载、清数据或更改账号。实际观察320dp常规/200%字号、滚动后提示与导入按钮不重叠、长作品名两行截断；通过Android系统文件选择器选择自建两页CBZ，确认导入后显示1章，打开详情和离线阅读器，真实显示第1/2页图片。原CBZ前后SHA-256均为`d0d2eaeedcee2e2cc6fb24d2794b2c4b79e781978fd5a1d48af2bbf48ec24b92`；仅删除自建测试导入与测试文件，恢复原物理尺寸1080×2400、density420、字号1.0。

弹幕结论更正：官方弹弹play需要自己的应用审核身份，不等于所有弹幕路径都需要该审核。来源授权地址、用户自己的XML/JSON文件、自托管兼容服务是独立路径；已核对`huangxd-/danmu_api`公开接口与部署文档，不把开源部署等同于全部上游免授权。Triomi目前只有关闭的来源JSON协议，不存在可验证的内置服务，也未实现本地文件导入/自托管配置，所以本版仍隐藏不可用入口。完整能力边界和恢复条件见[DANMAKU](DANMAKU.md)，没有提取Kazumi私有应用身份。

验证：完整Flutter1181项通过/3项跳过，Python89项通过，`flutter analyze`及文本编码检查无问题；追加说明文本可滚动到按钮上方的几何断言后，三组布局回归再次通过。首次APK构建与Flutter测试并发触发生成的插件注册文件竞争，Java错误为integration_test类不存在；停止并发生成后重建成功，未修改生成文件或屏蔽异常。Windows完整公开格式ZIP已解压真实启动并读取界面；本轮不重复声称MSI安装生命周期验收。

Android正式APK实读0.11.0/164并验签沿用`Triomi Release`证书`9b474750…`；Windows ZIP/MSI和更新清单已生成，更新清单为164。源码1394文件、APK601成员、ZIP49成员凭据/私钥/调试材料扫描零命中。正式APK与模拟器验收包证书不同，不把验收证书操作冒称正式签名包已在用户手机验收。

R164发布：源码`136eaf9`与标签`v0.11.0-test.164`已推送，[Release](https://github.com/HyperionHXH/triomi/releases/tag/v0.11.0-test.164)为非草稿预发布，正式APK、完整Windows ZIP/MSI、更新清单和SHA256SUMS共五项资产均上传完成。五项均已从GitHub完整下载，大小及SHA-256逐项同时匹配本地文件和GitHub摘要；APK`d80e584d…`、ZIP`39676aa7…`、MSI`b11fb1dd…`。临时构建/启动脚本、自建CBZ及Windows烟测解压目录已清理。

## 当前请求：R163 小说简介/账号、WebDAV兼容与弹幕入口收口（0.11.0+163）

小说发现解析新增标量与嵌套简介字段兼容，详情在发现列表缺简介时使用详情返回的简介；账号页进入来源管理，不再携带站点账号参数自动弹登录框，只有用户主动点击对应来源的账号按钮才打开登录对话框。账号对话框改为可滚动，小说账号和本地漫画文件库的标题、状态、长提示在窄屏有明确截断边界。

WebDAV保持独立`triomi`目录，不读取或覆盖Kazumi同步格式。使用本机Kazumi MSI配置经Triomi的`DioSourceHttpClient`/`WebDavClient`只读联调：现有Kazumi收藏文件PROPFIND返回存在（337976字节）；Triomi父目录缺失时实测返回`409 AncestorsNotFound`，旧客户端错误报连接失败。现仅将该特定DAV错误视为尚无备份，其他409仍报错；同一真实场景修复后返回不存在，首次同步可继续创建目录。未输出凭据，没有上传、删除、覆盖远端文件。追番收藏仍使用独立`anime-follows.v1.json`，不与全应用备份混用；表单字段增加间距避免浮动标签挤压。

Kazumi弹弹play AppId/AppKey来自私有CI构建注入，不在公开源码或本机WebDAV设置中。Triomi不提取或复用私有凭据；本版暂隐藏弹幕显示、搜索、发送和设置入口，保留协议代码并记录恢复条件见[DANMAKU](DANMAKU.md)。

验证：最终完整Flutter1178项通过/3项跳过，Python89项通过，`flutter analyze`无问题；真实WebDAV只读探针和320px/200%字号布局几何检查通过。Windows实际启动并检查480px账号页、主动登录对话框及最终WebDAV表单；小说在线发现本轮显示匿名网络错误，简介使用回归样本验证，不能宣称真实站点所有列表已验收。ADB当前无连接设备，本轮不宣称Android安装/真机UI验收。Android正式签名APK（0.11.0/163）、Windows ZIP/MSI（0.11.163）及更新清单已构建；仓库1393文件、APK601成员、ZIP49成员凭据扫描无命中，私钥与调试文件未入包。临时凭据/布局探针已从仓库移除。

R163发布：提交`6904afb`与标签`v0.11.0-test.163`已推送，[GitHub Release](https://github.com/HyperionHXH/triomi/releases/tag/v0.11.0-test.163)非草稿、预发布，五项资产均已上传；GitHub记录的APK/ZIP/MSI/更新清单摘要与本机构建一致。Android签名校验通过，沿用`Triomi Release`证书（SHA-256 `9b474750e4c2af300eb5a0207bfb9e477030f22bb390a7da7a40d3854edec077`）。

## R162 更新下载与安装验收（历史记录）

Windows最终公开ZIP完整下载解压49文件后真实启动，版本页读取0.11.0+162；1920px及560px布局已观察。独立API35设备通过正常系统文件选择核验原证书APK，拒绝同号异包，稍后保留候选；先拒绝权限，再正常系统授权，返回未自动续装，系统安装器取消后仍161，再次明确确认后系统显示安装成功并实读162。该系统安装轮使用去重复弹窗标题前的162包；最终正式`cbf83053…`以同签名ADB保数据覆盖，拉回已安装APK摘要与公开资产相同，并真实显示162，不混淆两轮字节范围。

原API35使用最终验收证书包`2b3a3d4c…`保数据覆盖后，原两本漫画及76.2话进度仍可见，实际打开新版本页为162；没有卸载、清数据或修改账号。独立设备亮/暗与系统200%字号已实际检查，最终原/独立设备均为字号1.0、亮色。Android网络APK下载与全部手机/来源矩阵不以Windows网络下载及本地系统安装代替，Windows MSI本轮只构建，未重算历史安装生命周期验收。

## 当前请求：R161 独立设置、三类详情与选章下载（0.11.0+161）

按用户新要求删除我的顶部「账号与设置」卡片及混合账号入口；追番、漫画、小说各自从齿轮进入独立设置，来源管理和追踪绑定固定媒体范围。我的保留历史、下载、备份和通用维护。账号沿用原安全存储，WebDAV追番收藏与全应用备份使用明确分开的操作视图，不复制凭据或数据库。

对照Kazumi、Android Komikku、MixN：番剧以播放来源及列表选集为主；漫画是独立信息区、阅读/书架动作、简介和真实日期/下载/续读状态的连续懒章节列表；小说使用书籍信息、简介与真实分卷目录。删除任意50章范围分页，排序和切卷保持原始阅读索引。常用刷新/选章下载直接可见，更多菜单按真实媒体能力分开；小说正常解锁及同类型更换来源保留，不自动解锁或扣费。

三类详情及书库手动下载均先显式选章，初始零选择，取消不入队。番剧切换播放列表清空选择，漫画/小说可跨卷选取；保存完整目录，队列排除锁定、空标识及其他来源章节，防止外源同remoteId污染任务。轻书架逐章缓存使用正常授权正文及专用字体，不调用官方整书文件/金币下载接口，不导出受限整书。

视觉审计覆盖主题、设置组、来源、历史/下载、三工作区、详情及小说列表：圆角真实裁剪与细边界，小说相邻卡片12px间距，来源动作在窄屏换行。小说卡复用已有封面占位/缓存；加载状态有明确说明，完整网络诊断保留在可展开详情中，不用大段底层异常占满界面。系统大字号与暗色仍沿用原设置，不增加应用内字号功能。

专项Review发现的7处问题已修复并只读复核：扩展管理返回刷新、小说追踪入口、全锁作品阻断批量选章、待提交时选择范围变化、正常锁章阅读入口、外源同号入队、小说换源入口。另修正实际跨媒体搜索：Bangumi动画2/书籍1，明确漫画小说同属书籍需核对版本；AniList按ANIME/MANGA与NOVEL格式区分，不将漫画/小说绑定搜索固定成动画。

API35原应用保数据覆盖安装，已实际操作三个设置齿轮、我的维护分组、三类独立详情、单章/单集选择及最后确认取消；番剧换列表后计数由1清零。亮/暗主题和系统200%字号已实际截图检查，最后恢复原字号1.0及亮色。没有启动新下载、解锁、签到、改变站点收藏或清除原数据。设备原全局DNS失败仍限制真实联网，不把缓存界面和取消操作当作云端写入或新下载成功。

最终完整Flutter1150项通过/3项跳过，analyze零问题，Python89项及编码检查通过；最后通用错误卡改造后的缓存目录测试已按真实连续懒列表滚动消费，不固定首屏构建数量或旧错误文案。早期失败轮包含Future赋值setState、测试资源释放、移除的账号按钮及懒列表首屏假设；修正后重新整套通过，不将失败轮计作验收。

Windows0.11.0+161已真实运行：1920px宽窗口的在线轻之国度发现加载多本真实作品，轮廓及相邻间距可见；560px窄窗口同一发现卡片、小说设置及返回正常，实际新书详情解析为1卷7章并显示开始阅读。我的及通用设置不再混入站点账号。Android最终验收字节`3e037eb8…`已保数据安装，缓存错误卡在亮/暗和200%字号下重试可见，完整诊断可展开；原字号与主题已恢复。

原证书生产APK已验签`9b474750…`并实读versionName0.11.0/versionCode161；Windows完整ZIP49成员的大小与SHA-256逐项匹配更新清单，MSI0.11.161已生成。源码1390文件、APK601成员及ZIP49成员私密值/签名材料/调试文件扫描零命中。产物摘要：APK`883c9ccd…`、ZIP`a8343124…`、MSI`069b759a…`。正式APK与验收APK同源、证书不同；设备操作不冒称正式签名包已在实体手机完整验收。


## 当前请求：R160 账号设置入口、插件设置与漫画长按编辑（已发布0.11.0-test.160）

已在原API35保数据应用复现：我的顶部「账号与设置」点击后原页不变；源码为无onTap的展示卡片，并非路由或账号网络失败。现将卡片接入已有设置页并增加明确箭头，设置集中提供独立账号入口，不建立第二套登录存储。

对照Android Komikku的扩展详情、逐来源PreferenceScreen、浏览器/WebView分离与漫画操作：已安装插件整行与齿轮均可进入多来源详情；浏览来源菜单直接提供插件设置、外部浏览器和应用内会话。APK作品使用插件真实getMangaUrl解析网站地址，不猜域名；外部浏览器不传UA/Cookie/认证头。设置入口仍校验插件启用与发布者信任，不把Windows当APK执行平台。
API35保数据验收包已实际点开我的设置卡片；原MangaDex插件整行打开详情，真实原生PreferenceScreen的Cover quality同值Original保存后返回重进仍为Original。禁漫天堂真实来源设置也可从浏览列表菜单打开，未修改站点账号。外部浏览器动作确实拉起Chrome首次使用页面；未继续登录或宣称站点加载成功。
漫画书库长按单选→已选更多→编辑资料已实操，本地标题临时修改在强停冷启后保留；随后恢复来源资料并保存，原两本收藏名称及阅读状态恢复。编辑界面已实看；在线搜索/来源长按共用实际动作。

两组Review共8处问题已修复并只读复核闭合：设置重复点击pending所有权、hash-route令牌检查、来源API输入隔离、单调编辑时间戳、快捷收藏保留完整缓存、收藏状态失效、损坏可选JSON读取隔离、未触碰覆盖字段保留。仅本地资料编辑，不修改站点作品元数据；保留来源原始快照与数据库v11，备份独立合并编辑时间并持久化重置标记。

最终整套Flutter1107项通过/3项跳过，analyze零问题，Python89项及编码检查通过。初次全套因详情测试未释放新增Drift订阅而失败且挂起，已补真实卸载/取消/关闭后整套通过，不回写失败轮结果。新增Android instrumentation未运行，本轮以真实原生设置页面保存与重进验证，不宣称所有插件运行时消费偏好均已验收。

最终修复源码的API35验收包已保数据覆盖，账号设置导航和MangaDex真实设置退出/再次打开通过，重置资料后原收藏/进度保持。原证书生产APK已验签`9b474750…`，实读versionName0.11.0/versionCode160。Windows0.11.0+160真实运行了顶部账号设置、浏览来源菜单和外部浏览器动作；Microsoft Edge实际打开MangaDex公开API文档，目标应用PrintWindow截图核对布局，正常关闭应用。完整ZIP49成员逐项匹配更新清单及总SHA，MSI0.11.160已构建；Windows仍不执行APK插件。

源码`b50b14b`及标签已推送，[v0.11.0-test.160](https://github.com/HyperionHXH/triomi/releases/tag/v0.11.0-test.160)已公开原证书APK、完整Windows ZIP/MSI、更新清单和校验文件五项资产。源码1383文件、APK601成员与ZIP49成员的私密值/签名材料/调试文件扫描零命中。首次Git Schannel/OpenSSL握手均失败，使用HTTP/1.1成功推送，未关闭TLS校验。

五项资产均已从GitHub完整下载，大小及SHA-256逐项同时匹配本地和GitHub摘要：APK`f9872b27…`、ZIP`f29ca433…`、MSI`9934b9a9…`，更新清单与校验文件也一致。正式APK与验收包同源、证书不同；设备实操使用保数据验收包，不把验签下载冒称正式设备全平台验收。临时构建/截图脚本已清理，未迁移或输出站点凭据，未清除设备数据。

## 当前请求：R159 直连加载、搜索避让与漫画书库操作（已发布0.11.0-test.159）

对照Kazumi公开网络实现：当前周日历改用同一公共镜像的`/p1/calendar`，适配真实七天紧凑结构；番剧公共封面直接走图片镜像，镜像失败仍可回原图，删除原站优先等待6秒的路径，保留原URL缓存身份和普通来源图片行为。只重写明确的公开Bangumi图片，账号请求和凭据不进入镜像；没有复制Kazumi签名、固定番剧站IP或绕过TLS。

本机无代理的生产Dio/图片解码单次烟测：推荐24条426ms，日历七天104部151ms，封面实际解码592ms（2562×1440）。对照公开原封面连接36111ms失败、相同封面图片镜像791ms成功；这些是同机单样本，不是用户手机或全网络p95。临时公网测试不保留在自动测试套件。

漫画本地搜索改为非浮动提示和顶部留白，空结果在键盘/窄屏下可滚动；进入全局搜索关闭键盘。API35已实见输入框、全局入口与软键盘无重叠，点击全局后进入独立来源结果页。小说书架独立刷新按钮已移除，保留下拉刷新与必要自动加载，原两本下载仍可见。Review修复了下拉刷新回归测试未等待150ms动画、导致撤销会话场景未真正发起请求的问题。

追加漫画需求按Android Komikku 1.14.1研究：一个四页签筛选面板；长按进入数量/全选/反选及上下文操作，不常驻横排批量文字按钮。整本已读/未读复用本地规范阅读状态、进度和缓存目录计数，不假称具有Komikku独立逐章状态，也不伪造或删除实际浏览历史。

站点账号以授权本人账号只读联调：LK真实资料与签到状态直连读回6935ms；LNS原失败根因已观察为Socket目标端口0，安装SDK的WebSocket实现会将`wss Uri.port`直接拷到HTTPS，而Dart的隐式wss端口值为0。入口现明确443/80并保留非默认端口；修后真实登录与SignalR个人资料读回1078ms。LK/LNS域名限定的DNS回退覆盖系统地址连接失败、逐地址尝试、分配DoH预算与取消清理，TLS仍验证原域名。没有签到领取、改站点收藏或输出凭据，临时账号烟测已删除。API35当前全局DNS连普通域名也解析失败，即使显式主机LAN DNS仍失败，故不拿设备离线错误宣称站点停服或手机联网验收成功。

追加漫画功能已在最终API35验收包实操：筛选未读只剩原APK漫画，长按显示已选1及底部已读/未读/分类/下载/移除/更多，确认框明确本地范围并取消，系统返回先退出选择；全选2→反选0恢复普通顶部。系统200%字号的四页签与换行选择可见，字号和模拟器临时DNS配置均恢复原值；没有改动用户原阅读状态。实操发现APK未知章号`-1`被角标当未读、过滤却排除，已统一非正进度边界，修后同一本真实收藏正常出现。

Review修复完结过滤遗漏Mihon数值状态`2`，以及已读后新增章节在“阅读中”被漏掉；读写、UI及网络专项复核均闭合。整套Flutter1077项通过/3项跳过；末次负章号边界修正后46项定向通过，Python89项通过，analyze零问题、编码零错误。Windows0.11.0+159真实窗口已打开独立搜索和四页签面板，使用目标窗口PrintWindow核对实际画面并正常退出；不是将被其他应用遮挡的屏幕截图算通过。

原证书APK已构建并验签`9b474750…`，实读versionName0.11.0/versionCode159；完整Windows ZIP49成员的大小/摘要逐项匹配更新清单，MSI0.11.159已构建。源码1374文件及APK601成员/ZIP49成员私密值、签名材料和调试文件扫描零命中。源码`60f93f5`和标签已推送，[v0.11.0-test.159](https://github.com/HyperionHXH/triomi/releases/tag/v0.11.0-test.159)已公开五项下载，旧158产物保留。

五项资产均已从GitHub完整下载，逐项大小/SHA-256同时匹配本地与GitHub摘要：APK`44dda09c…`、Windows ZIP`d7a7f5f1…`、MSI`3fa8128f…`，更新清单及校验文件也一致。正式APK与验收APK同源、证书不同；本轮真实设备交互使用保数据验收包，不把正式证书APK的验签/下载校验冒称所有正式设备交互验收。Windows原生PE为0.11.0+159。临时账号/烟测/构建脚本已移除，模拟器原字号1.0和默认DNS已恢复。

## 当前请求：R158 三列补全、加载提速与漫画独立搜索（已发布0.11.0-test.158）

已对照Kazumi当前季直接日历/保留资料快照，以及Android Komikku本地搜索→带原查询全局搜索/按插件分组。推荐、时间表、番剧搜索和关联作品网格统一手机三列；保留显式列表选择与系统字号。当前季默认仅一次每周日历，不再并发整季搜索；镜像优先避免官方不可达时首跳8秒，历史季度仍自动完整分页。资料持久缓存5分钟内直接展示，手动刷新绕过两级缓存且失败保留可用内容。漫画顶部搜索打开独立页面，本地查询非空提供全局搜索，在线复用真实启用来源并独立显示结果/加载/错误，返回保留分类和查询。

同机公开生产链路单次测量：修前资料冷读1414ms、跨Repository重读2807ms、官方优先日历8502ms（108部）；修后冷读1140ms、持久缓存重读2ms、默认镜像日历472ms（同108部）。网络样本与缓存样本分开，不声称所有网络绝对达到Kazumi同速，也不伪造跨设备p95。匿名公开探针v0详情1253ms而p1详情2228ms，故未为“提速”盲目换协议或复制Kazumi token/镜像签名。

显式当前季题材筛选仍需公开搜索分页后与日历相交，保留跨季在播；完成前明确标记未按题材筛选。仅默认日历路径消除全季额外负载。版本`0.11.0+158`、源码`5763f94`与标签已推送，[v0.11.0-test.158](https://github.com/HyperionHXH/triomi/releases/tag/v0.11.0-test.158)已公开原证书APK、完整Windows ZIP/MSI、更新清单及SHA256SUMS五项下载，GitHub大小/摘要均与本地构建一致。

API35本地验收包`install -r`保留原收藏后实际看到推荐、时间表、番剧搜索和关联三列；漫画独立搜索输入Berserk无本地结果→全局82个已启用来源分组，MangaDex JS/API真实返回《烙印勇士》，返回保留Berserk及原书库。默认DNS失败保持为失败；仅为在线验收使用已有来源代理到本机普通CONNECT，未解密TLS/未改产品网络策略，结束已恢复代理为空并移除自有ADB反向转发。Review修复了搜索分类会话丢失、legacy排名字段和失败刷新后本地筛选丢周快照；日历禁用Riverpod隐式自动重试，保留客户端一次fallback及界面显式重试。

最终完整Flutter1056项通过/3项跳过，Python89项通过，analyze零问题、编码零错误。两组Review定向复核均确认原发现闭合。最终0.11.0 Windows包真实窗口走通空书库独立搜索→Berserk→全局MangaDex返回《烙印勇士》，正常退出；ZIP49成员逐项匹配清单、MSI0.11.158已构建。APK实读versionName0.11.0/versionCode158，原证书`9b474750…`；WindowsPE为0.11.0+158。源码1373文件及APK601成员/ZIP49成员私密值、签名材料和调试文件扫描零命中。

五项公开资产已完整下载，逐项大小与SHA-256同时匹配本地/GitHub：APK`523ea3b2…`、ZIP`c067454b…`、MSI`ea6a02bf…`；更新清单版本0.11.0/code158及49成员完整性一致。不是只验证上传响应或链接存在。原test.157资产保留，版本管理采用`v0.11.0-test.158`与包内0.11.0+158一致。

## 当前请求：R157 Kazumi职责与交互修正（已编译发布test.157）

用户授权使用本机Kazumi已有Bangumi/WebDAV配置，现已改为一个本地收藏夹与云同步按钮，不再分在线/离线/WebDAV书架。Bangumi对接收藏状态，WebDAV合并设备间收藏；同步顺序为WebDAV合并→Bangumi状态→回传WebDAV，可选本地/Bangumi/最新冲突策略。详情直接修改同一本地收藏夹；窄屏追番三列，删除排序栏，顶部选择只加深无打勾。时间表自动取完整分页，当前季度补入跨季仍在放送作品，不再要求点加载更多。

播放器进度下方一行集中上一集/播放/下一集与字幕/PiP/更多/全屏；漫画搜索统一顶部按上下文查找，删除本地题材与全部chip及嵌入重复操作栏；我的移除重复管理入口并按历史/本地、账号、数据、设置排序。小说左右翻页按MixN25%/75%点击区域与成对平移动画，卡片模式单独响应拖动。版本管理匿名读取官方GitHub Release列表（含测试版）、下载/校验完整包，Android交系统安装器，Windows打开已验证ZIP位置。

真实账号实证：Bangumi读取119项、已有收藏同值写入并读回，双独立本地库通过真实WebDAV得一致收藏。发现并修复首次目录不存在409、坚果云未加引号ETag兼容；实际错误If-Match返回412、正确原值204，条件写保护保留。凭据仅内存使用，不进入日志/仓库。自建远端文件均已删除；服务端应用密码拒绝DELETE顶层同步目录（403），留下两个空的tr157测试目录，不删除原Kazumi目录或数据。

Android原API35保数据安装验收包：本地收藏原2部保留、三列宽度及无排序/打勾已观察；原LNS专用字体正文2/10→边缘点击3/10、拖动仍3/10→返回原页；原下载龙女仆第01集真帧11:39/25:11、紧凑单行控制栏已见。Windows真实窗口确认收藏/云同步面板、我的分组、顶部漫画菜单及版本管理查询test.156并拒绝同版本重装；真实在线周一时间表至少8部自动展示，无加载更多。生产更新器真实下载37,062,223B ZIP，完整SHA/成员及OS读取PE版本156一致；平台通道在throwaway harness用OS版本读取替代，不称安装成功。Android日历网络因原模拟器DNS失败，失败保留，不冒充当前在线结果。

Review已修账号切换事务、导入时间与进度、并发新增收藏、固定规范身份写入、同作品多来源身份的冲突时间戳、日历失败重试游标，以及更新器带空格路径/取消/重定向终止问题。最终完整Flutter **1041项通过/3项跳过**、Python **89项通过**，analyze零问题，编码零错误；Windows release与Android本地验收release均构建成功。最终Windows空书库已实见只有顶部搜索，API35最终验收包保数据安装并确认原收藏、顶部漫画搜索/菜单；末次多身份同步修正由完整套件覆盖，未重新宣称此前验收APK字节包含该修正。临时账号/公网更新烟测脚本已删除，源码凭据精确值扫描零命中。上一Review阶段未发布；以下按用户追加要求编译发布，原test.156资产保持不变。

用户追加要求已执行：源码 `0f19bda` 与标签 `v0.1.0-test.157` 已推送，[test.157](https://github.com/HyperionHXH/triomi/releases/tag/v0.1.0-test.157)正式公开五项下载。Android正式APK沿用原证书 `9b474750…`，versionCode157；Windows原生PE为`0.1.0+157`、MSI为`0.1.157`，ZIP的49成员逐项匹配更新清单。五项GitHub资产大小与摘要均匹配本地；源码及APK/ZIP凭据与签名私密材料扫描零命中。157桌面包实际启动、顶部漫画搜索/书库空态已观察并正常退出，不把旧版设备验收扩算为本次157全部平台实测。

发布后五项资产均已从GitHub完整下载，逐项大小/SHA-256同时匹配本地与GitHub摘要：APK `d06f36ce…`、Windows ZIP `a15b54d7…`、MSI `b3722fcf…`；不是仅检查链接或上传成功。157正式APK包含最后多身份同步修正，沿用原证书，未把下载校验称为157正式APK全设备交互验收。

## 当前增量：R156 番剧布局修复（已发布，完整平台验收partial）

追番顶部三个标签改为单行横向滚动，保留系统无障碍字号；状态筛选增加可见边框和各状态数量语义。时间表只纳入公开放送星期为1–7的作品，不再将未知星期混入当日。关联作品采用响应式1/2/3列卡片，资料分区限宽950，保留真实在线请求、错误及独立重试。

本轮完整Flutter套件1005项通过/3项跳过、89项Python通过；格式化后7项番剧定向回归及analyze零问题。Windows release真实窗口已观察七星期、完整封面、状态边框和四项关联三列卡片；API35系统200%字号单行与横向滚动实操通过，原字号1.0已恢复。三台原Android设备install-r且安装哈希逐台一致，未清数据。仅验证上述新增范围，不把R155的播放/阅读历史实证扩算成R156重新验收；外部Bangumi写入和WebDAV双设备仍需具体目标授权。

源码已推送`8121830`，[test.156](https://github.com/HyperionHXH/triomi/releases/tag/v0.1.0-test.156)五项资产已完整下载且大小/SHA-256匹配本地与GitHub摘要。正式APK `8aabb9e3…`沿用原证书；Windows ZIP `2a44f999…`、MSI `72baf811…`，49成员与构建目录/更新清单一致。MSI实际安装退出0，安装文件与ZIP一致、安装后窗口已启动；本轮不重算历史升级/卸载数据哈希矩阵。源码及APK/ZIP凭据与私钥材料扫描零命中。四张实际画面及精确范围见[C156验收](delivery/evidence/C156-final-acceptance.json)，[完整下载校验](delivery/evidence/C156-download-verification.json)与[安全扫描](delivery/evidence/C156-secret-scan.json)；旧C155产物保留。

## 当前请求：R155 Kazumi / Komikku / MixN 使用流程重做（已发布，完整平台验收partial）

本轮逐项功能已完成：五分区在线番剧详情、选站点作品→选播放列表/剧集→播放器、真实 Bangumi 收藏与 WebDAV 追番同步、漫画插件浏览/单一查找/刷新结果、小说远端收藏与独立三模式阅读菜单。已移除朗读、应用自定义 UI 字号和 PIN/无痕产品入口，系统字号及原业务数据保留；SQLite v11 保存追番删除同步日志。完整平台验收仍 partial，不等于所有来源兼容。

Review 与实际操作发现的问题已修：迟到恢复覆盖手动换站、目录缓存异常卡加载、远端刷新 setState 返回 Future、小说远端收藏误作本地收藏、停用来源仍写远端、Bangumi malformed 空响应、WebDAV 删除/身份/账号切换边界、小说分页溢出与插图间距、搜索资源关闭挂起，以及统一历史→详情白屏。白屏真因为 root 历史再次压入含重复 Navigator/page key 的工作区；详情和标签/单源子流程改走 root 覆盖层，保留原历史返回与独立搜索草稿。后台番剧检查补齐 preferences 初始化及注入，不宣称新一轮系统后台任务验收。

最终源码整套 **1004 项 Flutter 通过 / 3 项跳过、89 项 Python 通过，analyze 无问题**。最终正式 APK 原证书 `9b474750…`，SHA-256 `c4bad1bf…`；验收 APK `7a19ed2d…`，原 API35/API26 与正式 API35 均 install-r 并逐台读取安装哈希匹配，未清数据。Windows ZIP `a65c9eee…` / MSI `87d88260…` 同源构建；实际 MSI154→155 升级和卸载均退出0，各自比较的662/747个数据文件哈希不变，安装文件与49成员ZIP一致。最终源码/产物凭据扫描零命中；文档扫描零错误、35项旧模板警告。

最终字节实证：Windows 已安装 MSI→FX战士久留美→MXdm→第01集真帧 **4:30/24:19**，右侧真实播放列表/选集可见；Staff 在线返回姓名/职务，官方 Next 吐槽接口超时且显示重试，未算在线成功。绿色包实际 MangaDex JS/API 最近更新20部及封面、小说「奇幻」标签→LK在线20条、返回原书架/缓存阅读通过。API26 原 xkcd 历史→详情→继续阅读 **2/2 真图**→返回原历史通过；API35 原 LNS 专用字体正文 **2/10**、五个资料tabs缓存、21集/两个列表已观察，阅读模式已恢复左右翻页；正式原 LK 正文 **3/37** 可读。五分区缓存不冒充在线，模拟器 DNS/超时失败保留。

综合证据与八张可核对图片：[C155验收](delivery/evidence/C155-final-acceptance.json)；公开生产来源题材请求：[R155-tag烟测](delivery/evidence/R155-public-tag-smoke.json)。完整原始日志在 `D:/noval_and_manga/_tools/R155-*`。Bangumi账号状态/评分/进度实写、外部WebDAV上传及双设备需具体目标授权，本轮未执行，不能用loopback或未配置界面冒充成功；CF仍豁免且未完成验证。源码已提交推送 `71037c1`，五项资产已发布[v0.1.0-test.155](https://github.com/HyperionHXH/triomi/releases/tag/v0.1.0-test.155)并完整下载，大小/SHA-256与本地及GitHub摘要全部一致。初次批量超时/公共连接reset保留，改4MiB Range下载完成校验，未替换发布字节；旧C154交付保留不覆盖。

上一版C154系统无障碍字号修复已发布[v0.1.0-test.154](https://github.com/HyperionHXH/triomi/releases/tag/v0.1.0-test.154)，当轮五项资产实际下载且大小/SHA-256均与本地匹配。975项Flutter/3跳过、analyze无问题及MSI153→154数据保留均为历史证据，不扩算当前版本；Windows真实下载ZIP、阅读/冷启、窄窗口200%字号及NVDA语音输出样本保留在[C154](delivery/evidence/C154-final-acceptance.json)。终端驱动原生桌面自动化已获授权，缺专用工具不再是阻塞，完整平台仍partial。

当前执行入口为本文件和 `docs/ROADMAP.md`；历史证据在 `docs/delivery/evidence/`。R152重构大纲是用户本轮明确要求的设计交付，不另建执行进度台账。

当前主线、近期解决的问题、新发现问题和全部剩余项统一见下方“剩余主线”。后续逐轮记录是历史证据，不代表仍然使用当轮产物；当前产物以“当前产物与原设备”为准。

## 当前请求：R153 四工作区实施与发布（2026-10-16，已发布，平台验收partial）

用户已批准 [R152完整大纲](REFACTOR_OUTLINE_FOUR_MODULES.md)，要求完整实施、真实操作验收、更新README并提交GitHub/发布可下载的新测试版。当前四工作区、模块固定搜索/历史/下载、番剧缓存首屏与独立选源、漫画无需命名订阅/单源页/分组筛选、小说分站发现/本地优先书架、SQLite v10分类与旧备份迁移已接线；交叉Review修复了远端小说收藏误变本地收藏、LNS未读基线遗漏、换源分页身份、路由跨模块身份和JS宿主请求归属问题。

当前生产资料适配器真实HTTPS烟测：《葬送的芙莉莲》详情713ms，含36集资料总计1050ms；第二次缓存详情0ms、总计339ms。真实loopback HTTP取消25ms返回错误，并行同客户端请求仍200且正文一致。证据见 [R153运行烟测](delivery/evidence/R153-runtime-smoke.json)；仅证明传输与公开资料Adapter，不是UI/真实视频首帧或百分位数。原R152官方接口超时诊断保留，不重新探测确认。

最终生产源码整套974项Flutter通过/3跳过，85项Python通过，analyze无问题。原三设备已`install -r`保数据升级到最终C153并逐台核对hash；API35真实推荐→资料、保留原7sefun映射→本地已下载视频24:22/25:11真帧、MangaDex JS/API第76.2话5/14双页真图通过。API35/API26小说书架“已下载”独立强停重启保留，API26原小说20/22、正式包原小说3/37正文目视可读。设备DNS故障期间只用普通设置配置临时CONNECT代理，未解密/绕过TLS；结束已恢复空代理、移除自有转发、停止临时服务并以无自定义DNS启动原AVD，不把临时网络依赖放进产品。详见[C153历史证据](delivery/evidence/C153-final-acceptance.json)。C153当轮Windows只有构建/50成员匹配，界面工具限制已由下方C154实际桌面操作补证，不回改历史字节范围。

Windows MSI补充：仓库新增`tools/package_windows.ps1`单命令执行Flutter release构建、WiX固定版本还原、ZIP/MSI/更新清单/校验文件打包，`build.yml`与`release.yml`均复用。本机完整命令实际退出0（Flutter构建74秒），MSI的50文件与原153公开ZIP解压内容逐字节一致；原ZIP/APK/更新清单资产未替换。当前用户安装到`%LOCALAPPDATA%\Programs\Triomi`，创建开始菜单入口，版本`0.1.153`、稳定UpgradeCode与降级拒绝；原用户数据不作为安装器资源。真实安装/升级/修复/卸载退出0、降级以明确较新版本提示退出1603，用户自建文件保留，测试安装已清理。MSI未签Windows Authenticode，不使用Android证书冒充。ZIP和MSI任选，原ZIP目录不自动接管。安装器CLI实证不等于应用窗口/安装向导视觉验收，见[C153综合证据](delivery/evidence/C153-final-acceptance.json)。

C154无障碍补验：系统`font_scale=2.0`时原应用仍以固定UI字号显示，根组件回归失败前实际高度30px而非大于54px；已保留系统TextScaler并叠加应用偏好，不破坏Android非线性缩放。原API26真实小说/漫画/番剧、筛选sheet与Escape、200%横屏追番入口；原API35与正式包实际大字号小说书架，API35本地键盘查询0本→清空恢复2本已观察，原正式离线书架1本保留。关机后只重启原AVD/端口、未清数据，三台安装hash与产物一致。33项相关定向、全量975/3跳过及analyze通过；[C154证据](delivery/evidence/C154-final-acceptance.json)。不把此前两次主机请求计为p95。

C154 Windows续验：使用已下载ZIP原字节和原用户数据，以获授权的PowerShell、原生MSAA/鼠标/键盘操作真实窗口并目视截图。推荐页、四栏、MangaDex单源20部及Berserk搜索1部、小说noveldraft与漫画搜索草稿各自保留、原小说书架1本及筛选取消已观察；原漫画211章→9/88真图，原已下载小说3/83→正常关闭→新进程同页，正文AX逐字一致。650×820窗口下系统字号200%实际放大并换行，四个底部标签可见，筛选可打开/Escape关闭；Windows字号原注册表值缺省已还原。官方签名NVDA2026.2便携版的真实Speech Viewer输出记录了书架/查找/筛选及阅读器按钮，Tab/Shift+Tab/Escape已实操，非仅枚举AX；结束正常退出应用与自有NVDA均0，系统读屏标志恢复false。未做声学清晰度、全工作区读屏遍历或Android TalkBack，不把样本扩成全矩阵，也不声称Windows能执行APK扩展；证据与截图统一在[C154](delivery/evidence/C154-final-acceptance.json)。



## 产品完成度

### 番剧

- Android 已有发现、搜索、详情、分集、真实播放、进度恢复、追番与时间表；Bangumi提供公开资料与经授权的个人收藏状态同步，WebDAV负责本地追番数据跨端合并，均不是播放来源。
- C124 首页改为真实推荐网格，24条分页/去重、下拉刷新、失败保留旧内容及公开镜像；不再常驻“来源/最新番剧”两排。API35/API26最终release封面实际显示成功；API35最终包连续上滑8次看到后续推荐及真实封面，回顶下拉刷新完成。
- 随包新增Kazumi 7sefun v1.3、MXdm v2.4、DM84 v1.4，保留AGE；详情和播放器选集可搜索多个已启用播放站，单站失败/别名/重试独立。每站前三候选可展开，过期结果不覆盖新查询。已设备安装额外aafun并重启保留。
- 新增番剧规则多仓库、HTTPS索引安装/更新、增删/启停/筛选；降级/同版本hash变化拒绝，失败保留旧规则。仅兼容Kazumi api1–8的XPath子集，API模式/启用专用验证码规则明确拒绝，未承诺全仓库可用。
- 选集按站内播放列表显示真实集数，支持50集分段/正倒序/当前集/锁集，同列表上一/下一集不串列表。7sefun第四季设备取得19集与11集两个列表；API26最终release列表4第01集真实播放1:57/23:40，API35最终包也显示真实视频帧。列表2曾解析超时，失败记录保留；已修复错误后原生View通道未解绑导致换源异常，API35实际通过“解析失败→选集→更换播放来源”。
- C128下载使用独立校验HLS分片与纯本地清单，支持初始化段/byte-range、暂停恢复/缺失补下；渐进文件强ETag续传，磁盘不足与残缺不标完成。Android独立网页下载解析已接入，Windows网页下载仍明确拒绝。API35真实小林1/1、474.1MiB及无默认网络独立重启非零续播已观察，截图保留但未计目视通过；详细范围见文末。
- 已纠正“番剧主链已接近Kazumi”的过度概括：完整规则/验证码/复杂解析、稳定跨站作品关联、资料tabs/标签、HLS恢复、PiP/后台音频、同步均未全部对齐。完整源码/App模块对照见 `delivery/C124_KAZUMI_KOMIKKU_RESEARCH.md`，实施顺序见ROADMAP P1–P12。
- API 35/API 26 release 用真实追番及 Bangumi 日历命中后台更新通知，JobScheduler 7301 完成并发出通知 7302。启动按已保存开关协调排程。
- C125 最终桌面包已实现可见、可取消的 WebView2 网页解析：真实父页普通链接导航生成 Referer，嵌套 iframe 媒体消息转交顶层后仍做 HTTP(S)、userinfo、视频后缀与占位流校验；45秒 deadline、取消/迟到丢弃、默认 TLS、弹窗/权限拒绝保留。真实 7sefun 推荐→候选→两个播放列表→列表4第01集已进入 media_kit 原生播放器，正片画面0:17/23:40；正常重启后历史58秒持久化已核实，实际重开视频 seek 尚未验收。不宣称 AGE 或全站兼容；专用认证请求头拒绝，媒体 Cookie 传递未实现，网页下载仍拒绝。

### 漫画

- MangaDex JS/API 规则源可真实阅读/续页，不能计作 APK 执行证据。
- Android 真正执行 Mihon APK，已有 MangaDex 1.6、拷贝漫画 1.4、Jinman 1.6.59 三个扩展阅读闭环。十八漫画 1.6 可加载但真实站点超时。
- C125 增加 xkcd 1.6.0 与 Webtoons 1.6.2 原始签名 APK 实测。Webtoons 暴露并修复宿主 Json 未注册及 JSON/Okio ABI 缺失；API35 搜索15条、389章/13图、800×1313真实解码及独立进程第4页恢复通过。xkcd 支持热门入口、不支持搜索，API26 热门/3308章/2图与独立续读通过，API35增强到第二附页真实解码。不据此宣称全仓库兼容。
- 真实 MangaFire 挑战已在双 API 识别并打开可见 WebView；API35显示站点封禁，API26验证未完成，均没有成功 clearance、请求恢复或会话复用证据。正常403不计挑战，未伪造 Cookie 或绕过验证。
- Jinman 补齐原始来源设置，使用插件提供的内地线路 1：热门/搜索各 80 条、1 章/14 图，插件还原图片 1200×1054，第 4 页及强停恢复通过（C116）。所选镜像未出现挑战，不计 Cloudflare 挑战求解通过。
- release 的 Preference ABI 改名及 Zstd JNI 类裁剪问题已修复；已安装最终 release 在双 API 通过原始设置 ABI/实际 JNI 解压回归，API 35 真实插件请求和第 4/14 页恢复通过（C121）。
- 全仓库兼容、真实挑战/登录站点、下载迁移和追踪仍未全部完成。非 Android 明确不能执行 APK。

### 小说

- LK C125 双 API 本人真实账号通过：书架2条且两条未读均非0，重复合并稳定；发现20条、目录20章、正文19471字符及缓存/TXT/EPUB成功。系统DNS优先，仅三个LK域名可用有界HTTPS DNS回退，原Host/SNI/证书校验保留；RawSecureSocket取消/超时关闭真实socket有回归。历史C115 DNS失败已被本轮实测取代。
- 安全存储写入/删除现在等待平台持久化成功，失败保留旧缓存；LK 登录等待凭据写入完成。
- LNS C125 双 API 本人登录、发现20条、169章、4124字符正文、1,900,776字节专用字体与阅读缓存通过；真实书架0正常，不伪造条目。API26独立进程持久会话与文字锚点21、第3/13页恢复通过。
- 持久化正文与字体供离线阅读。根据官方公告16纠正权限模型：小说没有按章购买，金币用于整书EPUB；上传者/管理员控制下载。生产读取 nullable CanDownload/DownloadCost，每次核实详情；整书EPUB/TXT重打包出口拒绝，保留离线阅读，不调用扣金币接口。历史缓存EPUB导出仅为旧行为证据，已不代表当前允许行为。特殊字体替换编码仍拒绝系统TTS。
- 最终 release API 26 断网通过历史→详情→继续阅读恢复第 2/13 页，已目视确认专用字体可读（C121）；屏幕不同会重新分页，使用文字锚点恢复。
- C125 API35真实游客/独立无效会话均被拒绝，本人书籍CanDownload=false、DownloadCost=200；出口在网络/缓存读取前拒绝有行为回归。未购买、充值或自动解锁。

## 可靠性与来源安全

- SQLite v3 备份导入补偿日志已接入：旧非敏感设置先持久化，Hive flush 后导入 SQLite，在数据事务中删日志；启动 UI 前恢复存活日志，失败可重试，拒绝并发导入。文件级关闭重开、失败补偿和 v2 迁移测试通过；API 35 prepare→强停→resume 恢复设置并保留 173 个缓存章节（C119）。
- C125 Android/Windows生产JS已迁入OS worker；HTTP/凭据/HTML选择器留在宿主。8MiB帧限额、generation/session/call路由、超时/取消杀worker、晚到丢弃和其他会话重载已实现。双API与Windows在独立外部watchdog下通过顶层/函数/await后循环、无限分配、递归、超长结果、乱序与重启；宿主heartbeat持续。Android native heap采样阈值/Windows JobObject committed memory限额为384MiB；这是故障隔离，不是不同UID或完整权限沙箱（ADR001）。其他平台明确不支持该运行器。
- C125 补充已安装release真实30分钟耐久：1811.6秒、58次reader进出、464次输入动作、11次HOME/resume、5次独立强停重启、58次资源采样、新崩溃标记0。PSS183530–226737KiB，首/末10样本中位210051/205220KiB，线程49–67；FD采样被OS拒绝记null。使用更早C125验收构建（交接记录hash前缀189b42），不是最终52c391包；reader/JS逻辑后续未改。页码指标不证明每次图片解码，464不称全部有效翻页；未强制断网或切章，不证明小时级无泄漏，见 `C125-release-endurance-api35.json`。
- C125 API35真实阅读压力312857ms，14次reader进出、112次翻页、14次来源请求均成功；外部采样413.9秒、3次前后台、无Triomi崩溃标记，steady PSS约440–490MiB。仅五分钟smoke soak，小时级耐久与下载断点仍待证。读者销毁后追踪best-effort回调遇closedDB已补回归。
- APK 执行前 ApkVerifier 验签、单发布者、hash/版本 pin、错误更新保留旧运行时和同步持久化已完成。仓库默认签名与实际发布者区分，未知不同首次发布者需可见信任确认。API 35/API 26 各两次独立进程、每次 6 项真实 APK 原生回归通过。

- C122 新增详情页“复制到其他来源”：用户选择目标作品与可读续读章，事务复制本地收藏状态、评分、置顶和分类，从目标章节开头续读。旧收藏/历史/下载/追踪保留，不同步远端、不复制凭据或套用页码；既有目标记录和预览后的原进度变化均拒绝覆盖。1200 章目录、文件库失败回滚、关闭重开、页面重试/过期搜索结果回归通过。
- 真实 MangaDex 规则源→原始 1.6 APK 同一作品复制及强停独立进程重启通过（C122-source-migration-copy/resume.json）。最终 API 35 release 显示双收藏、真实搜索/目录和重复复制拒绝，API 26 release 显示“先加入本地书架”边界。仅完成本地复制，不宣称自动合并、下载重绑或删除旧来源。
- 下载队列每章检查最新已启用来源；停用后阻止下一章请求，其他来源继续，重启用后显式重试通过。在途单章可完成，不宣称强制取消。
- C123 书架逐条显示来源/语言/APK 标签，复制后的同名版本可以区分；标签只订阅本地 SQLite/Hive 元数据，离线或来源停用/失效仍可显示。来源重命名/移除自动刷新；移除来源保留收藏。列表/网格及本地快照回归通过。API 35 release 断网并强停后两份收藏与标签仍在，从 APK 收藏实际继续阅读 Ch.76.2、1/14 页且图片显示成功；重复复制拒绝覆盖。API 26 验证启动与未收藏边界，错误提示不再带 `Bad state:`。本轮未重跑成功复制 phase，也未证明 API 26 成功复制，见 `C123-final-release.json`。

## 构建与系统验收（C125及之前历史记录）

- C124 最后一次播放器原生View解绑修复后，Flutter全量735项通过，`flutter analyze --no-pub`无问题。release构建成功、保留数据覆盖安装并启动API35/API26；两个设备实际安装APK hash均与最终构建一致。最终包123,666,468字节，SHA-256 `d9834f03df6f9d681f9d1fbde8f15f09bf55f8ae1a37df556dddfe3b6c9602fd`，仍为debug签名。详细设备结果/参考App版本/证据在 `C124-final-release.json`。
- C123 Flutter 全量 724 项通过；先前 C122 为 721 项，Python 83 项为历史结果（本轮未改 Python 逻辑，未重跑）。`flutter analyze --no-pub` 无问题，全部项目文本编码、真实凭据值扫描和 `git diff --check` 通过。日志 `D:/noval_and_manga/_tools/C123-flutter-tests-verified.log`。
- C123/C124 APK均为历史产物，原hash/签名/设备边界保留各自final-release.json；C125记录也是历史验收，当前两种APK以本文件“当前产物与原设备”的C144为准。
- C125 续播修复前旧设备验收release为123961800字节，SHA256 `52c391bd5ecf25e03d74981718aaad8505af570b7f87067085960510919b28b3`，旧debug证书 `0b70a33046b49ce49e6d43c68efa6d9c80b1c56cc88e7aec113fa737ee72afa6`；正式release为123965896字节，SHA256 `acc302287b6f69468004ec608c0b2b89b8be6e6c244804d32726c660799944a9`，RSA4096证书 `9b474750e4c2af300eb5a0207bfb9e477030f22bb390a7da7a40d3854edec077`。两包均单签名/v2通过，分别保留数据安装到5554/5556与5558，安装hash再次匹配。双API在未替换目标release下用targetContext.classLoader通过Preference、真实Zstd、Injekt Json/JSON-Okio StringSerializer三项ABI；正式设备未运行debug签名instrumentation。最新旧设备包保留LNS缓存/字体并恢复2/10、3/13；正式包MangaDex真实阅读恢复3/32，网络Connection closed经普通重试恢复。该轮缓存续读不代表重新联网登录或全部内容形态生命周期通过。
- API35历史中文TTS自然完成；C125 API26官方eSpeak离线中文自然合成、停止晚到丢弃、deadline及重试通过。读者自然完成、后台停止、换章停止已有 `C125-api26-reader-tts-lifecycle.json`，active截图仍待视觉复核，不重做已通过生命周期。
- API 35/API 26 实际 release 后台通知通过（C120）；SAF 跨进程写入、离线导出失败回退通过（C114/C115）。
- Windows旧ZIP `3ac7d53d` 的真实视频、漫画8/88目视恢复、合法LK TXT/EPUB导出证据保留。C125当轮ZIP `49550404` 完整50成员与Release逐字节一致；当轮UI观察漫画8/88→9/88→正常关闭新进程9/88，下载管理公开LK10/10，小说正文翻页和应用HTTP不可用下独立重启同一文字锚点。清空代理后普通在线重载成功；7sefun保存193秒→新进程播放器3:13/23:40已观察，真帧和即时勾选视觉复核仍待。应用HTTP不可用不等于主机全网断开，不证明LNS/原生视频离线。见 `C125-latest-windows-20261013.json`；不将历史UI结果算作C144新字节验收。
- C125 Windows真实系统插件中文TTS已完成已安装离线voice、自然合成、停止后晚到丢弃、200ms deadline错误与真实重试自然完成；仅列出voice不算完成。Android JobScheduler明确不适用桌面，见C125-system-windows.json。
- 正式RSA4096 PKCS12及signing.properties保存在仓库外私有目录，release缺签名明确失败；旧debug设备使用显式acceptance签名更新，不能直接覆盖为新正式签名。C125历史产物见 `delivery/evidence/C125-final-release.json`，其中最新覆盖记录和本文件当前产物已更新到C144；私钥需单独安全备份。
- 既有全量758批次保留，最终刷新修复定向7项通过，不相加；全量analyze修复后无问题（12.5秒），相关Dart格式0变更，tracked+untracked编码0错误、JSON有效、Python语法与diff检查通过。重建后秘密扫描1115文件、当前两APK各530成员/Windows目录ZIP各50成员零命中，见 `C125-delivery-secret-scan-final.json`。

2026-10-10续验：最新52c391验收包API26在正常Android Wi-Fi设置开关与svc data关闭后，dumpsys确认无默认网络；强停独立重启，经历史→离线详情→继续阅读恢复LNS3/13页，正文与专用字体已目视可读。结束后Wi-Fi/data均恢复，默认网络103。此前svc wifi退出137仅为旧系统控制路径故障，已用正常设置UI完成最终包验收，见C125-release-api26-offline-final.json/png。最终API35包亦在扩展耐久首轮真实断网独立重启恢复LNS2/10页，目视通过；完整耐久已结束，结果与范围见下方续验记录。

正式RSA4096签名最终包acc302在5558补齐匿名公开LK旅程：真实热门/10章目录、下载管理已完成10/10（目视）、第一话73页→实际翻页3/73→HOME/resume仍3/73→无默认网络强停独立重启经离线详情恢复3/73中文正文（目视）→第二话1/56加载。网络恢复，未替换为测试包、未登录/扣费或调用LNS导出，见C125-signed-novel-final-journey.json。

## 剩余主线

### 最近实际推进了什么

最近主要推进P11备份恢复，并补P12可靠性；不是所有P1–P12均已完成。连续小步都重建三套产物、追加验收，但顶部剩余清单没有同步更新，造成主线状态不清楚。后续按用户可用的功能闭环合并交付，不把重复构建当新增产品进度；需要实际包复现的问题仍保留针对性构建。

| 轮次 | 已解决问题 / 实际交付 | 证据边界 |
| --- | --- | --- |
| C138–C139 | 前后台JS worker归属冲突；筛选已读误清范围；WebDAV上传/恢复大小限制不一致 | API35真实并行worker、筛选无匹配不改书架；真实loopback协议回归，不是云账号验收 |
| C140 | ZIP有封面但导入没有接入本机图片缓存 | API35系统导入62396字节封面hash一致、原书架不变；未计目视 |
| C141 | archive库`verify:true`实际未校验CRC，且解码会合并重名条目 | 显式原中央目录/CRC校验；损坏ZIP实际拒绝、书架不变 |
| C142–C143 | 完整ZIP内存复制、SAF字节传输、本地导入全量读取；预览后文件替换风险 | 流式本地输出/SAF、磁盘快照恢复、确认hash锁定；API35前后台导出与系统恢复实际通过 |
| C144 | 已完成下载没有媒体文件可携带；本地picker错误沿用256MiB限制 | 实际约503MB ZIP；公开视频约497MB跨API35→API26恢复hash一致、无默认网络播放与强停续播；3个夹具媒体不算公开站通过 |

C144最近已执行：36项定向、799项全量测试、analyze无问题，原三设备保数据覆盖安装/hash/原证书核验；Windows构建及50成员一致已验证，但新字节桌面用户旅程未验证。测试数和构建成功不代表P11或整产品完成。详见 [C144证据](delivery/evidence/C144-P11-download-media-acceptance.json)。

C145已完成P11安全前置N1：停用JS只保留可见元数据、不初始化/探测；停用立即撤销并释放已运行或初始化中的引擎，迟到结果拒绝发布，重启用新会话。Windows真实OS worker/loopback场景停用顶层请求0、启用实际请求、旧引用拒绝、重新启用实际请求均通过；这不是桌面视觉验收。最终安装/生命周期15定向、802全量/analyze通过。中途释放清空共享能力集合导致目录安装失败，已纠正为保留描述元数据、只撤销就绪及执行能力；安装测试改等待真实入库/注册表完成，不固定“已安装”文案。临时入口已删，本轮未重建发布三产物或改原Android设备，规则备份仍是下一项。详见 [C145证据](delivery/evidence/C145-P11-disabled-js-acceptance.json)。

C146已接通显式本地JSON/JS/Kazumi规则原文备份与停用恢复：默认不携带代码，导出二次确认具体目录与隐私风险；预览区分新增/可补全和受保护本机规则，恢复默认不勾选。静态校验身份/内容类型/重复/2MiB边界与显式凭据字段/URL，不执行JS；只补空的扩展规则，不覆盖本机已有代码或原生内置身份，不迁移APK或信任。任意JS可能藏有凭据，不能把字段检查称为完整秘密脱敏，原文备份必须私下保管。20定向/808全量通过，analyze无问题。API35真实系统picker恢复1规则停用、强停重启仍停用；临时本地转发下手动启用的生产worker实际请求`/boot`、`/search`且搜索页返回作品，重复导入保留已有启用规则。真实SAF导出13规则、6书架/19历史/4013目录，ZIP CRC及逐文件manifest SHA通过；合成来源/本轮导出副本/转发已清理。仅证明规则恢复链路，不算真实站点兼容或全部平台通过。详见 [C146证据](delivery/evidence/C146-P11-source-rules-acceptance.json)。

C149新增：MangaDex规则1.0.4提供默认关闭的低流量图片设置，正文读取最新偏好、缺节流列表回原图；官方已收录中文别名实测命中，未收录别名不假装自动转换。API35通过可见目录由1.0.3安全更新至1.0.4、切换并还原设置。图片代理故障N16已修，最终包实际四张推荐封面和漫画真图目视通过。Windows每日任务真实启用→触发→生成ZIP→冷启动→取消通过；网页解析下载的562487字节MP4与原文件SHA一致。P9真实生产仓库跨6个进程完成两份媒体迁移、hash一致、独立进度/原件保留与冲突拒绝，不冒充实际AppUI或真实站点adapter匹配。详见[C149桌面](delivery/evidence/C149-windows-acceptance.json)、[P9](delivery/evidence/C149-migration-media-smoke.json)及[MangaDex](delivery/evidence/C149-mangadex-remaining.json)。

C149生产引擎补验：实际`JsSource + FlutterJsRuntime(QuickJS) + HTTPS`公开烟测完成20条发现、官方中文别名、211章完整目录和同一88页章节两种图片；原图1113232字节、节流575519字节，均真实取回，见[生产网络烟测](delivery/evidence/C149-mangadex-live-host.json)。不是仅Node规则模拟，也不是新APK引擎或所有站点成功。

### 新发现问题及解决状态

| 编号 | 问题与影响 | 当前证据 / 下一步 |
| --- | --- | --- |
| N1（已实现；API35合并验收通过） | 停用JS来源曾仍初始化脚本，阻碍可执行规则安全恢复 | C145源码/Windows生产worker和C146 API35停用恢复/重启/手动启用搜索闭环通过；C147三套产物已集中刷新。其他平台完整启用旅程仍待，显式目录安装仍执行能力校验，不把注册表边界冒充所有安装流程不执行 |
| N2（已实现；API35强停清理通过） | 死进程遗留ZIP/快照、未引用封面/媒体/APK占磁盘 | Android原生跨engine/进程锁、Windows句柄锁；先补偿再收集引用，严格生成名称清理，保留提交引用/普通文件/符号链接目标。API35新包实际清理4种孤儿且完成漫画/HLS目录保留；修复Android系统存储别名与picker-cache快照遗漏。Android成功picker路径保留到下次冷启动；非Android/Windows自动清理保持关闭 |
| N3（已实现；双API实际续传通过） | 部分下载曾只有暂停索引，不能接旧字节 | 迁移普通视频部分字节/强ETag、校验HLS片、URL哈希+SHA漫画页，不携带原路径/URL/请求头。恢复保持暂停；API35仅补第二图与61个缺片，API26在途强停后新进程完成；来源变化/损坏页重新下载回归通过 |
| N4（已实现；真实loopback通过，云账号待验） | 大媒体云端范围与内存上限原不一致 | WebDAV默认元数据，显式可带完整/部分媒体、不带规则/APK；1MiB磁盘块与16GiB文件上限、256MiB字节API仍有界，首传也确认目标/范围。实际257MiB文件往返/CAS412/损坏拒绝通过；不是外部账号或真实两设备云同步验收 |
| N5（双API部分路径通过；全平台/视觉仍待） | 漫画/HLS真实恢复/重复/强停证据不足 | 双API系统恢复公开原始xkcd图与Mux HLS（本地转发，不冒充真实站点规则）；API35真实SAF全包522643549字节/6完整媒体，实际媒体子集API26重复导入0覆盖、旧路径保留。漫画两图原hash一致、离线reader1/2；HLS22429732字节、纯本地清单及禁网络10秒解码通过；翻页/像素和更多平台旅程未虚报 |
| N6（已修复；API35真实标签通过） | 来源管理开关在原生语义树中曾无文本标签 | C148已命名每个来源/扩展开关；实际API35 Switch显示`启用来源 7sefun`及启用状态，筛选/清除不更改启用偏好。更广TalkBack/全平台读者无障碍仍待，不把单开关smoke当全部完成 |
| N7（已修复；C149真实任务完整旅程通过） | Windows隐藏备份结束后未先销毁FlutterWindow，出现flutter_windows.dll APPCRASH/exit29 | 明确先销毁engine/window；本轮实际每日任务启用→触发→生成16537字节ZIP/LastTaskResult0→冷启动→取消及原off还原通过，不再只有disabled no-op |
| N8（已调查；非全站宕机） | Mixn连接LK慢，需区分程序、DNS与网页 | 本机同payload公开目录正常`code:0`；默认解析耗时1.95–6.64秒并一次DNS超时，总3.83–9.64秒；保持Host/SNI/TLS验证只固定当次解析后同接口2.04–2.19秒。网站/BFF仍有约1–2秒响应成本。Mixn每次先系统DNS、再依次三个12秒路由且不记成功路由，可放大差线路等待；旧Cloudflare三IP此轮均TLS/HTTP200，不能称已失效。不把主机结果等同用户手机Cronet实测 |
| N9（已调查；历史停站、现已恢复） | Mixn轻书架LNS连接失败，需核对接口/远端 | 主/备用`wss://…/hub/api`两轮均完成原协议握手并返回`GetBookList`游客未授权；服务器主动公告“因攻击关停几天，现已恢复”。证明hub与调用分派存活，不证明本人登录会话/正文权限；Mixn接口/帧格式与官方一致，尚无接口废弃证据。现有API35 Mixn1.21.3设备无默认网络，LK明确`ERR_INTERNET_DISCONNECTED`、LNS报网络失败，不能冒称用户手机故障已复现。账号未读取/发送，网络开关原1/1已保留 |
| N10（已修；最终952通过/3OS权限跳过） | P12窄卡片大字溢出、隐私锁语义断言、动态规则表单旧值 | 卡片按实际比例与字号有界缩放、解锁页explicitChildNodes/Overlay、动态规则实时controller已修。最终全量952通过/3OS权限跳过，analyze无问题；旧固定列数与文字副本测试已删除，不重pin新默认 |
| N11（已实现；双API/正式/Windows已补具体路径） | PIN可能被原生窗口/PiP/晚到异步操作绕过；落盘屏障不足 | Android同步commit/原生generation/受锁Navigator/Overlay已接；双API及正式包HOME/冷启锁/正常PIN/关闭具体旅程通过；API26真实本地视频HOME后AudioTrack paused、返回gate；Windows修复新包失焦/冷启/正常PIN/关闭还原通过。安全截图不绕过，PIN+PiP精确控件、安装器/所有窗口组合仍待，不再笼统称正式/Windows完全未验 |
| N12（已实现；Dart定向通过，原生平台待扩验） | Windows更新ZIP只校验声明大小；取消末尾未再查，Android24/25路径API不兼容 | 实际有界可取消deflate/CRC/SHA及候选前取消清理已接，Android用lstat替代26+路径API；安装交接绑定同一解锁代次，未执行OS安装确认 |
| N13（已修；18项定向通过/1OS权限跳过） | “清理已完成记录”删除唯一离线文件索引；重复导入不恢复书架，file URI图片保存失败 | 所有有文件路径的完成记录保留并修正文案；重复导入仅补书架，离架本地文件仍可管理；图片字节入口转换file URI。真实文件/图库通道/恢复与删除回归通过，未称全平台图库实写成功 |
| N14（已修；C148最终集成通过） | 索引后完整媒体恢复跳过普通漫画/视频；ZIP预览解压缺实际输出配额 | 只补带恢复标记的暂停无路径占位，已有字节/活动进度不覆盖；ZIP中央目录/ZIP64与实际流式输出配额已接，保持16GiB文件/256MiB JSON边界。503MiB压缩媒体预览及C148最终952全量通过/3OS权限跳过；不宣称实际16GiB完整提取通过 |
| N15（已修；C148集成通过） | 非Windows下载停用中途会重做首章；WebView环境与文件租约队列保留已结束调用Zone导致后续假时钟死锁 | 非Windows允许已请求章节完成、下一章前重查来源；Windows原生取消屏障保留。环境只缓存就绪标记/在途Future，OS文件队列固定root Zone。目录改按卷/50章显示并保持原章节索引，18项本地/封面/目录/清理回归通过；原超时含测试清理，不能当作180秒应用卡顿 |
| N16（已修；C149最终包真图通过） | 来源代理只影响目录，封面/漫画/小说插图用默认Flutter客户端绕过代理，出现“目录成功但图片失败” | 统一SourceNetworkImage使用现有来源客户端、按客户端身份隔离缓存，不跨来源复制Cookie；真实loopback代理解码/失败同URL重试及最终API35四张推荐封面、漫画3/14双页真图目视通过。临时代理/低流量偏好已还原；不把缓存漫画当远端节流URL实证 |
| N17（已修；最终Windows开启/失焦/冷启/解锁/关闭还原通过） | Windows正常开启PIN曾安全存储失败，界面保持未开启 | 根因是错误自建flush查找旧C++逐键文件，实际固定版本FFI `flutter_secure_storage.dat`已有flush:true。已删除obsolete通道/注册/CMake/文件，保留await写入+受保护读回；Android不改。963全量/20隐私定向通过；新包实际开启→最小化恢复锁→正确PIN解锁→冷启动锁→正常解锁→认证关闭还原off通过 |
| N18（已修；原设备导出/限定恢复DEX通过） | 原API35显式含APK备份报“APK 包身份或指纹无效” | 仅缺versionName时静态验签并匹配package/code/hash/完整signer后补出，单次inspect、不执行DEX/改信任/旧设置。C150定向25/全量967通过；5554正常UI五APK导出729296B/manifest全匹配，原件仅预览取消。明确标名APK-only子集正常SAF恢复到5556，冷启待确认、先拒绝再完整指纹显式接受，DEX七语言/真实Feed及Suitor Armor169章通过；自有新增清理，双设备原状态/pin不变 |

### 原有P1–P12剩余项（与新增问题合并）

“待验”表示已有实现但真实验收不足；“待实现”不以测试或界面入口冒充完成。

| 主线 | 当前基础 | 仍需完成 |
| --- | --- | --- |
| P1 稳定作品关联 | 资料身份/别名/人工关联/最后来源已接；本轮最终API35真实FX→MXdm确认对话框、三个列表3/2/3集、强停重启仍显示已确认映射通过，随后精确解除本轮映射 | API26/正式/Windows完整跨站播放重启和同名不同季边界仍待；确认映射成功不等于该站视频或最近播放时间已写入 |
| P2 规则/验证/解析 | Android可见验证及Windows精确origin隔离profile/原生Cookie已有；C149修复新Windows自有TLS站点真实HttpOnly→Save→关闭app冷启动→同源首请求带Cookie→Cancel通过（服务端false/true/true/true） | 这是自有TLS正常会话，不是外站登录/CF；视频profile共享及完整规则/复杂iframe覆盖仍待，不复制跨来源Cookie、不接页面伪造Cookie、专用认证头拒绝。临时个人证书按唯一thumb删除、私钥文件清理 |
| P3 播放器 | C148 API26离线/PiP与正式公开视频seek/重启真帧；C149最终API26内嵌mov_text en选择→显示→关闭→seek6秒仍无字幕通过。Windows最终包自有30秒媒体真实seek暂停0:05、最小化恢复仍0:05；PIN+本地视频HOME后AudioTrack paused/返回gate/正常PIN还原通过 | Windows重新打开显示0:30，不认定恢复0:05；临时host无Range，未据此认定产品缺陷。PrintWindow黑图不算解码帧，Windows字幕、PIN+PiP精确视觉及完整生命周期仍待。公开线路本轮解析失败保留；本地合成字幕不是外站兼容 |
| P4 恢复型下载 | 原有HLS/ETag/本地恢复；C148已补Windows前台可见网页下载解析、每任务取消owner、pause/delete原生关闭屏障及逐跳精确Cookie | Windows真实站点网页→媒体字节、HLS中断恢复/解码与Cookie profile共享待实跑；API26/正式失败恢复/404/过期/磁盘满仍待。没有可用前台上下文、锁定或停用保持暂停，不自动绕过验证 |
| P5 番剧资料 | 本轮正式C149包FX六分区全部真实取回；新增自己的追番后真实无默认网络强停重启，从追番打开资料/角色声优/Staff/关联/评论/分集均有离线缓存内容，结束取消自己追番/恢复网络代理 | 金牌得主分集请求及一次重试实际失败、其余分区/续作关联可达；发现推荐断网冷启显示网络异常，不能等同详情缓存失败。API26/Windows更广筛选仍待 |
| P6 漫画Feed | 多源Feed/保存搜索/APK筛选/错误隔离已有；MangaDex低流量/官方中文别名/可见升级实测；最终API35既有Webtoons与Jinman正常详情实际请求相关作品，均明确提示来源没有提供 | 没有把unsupported冒称成功；未新安装/信任来源。真正提供相关推荐的来源及更多筛选分页/多平台视觉仍待，官方未收录简体别名不保证命中 |
| P7 高级阅读器 | 本轮API35真实漫画双页/反色/条漫60px/s七秒移动通过；最终正式包系统导入1000×1400自有图，开启裁边后15%白边去除、内黄框完整，蓝区实测从[162,641,917,1698]到[0,414,1079,1925]，随后精确删除自有导入 | 单图15%均匀边不等于任意画面/全部阈值；大图长条/TalkBack与完整跨平台矩阵仍待。160次短测输入不全部算有效翻页 |
| P8 智能更新 | API26动态loopback新增章封面通知/自动下载PNG hash/独立进程真图、低电/无网络/取消重试通过。正式包正常UI开启后台，等待系统JobStore实落盘后重启：新boot、app无PID且未启动时，7401/PERSISTED/12小时/原约束已恢复；结束恢复off、注册与落盘记录均消失 | 立即重启曾早于OS异步落盘而丢任务，保留该观察；等待7秒并读取系统ABX后重启通过，无生产变更。证明任务恢复，不是实际定时抓取或外站当天新增。首轮HTTP/1.0失败保留，host改HTTP/1.1后成功，策略/网络/电池/自建数据已还原 |
| P9 迁移/merge | 持久计划/冲突/hash/人工等价/归属已有；C149 Windows真实生产API跨6进程完成两目标媒体迁移、解码/hash一致、优先级停用回退、独立进度及失败持久化 | 本轮是SQLite/文件真实消费烟测，不是AppUI、Android或真实站点跨adapter目录匹配；更多版本等价与各平台UI旅程仍待。备份转移不替代P9 |
| P10 双向追踪 | canonical身份、预览/拉取/撤销、显式推送、冲突与进度不倒退已接 | 真实Bangumi/AniList账号读写、写后重读、失败/多来源旅程；写入需要具体服务/作品/状态/评分/进度授权，当前没有授权 |
| P11 完整备份/同步 | 元数据/封面/完整部分媒体/显式规则APK/SAF/排程/磁盘WebDAV已有。C148 Windows实际每日任务启用→生成16537B ZIP→冷启关闭；C150正常五APK导出、完整原件仅预览取消，限定Webtoons子集SAF恢复→冷启待确认→显式接受→DEX七语言与真实169章详情通过，随后自有新增精确清理、双设备原状态/pin不变 | 不将限定派生包当未经裁剪全库跨机合并；封面占位不算通过。外部WebDAV地址与具体写授权仍缺；自动导出仅元数据，云不带规则/APK，信任不迁移。实证见C150-apk-restore-final-journey.json |
| P12 界面/隐私/发布 | 分类/外观/本地漫画/PIN/缓存/更新与SQLite v9已有；双页/反色/滚动及无痕三媒体后原历史/收藏/关联不变；52.8MiB内存释放至0。正式包磁盘清理正常UI预览并确认删除唯一自建9.0KiB封面，文件实际消失，10章离线正文标记保留；仅自建空目录随后移除。Windows N17新包完整PIN旅程通过 | 自建封面实删不等于完整备份恢复后封面获取；未删用户缓存。PIN+PiP/安装器组合及完整视觉矩阵仍待；11000书架/10000章压力沿用C148独立库证据，160次输入不全算有效翻页 |

### 跨模块交付与外部条件

- Android：C148字节本轮API26离线小说/视频/PiP/TTS及正式包公开视频/漫画/小说/PIN/资料旅程保留各自证据；C149最终包另验图片修复、正文、SECURE与人工会话转锁。最新API35 605.8秒、20次reader进入、4次HOME、2次强停、0新增崩溃标记；160次输入仅4个循环首末页码不同，不称160次有效翻页或小时级耐久，见[C149短测](delivery/evidence/C149-final-reader-smoke.json)。
- Windows：本机UIAutomation/截图可用。P11每日任务和P4网页MP4下载属C148实跑，不改标C149；最终C149包PIN完整开启/最小化转锁/冷启锁/认证关闭及自有TLS HttpOnly保存/冷启动通过。P3实际seek暂停0:05→最小化恢复仍0:05，重开0:30不算续播成功；原生视频黑色捕获不算真帧。原来源/下载保留，自建来源/限定metadata/host/TLS材料/profile已清理；视频profile共享及完整媒体生命周期仍待。
- 可靠性/扩展：最新字节更长耐久、可取得的FD/资源证据、大书架/长目录压力，以及更广Mihon APK兼容/发布者更新供应链。历史30分钟小说/漫画耐久已做，不重复记成从未做过；少数扩展通过不等于全仓库。
- 真实账号缺口：P10远端实写、P11真实云账号上传/同步缺具体目标和授权；仅影响相关实写验收，不阻止其他本地实现。
- 工具：本轮可直接读取PNG目视，原三模拟器可保数据恢复，Windows本机UIAutomation可用；不再沿用“图片视觉不可用/desktop一律不可验”的旧阻塞。窗口焦点不属于Triomi时不输入，不碰新连接的5562；AX/保存截图/codec数值仍不能代替实际目视。
- 用户最新要求重新调查Mixn/LNS：本轮公开协议和耗时证据见N8/N9及[C148诊断](delivery/evidence/C148-Mixn-public-diagnostics.json)；取代“后续不再调查”的旧执行安排，但保留此前站点故障历史。CF真实挑战仍not-completed但已豁免；其余gate仍partial，不因此暂停主线。
- 明确暂缓项目见下一节之后的“明确暂缓”，不混入上述当前待办。

### 本轮执行顺序

1. C151分类UI与Review完成：发现保留当前类别进入来源、小说账号直达小说、番剧规则与漫画APK入口分开、已安装扩展不依赖仓库网络、次要操作收进菜单；启停串行提交，旧夹具仅隐藏展示、不删数据。最终双API/正式/Windows可见界面通过，xkcd停用再启用还原；968全量/3跳过、85Python、analyze及文档扫描通过。
2. C150正常导出/限定恢复/显式接受/DEX闭环完成且原状态/pin不变；正式包原小说3/37正文目视、Windows发现真实封面→设置→备份页→返回→正常退出0通过，未切换原设置/执行导出。C149裁边/缓存/重启、WindowsPIN/HttpOnly及媒体观察不再标未做，也不冒称新包完整矩阵。当前技术缺口保留上表，不转嫁用户。
3. P1–P12逐项区分“可执行”“需外部条件”“本轮已验”，保留各平台、媒体、像素视觉及耐久的真实范围；不能把新增定向测试当所有剩余已做。
4. 最终确需用户协助的事项只在[USER_ASSISTANCE.md](USER_ASSISTANCE.md)列出操作、授权边界和验收标准；不索取明文密码、Cookie或token。不依赖用户的开发/验收不转嫁给用户。
5. 技术未完成与账号阻塞分开；账号授权仅影响P10实写/P11外部云，不暂停其他工作。旧轮次产物与新同源产物的视觉/耐久边界保留，CF豁免与明确暂缓不变。

## 当前产物与原设备

C155当前产物位于`_tools/C155-release/`，验收APK另存`_tools/C155-android-acceptance.apk`：

| 产物 | 字节 | SHA-256 |
| --- | ---: | --- |
| 验收APK（5554/5556） | 130487164 | `7a19ed2d767d7ab9cdbfa7e5bc4974df736b8dbe8c1fb78c4eb7fe68d1c21505` |
| `triomi-android.apk`（原正式证书，5558） | 130487164 | `c4bad1bfa63592e32d6d6bbd3fa1dbb0c60e42f5eab94397b695fcff2f2f5ed0` |
| `triomi-windows.zip`（完整49成员） | 37061935 | `a65c9eee43d38b59de0693c043984e64fee48ba537fa46f68dd1fa08ad6354df` |
| `triomi-windows.msi`（0.1.155，未签Authenticode） | 30892032 | `87d882600ac7675a5916e5e5a6829cea9e3eee1062124b4aed05744ecb6a4e9a` |
| `triomi-windows.update.json` | 8164 | `db509cb569941e1d9f1492a7928b1a6b4003064d3ef6866b6730088f4fb7a350` |

最终Windows运行目录/ZIP/更新清单逐文件一致，MSI安装文件亦一致；实际播放/来源/阅读和安装生命周期证据见顶部及[C155综合证据](delivery/evidence/C155-final-acceptance.json)。原三台安装哈希已匹配，无卸载或清数据；未覆盖历史C125–C154产物。

### C154历史产物（非当前安装）


C154历史产物位于`_tools/C154-release/`，验收APK另存`_tools/C154-font-acceptance.apk`：

| 产物 | 字节 | SHA-256 |
| --- | ---: | --- |
| 验收APK（5554/5556） | 130470900 | `970877d939cd0007f76a13ead8dd965d7baca1dda254955261a762419ee03423` |
| `triomi-android.apk`（原正式证书，5558） | 130470900 | `8c875afd4575ec004de478372b1386bbf6058a3ae58109e5404430d228c00e9d` |
| `triomi-windows.zip`（完整50成员） | 37137488 | `25de5a141262939e607559f17d8752ca621507f563f6712f96e103938b8d074b` |
| `triomi-windows.msi`（0.1.154，未签Authenticode） | 30941184 | `7d51471771eeb7220307b61d1ff5223f2635537008bb6958a34c46d924037042` |
| `triomi-windows.update.json` | 8312 | `501b5f3697ac014b543472a953933bc68d35d5696c62bf4f9eb4e88b45c00a32` |

原证书单签名/v2、三台安装hash、ZIP逐成员与最终build一致均通过；源码1334文件及601/601/50成员秘密扫描零命中。真实MSI153→154安装/升级/卸载均退出0，584个原应用数据文件hash不变；不是Windows应用可见旅程。详见[C154综合证据](delivery/evidence/C154-final-acceptance.json)。

### C153历史产物（非当前安装）


C153当前产物位于仓库外`_tools/`及`_tools/C153-release/`，版本`0.1.0+153`：

| 产物 | 字节 | SHA-256 |
| --- | ---: | --- |
| 验收APK（不公开替换正式包） | 130470900 | `d78b277045144cd7465c383845287ad7269811e9c8daa366b6e5baa06c2fac7d` |
| `triomi-android.apk`（原正式证书） | 130470900 | `ff5e7864b9303e6ee1990372ae73a69208d29a0a9869e202b7630cc129c293d8` |
| `triomi-windows.zip`（完整50成员） | 37133016 | `558106572b73c22be0f0aa5174a94358216b20f78d73d4b8d5d8a1eb3d59d051` |
| `triomi-windows.msi`（当前用户安装，无Authenticode签名） | 30937088 | `ffe55657d07ff49299b29dbed48faef368ad3d504249887ef7d0b2484b5aa282` |
| `triomi-windows.update.json`（完整性清单，非发布者签名） | 8312 | `e7e12eaa91c2b9ccf9ea28b30acfaa8c1c8aaac47cdf3ea4dc29ab3ac7c00a2a` |

双APK单签名/v2验证通过；5554/5556安装验收hash，5558安装正式hash，均为覆盖安装且保留原数据。源码1317文件、两APK各601成员与ZIP 50成员秘密/私密材料/debug名称零命中。公开测试版发布状态以[C153综合证据](delivery/evidence/C153-final-acceptance.json)为准；未完成平台矩阵不能用旧轮次实证替代。

### C151及更早历史产物（非当前安装）


C151当前同源三产物：验收`Triomi-C151-sources-acceptance.apk`，129176824字节/SHA256 `22c827b7bbab937128edea6b4706e5f217bde8027e16e9e773bdd6e71616b371`；正式`Triomi-C151-sources-android-signed.apk`，129176824字节/SHA256 `b628ba3b3043e0d56424524b691176fca4429bdbd281645bb4f2f7d299ec0bc0`；Windows`Triomi-C151-windows-release.zip`，38112011字节/SHA256 `7c47dd9aacabd45d837b04b75720524e21b63ff7b92eded3647704966e9e152e`，50成员完整匹配Release。双APK原证书单签名v2通过，原5554/5556/5558 install-r保数据且hash匹配；最终新UI已实际操作并目视，Windows正常退出0。公开包命名`triomi-android.apk`、`triomi-windows.zip`并附Windows清单/SHA256SUMS；[C151验收与Review](delivery/evidence/C151-final-acceptance.json)。C125–C150均保留历史，不混称当前安装或完整矩阵通过。

C150当前同源三产物位于仓库外`_tools/`：验收`Triomi-C150-apk-backup-acceptance.apk`，129094792字节/SHA256 `be424cdc123a0400d02f04f1b1a574f4db4e62530d93df9153399e7058ed1e11`；正式`Triomi-C150-apk-backup-android-signed.apk`，129094792字节/SHA256 `681e8d8b91592357b1030402968581fbdde9a31dcc09e2fa95bc08f3af2402c8`；Windows`Triomi-C150-apk-backup-windows-release.zip`，38102068字节/SHA256 `1a0bd51e71a741ad640e6728f5db17efdfc2088bc551dd2860f9b8edc63df73f`，50成员逐字节匹配Release。双APK原debug/RSA4096单签名v2通过；5554/5556/5558保数据更新且hash匹配。967全量/3跳过、25定向、analyze无问题；1285文件和601/601/50/50成员签名秘密/私密材料/debug名称零命中，未读账号输入。C150实际APK备份与正式小说烟测见[综合证据](delivery/evidence/C150-final-acceptance.json)；C149以下产物/视觉/原生ABI/短耐久仅为历史字节，不冒充C150全部验收。

C149修复同源最终三产物位于仓库外`_tools/`：验收`Triomi-C149-postfix-acceptance.apk`，129094792字节/SHA256 `96c0ace8c10712b0290215c98ecfdfd9cbb3a503ae97906548e62f9aad1b7159`；正式`Triomi-C149-postfix-android-signed.apk`，129094792字节/SHA256 `bc5e1f0548f4d93bf09a21bf8f8c23ae0e6c42764070daa7f958a390d71b07ef`；Windows`Triomi-C149-windows-release.zip`，38100642字节/SHA256 `de87b59e96a7337442d7768b298fa323a0c86a4f54178c181a01adf3b1c72f24`，50成员与Release逐字节一致。双APK原debug/RSA4096单签名v2通过；5554/5556/5558保数据覆盖且hash一致，双API各3项最终release ABI通过，实际漫画双页5/14、正式小说3/37中文正文与API26内嵌字幕开关目视。963项Flutter通过/3跳过、20隐私定向通过、85项Python通过、analyze无问题；1283文件与601/601/50/50成员签名秘密/私密材料/debug名称零命中（未读账号输入）。宿主三AVD进程消失后只重启原身份/原端口、无wipe；自身字幕源/缓存/host/转发/媒体均清理，原书架/下载保留。[C149最终证据](delivery/evidence/C149-final-acceptance.json)保留字节边界；预修复C149与C148以下详细旅程不挪作同字节全平台验收。

C148当前三产物在仓库外`_tools/`：验收`Triomi-C148-P12-final-acceptance.apk`，129094760字节/SHA256 `a07e899791f0713310effdc8c466299173a36d724a235021caeec96958341e0f`；正式`Triomi-C148-P12-android-signed.apk`，129094760字节/SHA256 `40317556999d0e36c7a8022af2e43004e353ffe42c7de0f715e0ef63f9770060`；Windows`Triomi-C148-windows-release.zip`，37178929字节/SHA256 `aa605e184c74f179c70d954bcbdc18676d606355f6b830f483590b92c73d37ee`，50成员与Release逐字节一致。原5554/5556/5558保数据install-r、安装hash与原debug/RSA4096单签名v2一致，三设备冷启动smoke已观察。最终API35本地离线续读2/2通过，随后仅删除助手本轮导入；原6/4013/19/6、API26原4/3648/6/3、正式0/44/7/10保留，临时规模库0残留。Windows隐藏metadata入口exit0，不代表可见浏览器/UI完成。源码1269文件及601/601/50/50产物成员秘密扫描零命中。详见[C148最终证据](delivery/evidence/C148-P12-final-acceptance.json)。

C147以下为上一轮历史证据，不再是当前安装：

C147同源码三产物在仓库外`_tools/`，旧C125–C146均保留：验收`Triomi-C147-P11-complete-backup-acceptance.apk`，127781776字节/SHA256 `ac09b41cd15c80b3f7703ae18e00b0a3626c2fff77a2b283236b70ad115fa789`；正式`Triomi-C147-P11-android-signed.apk`，127781776字节/SHA256 `58a8231e883226d8d79cc1176fe2f3fe21951cf3981098d7b117a37ba48d3bc4`；Windows`Triomi-C147-windows-release.zip`，37847895字节/SHA256 `0c4c8b4d4acde92c15ddff2c2986ed8b23088371b4f041f9de35df6e3e05bc54`，50成员与Release逐字节一致。原5554/5556/5558 install-r与安装hash一致，debug/原RSA4096证书v2通过，正式0收藏/44目录/7历史保留；Windows实际隐藏入口exit0，未计desktop UI/启用任务。证据 [C147完整备份](delivery/evidence/C147-P11-complete-backup-acceptance.json)。

C147公开媒体合成身份/待确认APK、设备临时输入与本地转发已清理；原账号安全存储和正式数据不清。API35恢复原6收藏/4013目录/19历史/6下载，API26原4/3648/6/3和此前公开视频保留；原三设备最终首页实际语义smoke通过。最终安全定向41通过/1OS权限跳过；源码1223文件及三产物秘密扫描零命中。不把本地转发当站点兼容或云账号成功，外部目标/桌面UI/视觉未验范围继续显示。

续播修复后有效小说/漫画长测1841.8秒、29循环、116输入、114页码变化（漫画34）、10换章、6HOME/resume、3独立强停和2无默认网络恢复、0崩溃已有真实证据。PSS193003–228461KiB，首末10中位206337/210546，FD拒绝为null。适用307f27包，不称当前b9a891同字节耐久。正式视频长测1827秒/sample20发生MediaPlayer1/-1004，普通可见重试恢复10:36/24:17，0崩溃不等于连续播放；原8c913420包范围和待视觉/最终生命周期状态保留。下方52c391竖滑partial均属历史，不是当前漫画长测缺口。

## 明确暂缓

DLNA、一起看、Anime4K、MyAnimeList，以及需要官方凭据的弹弹play真实联调不属于当前发布主线。

此前52c391最终验收包已完成扩展30分钟耐久1819.5秒：38次真实reader进入、152输入动作、104次小说页码变化、13次LK切章、8次HOME/resume、4次独立重启、2次无默认网络断网强停恢复LNS2/10且中文字体目视可读，网络全部恢复。38资源样本PSS189101–227692KiB，首/末10中位207905.5/211642.5KiB，线程48–65，新崩溃标记0，FD拒绝记null。长测12次Webtoons循环以竖滑操作已保存LTR模式，未证实漫画翻页，整体保留partial；短专项横滑4/13→5/13→6/13及强停恢复6/13真图通过，不回填为长测有效翻页。此长测早于续播修复，不冒称新307f27包30分钟通过。见C125-release-endurance-final-api35.json、C125-final-webtoons-short-journey.json。

历史2026-10-11续播修复：PlayerPage按来源/作品/章节读取时间，Android prepared后seek且准备期不写零，Windows Media.start，删除无用Android media_kit实例。307f27/8c913420和d12625均为代理/导航前历史包；正式4:32/24:17、验收9:39/23:40真帧恢复已有前轮目视证据，14项回归通过。原hash/尺寸与当时Sky限制完整保留 `C125-player-resume-final.json`、`C125-player-resume-artifacts.json`、`C125-player-resume-windows-bundle.json`，不是当前包结论。

新307f27验收包API26离线专项通过：正常Wi-Fi设置开关关闭与svc data关闭，dumpsys无默认网络，强停独立进程经离线详情恢复LNS3/13，真实中文正文及字体已目视。Wi-Fi/data恢复到原值，默认网络105，见C125-player-resume-api26-offline.json/png。

三台pre-refresh实际断网缓存恢复5554 LNS2/10、5556 LNS3/13、5558 LK1/37及原网络恢复保留 `C125-latest-offline-20261013.json`；刷新后APK三台续读smoke同页通过。LK双API本人书架2条；LNS此前双API在线/普通重试失败已被用户确认是站点服务器故障（Mixn也打不开），不再补在线可达性或把空书架当成功。完整视频生命周期/视觉仍待；通用history导航不依赖固定BOOKS，原三台smoke通过。

视觉前提缺失已验证：直接read PNG仅元数据，工具建议的 `?q=` 图片问答对最新Windows视频/漫画、API26离线文字/TTS、视频sample40五张图全部报 `Model "gpt-5.6-luna" is not supported by any configured account in this group`。不更改用户模型配置，不伪造视觉结果；截图原件全部保留。gate仍partial；用户本轮明确继续剩余主线，独立生产工作持续推进，LNS/Mixn站点故障不再列为阻塞。

无缓存停用→启用重试回归发现详情刷新setState返回Future，生产已先_load再同步赋值，七项定向回归通过；通用history原三台smoke通过。三交付重建、验签、保数据安装/hash全部成功，原包pre-refresh备份保留。新APK三台实际详情“重新加载”→续读2/10/3/13/1/37通过；Windows新bundle重建50成员一致，但computer session已关闭且再次启动接口拒绝，新字节桌面smoke不得冒称完成。

P1实现中：SQLite v4保存资料→播放站点人工确认映射、每站别名及最后来源/列表/剧集；追番按稳定资料身份，旧站点条目不迁移删除。跨季已有映射拒绝；切站时间不跨站套用，目标剧集必须属于已确认目录且实际准备后才保存最近来源。备份关联随既有事务/补偿恢复，新记录优先，忘记映射保留目录。全量761项测试通过；构建和原设备最新字节专项继续，未将P1标为最终验收完成。

P1原API35实际第一季资料→7sefun别名/人工确认→列表4第01集→稳定资料追番→独立强停恢复最近来源通过，原追番保留；最近入口现在显示站名/列表/剧集。P2已实现API请求/受限JSONPath/分线/模板、仓库兼容检验与已安装批量更新、Android可见验证及Cookie请求桥。原5554/5556当前装的是C126-P2验收包SHA256 `210a19cdfef895f04e35b4ff5df094aacc1712fd5d66e7c2769b9d0eeecc5f0d`（install-r），5558与三份C125发布文件仍保留原刷新版本。API35实际Sorani检验/安装/重启/中文第一季14集目录，双API 7sefun可见站点浏览器打开/返回均已观察；截图原件保留，不称真实挑战或真帧视觉通过。见C126-P1/P2 evidence JSON；正式/桌面P1/P2重建与平台补验仍待。

P3 Android已切换Media3并接入控制/自动同列表连播/字幕选择/PiP/同播放器后台音频服务。实际HOME暴露前台服务未注册通知导致崩溃，修复为显式addSession和Media3自行前台提升；修后API35同PID、PLAYING/foreground/pinned、退出释放、独立强停1.5x/18:14非零时间恢复通过，API26原7sefun19:20/23:40独立恢复通过。API26 PiP及真字幕轨道尚未确认，真帧视觉仍无可用模型；不虚报。原双API当前C127服务修复APK SHA256 `3a3757c3607ff7960dd629a7fac7504dd0c01d12db800be593a6f6208a1f949a`，未清数据，正式5558及C125发布文件不变。全量755通过/analyze无问题，原证据/失败保留，P4恢复型下载继续。

P4 C128：公开Mux媒体独立进程暂停8片、恢复只补56片，总64片/22,429,732字节，纯本地ffprobe/ffmpeg解码通过。原API35小林列表4第01集实际暂停/强停保留→完整1/1、474.1MiB；真实无默认网络独立重启20:44/25:11→22:25/25:11，网络与连播原设置恢复。最新开发APK124684384字节/SHA256 `c863735e44fdb90a0705dee1a559001142835bab25fccdeb95973a3929aceb05` 保数据安装5554/5556、设备hash匹配，最新API35下载页新进程smoke保留旧数据。5558/C125发布文件不变，WindowsP4构建成功但桌面会话已关闭，视觉/API26/正式/Windows全旅程仍partial。实时进度消费数据库Stream，不重建执行队列；在途删除先停止屏障再清理。证据 `C128-P4-acceptance.json`。全量回归当前756通过/1失败：真实连接端口被旧文本数字分类误判429，已改结构化Dio状态/明确HTTP状态词并定向11项通过，最终全量待再验；analyze无问题。

P5 C129：推荐标签/年代/类型/季度筛选、历史季时间表、完整资料分区与SQLite缓存已接入。原API35实际2017Q1结果、角色声优/Staff/续集/评论/剧集信息、周三历史季筛选通过；最终包无默认网络独立强停重启仍可读角色声优缓存，网络恢复。全量761通过（P5缓存进入备份后的增补仍定向验证），analyze修正规范诊断后无问题。双API当前开发包124946584字节/SHA256 `2783ace46ade7772aae887c216c5d72dd1c90f5508ff9cad3bf2b8763dfc762d` 保数据安装；C125发布文件与正式5558不变。P4最终分类修复后758全量通过，取代前述756/1失败结论但保留失败记录；P5视觉/API26/正式/Windows完整旅程仍partial。证据 `C129-P5-acceptance.json`。

P6 C130：SQLite v5多站Feed/保存搜索、独立分页错误、chips与拖动排序、完整APK FilterList状态桥、真实相关推荐能力和人工搜索回退已接线。原API35实际MangaDex开放规则热门/更新、MangaDex APK zh-Hans有可用章节筛选修改/保存/重启保留/真实结果，稳定尺寸排序页拖动最近更新到首位并独立强停保持通过。Berserk查询实际空结果保留，当前APK不支持相关推荐，不冒充推荐成功。Feed删除隐藏记录及同时间戳本机优先防旧备份复活；v4文件升级/排序重开/正文保留通过。当前5554/5556开发包f4215db1保数据安装/hash匹配，正式5558/C125三交付不变；最终全量与其余平台/视觉待，P6保持partial。证据 `C130-P6-acceptance.json`。

P7 C131：每作品阅读设置/裁边/双页/滤镜/自动滚动/预算/预载已实现，旧全局设置继续作为继承。原API35真实漫画模式/裁边/灰度设置强停保留、横屏双页滑动1/14→3/14；再次强停遇MangaDex超时，普通重试恢复3/14。在线/本地图片统一组件、尺寸/缓存有界、进度同锚点去重、预取停用/锁章/过期检查。全量766/analyze通过，新增模式切换锚点回归2项通过；控件状态不代表像素滤镜/裁边目视。原双API当前开发包125929724字节/SHA256 `a12f31b6f8c665b9bf72b91852a20f6d74a45be8e2c4f7cea0f0ca3c7974e898` 保数据安装，正式/C125发布文件不变。自动滚动/更多真实图/无障碍及全平台最终旅程仍partial，继续P8。P6最终全量765/analyze通过，替代其前述待收集状态。

P8 C132：漫画更新策略/持久错误列表/分组单项重试/取消/迁移入口及真实Android独立Job7401已实现；SQLite v7通知整数代次、每源限流、取消/约束/来源重查、失败不清目录和未读、前后台下载互斥与自动策略接线。全量773通过/analyze无问题；新增锁误用defaultTargetPlatform导致7项旧下载失败，已改实际Platform.isAndroid，下载定向10与修后全量通过，失败记录保留。原API35真实两源前台2/2成功和限制deferred，verified包后台两源checkedAt1791946393→1791946412且generation分别3→4/4→5，jobFinished正常；上一final包互斥与后台取消running→queued已观察。原v6→v7保留4013目录/19历史。双API当前126159164字节/hash `efd0fd727f5a73b1aad856c035a6a18fff5fd362a92fefc1ca126b511560bbeb` 保数据安装/验签/hash匹配；原正式/C125不变。无新章，不称真实通知/自动下载已验；API26完整目录/系统重启/低电/Windows/视觉仍partial，继续P9。

P9 C133：范围迁移/SQLite v8持久计划、多项执行、文件hash发布、明确目标合并保留、真实多源原章归属/优先级/人工等价已接。全量779/analyze通过，最终迁移/reader/Feed定向15。原API35真实规则/API两套目录并列，原4013目录保留；合并阅读实时注册表修复后规则3/14、APK独立1/14，不套页码；已保存ready计划强停重启实际completed、目标原76.2/-1进度保持。图片复制按原文件SHA256验证后发布且不动旧目录；消费者文件变化拒绝/显式恢复、目标追踪冲突原子拒绝、关系删除墓碑备份不复活通过。最新双APIverified包126552664字节/hash `b16d73e277ff553a5345a8fbbc8e2cc0a86e9c9042dde9d1b3e3a05a2ef9c227` 保数据安装、原验收证书验签/hash匹配；正式/C125三产物不变。真实文件迁移/更多译组等价/API26/正式/Windows/视觉仍partial，继续P10，远端实写需具体授权。

P10 C134：双向追踪同步预览/拉取/撤销/显式远端写入确认页已接入；canonical稳定番剧身份和人工确认漫画合并主作品，手动绑定不静默远端写。远端状态/绑定/本地变更冲突拒绝，进度只增不减，写后重读，Bangumi逐集与书籍/漫画ep_status、AniList状态/进度/评分映射。P10定向4项、既有追踪契约45项、analyze通过；C134包双API保数据安装，API35未绑定预览错误页已观察，无真实远端写入。当前设备进一步升级C135 P11，正式/C125不变；不宣称真实账号互通通过。

P11 C135：新增逐文件SHA256/大小manifest、分类/追踪/停用来源元数据/暂停下载索引恢复、共享设置及追踪冲突策略；同时间戳本机优先，旧作品缓存不覆盖较新缓存，无时间戳目录保留本机并只补缺失正文。WebDAV新增1MiB内容块与不可变版本manifest，条件发布head、强ETag覆盖、路径校验；真实loopback生产Dio协议验证复用/保留版本/过期412/损坏拒绝。定向46和全量787通过。原API35实际任务7501写SAF新包1773830字节并jobFinished，系统ZIP选择→预览→合并保留6收藏/4013目录/19历史/6下载，journal0、临时包清理；排程开关还原关闭。双API当前verified包127109868字节/SHA256 `6e8c1e532e9b6d705b09c06e622816c4dd8c9878a750cda7e39a471975d44ded` 保数据安装/hash/原验收证书v2验证。封面目前仅在导出时按网络重新抓取并写入ZIP，导入不接入应用图片缓存；下载媒体文件、可执行源定义、桌面定时任务及全平台恢复仍未完成，真实云端上传未授权不执行，P11保持partial。证据 `C135-P11-acceptance.json`。

P12 C136首轮：书架离线标题/作者/标签查询、来源/未读筛选、确定性排序并保存偏好、长按批量选择、事务置顶/取消置顶与确认移出已接；仅收藏删除，目录/历史/下载/追踪保留。角标按一次键索引读取，不逐卡遍历。27定向/788全量/analyze通过；原API35实际无匹配→清空恢复双版本，APK单独置顶→强停新进程保留，取消置顶还原原状态。最新双API包127109956字节/hash `5191d23effd46f203922cc8b66f1188a0916dfa4f553c0ca7a5303a5471a9de7` 保数据安装/hash/v2原验收证书匹配。隐藏/动态分类、本地媒体库、隐私锁/无痕、缓存治理/正式更新与大库压力尚未完成，不把首轮书架改进称P12完成。证据 `C136-P12-library-acceptance.json`。

P12 C137无痕：设置明确限定之后打开的漫画/小说/播放器，不写新进度、历史、自动追踪/站点进度或最后番剧选择；保留旧缓存与历史，非网络匿名/清缓存/应用锁。读者/播放器4项生命周期回归及全量788/analyze通过。原API35真实开关与缓存小说打开退出历史逐行不变、开关还原；漫画普通规则正文被“来源已移除”拒绝，失败保留不冒称成功读图，无真实翻页/视频无痕实证。双API当前127126340字节/hash `14f76510139788c709e1f4a547ad61cf98af611ca83dc3b10b111d2a8096a54e` 保数据安装/hash/v2证书匹配。正式与桌面仍原C125，P12剩余模块/全旅程保持partial。证据 `C137-P12-incognito-acceptance.json`。

P12 C138：修复前台与漫画后台两个Dart broker争用同一个Android JS服务的问题；前台`:js_worker`与后台`:js_worker_background`独立，start/stop/同UID精确PID清理不跨归属。最终无探针包API35 Job7401期间前台12133与后台12476同时存在，任务结束后台退出而前台12133保留；来源能力正常，普通MangaDex正文首请求超时后显式重试成功3/14→5/14，无痕退出历史逐行不变、开关还原。21定向/analyze通过，双API127126376字节/hash `e8f9384ca22384788ad6d8e8f2ddad0b8ec2e833df7f7db94e29c3d4d61cc033`保数据安装/hash/v2验签一致。API26原收藏无漫画，后台空任务不计并行源请求通过，临时策略已还原；视觉、正式与桌面全旅程仍待。证据 `C138-P12-worker-ownership-acceptance.json`。

C139可靠性补充：书架“当前筛选标为已读”冻结确认前可见的未读作品source/remote集合，不清隐藏来源/查询结果或确认后新增匹配作品；旧宽范围markAllRead已移除，全部消费者迁移。WebDAV上传在任何请求前拒绝超过256MiB的不可恢复包；番剧日历后台无需来源JS，移除闲置控制器。57书架定向、2真实loopback、790全量/analyze通过；API35真实无匹配查询→标已读提示无未读，原书架未读/进度逐行不变、清空恢复。双API当前C139包127126376字节/SHA256 `40a51400e8d1ddb3eefb65fa2d433fb8e5b62dbf6fcfc97dacb58ee1e52912cd`保数据安装/hash/v2证书一致；同源码正式/Windows补齐见下条，证据 `C139-P12-filtered-unread-acceptance.json`。

C139同源码发布补齐：正式APK127126376字节/hash `1de406574e49f6621d9e5ce28c59b7d5bb7335bfe48d89a48372dd1f32f233e2`，原RSA4096证书/v2验证，5558保数据升级及安装hash匹配；升级前后0收藏/44目录/7历史不变，实际发现页语义可见。Windows release构建成功，ZIP37728915字节/hash `a27610d5958ad6dd3e93bf3d365d048481db5ab45032804d694ba4d140168228`，50成员与Release逐字节相同。当前三产物/桌面目录秘密扫描零命中；旧C125产物不覆盖保留。桌面会话关闭，本轮构建不计实际桌面journey，gate仍partial。证据 `C139-release-artifacts.json` / `C139-delivery-secret-scan.json`。

P11 C140封面恢复：修复ZIP有封面但导入未恢复的缺口；原URL的SHA256定位本机文件、原子发布、已有本机字节优先，旧命名包可导入，新source/remote散列避免名称碰撞。MediaCover先读本机缓存，失败仍走原网络；导出先复用已恢复缓存，无网可再导出。17恢复定向、13旧契约/封面、792全量/analyze通过；合法PNG真实codec解码1×1不等于目视。原API35系统ZIP选公开封面→确认→最终包重复导入封面1，62396字节/SHA256 `83288da3a351c227cd27a6b0e926fb9752e21d0c4a93834721df1d4469d3f8ce`一致，原书架未读/进度逐行不变。失败导入可能留下未使用缓存，UI明确说明；不是常规网络图片持久缓存。最终双API127142760字节/hash `5542c2dc9e1daf9f6bd4c9c3f674330a9152c7cfda98cb2a2d75e9fe8fa1eb6b`保数据安装/v2/hash一致。

C140正式/桌面同源码已刷新：正式APK127142760字节/hash `0447f9660676bb08d362ba3232f77bc3135299961921a85e1b979b897e34c772`，原RSA4096/v2、5558install-r/hash/0收藏44目录7历史保持。WindowsZIP37734956字节/hash `bb19be8966e0f296e2f3d7d9896180b14f16f230cdd0f5b0078fe0de3904d275`，50成员逐字节一致，当前秘密扫描零命中；旧C125/C139保留。公开封面夹具文件已清理，实际图片视觉与全平台旅程仍待，不称P11完成。见 `C140-P11-cover-restore-acceptance.json`、`C140-release-artifacts.json`。

C141 ZIP完整性补充：Archive 4.3.0未执行verify:true且解码合并重名条目，现恢复前检查原中央目录重名、大小、显式CRC及符号链接；在设置/封面/数据库写入前拒绝。16定向及794全量通过，analyze无问题；API35最终包系统选择损坏184字节ZIP，实际提示“备份ZIP校验失败；未修改本机数据”，原书架未读/进度逐行不变、临时输入已清理。双API验收包127142760字节/hash `f32bd4660c0daabe3d38b0b8aad1d0add429f0f005139718543e018a584e82a1`保数据安装/hash匹配，API26强停新进程发现页语义可见。

C141同源码正式APK127142760字节/hash `2d85317a24328463f2012eb38b5059f011598e550d33dc1642c1ea00edd2c6cd`，原RSA4096/v2、5558安装hash及0收藏44目录7历史保持；Windows ZIP37735404字节/hash `8448347c1954c48a448238359eabf9ca052d07ca4b3f93ab3bd26f9397bb08cc`，50成员逐字节一致、秘密扫描零命中。C140封面实证和旧发布产物保留；未把桌面构建、AX或codec当全平台/图片目视验收。P11下载媒体/可执行规则/桌面定时及P12其余功能仍待。见 `C141-P11-zip-integrity-acceptance.json`、`C141-release-artifacts.json`。

P11 C142流式本地备份：exportToFile改为OutputFileStream写`.part`后关闭/rename发布，SAF只传本机路径并在独立存储worker复制，不再分配/跨通道复制完整ZIP。原字节SAF仍仅供小说导出等现有消费者，备份前台/Job7501清洁切换；共享SafDocumentWriter验证应用私有输入、失败删部分document、返回系统真实URI，本机有效包作回退，成功清理副本。33定向/794全量/analyze通过。API35实际前台SAF1772740字节/SHA `50ded9c73359f11bf14ddd1bd22c96308774083c3375c89ab35e40ff2e42f81e`及Job7501新文件1772736字节/SHA `299eb16922299c5daa1e2e0fbd8d1e8e53ff7cd9017bffe88743374d8e70d081`均ZIP CRC/每文件manifest SHA正确，6收藏/4013目录/19历史，本机backups空、排程开关还原关闭。尚未加入媒体文件或改流式导入，不据此称大媒体备份完成。

C142三产物：双API验收127159144字节/hash `037d3842204825be4e3d133f8a0927bf93390bba1e40fcb4955a1f448444014f`，正式同大小/hash `43c5da852af7d36a44c3a9be1a07ed19ae7391f1ccfa152b18e23bd308ae3881`，原三台保数据安装hash/原证书v2一致，正式0/44/7保持；WindowsZIP37740519字节/hash `ec59c8842821c88c44b742633487b2345545c660373f706530ef33b71549a662`、50成员逐字节匹配，秘密零命中。旧产物保留；视觉/全平台/P11其余模块/P12仍partial。证据 `C142-P11-streaming-backup-acceptance.json`。

P11 C143本地文件恢复：预览/导入复制私有ZIP快照并用磁盘InputFileStream解码，条目写生成路径后流式CRC/SHA校验；原文件名不落磁盘路径。确认后再次快照SHA必须与预览一致，文件替换在任何本机写前拒绝；WebDAV字节路径保留，元数据/单封面仍分别解码，不承诺恒定总内存或无临时磁盘。18定向/796全量/analyze通过。API35最终包系统选C142新SAF包→0新/6本机冲突预览→确认，作品/书架/历史/目录/封面/设置均0，原未读进度逐行不变；cache无快照/选择器临时输入。下载媒体、可执行规则和桌面定时仍待，进程死亡可留下未使用临时文件。

C143同源码三产物：双API验收127355752字节/hash `b68fa68fa85ea46ec8ecf1ac00322185b0ef3ae2812393db7c4e41832e2c57e4`，正式同大小/hash `429d1a4cdc915cb9a4a803b6c1282ddaec06cc898ae1b4b40c4c072c1499aa0f`，原三台保数据安装hash/原证书v2匹配、正式0/44/7保持；WindowsZIP37754722字节/hash `14c98cdf7186f4872051bbc6568d2852b20dcfa3e409e4da73910989ac7e4358`、50成员一致，秘密零命中。旧产物与实证保留，全平台/视觉仍partial。见 `C143-P11-file-restore-acceptance.json`。

P11 C144已下载媒体：新增明确本地导出选项，完成漫画按清单图片、渐进视频、校验HLS本地依赖的快照打包；新设备生成新路径且本机已有下载保留，缺失/残缺只暂停索引，resume/transport凭据不携带。36定向/799全量/analyze通过。API35实际SAF导出502861206字节/hash `a14393c7fbc2d0534a1c932fb75b8717e936e5af3952b5302d1b141006ef9c95`，9封面/4媒体、ZIP与逐文件SHA校验；其中3旧夹具媒体不计公开站通过。原公开视频子集API26系统导入：1作品1目录1媒体，497133814字节/SHA `be5bc8d448ea89169bda0b17a16312f300198c957ed1d49eb729d56f76b9394e`与源一致、生成新路径，原书架未读进度逐行不变，下载页1/1、474.1MiB。

真实恢复首先暴露本地选择器256MiB限制，已改按可用cache磁盘容量流式复制/失败清理，WebDAV256MiB不变；最终包同一497MB子集成功。API26无默认网络实际0:26→0:49/25:11，强停独立重启恢复0:49并到1:20，wifi/data1/1及默认104已恢复。相同hash媒体禁网络协议ffmpeg解码5秒120帧/H2641080p/AAC通过，不计目视；临时decoder/设备选择输入清理。完成媒体首轮可携带不等于部分字节续传迁移、全平台漫画/HLS/视觉全部通过，可执行源/桌面定时仍待。

C144最终产物127388560字节：双API验收hash `14c8315101d95345e85c26505377f2811dda8f8c3ef8de4c06f3cd97aef008a8`，正式hash `70efadac0ad2ec2b608c6d032a4292cd01a523ca9d5cefaed24afdc986b2929f`；原三台install-r/hash/原证书v2匹配，正式0/44/7保持。WindowsZIP37779443字节/hash `e42d61b5f4729a4cb0fbefd0b6005d52c8a78b9e995fa78f04df6c0a6743b250`50成员一致，后续仅Android picker变更不影响桌面；秘密零命中、旧产物保留。见 `C144-P11-download-media-acceptance.json`。

C147 P11收口：普通视频部分强ETag、HLS校验片、漫画URL散列页检查点跨设备迁移，暂停恢复不误标完成；安全死进程清理、显式APK暂存与签名身份确认、Windows当前用户任务计划及无网络metadata入口、WebDAV1MiB文件块/16GiB有界流式恢复实现。847全量通过/1宿主无符号链接权限跳过，analyze无问题；双API真实系统恢复/补缺/强停、API35孤儿清理/522643549字节6媒体SAF导出、API26重复保留/真实图hash/离线reader/HLS禁网络解码、真实Webtoons签名暂存/取消/强停已观察。Windowsexit29崩溃被实际烟测发现并修为销毁顺序，最终exit0；未以disabled no-op冒称启用任务成功。API26`/data/user/0`系统符号链接与Dart/native APK严格边界不兼容已修，仅认可精确OS根映射。清除探针和throwaway入口；三产物/原三设备hash/证书/正式0/44/7保留。外部云授权、desktop control关闭、视觉及全平台最终旅程仍partial，不暂停已完成的独立生产项。

C148 Mixn站点诊断（2026-10-15）：LK等价公开POST目录在主机上实测默认DNS1.95–6.64秒、一次解析超时；固定当次DNS但保持域名/SNI/证书验证后约2秒返回`code:0`。三旧备用IP均可TLS/HTTP200，已否定“旧IP全失效”的初始假设；Mixn顺序12秒fallback仅列可放大等待的客户端风险，不无证认定唯一根因。LNS主/备用两轮SignalR握手/调用完成，游客未授权符合权限要求，服务器主动广播因攻击短期关停、现已恢复；没有发送任何账号凭据，不能将游客拒绝当本人会话失效实证。API35已有Mixn1.21.3(34)但无默认网络；保留Wi-Fi/data1/1，实测两站网络错误不能用于判定远端停站。完整测量、协议及未验证范围见[C148诊断JSON](delivery/evidence/C148-Mixn-public-diagnostics.json)；未修改只读Mixn参考源码或替换用户Mixn安装。
