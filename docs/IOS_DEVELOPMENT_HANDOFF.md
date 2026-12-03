# Triomi iOS 开发交接：GitHub Actions + USB iPhone

## 从哪接手

- [应用仓库](https://github.com/HyperionHXH/triomi)：`master` 是多端主线，`feat/ios` 是 iOS 交付线；从 `feat/ios` 新建工作分支，不覆盖现有工作树的未提交改动。
- 最近一次同步到主线 `44dab34`；[iOS 0.18.11 / 216](https://github.com/HyperionHXH/triomi/releases/tag/v0.18.11-ios.216) 从 `47ad9e95fd` 发布。287 项定向回归和 456 项 USB 真机用例通过，公开 IPA、更新清单、校验和及元数据已回下载核验。更早的本地 Mac 验收是历史记录，不是新流程的前置条件。
- 保留生产 Bundle ID `io.github.hyperionhxh.triomi`、iOS 15 最低版本、原生 WebKit/AVPlayer、画中画、Keychain、IPA 核验和安装交接。Android APK/Mihon 宿主和 Windows 安装器不是 iOS 功能，不能为了解冲突覆盖 iOS 实现。
- 正常升级跟随主线版本和构建号；仅做同版修订时递增 `ios/Runner/Info.plist` 内的 `TriomiIosRevision`，使用独立 `-rN` 标签，不替换历史发布资产。

交接验证：[GitHub Actions 47105258252](https://github.com/HyperionHXH/triomi/actions/runs/47105258252) 从 `e9836569795dcd2f2bd89dd9f07abf64f1faf182` 构建；Windows 在无运行中的本地 VM 时下载并安装独立验收 IPA。iOS 15.8.3 真机 **456 项全部通过，零失败、零诊断**，回收 18 张实屏证据，独立应用自动卸载。32 项 USB 工具测试、11 项打包测试通过；候选运行没有发布新版本，正式 App 的身份和数据未改动。

## 新 Windows 机器准备

只需要 Git、Python 3.12 或更新版本、Apple USB 驱动（Apple Mobile Device Service），以及可选的 GitHub CLI（`gh auth login` 后下载 Actions Artifacts）。**不需要 VMware、macOS、Xcode、Flutter 或 CocoaPods 在 Windows 上安装。** Flutter 与 Xcode 由 GitHub macOS runner 提供。Windows 将源码、Python 环境、缓存和输出放在有空间的数据盘；下面以 F 盘为例，换盘时替换路径即可。

```powershell
$root = 'F:\Triomi-iOS'
New-Item -ItemType Directory -Force "$root\tmp", "$root\cache", "$root\artifacts" | Out-Null
$env:TEMP = $env:TMP = $env:TMPDIR = "$root\tmp"
$env:PIP_CACHE_DIR = "$root\cache\pip"
$env:PYTHONPYCACHEPREFIX = "$root\cache\pyc"
$env:PYTHONUTF8 = '1'
git clone --branch feat/ios https://github.com/HyperionHXH/triomi.git "$root\triomi"
py -3 -m venv "$root\python"
$python = "$root\python\Scripts\python.exe"
& $python -m pip install 'pymobiledevice3==11.50.3'
Set-Location "$root\triomi"
& $python -m pymobiledevice3 usbmux list
```

使用数据线连接验收手机，解锁并接受「信任此电脑」。这台验收机运行 iOS 15.8.3，已有 AppSync，支持当前验收包的安装和 USB DVT。标准未修改 iPhone 不会直接安装 ad-hoc 验收 IPA；若换成标准设备，需要另走合法开发签名和已授权设备流程，不能把普通侧载或云端截图当成本流程已经通过。USB 配对在新机器重新完成；不复制旧电脑的配对文件、SSH 私钥、证书或账号令牌。真机工具首次使用可能会在 Windows 用户目录缓存开发者磁盘镜像；发布脚本的日志、IPA 和报告按上面的数据盘路径保存。

## 构建、真机、发布

1. 同步主线，先检查前次 iOS 对应的主线提交及差异。在 `feat/ios` 上沿用现有的兼容分支边界，修改测试并保留原生行为。
2. 推送候选提交后，在 [iOS Actions](https://github.com/HyperionHXH/triomi/actions/workflows/build-ios-local.yml) 找到该提交对应的运行；也可以手动选择 `feat/ios`，**不要勾选 `publish`**。等待构建和检查完成，下载 **`triomi-ios-usb-acceptance`** 并检查运行的完整 commit SHA。它是验收产物，不是正式安装包，也不会出现在 Releases。`build-ios.yml` 仍可按需跑云端模拟器、原生桥与视觉巡检，不能代替手机。
3. 使用与产物同一提交的源码（包含夹具），解压到独立目录。以下 `$sha` 取自 GitHub Actions 的候选运行，`$run` 是那次构建的 Run ID；也可在 Actions 页面手动下载并解压 Artifact。

```powershell
$run = Read-Host '验收构建的 GitHub Actions Run ID'
$sha = gh run view $run --repo HyperionHXH/triomi --json headSha --jq '.headSha'
if ($LASTEXITCODE -ne 0 -or $sha -ne (git rev-parse HEAD)) { throw '本地源码与云端验收包不是同一提交' }
$artifact = "$root\artifacts\$run\usb"
$evidence = "$root\artifacts\$run\device"
gh run download $run --repo HyperionHXH/triomi --name triomi-ios-usb-acceptance --dir $artifact
if ($LASTEXITCODE -ne 0) { throw '验收产物下载失败' }
& $python tools/run_ios_usb_acceptance.py $artifact --source $sha --output $evidence
if ($LASTEXITCODE -ne 0) { throw '真机验收未通过，不得发布' }
```

脚本只安装独立测试身份 `io.github.hyperionhxh.triomi.acceptance`，校验包体、安装、送入回环媒体夹具、挂载开发者镜像、启动应用，再回收本轮报告和实际屏幕截图。验收结束默认卸载独立应用；调试时可加 `--keep-app`。保持手机解锁，避免中途切换应用。以退出码 0、`acceptance-result.json` 的 `passed: true` 及附带真机报告有结果、无失败或诊断为准。重跑请换一个空输出目录。夹具通过不等于第三方站点、真实账号或完整设备矩阵通过；不要用旧报告放行新提交。

4. 验收通过后，确保 `feat/ios` 仍指向**同一个 SHA**，再手动 Run workflow 勾选 `publish`，把通过验收的 40 位源码 SHA 填入 `accepted_sha`。流水线会拒绝源码不一致的发布。正式包重新从同一提交构建，不会把验收 IPA 发给用户。独立 `v<版本>-ios.<构建>`（或 `-rN`）不会取代其他平台的 Latest。验收失败先修复，任何代码变更都重走候选构建和真机门槛。
5. 发布后从公开 Releases 下载 `Triomi-iOS-Unsigned.ipa`、`triomi-ios.update.json`、`SHA256SUMS.txt` 和 `release-metadata.json`，核对两项载荷摘要、包内版本/构建/修订/Bundle ID，以及元数据中的源码 SHA 与实际流水线。把发布链接、提交、真机测试数量与覆盖边界写入 [当前状态](CURRENT_STATUS.md) 和 [执行清单](ROADMAP.md)。不要上传设备配对文件、用户数据、账号、Cookie 或签名私钥。

正式版仍由用户用原安装工具和原应用身份覆盖安装，不先卸载。开发流程不安装、卸载或清除手机上的正式 Triomi。
