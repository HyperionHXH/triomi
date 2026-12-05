# Triomi iOS 端适配改动说明与自签安装指南

开发者请使用 [GitHub Actions 构建与 USB 真机验收](#github-actions-构建与-usb-真机验收)。下文的本地 Mac 验收记录属于历史。

## iOS200（0.15.6）：全局漫画阅读设置与自动画中画

与 Android / Windows 主线同为 `0.15.6+200`，iOS修订号归零。漫画阅读设置改为所有漫画/章节共用，退出与重开后保留；旧作品覆盖不再参与选择。播放设置可关闭“离开应用自动画中画”，手动PiP及后台音频独立；已在USB iPhone实际按Home验证关闭无小窗、开启播放小窗、关闭自动后手动进入成功，并验证连续切换和换源。

正式下载：[v0.15.6-ios.200](https://github.com/HyperionHXH/triomi/releases/tag/v0.15.6-ios.200)。源码 `86e2fb0`，仅编译发布 `43792814271` 成功；公开IPA 14,260,972字节，SHA256 `18afa12cf01a80557b36cb1d2bfcc08ae49783c42567d64ca470a6458a96c052`，匿名完整回读与更新清单一致。0.15.5+199修订1用户可通过应用内检查、下载核验并分享给TrollStore/原签名工具安装；这次发布不自动替换手机上的App，覆盖升级时保持原签名/Keychain身份，不要先卸载。


## iOS199 修订1：应用内更新下载修复

0.15.5+199（修订0）及更早版本的应用内更新在 iOS 上下载后无法暂存 IPA（容器路径的 `/var` 系统链接被误判为路径别名），会提示“更新操作未完成”。这些版本需手动安装一次修订1（`v0.15.5-ios.199-r1`）；之后可在应用内检查、下载、核验并分享给 TrollStore / 原签名工具。

## iOS199（0.15.5）：E-Hentai 原生来源与漫画插件库

E-Hentai 改为 Dart 原生实现，对齐安卓 1.6.36：完整页数单章节、ExHentai、收藏夹/关注流、21 项筛选与 12 项来源设置。登录只填 ipb_member_id / ipb_pass_hash / igneous 三个 Cookie（存于 Keychain，仅发往 e-hentai.org / exhentai.org），不支持账号密码；代理只支持 http/https。旧版分段章节在首次启动时自动合并。iOS 插件库替代原“JS / API 漫画来源目录”入口。版本号升为 0.15.5+199，修订号归零，发布 tag 为 `v0.15.5-ios.199`。

## iOS198 修订1：插图、标签与应用内更新（版本保持0.15.4+198）

小说插图保留章节图片头与原URL语义，解析相对/lazy/转义签名地址；行内及全屏失败后均可点“重新加载”，只重取该图，不重排正文、不重置进度。HTTP/HTTPS大小写均走统一网络；图片保存沿用同源请求头。源站过期签名可用阅读菜单重新加载章节刷新，手动重试不绕过源站权限或验证码。

漫画详情标签按来源taxonomy映射到真实标签ID，动漫播放源保留标签并与资料模式分别查询。Copy1.1.1、WNACG1.0.2、MangaDex1.0.6需要从原兼容仓库刷新后明确更新已安装规则；应用不在启动时覆盖自定义/停用插件，书库/历史/下载身份保持。规则代码变化按原安全策略可能要求来源重新登录。

通用设置现在提供自动更新检查与应用更新页。iOS启动或回前台按节流检查官方iOS发布，有更新时提示；可查看说明、手动下载/取消/重试，离开页面后由应用任务持有。系统挂起时不保证持续下载，返回后失败可显式重试。校验manifest、SHA256、包身份/版本/构建/修订后，用户确认“分享IPA”交给TrollStore或原签名工具；取消分享仍可移除暂存包，不谎称分享完成就是安装完成。不依赖APNs服务，不自动安装。

本轮语义版本与构建号不变，用包内`TriomiIosRevision=1`及独立tag`v0.15.4-ios.198-r1`表示修复；只接受更高修订，不覆盖原198资产。公开IPA在打包校验前附最小app/team/keychain身份ad-hoc blob，保留现有访问组，不含get-task-allow/JIT/private权限；这仍不是Apple有效签名。TrollStore正常导入后自行重签，其他侧载工具仍需合法签名。首次从非TrollStore安装接管同Bundle时可出现巨魔的“Force Installation”确认，先保留外部备份，不要卸载旧应用。

修订1已交付：[v0.15.4-ios.198-r1](https://github.com/HyperionHXH/triomi/releases/tag/v0.15.4-ios.198-r1)，dbfff699/42931818607仅编译发布成功；公开IPA14,169,884字节，SHA256 `1474202eb71da0b40f787e2bbe0ce2633ca036922c786228d0fbffa4205ef684`，匿名完整回读和manifest一致。Mac2510/27平台跳过、USB427全通过。原198及另46个Release资产保持。本机TrollStore操作因Touch ID受阻，用户后续明确授权原AppSync安装方式，实际普通Triomi现已0.15.4+198/修订1并正常启动，数据未清；不是TrollStore已接管。测试应用及临时自动化runner已移除。


## 0.15.4 / iOS198：本地优先路线已发布并核验

固定合并主线 `f3f08bb812c55aadcf96b3c0e294e970e2fd1661` 的22个提交；版本 `0.15.4+198`，沿用 Bundle ID、iOS15、Keychain、WebKit/AVPlayer 和安全作用域文件书签。番剧全局搜索新增“Bangumi资料 / 播放源检索”：资料搜索不依赖插件，播放源模式仅查已启用且支持搜索的番剧来源，按站分页/重试/取消，结果直接进入本站目录。匿名公开封面使用既有 CoverStore 持久缓存；Mihon APK图标/Windows JVM不作为iOS执行能力。

播放仍走原生 AVPlayer，并接入系统 Now Playing 与播放/暂停/停止/上下一集命令；媒体代次、页面可见性与PiP控制会话归属，替换解析时立即撤销旧会话，旧页面的周期事件不得抢回新播放器。iOS15/16对无后缀HLS仍受系统识别能力约束，iOS17+传递公开MIME覆盖。下载接入新版来源上下文与取消协议。Windows安装器、WebView2/COM、SMTC及后台检查属于Windows实现；iOS保留系统挂起/前台恢复边界，不自动安装IPA。

本地验收使用Mac编译与USB连接的iOS15.8.3，单独安装 `io.github.hyperionhxh.triomi.acceptance`，不覆盖原应用/数据/Keychain。夹具通过Documents共享传输，不进入正式IPA；每轮报告带唯一运行ID。用户已要求本地验收后不重复云端综合/截图/实网门槛；这些未执行项不因此变成通过，真实账号/四源实网/锁屏/PiP硬件边界照常保留。

本地门槛已通过：Mac全量2484/27明确平台条件跳过、Python164、analyze零问题；正常设备Release/IPA结构与原生测试包已编译，USB iOS15.8.3独立身份410场景全部成功。五张实际屏幕图逐张读取，覆盖原生视频/弹幕/重播和资料/播放源/混合来源搜索；夹具封面占位不是实网封面证据。此前云端原生owner XCTest/21项（1跳过）与JSC3通过；综合新增四项输入/布局失败保留，helper聚焦已修且18项Mac回归通过，不声称完整云端成功。

### 两种开发/发布路线

| 路线 | 触发方式 | GitHub负责 | 适用情形 |
| --- | --- | --- | --- |
| 本地优先：`build-ios-local.yml` | `feat/ios`代码push自动打包；Run workflow选该分支、勾publish发布 | 精确SDK/依赖准备、正常main设备Release、IPA结构/版本/SHA256、上传Artifact；显式发布时创建独立`v版本-ios.构建号`，拒绝覆盖旧tag/资产 | 本地Mac＋USB已验收，当前默认 |
| 原云端完整：`build-ios.yml` | Run workflow选择`feat/ios`；原master/main/tag/PR触发仍保留 | 原生桥/JSC、综合、完整截图录像、实网及原打包门槛 | 没有本地环境，或需要补充模拟器/实网证据 |

不需要新分支。`master`是多端主线，`feat/ios`是iOS适配；`feat/ios-sync`已统一改名为`feat/ios`。开发方法属于workflow选择，不创建“本地版/云端版”两份长期代码。仅文档修改不触发本地优先构建。普通版本递增pubspec构建号；用户要求同版本修复时递增包内iOS修订号、使用新-rN tag，绝不把旧tag资产换成新字节。GitHub包未持有Apple发布身份，设备安装由TrollStore或合法签名工具完成。

当前下载：[v0.15.4-ios.198](https://github.com/HyperionHXH/triomi/releases/tag/v0.15.4-ios.198)，Assets选择`Triomi-iOS-Unsigned.ipa`（不是Source code ZIP）。本地优先运行[42831744567](https://github.com/HyperionHXH/triomi/actions/runs/42831744567)成功，精确源码`dd243f1`，内部0.15.4+198/iOS15+，14,104,041字节，SHA-256 `7905fb399758a02a4694b8b073014726281cb1837364fa32382293d114bcd0cb`；服务器摘要、匿名完整回读、SHA256SUMS和release-metadata均匹配。原46个Release资产保持，全项目Latest不改。未签名仍需合法签名侧载；覆盖升级保留原Bundle ID/签名身份，不先卸载。下面197/183及更早章节保留为历史，不覆盖本节状态。



## 当前正式下载：0.13.1 / iOS183

[v0.13.1-ios.183](https://github.com/HyperionHXH/triomi/releases/tag/v0.13.1-ios.183)已公开为Latest。下载Assets中的`Triomi-iOS-Unsigned.ipa`，未签名、iOS15+，需要合法签名安装；覆盖升级保持原Bundle ID和签名身份，先导出外部备份，不要先卸载。原IPA13,928,194字节，SHA-256 `e4400b203dd33b0a2378347732f534ee98dab0c8fe7d47f27b06b6e691c71b1c`，服务器摘要和匿名完整下载一致，178—182旧资产保留。

精确b1b119c/42196937964实际403综合、70主巡检+Copy11+阅读9共90图核验并全部实际读取，三录像完整解码，未完整观看；Copy实网阅读和旧17源16项通过，喵趣原403单列。真实账号/四源图片、真机签名安装、iCloud提供程序、锁屏/PiP/120Hz未验；合成图不替代这些能力。下方准备与182章节为历史记录。


合并主线1d0ac489的便携完整备份、校验部分下载恢复、有限重试/顺序、下载作品卡片、浅深主题、首次配置与正式语义版本更新。iOS仍用系统WebKit/AVPlayer和Keychain，不运行APK/DEX，不照搬AndroiddataSync前台服务；后台被系统挂起时暂停、回前台只恢复未手动暂停且来源可用的工作。

备份需在系统文件选择器明确授权外部文件夹；目录用安全作用域书签，旧裸路径需重新授权，绝不静默改存沙盒。外部导出失败保留私有快照且报错；重导入可预览，成功后用户明确确认才按原ZIP摘要/身份删除，取消/失败不删原文件。16GiB复制上限在原生读取时即执行。Android备份的媒体/进度/部分下载可恢复，APK成员只校验完整性而不在iOS抽取或运行；凭据/本机目录/信任不迁移。

新增70状态主巡检覆盖折叠/展开下载、操作菜单、备份授权前边界与真实ZIP预览、首次配置、深色/大字；原生书签读写/列表/删除/租约/符号链接/超限与实际IO下载检查点/SQLite重开/HLS及取消门槛独立验证。图片中的授权前提示不当作实际系统文件夹授权，第三方iCloud提供程序/真机后台限制另列。发布证据待本轮实际运行，不沿用182结果。


## 当前正式下载：182

[v0.12.0-ios.182](https://github.com/HyperionHXH/triomi/releases/tag/v0.12.0-ios.182)已公开并设为Latest。下载Assets中的`Triomi-iOS-Unsigned.ipa`，最低iOS15，未签名，需要合法签名安装。覆盖升级沿用原Bundle ID及签名身份以保留数据和Keychain访问；178—181原Release保留。IPA13,823,088字节，SHA-256 `4164b4e38386b3852f551f7cec795bb83014d3e9d72069df4eed366a9c814ff9`，服务器摘要和无登录完整下载均匹配。

升级后路径：番剧→搜索→番剧资料→结果详情→开始/继续观看或选择来源→播放站作品→剧集。公开资料搜索独立于Bangumi规则缺失/停用/恢复占位；播放站仍需用户启用。备份默认不带规则代码，旧备份恢复来源信息后可从目录补装兼容版本，坏规则可确认删除且保留书库/历史/下载；不支持的宿主代码会说明并跳过。iOS不执行APK。

先更新182客户端，再在原仓库刷新并更新哔咔1.0.4，保持account.v3，修复大型目录单页误用200页全量预算；无需GitHub账号Secrets。原目录地址`https://raw.githubusercontent.com/HyperionHXH/Mihon-Extensions/main/repo/triomi/index.json`，JM1.0.1/WN1.0.1/EH1.1.1保持。规则更新可能撤销旧会话，只在应用内登录。

a60e0fd/42023559330实际398项iOS集成、79张截图核验及全部实际查看、三录像完整解码通过，Copy实网正文/翻页/下一章通过；本地完整2020/4既有跳过，最终39项定向通过。长条快速滑动停2/176未跳底；Copy搜索第二项封面仍占位，喵趣原403失败保留。真实哔咔账号列表/四源图片本轮未验，真机低内存/120Hz未验。中间WebContent启动30秒超时失败保留，不用最终通过掩盖原因尚未证实。后文181及182准备为历史，以本节为当前交付依据。

## 182准备：资料搜索、哔咔列表与备份来源管理

番剧资料搜索现与推荐/详情共用应用公开资料客户端，不再要求安装或启用Bangumi规则。搜索资料后进入资料详情，再主动选择已启用播放站和剧集；资料身份与播放站作品保持独立。原主线也存在搜索依赖规则记录的缺口，本轮补齐。全量本地2011/4既有跳过后推送c567606，iOS42014043954实际397通过/1失败：关键词测试未重聚焦导致仍发送旧词。按原生输入注册方式本地精确复现，仅修测试点击/焦点操作并保留严格请求断言，相关39项及analyze通过；修正iOS与3张新增流程原生截图待验收。182尚未发布，正式包仍为181。

原兼容仓库已更新哔咔1.0.4（仍需account.v3，181可以更新），修复大型目录第一页因总页数超过200而误拒绝；章节和图片的全量请求额度保持。更新规则可能撤销旧会话，请只在应用内登录。此项有生产JS隔离回归，未重复使用先前账号或把合成图当实网阅读。

182候选补齐恢复后来源操作：默认备份保留书库/进度与来源身份，不含插件代码；显式恢复代码仍保持停用、不覆盖本机，缺少宿主能力的代码明示跳过。来源目录可补装无代码占位，不要求先删书库；坏规则行有移除按钮，删除只移除定义，书架/阅读记录/下载保留。iOS不执行APK，漫画来源从JS / API目录安装。182实际云端验收和下载待完成，当前正式包见下一节181。

## 当前正式下载：181

[v0.12.0-ios.181](https://github.com/HyperionHXH/triomi/releases/tag/v0.12.0-ios.181)已公开并设为Latest。下载Assets中的`Triomi-iOS-Unsigned.ipa`，不是Source code ZIP；0.12.0+181、最低iOS15、未签名，需要合法签名安装。IPA13,818,695字节，SHA-256 `358905e4d3b81bba3d7335ce3a367d4c266c421e3e55a2431bb70af7924beddc`，另附SHA256SUMS.txt；服务器摘要及无登录完整回读均匹配。覆盖升级沿用原Bundle ID和签名身份以保留数据/Keychain访问，178/179/180原Release保留。

升级顺序：先更新181客户端，再在原兼容仓库刷新并更新哔咔1.0.3（account.v3），然后只在应用内登录；179/180缺少v3会提示升级。原目录地址`https://raw.githubusercontent.com/HyperionHXH/Mihon-Extensions/main/repo/triomi/index.json`及JM1.0.1/WN1.0.1/EH1.1.1保持，规则更新可能撤销旧会话。无需提供GitHub账号Secrets。

本版对齐参考登录协议并补充固定安全400分类；两种头部对合成无效账号均被上游拒绝，因此真实账号400根因及恢复状态仍未证实。若仍失败，仅反馈界面固定错误分类，不提供账号、密码或原始响应。fc47a2a的iOS41949380542第2次尝试通过374项集成、76张截图全部核验/实际读取及三录像完整解码；Copy搜索封面本轮显示、长条fling未跳底。真实账号、四源实际图片阅读、低内存真机/120Hz未验，喵趣403原失败保留。后文180/179章节为历史，以本节为当前下载依据。

## 当前正式下载：180

已发布为Latest：[v0.12.0-ios.180](https://github.com/HyperionHXH/triomi/releases/tag/v0.12.0-ios.180)。下载Assets中的`Triomi-iOS-Unsigned.ipa`，不是Source code ZIP；0.12.0+180、最低iOS15、未签名，普通iPhone需要合法签名安装。IPA13,819,502字节，SHA-256 `7d2e49d2bbeadc283c4a46628c99abbee3d5ca5be2b7d4988111ff1990310ea9`，另附SHA256SUMS.txt；服务器与无登录公开回读均匹配。覆盖升级沿用原Bundle ID和签名身份以保留数据/Keychain访问。178/179原Release保留。

升级顺序：先更新180客户端，再在原兼容仓库刷新并更新哔咔1.0.2（account.v2），然后只在应用内登录；179会提示缺少v2。原目录地址和现有JM1.0.1/WN1.0.1/EH1.1.1保持，规则更新可能撤销旧会话，旧一页离线文件不自动替换。原生网关是应用内受限协议层，普通解析可通过JSON更新，HTTP/签名/图片变换变更仍需新应用。

d063668/iOS41837502600成功：364综合集成、76截图核验且全部实际读取，三录像完整解码；长条延迟/错误/快速fling截图通过，真实账号、低内存真机及120Hz未验。Copy搜索封面仍为占位，详情/正文正常；喵趣原403验证墙失败保留。没有账号Secrets。后文180准备/179描述为历史记录，当前以本节为准。

## 180 更新准备：应用与哔咔规则需要一起升级

哔咔 1.0.2 需要 `picacomic.account.v2`，对应 0.12.0+180 的 HTTP 请求修复；先安装新的客户端，再在原兼容仓库刷新并更新哔咔规则。179 缺少 v2 会禁用安装并提示升级，不要仅手动替换 JSON。规则升级可能撤销旧会话，应只在应用内重新登录，不向仓库或 GitHub Secrets 提供账号。180 发布链接与验收结果待实际构建完成后补充；当前正式下载仍见下一节 179。

长条加载和图片失败状态保留页面空间，避免小占位引起跳底和大量并发解码；目录数字改为唯一来源数并单列仓库条目，同 ID 只安装一次。四个开发夹具不会出现在正式目录或通过目录安装。xkcd 是正式英文单图漫画，仅支持编号/URL 搜索，标题搜索会明确提示不支持。

## 当前正式下载：179

已公开发布并设为Latest：[v0.12.0-ios.179](https://github.com/HyperionHXH/triomi/releases/tag/v0.12.0-ios.179)。下载Assets中的`Triomi-iOS-Unsigned.ipa`，不要下载Source code ZIP；最低iOS15，未签名，需要合法签名安装。该资产与已验收41761181957原产物逐字节一致，SHA-256 `0372ad5ccfeb057dd642e0931af44c026173b46dd1578917180fb341e23bd2e7`，另附校验文件。178原版本保留；下文“不发布新Release”描述的是此前尚未获得发布授权的历史阶段，当前以本节为准。

## 2026-11-04 阅读修复与当前候选

**179已完成编译验收：** 源码`2a25ab0`的[iOS41761181957](https://github.com/HyperionHXH/triomi/actions/runs/41761181957)成功，Actions下载`triomi-ios-unsigned`内的`Triomi-iOS-Unsigned.ipa`，版本0.12.0+179/iOS15+，SHA-256 `0372ad5ccfeb057dd642e0931af44c026173b46dd1578917180fb341e23bd2e7`。未签名，仍需合法签名安装；没有替换旧Release。354项实际iOS集成、原56/Copy11/四源6状态巡检通过，73张图全部核验并实际读取。哔咔键盘弹窗已修，咚漫本轮读取通过；仅喵趣原403限制保留，未新增豁免。真实四源图片/本人账号未验，合成几何图不替代它们。下段6488305失败是修复前历史。

原兼容仓库已发布WNACG1.0.1和EH1.1.1；应用内刷新目录、更新已安装规则，再重新打开在线章节即可取得修复。WN完整解析带`[0001]`标题的图片列表，EH允许H@H节点的合法HTTPS端口，不关闭TLS校验。旧的一页离线下载不会自动删除或替换，请自行选择重新下载。正式178原宿主对这两条通用规则12项回归通过；JM/哔咔仍需要带原生网关的应用，不因目录可安装就变成旧版可用。

当前179候选`6488305`的iOS41754509531四源合成巡检与匿名元数据均通过，JM还原后的几何图已实际读取；真实站点图片和本人账号仍未验。综合集成351通过/1失败：哔咔设置输入后的键盘负遮挡尺寸触发弹窗断言；本地已复现并修复，保存/取消与正负键盘尺寸回归4项通过，待新iOS复验。旧17源额外出现咚漫CDN20秒连接超时，保留失败、不新增豁免；本机对同址普通HTTPS HEAD200不替代云端成功。此候选未交付IPA或新Release。

## R179：应用内的受限来源网关与JSON分工

原生网关不是远程代理服务器，也不是额外插件App，而是编译进Triomi的Dart/平台适配层：JM的API解密/匿名节流/图片切片还原、哔咔的受限API签名/登录/Keychain。JSON继续负责列表、搜索、章节与图片地址解析。用户授权本轮升至0.12.0+179并云端编译，正式178不会因此自动改变。

JM/哔咔规则1.0.1通过`requiresHost`声明`jmcomic.api.v1`、`jmcomic.image.v1`和`picacomic.account.v1`。179在目录中说明本机是否支持，未知网关禁用安装；安装器、手动导入和来源加载也检查。旧版客户端不理解该字段，无法追溯修复，仍需先更新一次应用。JSON声明只是兼容约束，不会使其他来源获得账号或原生权限；真实网关仍按sourceId、官方HTTPS域、方法/路径只读白名单隔离。后续仅解析变化可更新JSON，原生契约变化仍可能需要新应用。

本轮不使用GitHub账号Secrets；哔咔真实登录/本人账号阅读不作为已验收能力，测试只用隔离合成账号。不得把密码/token交给JSON、日志、截图或分发仓库。既有数据不删除，来源仍须用户明确安装；哔咔规则指纹/版本变化可能撤销旧登录态，应在应用内重新登录。

## 当前交付边界

源码已补齐 iOS 15.0+ 工程、原生桥与未签名 IPA 流水线。本轮按用户授权在 `feat/ios` 开发、验证、提交并推送。Windows 本机不能执行 Xcode 或 iPhone 场景；云端构建结果和下载入口以 [CURRENT_STATUS.md](CURRENT_STATUS.md) 中记录的具体运行及 GitHub Actions 日志为准。不把静态检查或 Windows 测试称为「iOS 所有模块 100% 正常」。

沿用 `pubspec.yaml` 的版本和现有应用图标；当前各端图标仍为仓库原有 Flutter 图案，没有另造 Triomi 美术资源。Bundle ID 为 `io.github.hyperionhxh.triomi`。

## 依赖审计与实现

| 组件 | iOS 路径与兼容性 |
| --- | --- |
| Flutter / Dart | 从原 Android、Windows 工作流读取相同的精确 Flutter 版本，目前 3.47.5；校验 Dart 满足 `^3.13.4`，不自动升级依赖 |
| JS 来源规则 | 新增 `IosJsRuntime`，规则在非持久 WKWebView 的独立内容世界中经系统 JavaScriptCore 执行；不在应用进程申请 JIT、动态代码或私有 entitlement |
| `flutter_js` | 保留 Android/Windows worker 用途；iOS 生产规则由独立 WebKit 适配器执行，不直接进入插件的同步 FFI 执行路径 |
| 视频 | iOS 使用系统 AVPlayer/AVPlayerLayer，内嵌、后台音频与原生 PiP 共用一个播放器；不加载 iOS libmpv。网页地址通过 WKWebView 解析，Cookie 按域名/路径/Secure 作用域取回，取消释放所属解析器 |
| SQLite / Hive | 实际使用 drift / drift_flutter、SQLite native assets 和 Hive CE；项目未使用 sqflite 或 isar。持久业务数据库、规则源码、正文及偏好沿用应用 Documents |
| 文件路径 | path_provider Foundation 支持 iOS；持久媒体、本地漫画、数据库与设置写入 Documents/Application Support，目录设置 `isExcludedFromBackup=true` 排除 iCloud 备份；仅可重建的导入副本使用 Library/Caches |
| 账号凭据 | flutter_secure_storage 使用 iOS Keychain；LK/LNS、Bangumi/AniList 沿用现有 Dart 服务，不把登录态写入 IPA |
| 网络 / WebDAV | Dio、HTML/XPath、crypto、archive 等复用 Dart 实现；ATS 允许 HTTP，局域网 WebDAV 有网络用途说明。证书验证保持开启 |
| Windows 专属库 | webview_windows、Windows 解码库仅在所属平台生效；iOS 使用原生 WebKit 和 AVFoundation |
| Mihon 扩展 | Android APK/DEX 与 Windows JVM/Suwayomi 不是 iOS 可执行格式。iOS 的“JS / API 漫画来源目录”在 Triomi 内校验、保存并运行兼容规则；不需要另外安装扩展 App、配置 JIT 或授予侧载权限。现有 APK 仓库不会自动转换为 JS 规则；旧 APK 只作为备份字节留存，绝不执行 |

JS 的 HTTP 和 HTML 选择器继续通过 Dart 宿主桥执行，保留来源权限和取消归属。调用 ID、会话 ID 和 Dart Zone 防止旧响应污染新调用；取消、超时、WebContent 终止、超限消息会撤销会话，下次请求重新加载。WebKit 公共 API 不提供立即杀死 PID 或固定内存预算，不能冒称具有 Android/Windows worker 的相同强杀保证。


### iOS 添加漫画来源：输入一个仓库网址

从 **0.12.0+176** 开始支持持久保存兼容仓库，不必逐个粘贴 JSON。先安装此版本或更新的 iOS 包，再按以下步骤操作；175及更早的版本没有“管理兼容仓库”功能。

建议安装 **0.12.0+178**：修复公共图片请求头在阅读/下载/保存中的丢失、iOS JS宿主错误跨Zone丢失，以及屏蔽编辑框负键盘边距崩溃。保留177已修复的仓库弹层/订阅ID问题，旧用户数据不迁移重建。

Copy1.1.0采用实际Android1.4.85 App API协议，匿名完整分组章节/正文可读；178原生提供独立来源设置、可选安全存储账号和文字吐槽。最终源码0c27925的[实际iOS41600804216](https://github.com/HyperionHXH/triomi/actions/runs/41600804216)已通过综合222项、56状态巡检和Copy11状态；旧17源16通过，喵趣云端403外部限制保留，按用户授权与发布分开，不声称全站全网络可用。

已发布：[v0.12.0-ios.178](https://github.com/HyperionHXH/triomi/releases/tag/v0.12.0-ios.178)。Assets下载`Triomi-iOS-Unsigned.ipa`而非Source code ZIP；最低iOS15，未签名，普通iPhone仍需合法签名安装。67张截图已全部联系表读取/哈希一致，录屏完整解码2016/470帧；原始IPA与公开匿名下载SHA-256均为`bfc790667166b6716ecb0d24a0f021f91483cd64451b74a156d2284cd35f6fc3`。原176/177及其他平台资产不变；并行哔咔工作不在此包内。

1. 打开「漫画 → 浏览 → JS / API 漫画来源目录」，或漫画右上角齿轮进入同名入口；在来源管理点「添加漫画来源 → JS / API 漫画来源目录」。
2. 点目录右上角「管理兼容仓库」（或「管理仓库 · 添加 JS / API 来源」）。可以点「添加官方兼容仓库」，也可以粘贴下面一个网址后点「添加仓库」：

   ```text
   https://raw.githubusercontent.com/HyperionHXH/Mihon-Extensions/main/repo/triomi/index.json
   ```

   同一仓库的 `repo/repo.json` 和现代 `repo/index.json` 也声明了 `triomi.indexUrl`，新版 Triomi 会读取它后打开兼容目录；旧版 APK 索引、GitHub 网页、任意 APK 地址不能自动转换。建议使用上面更小的直接兼容索引。
3. 关闭仓库管理，等待目录显示仓库名称和兼容来源。点所需来源的「安装」；新规则默认启用，更新保留原启用状态。已安装同版本显示「已安装」，有新版显示「更新」。同 ID 存在于多个仓库时，必须确认具体仓库，不静默选择覆盖。
4. 关闭目录，返回「漫画 → 浏览」，点已启用的来源进入热门/更新列表或搜索，点作品→章节开始阅读；加入书库后从「书库」继续阅读。xkcd只支持编号或官方作品URL搜索，不提供标题搜索。
5. 仓库地址和启用状态会保存，重启无需重填。仓库「停用/移除」只停止从它加载目录，不卸载规则、不删除书库/历史/下载；要停用已安装来源，需在来源列表关闭该来源的「启用」。

远程索引及规则仅允许 HTTPS，逐跳检查重定向并限制为2MiB；远程条目必须提供SHA-256，安装前还校验规则id、类型、版本、能力。浏览目录不执行规则，明确点击安装才初始化代码。随包离线目录保留，单个远程仓库失败不隐藏已安装来源或其他目录。哈希证明下载内容与索引一致，不等于任意第三方仓库可信；只添加自己信任的仓库。

### 兼容规则不等于 APK 整库转换

`HyperionHXH/Mihon-Extensions` 中的 `triomi/rules/` 是逐站移植的 JS/API 实现，`repo/triomi/` 是带哈希的生成分发物。原17条规则保持，新增Copy后共18条；各站匿名网络/图片读取证据与限制分开记录，不把schema、离线夹具或接口可达当作全部实站功能通过。

- MangaDex 保留中文目录和低流量设置；xkcd是英文科学条漫和编号搜索。
- Komiic1.0.1按官方游客/已保存会话与图片额度读取，使用官方komiic.cc镜像，保留旧.com作品/章节身份；最终实际iOS多页读取通过。不含APK邮箱密码登录/自动续期，不绕过额度。
- 漫画柜1.0.1只读取公开章节，显式支持四个官方HTTPS镜像及已有规则baseUrl选路，不自动跨域重试；最终实际iOS首/中/末图通过，本机网络限制不外推云端，不执行网页脚本或解锁隐藏章节。
- WEBTOON繁中1.0.1完整章节改为官方mobile episodes API；最终实际iOS623章/公开正文阅读通过。保留公开HTML发现/搜索/阅读页，账号/付费/年龄/App限制不绕过；本机直连停止页是网络/出口差异，不是全站停机，也不自动替用户配代理。
- R178第二轮旧17源真实iOS读取16通过；喵趣云端403验证页仍是外部阻塞，本机可达不外推云端。用户授权已验收Copy/宿主与此单项限制分开发布；17源原始失败报告保留，不声称喵趣通过、不改变TLS或绕过验证。
- Copy1.1.0已替换原公开1.0.0网页规则，使用实际1.4.85默认App API和协议头，保留原source/漫画/章节身份。178原生提供线路/平台/分辨率/筛选、只读源站收藏、可选账号和文字吐槽；账号按规则指纹+API主机隔离保存在系统安全存储，规则执行内容变化后需明确重新登录。实际游客阅读通过不代表本人账号/付费权限已验收。
- 新增：崩坏3官方漫画、泰拉/塔卫二记事社、快看、MH1234、瓜子、喵趣、爱奇艺叭嗒、咚漫简中、Webmota包子+、GoDa、再漫画及杂志迷。已安装176的用户在原目录刷新即可安装；不另装扩展App。杂志迷是整刊来源，不是纯漫画目录。
- 喵趣明确为“仅浏览，站点搜索不可用”：站内搜索404，所以不导出搜索函数、不参加聚合搜索；从漫画浏览选该来源阅读。杂志迷按刊名（如25ans）搜索，带日期的完整期刊名可能无结果。其他来源的免费/登录/付费/App专属限制保留；签名图片过期需重新打开或加载章节。11个新增来源已完成Windows生产JS/Dart HTTPS首图解码，Webmota独立Python读取成功但Windows Dart TLS握手失败，不能保证所有网络可达。
- 21个原仓库SAFE中文包逐项结果见插件仓库`triomi/chinese-port-audit.json`，12条可安装，9条有连接/证书/验证、账号或宿主图片变换限制而不发布。另查DM5和漫画人，图片必须携带章节专属Referer，当前客户端图片/离线缓存接口不能保存传递，故没有发布只有目录能用的规则。不制作成人内容检索/阅读插件。

整个APK库不能仅改文件后缀或统一包装成JSON：公共HTML/API、加解码、原生库、图片变换、账号、付费/验证流程各不相同。仓库的 `repo/triomi/compatibility.json` 只把显式移植的包标为 `ported`，其余为 `manual_port_required`；`ported`也不承诺各项账号功能对等。相同站点框架可以共享移植方法，但站点仍需独立验证与维护。应用沙盒只保存规则和下载，不是Android虚拟机，不会获得执行APK的能力。

手动导入仍接受Triomi JS/API规则JSON或JSON直接地址；仓库网址应填写在「管理兼容仓库」，不是「手动导入规则」文本框。后续在同一仓库增加兼容规则，用户刷新目录即可看到，不必重新安装Triomi；需要新宿主能力的规则除外。


### 四源已发布同一仓库，不发布新IPA（2026-11-03）

按最新授权，插件仓库main提交`ba20792`已公开22条：原18条和以下四条；公开索引及22个规则文件的版本/身份/SHA-256实取一致。沿用上方网址刷新、明确安装，不自动更改书库/下载。四条保留NSFW分级，排除NSFW筛选时不可见。

| 来源 | 宿主适配 | 边界 |
|---|---|---|
| 绅士漫画WNACG1.0.0 | 正式178通用JS，官方.buzz镜像 | 既有iOS元数据20/24和合成阅读测试，不外推真实图片 |
| E-Hentai公开图库1.1.0 | 正式178通用JS自己解析HTTPS图片；选定图库每10页一章 | 版本图库独立，过期需刷新；无ExHentai/登录/额度或验证绕过；变更规则未做实际iOS/实站图片验收 |
| JMComic1.0.0（需原生网关宿主） | 需要`67ce2cd`的原生API解密和图片还原，**不支持正式178的0c27925** | JSON安装不会补齐原生能力；当前生产factory合成图片还原像素验证通过，真实JM图片未验收 |
| 哔咔1.0.0（需原生网关宿主） | 需要`67ce2cd`的原生安全账号/签名网关，**不支持正式178的0c27925** | 只在支持的客户端登录；不使用GitHub账号Secrets，不在规则中放协议签名常量/密码/token；真实账号未验收 |

已有`67ce2cd`候选和正式178同为0.12.0+178，**不能只看版本号**。`hostRequirements`为说明字段，旧客户端不强制，故条目名称也警告；本次没有构建或发布新IPA。四源生产HTTPS下载/哈希安装/数据库/当前factory/合成阅读全部通过；旧178完整原始宿主通用测试8项通过。插件Python39项、安全扫描及目录CI41657109247/安全CI41657109014均成功。上述Windows QuickJS不替代实际iOS实站验收。详细限制见插件仓库`triomi/reader-port-compatibility.json`，证据在`release_ios/reader-ports/catalog-only-20261103/`。

## 系统集成

- CocoaPods 为项目级依赖管理方式；Podfile 最低 iOS 15.0，禁用 Bitcode，Runner 与测试使用同一部署边界。
  iOS 14.0 与当前固定 Flutter 3.47.5 不兼容：SDK `packages/flutter_tools/bin/podhelper.rb` 中 Flutter Pod 的 `s.ios.deployment_target` 为 `15.0`。单独降低 Podfile 会造成不一致，因此保留 15.0，不借本次任务降级 Android/Windows 共用的 SDK。
- `UIFileSharingEnabled`、`LSSupportsOpeningDocumentsInPlace` 开启。安装后通过「文件 → 浏览 → 我的 iPhone → Triomi」访问 Documents。不要手动删除/改写数据库和正在下载的文件；卸载应用会删除其沙盒，升级前可导出备份。
- 补齐照片添加/读取、局域网用途说明；保存漫画图片调用系统照片授权与 Photos API。文件、图片、字体和漫画导入使用系统文档选择器，读取受安全作用域保护的 URL，再复制到应用私有目录；导出用书签保留所选文件夹授权。
- `NSAllowsArbitraryLoads=true` 支持 HTTP 来源和 WebDAV；HTTP 内容及凭据没有 TLS 保护，敏感账号节点应选 HTTPS。
- `UIBackgroundModes` 包含 `audio`、`fetch`；AVPlayer 持有独立音频会话租约，使用 `.playback/.moviePlayback`。播放设置开启后台音频后，切后台时脱离视频层而保留同一个播放器的音频；回前台重新挂接。未开启时挂起并保留用户播放/暂停意图，退出播放器释放会话。锁屏、系统中断及实际蓝牙设备仍需真机验证。
  Apple 的 [allowBluetooth](https://developer.apple.com/documentation/avfaudio/avaudiosession/categoryoptions-swift.struct/allowbluetooth) 与 [allowAirPlay](https://developer.apple.com/documentation/avfaudio/avaudiosession/categoryoptions-swift.struct/allowairplay) 显式选项针对录音类别，不能照搬到 `.playback`；系统为播放类别提供相应输出路由。
- 播放菜单中的「画中画」通过 `AVPictureInPictureController` 共用原有 AVPlayerLayer，不另开媒体流；PiP 不含 Flutter 自绘弹幕。AVPlayer 回报真实已缓冲进度并请求向片尾预载，内存由系统管理，不承诺 Android/Windows 的严格128MiB字节预算。iOS17+可使用公开MIME覆盖选项，15/16仍依赖系统格式识别。
- 活跃下载拥有独立常亮租约；完成、暂停、后台或销毁释放，不能关闭阅读器/播放器持有的常亮。系统挂起仍会停止Dart下载；回前台/冷启动恢复生命周期中断与排队任务，不恢复手动暂停、删除、完成或停用来源任务，`fetch`不承诺无限后台执行。
- 缓存页支持系统WebKit HTTP响应缓存手动清理，保留Cookie/DOM和离线内容；公共API无法测量准确字节和最早写入时间，因此显示未知，不套用Android/Windows容量/年龄自动策略。显式应用代理优先，否则Dart来源网络通过CFNetwork读取目标URL的系统代理/PAC。
- 开启 `CADisableMinimumFrameDurationOnPhone`；是否达到 120Hz 仍由设备、系统节能策略及帧耗时决定。
- 严格文件校验只接受 iOS 的精确 `/var/...` → `/private/var/...` 系统别名，不允许任意符号链接重定向。

弹幕沿用主线B站、Animeko、Gamer三个独立只读池，支持匹配纠正、各源偏移、即时显示与安全屏蔽设置；旧弹弹play凭据入口/发送客户端和来源danmakuUrl消费已移除，既有安全存储不主动删除。详见 [DANMAKU.md](DANMAKU.md)。模拟器巡检使用loopback夹具客户端及真实生产会话/渲染，不等于线上服务或所有作品可达。

主线174新增公共网络加速与`ech_http`原生资产：公开资料/规则镜像及官方评论ECH沿用主线策略，不改道账号、私有请求或原始视频；显式代理优先。iOS和Android播放器音量使用设备媒体音量读回，iOS通过公开`MPVolumeView`/`AVAudioSession.outputVolume`实现，不恢复桌面应用增益；Windows仍保留独立应用增益。模拟器无实际输出路由时如实报告不可调节，不能据此宣称硬件音量键已验收。

## GitHub Actions 构建与 USB 真机验收

Windows 只需 Git、Python 3.12+、Apple Mobile Device Service；下载产物可使用已登录的 GitHub CLI 或 Actions 网页。在数据盘创建 Python 虚拟环境并安装 `pymobiledevice3==11.50.3`。Flutter、Xcode 和 CocoaPods 由 GitHub 的 macOS runner 提供，不需要本地虚拟机。手机通过 USB 连接，解锁并信任电脑，再用 `python -m pymobiledevice3 usbmux list` 确认设备。

1. 从 `feat/ios` 开发。在 [build-ios-local.yml](../.github/workflows/build-ios-local.yml) 找到候选提交的构建，或手动运行并保留 `publish=false`。下载成功运行的 `triomi-ios-usb-acceptance` 到独立目录。`triomi-ios-local-build` 是另一个产物，用于核验正式未签名 IPA，不能用于 USB 验收脚本。
2. 在与候选运行相同的提交上，用虚拟环境的 Python 运行 `python tools/run_ios_usb_acceptance.py <解压目录> --source <完整提交SHA> --output <新的空目录> --udid <验收机UDID>`。现有脚本在原 iOS 15.8.3 验收机上验证过；标准未修改 iPhone 需要兼容的开发签名和设备配置，不能直接安装云端的 ad-hoc 验收 IPA。
3. 检查 `acceptance-result.json` 为 `passed: true`、设备报告无失败或诊断，并查看实际截图。脚本默认只清理独立验收 App `io.github.hyperionhxh.triomi.acceptance`，不安装或删除正式 Triomi。夹具结果不代表第三方站点和真实账号通过；[模拟器工作流](../.github/workflows/build-ios.yml) 用于原生桥与视觉巡检，不代替真机验收。
4. 获准发布且同一提交通过真机验收后，在 `feat/ios` 手动运行 `build-ios-local.yml`，勾选 `publish`，将完整提交 SHA 填入 `accepted_sha`。正式 IPA 独立重新构建，不发布验收 IPA，不改变其他平台的 Latest。下载发布的 IPA、更新清单、校验和及元数据，核对版本、应用身份、提交和 SHA-256。

## GitHub Actions 模拟器巡检与 IPA

工作流：[build-ios.yml](../.github/workflows/build-ios.yml)。无需 Apple 证书、Team ID、描述文件或签名 Secret。

1. `feat/ios` 上需要云端模拟器验证时，手动运行 `build-ios.yml` 并选择该分支。此工作流保留 `master`、`main`、PR 和 `v*` Tag 触发；`feat/ios` 的日常候选构建使用上一节的 `build-ios-local.yml`。
2. Runner 使用 `macos-latest`，从现有 build/release 工作流解析 Flutter 精确版本，运行 `flutter pub get`、缓存 CocoaPods、`pod install`。
3. 执行 `flutter build ios --release --no-codesign`。`tools/package_ios.py` 检查 device arm64 Mach-O、版本、嵌入框架和未签名边界，将 `Runner.app` 复制进临时 `Payload/`，通过 `zip -r -y` 保留执行权限和框架链接。
4. 运行 iPhone 模拟器 XCTest，以及 JS、持久化、原生网络与真实视频 integration_test。`tools/run_ios_video_smoke.py` 启动仅监听 loopback 的夹具服务，让生产 PlayerPage 实际解码 30 秒视频并验证播放/暂停/跳转及三源弹幕会话开关；测试视频不进入 IPA。Dart测试经官方`FLTIntegrationTestRunner`的XCTest通道返回结果，不依赖VM Service自动发现；模拟器ad-hoc签名仅为真实Keychain访问，真机IPA仍未签名。模拟器通过不替代真机PiP、锁屏音频、音量键、照片权限及第三方账号验收。
5. 全部成功后，在该次运行底部 **Artifacts → triomi-ios-unsigned** 下载外层 ZIP，解压取得 `Triomi-iOS-Unsigned.ipa`。不要把 GitHub 下载的外层 artifact ZIP 当成 IPA。
6. 新 `v*` Tag 的成功构建会把同名 IPA 附加到该 Tag 的 Release；不会替换既有同名但不同摘要的资产。手动运行和普通分支不会发布 Release。打包日志包含 IPA SHA-256，可在 Windows 用 `Get-FileHash .\Triomi-iOS-Unsigned.ipa -Algorithm SHA256` 对照。

### 云端全页面视觉巡检

`tools/run_ios_visual_tour.py --device <明确的模拟器UDID>` 运行生产 TriomiApp 的路由巡检。宿主只监听127.0.0.1，收到已完成渲染的页面握手后调用同一UDID的 `simctl screenshot`；原生AVPlayer画面不会被Flutter截图漏掉。每张截图记录页面、顺序、尺寸与SHA-256，拒绝缺失、重名及相同帧。录屏由 `simctl recordVideo --codec=h264` 创建，结束发送SIGINT并等待封装，再用ffprobe解码核验。失败时保留截图、日志、manifest与录屏以定位，不把中间材料称为通过。

视觉产物为 `triomi-ios-visual-tour`，包含 `screenshots/*.png`、`ios_ui_tour.mp4`、`manifest.json` 和日志；测试夹具不写进release IPA。当前清单56个独立状态：保留53状态，新增录入兼容仓库、远程规则目录、下载并在真实iOS WebKit初始化后的启用来源。目录URL为逻辑HTTPS并由测试传输严格映射到loopback，不放宽生产HTTPS校验；账号保持未登录，不输入真实秘密。

R178另设两组真实网络门槛，使用独立一次性模拟器：`tools/run_ios_copy_acceptance.py --audit-sources --device <UDID>`逐项执行此前17条规则的真实iOS运行时、生产HTTP、完整阅读及首/中/末图解码；`--device <UDID>`执行Copy完整分组/旧新章节页序和生产UI11状态，原生截图/录屏保存在`build/ios/copy-live/`，逐源诊断在`build/ios/manga-sources-live/`。loopback只承载截图握手，不提供漫画内容；HTTP/图片来自实站，失败不得改成skip或夹具成功。两组与既有原生/56状态门槛全部通过才交付IPA，`triomi-ios-live-sources`保留失败现场。

历史基线运行：[39547378733](https://github.com/HyperionHXH/triomi/actions/runs/39547378733)，源码 `9d4a5ff`，35张PNG逐张检查、191.021667秒录屏完整解码1041帧；它不是本轮173同步的验收证据。本轮按精确提交和run下载到独立的 `release_ios/<RUN_ID>/`，不得用旧图片代替53状态巡检。最终运行、产物摘要与逐张验收结果见 [CURRENT_STATUS.md](CURRENT_STATUS.md) 当前请求段。

## AltStore / SideStore / TrollStore 安装

未签名 IPA 不能直接点开安装；安装工具必须完成自己的签名或受支持的安装处理。请使用官方工具，不需要为 Triomi 启用 JIT。

| 工具 | 操作与限制 |
| --- | --- |
| AltStore Classic | 按[官方安装说明](https://faq.altstore.io/altstore-classic)在 Windows 安装 AltServer 和 AltStore；在 iPhone 的 AltStore「My Apps」点 `+`，选择解压得到的 IPA，以自己的 Apple 账号签名安装。免费账号一般 7 天到期并受活跃 App 数限制，需按[官方刷新说明](https://faq.altstore.io/altstore-classic/your-altstore)定期刷新；按系统提示信任开发者、启用开发者模式 |
| SideStore | 先完成[官方安装及配对/VPN 前提](https://docs.sidestore.io/docs/installation/prerequisites)；官方当前要求 iOS 15+。开启所需本机 VPN，在 SideStore 导入 IPA 并使用自己的 Apple 账号签名；安装、更新与刷新均遵循该版本 SideStore 的网络/配对要求及免费签名期限 |
| TrollStore | 仅适用于[官方列出的系统版本](https://github.com/opa334/TrollStore)：14.0 beta 2–16.6.1、16.7 RC (20H18)、17.0；Triomi 本身另要求 iOS 15+。设备已正确安装 TrollStore 时，通过系统分享或 TrollStore 的安装入口选择 IPA。不要据此认为 iOS 17.0.1+ 或任意新系统均支持；实际安装兼容性尚未由本轮真机验证 |

覆盖升级请沿用同一安装工具、Apple 团队和稳定 Bundle ID；改换签名身份可能无法覆盖或失去原 Keychain 访问。先在「我的 → 备份与恢复」导出备份到沙盒外；恢复不会迁移账号秘密，需要重新登录。不要通过卸载来解决更新问题后才考虑备份。

## 历史基线验证（不替代本轮173同步）

- `flutter analyze --no-pub`：零问题。
- `flutter test --no-pub`：1279 项通过，3 项跳过；包括 iOS 冷队列重建/回前台与手动暂停竞态、Android/iOS 弹幕切集迟到响应及开关、iOS APK 入口降级，以及本轮规则导入面板退出动画控制器生命周期回归。
- Python 工具测试：109 项通过；夹具媒体检查通过。
- UI 文档扫描：0 error / 0 warning；交付文档扫描：0 error / 35 个历史模板 warning。
- Swift 语法树、plist、工作流 YAML 可解析；这不等于 Xcode 编译或 Apple API 类型检查通过。
- Windows 原生烟测：实际构建并启动 `triomi.exe`；Documents 内 SQLite/本地漫画/规则/Hive 重开、封面读取、凭据存储及备份互斥通过，iOS 网页解析用例按平台跳过。该证据不外推为 iOS 通过。
- Windows 生产 PlayerPage 实际编译启动，以 loopback HTTP 解码现有 30 秒 MP4，位置推进/暂停保持、跳转、来源弹幕开关及恢复播放通过；这不是 iOS 原生 PiP 或真机目视证据。
- Android 普通调试 APK 编译通过（未安装到设备）；本机初始解码库/SQLite 下载超时通过既有且摘要匹配的缓存解决。插件有现存 KGP 迁移 warning，未改动版本或关闭校验。
- iOS 云端运行39547378733全部通过：Release真机无签名构建与IPA校验、原生XCTest10项、真实JS/存储/视频集成5项、生产UI巡检35张截图及录屏上传。本地IPA SHA-256为 `cacfaaf55fc133aec2b0c6e28e7143e20e10621ad0dfabcd4dc01ab693a8c47b`，与云端打包日志一致。
- 实体iPhone侧载、真实LK/LNS登录、追踪/WebDAV远端实写、锁屏音频、真机PiP、120Hz和照片授权尚未验证；模拟器与夹具通过不等于这些场景已通过。首次VM Service等待根因未证实，保留有界诊断，不宣称确定性根治。
