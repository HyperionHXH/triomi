import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_card.dart';
import 'app_update_service.dart';
import 'app_update_task.dart';
import 'app_update_widgets.dart';

/// Network checks and installation always require an explicit user action.
class AppUpdatePage extends StatefulWidget {
  const AppUpdatePage({super.key, this.service, this.initialRelease});
  final AppUpdateService? service;
  final AppUpdateRelease? initialRelease;

  @override
  State<AppUpdatePage> createState() => _AppUpdatePageState();
}

class _AppUpdatePageState extends State<AppUpdatePage> {
  late final AppUpdateTask _task = widget.service == null
      ? AppUpdateTask.instance
      : AppUpdateTask.forService(widget.service!);
  late final AppUpdateService _service = _task.service;
  bool _observingDownload = false;
  bool _offerDownloadedWhenReady = false;
  final _zipPath = TextEditingController();
  final _manifestPath = TextEditingController();
  AppUpdateInfo? _current;
  AppUpdateCandidate? _candidate;
  AppUpdateCandidate? _handoffInFlight;
  List<AppUpdateRelease>? _releases;
  AppUpdateRelease? _selected;
  String _bundledNotes = '';
  String? _message;
  String? _operation;
  String? _operationTarget;
  AppUpdateProgress? _progress;
  AppUpdateCancellation? _token;
  Future<void> Function()? _retry;
  final _progressClock = Stopwatch()..start();
  int _lastProgressAt = 0;
  bool _failed = false;
  bool _prompting = false;
  bool _backPrompting = false;
  bool _cancellable = true;
  bool _handedOff = false;
  bool _handoffWindows = false;
  bool _unsupportedPlatform = false;

  bool get _busy => _operation != null;
  bool get _locked =>
      _busy || _prompting || _backPrompting || _task.handoffInFlight != null;
  bool get _android => _current?.platform == 'android';
  bool get _windows => _current?.platform == 'windows';
  bool get _ios => _current?.platform == 'ios';
  bool get _supported =>
      !_unsupportedPlatform && (_android || _windows || _ios);

  Object get _listStage {
    if (_busy) {
      return _token!;
    }
    if (_message != null) {
      return 'result';
    }
    if (_handedOff) {
      return 'handoff';
    }
    if (_candidate != null) {
      return 'ready';
    }
    return 'overview';
  }

  @override
  void initState() {
    super.initState();
    _task.onLocalProgress = (progress) {
      final now = _progressClock.elapsedMilliseconds;
      if (mounted &&
          _busy &&
          _token?.cancelled != true &&
          (progress.phase != _progress?.phase ||
              now - _lastProgressAt >= 100 ||
              progress.bytes == progress.total)) {
        _lastProgressAt = now;
        setState(() => _progress = progress);
      }
    };
    _task.onInstallerFinished =
        ({required bool installed, required bool released}) {
          if (!mounted) return;
          setState(() {
            if (released) _handedOff = false;
            _message = installed
                ? '系统安装器已返回，请刷新当前版本确认结果。'
                : '系统安装已取消或未完成；已核验的更新包保留，可明确重试或移除。';
          });
        };
    _task.addListener(_syncDownload);
    _syncDownload();
    _loadBundledNotes();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_task.active && _task.error == null && !_task.cancelled) {
        _loadCurrent();
      }
    });
  }

  @override
  void dispose() {
    _task.removeListener(_syncDownload);
    _task.onLocalProgress = null;
    _task.onInstallerFinished = null;
    final token = _token;
    if (token != null && _cancellable && !_observingDownload) {
      token.cancel();
      _service.cancel(token).catchError((Object _) {});
    }
    final candidate = _candidate;
    // Release page ownership even after handoff. Native installer leases keep
    // pending reads alive and reap the file when the installer returns.
    if (candidate != null &&
        (!_task.owns(candidate) ||
            !candidate.canInstall ||
            (_handedOff && _android)) &&
        (!_handedOff || _android) &&
        _task.handoffInFlight?.path != candidate.path &&
        !identical(candidate, _handoffInFlight)) {
      _task.releaseCandidate(candidate);
      _service.abandon(candidate).catchError((Object _) {});
    }
    _zipPath.dispose();
    _manifestPath.dispose();
    // The application owns the service and any live transfer, not this route.
    super.dispose();
  }

  void _syncDownload() {
    if (!mounted) return;
    setState(() {
      _current ??= _task.current;
      final candidate = _task.candidate;
      if (candidate != null) {
        _candidate = candidate;
        _current = candidate.current;
        _handedOff = _task.handedOff;
        _handoffWindows =
            _task.handedOff && candidate.offered.platform == 'windows';
      }
      final release = _task.release;
      if (release != null) {
        _selected ??= release;
        _releases ??= [release];
      }
      if (_task.active) {
        _observingDownload = true;
        _cancellable = true;
        _operation = '正在下载更新';
        _operationTarget = release!.versionLabel;
        _token = _task.token;
        _progress = _task.progress;
        _message = null;
        _failed = false;
        _retry = null;
      } else if (_observingDownload || _task.error != null || _task.cancelled) {
        _candidate = candidate;
        if (_task.error == null && !_task.cancelled && candidate != null) {
          _handedOff = false;
          _handoffWindows = false;
        }
        _observingDownload = false;
        _operation = null;
        _token = null;
        _progress = null;
        _failed = _task.error != null;
        _message =
            _task.error ??
            (_task.cancelled ? '已取消本次操作，未启动安装器。应用和个人数据保持不变。' : null);
        _retry = _failed ? _downloadRelease : null;
      }
    });
    if (!_task.active && _offerDownloadedWhenReady) {
      _offerDownloadedWhenReady = false;
      if (_task.error == null &&
          !_task.cancelled &&
          _task.candidate != null &&
          ModalRoute.of(context)?.isCurrent == true) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && ModalRoute.of(context)?.isCurrent == true) {
            _offerReady(downloaded: true);
          }
        });
      }
    }
  }

  Future<void> _run(
    String operation,
    Future<void> Function(AppUpdateCancellation) action, {
    required String targetLabel,
    Future<void> Function()? retry,
    bool cancellable = true,
  }) async {
    if (!mounted || _busy || _task.handoffInFlight != null) return;
    final token = AppUpdateCancellation();
    setState(() {
      _operation = operation;
      _operationTarget = targetLabel;
      _token = token;
      _cancellable = cancellable;
      _progress = null;
      _message = null;
      _failed = false;
      _retry = null;
    });
    try {
      await action(token);
    } on AppUpdateCancelled {
      if (mounted) {
        setState(() {
          _message = '已取消本次操作，未启动安装器。应用和个人数据保持不变。';
        });
      }
    } on PlatformException catch (error) {
      _reportFailure(
        error.code == 'cancelled'
            ? '系统已取消本次操作，未安装更新。'
            : error.code == 'open_in_unavailable'
            ? 'iOS 未找到可打开 IPA 的其他 App。已保留核验文件；请安装支持 IPA 的工具后重试，或选择“分享 / 存储到文件”再手动导入。'
            : error.message ?? '系统未能完成更新操作，尚未安装。',
        retry,
      );
    } on FormatException catch (error) {
      _reportFailure(error.message, retry);
    } on HttpException catch (error) {
      _reportFailure(error.message, retry);
    } on FileSystemException catch (error) {
      _reportFailure(error.message, retry);
    } catch (_) {
      _reportFailure('更新操作未完成。请检查网络、文件及可用空间；未安装或覆盖现有应用。', retry);
    } finally {
      if (mounted) {
        setState(() {
          _operation = null;
          _token = null;
          _progress = null;
        });
      }
    }
  }

  void _reportFailure(String message, Future<void> Function()? retry) {
    if (!mounted) return;
    setState(() {
      _failed = true;
      _message = message;
      _retry = retry;
    });
  }

  Future<AppUpdateInfo?> _readCurrent(AppUpdateCancellation token) async {
    try {
      final current = await _service.current();
      token.check();
      return current;
    } on UnsupportedError {
      token.check();
      if (mounted) {
        setState(() {
          _unsupportedPlatform = true;
          _current = null;
        });
      }
      return null;
    }
  }

  Future<void> _loadCurrent() async {
    if (_unsupportedPlatform) {
      return;
    }
    await _run(
      '正在读取当前版本',
      (token) async {
        final current = await _readCurrent(token);
        if (current != null) {
          _publishCurrent(current);
          if (_candidate == null && _supported) {
            final pending = await _service.pendingCandidate();
            token.check();
            if (mounted && pending != null) {
              if (current.platform == 'android') {
                _task.markHandedOff(pending);
              } else {
                _task.retain(pending);
              }
              setState(() {
                _candidate = pending;
                _handedOff = current.platform == 'android';
                _handoffWindows = current.platform == 'windows';
              });
            }
          }
        }
      },
      targetLabel: '当前安装版本',
      retry: _loadCurrent,
    );
    final initial = widget.initialRelease;
    final current = _current;
    if (mounted &&
        initial != null &&
        current != null &&
        !_unsupportedPlatform) {
      setState(() {
        _releases = [initial];
        _selected = newestAppUpdateRelease(current, [initial]);
      });
    }
  }

  void _publishCurrent(AppUpdateInfo current) {
    if (!mounted) return;
    final candidate = _candidate;
    final refreshed = candidate == null
        ? null
        : AppUpdateCandidate(
            current: current,
            offered: candidate.offered,
            path: candidate.path,
            bytes: candidate.bytes,
            source: candidate.source,
            decision: appUpdateDecision(
              current,
              candidate.offered,
              signatureVerified: candidate.signatureVerified,
            ),
            signatureVerified: candidate.signatureVerified,
            manifestPath: candidate.manifestPath,
          );
    setState(() {
      _current = current;
      _task.current = current;
      _unsupportedPlatform = !{
        'android',
        'windows',
        'ios',
      }.contains(current.platform);
      if (candidate != null && refreshed != null && _task.owns(candidate)) {
        _task.retain(refreshed);
      }
      _candidate = refreshed;
    });
  }

  Future<void> _checkReleases() async {
    if (_unsupportedPlatform) {
      return;
    }
    await _run(
      '正在检查官方更新',
      (token) async {
        final current = await _readCurrent(token);
        if (current == null) {
          return;
        }
        _publishCurrent(current);
        if (!_supported) {
          return;
        }
        final releases = await _service.checkReleases(current, token);
        token.check();
        if (mounted) {
          setState(() {
            _releases = releases;
            final update = newestAppUpdateRelease(current, releases);
            _selected =
                update ??
                releases
                    .where(
                      (release) =>
                          !release.isNewerThan(current) &&
                          release.compareVersionTo(current) == 0 &&
                          release.assetForPlatform(current) != null,
                    )
                    .firstOrNull;
            if (releases.isEmpty) {
              _message = '暂无可检查的发布版本。';
            } else if (update == null &&
                releases.any((release) => release.isNewerThan(current))) {
              _message = '新版本暂未提供适配此设备的更新包。';
            }
          });
        }
      },
      targetLabel: 'Triomi 官方更新',
      retry: _checkReleases,
    );
  }

  Future<void> _cancelActive() async {
    if (_task.active) {
      try {
        await _task.cancel();
      } catch (_) {
        if (mounted) {
          setState(() => _message = '已请求停止，正在等待当前系统操作清理完成。');
        }
      }
      return;
    }
    final token = _token;
    if (token == null || token.cancelled || !_cancellable) return;
    token.cancel();
    setState(() {});
    try {
      await _service.cancel(token);
    } catch (_) {
      if (mounted) {
        setState(() {
          _message = '已请求停止，正在等待当前系统操作结束。请留在此页。';
        });
      }
    }
  }

  Future<T?> _prompt<T>(Future<T?> Function() show) async {
    if (!mounted || _locked) return null;
    setState(() => _prompting = true);
    try {
      return await show();
    } finally {
      if (mounted) setState(() => _prompting = false);
    }
  }

  Future<bool?> _confirm(
    String title,
    String message,
    String action, {
    String? actionKey,
  }) => _prompt(
    () => showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.all(AppSpacing.md),
        constraints: const BoxConstraints(maxWidth: 560),
        title: Text(title),
        content: SizedBox(width: 480, child: Text(message)),
        actions: [
          TextButton(
            key: const ValueKey('app-update-confirm-cancel'),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            key: actionKey == null ? null : ValueKey(actionKey),
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ),
  );

  String? _releaseIssue(AppUpdateRelease release) {
    final current = _current;
    if (current == null) return '请先读取当前安装版本。';
    if (!_supported) return '此平台请使用对应的平台发布渠道。';
    final versionOrder = release.compareVersionTo(current);
    if (versionOrder == null) return '当前安装版本无法识别，请先核对安装包。';
    final build = release.advertisedBuild;
    if (!release.isNewerThan(current)) {
      if (_windows && versionOrder == 0 && release.windowsBuild != null) {
        return release.windowsBuild == current.versionCode &&
                (release.windowsRevision ?? 0) == current.windowsRevision
            ? '已安装此 Windows 修订。'
            : '这是较早的 Windows 修订，不能降级。';
      }
      if (versionOrder < 0 || (build != null && build < current.versionCode)) {
        return '这是较早的版本，为保护应用数据不提供降级。';
      }
      return '已安装此版本，无需下载。';
    }
    if (release.assetForPlatform(current) == null ||
        !release.assets.containsKey('SHA256SUMS.txt')) {
      return '缺少适配此设备的更新包或校验文件。';
    }
    if (_windows && !release.assets.containsKey('triomi-windows.update.json')) {
      return '此版本尚未提供 Windows 完整成员清单，暂时无法安全更新。';
    }
    if (_ios &&
        (!release.assets.containsKey('triomi-ios.update.json') ||
            !release.assets.containsKey('SHA256SUMS.txt'))) {
      return '此版本尚未提供 iOS 修订清单及 SHA-256，暂时无法安全更新。';
    }
    return null;
  }

  Future<void> _acceptCandidate(
    AppUpdateCandidate? candidate,
    AppUpdateCancellation token,
  ) async {
    if (candidate == null) {
      token.check();
      if (mounted) setState(() => _message = '已取消文件选择，未修改现有应用。');
      return;
    }
    try {
      token.check();
      if (!mounted) {
        await _service.discard(candidate);
        return;
      }
      final old = _candidate;
      if (old != null && (!_handedOff || _android)) {
        await _service.discard(old);
        _task.releaseCandidate(old);
      }
      token.check();
      if (!mounted) {
        await _service.discard(candidate);
        return;
      }
      setState(() {
        _candidate = candidate;
        _current = candidate.current;
        _handedOff = false;
        _task.retain(candidate);
      });
    } catch (_) {
      await _service.discard(candidate);
      rethrow;
    }
  }

  String _downloadPackageLabel(AppUpdateReleaseAsset asset) {
    final size = '${(asset.bytes / (1024 * 1024)).toStringAsFixed(1)} MiB';
    if (!_android) return size;
    final label = switch (asset.name) {
      'triomi-android-arm64-v8a.apk' => 'ARM64',
      'triomi-android-armeabi-v7a.apk' => 'ARM 32 位',
      'triomi-android-x86_64.apk' => 'x86_64',
      _ => '通用 APK',
    };
    return '推荐 $label · $size';
  }

  Future<void> _downloadRelease() async {
    final release = _selected;
    if (_locked || release == null || _releaseIssue(release) != null) return;
    final asset = release.assetForPlatform(_current!)!;
    final consent = await _confirm(
      '下载 ${release.versionLabel}',
      '${_downloadPackageLabel(asset)}'
          '${_ios
              ? '\n下载后核验 SHA-256，完成后交给安装工具。'
              : _windows
              ? '\nWindows 更新包未签名。'
              : ''}',
      '下载',
      actionKey: 'app-update-download-confirm',
    );
    if (consent != true || !mounted || _releaseIssue(release) != null) return;
    _task.current = _current;
    _offerDownloadedWhenReady = true;
    _task.start(release).ignore();
  }

  Future<void> _pickApk() async {
    AppUpdateCandidate? picked;
    await _run(
      '正在核验本地 APK',
      (token) async {
        picked = await _service.pickApk(token);
        await _acceptCandidate(picked, token);
      },
      targetLabel: '本地更新包',
      retry: _pickApk,
    );
    if (mounted && picked != null && identical(picked, _candidate)) {
      await _offerReady();
    }
  }

  Future<void> _windowsPackage() async {
    final consent = await _confirm(
      '核验本地 Windows 更新包',
      '核验 ZIP、外部完整性清单、全部成员和 EXE 版本，不执行或覆盖程序。'
          '请确认文件来源：哈希不代表发布者签名。',
      '确认来源并核验',
    );
    if (consent != true || !mounted) return;
    AppUpdateCandidate? staged;
    await _run(
      '正在核验 Windows 更新包',
      (token) async {
        staged = await _service.stageWindowsBundle(
          _zipPath.text.trim(),
          _manifestPath.text.trim(),
          token,
        );
        await _acceptCandidate(staged, token);
      },
      targetLabel: '本地更新包',
      retry: _windowsPackage,
    );
    if (mounted && staged != null && identical(staged, _candidate)) {
      await _offerReady();
    }
  }

  Future<void> _offerReady({
    bool downloaded = false,
    bool shareIos = false,
  }) async {
    final candidate = _candidate;
    if (candidate == null || !candidate.canInstall || _locked) return;
    final consent = await _prompt(
      () => showAppUpdateReadyDialog(
        context,
        candidate: candidate,
        windows: candidate.offered.platform == 'windows',
        downloaded: downloaded,
        shareIos: shareIos,
      ),
    );
    if (consent != true || !mounted || !identical(candidate, _candidate)) {
      return;
    }
    // This dialog is the app's explicit consent. The native installer still
    // requires its own OS confirmation; do not add a second app confirmation.
    if (candidate.offered.platform == 'android') {
      await _install(candidate);
    } else if (candidate.offered.platform == 'windows') {
      await _handoff(candidate, windows: true);
    } else if (candidate.offered.platform == 'ios') {
      await _handoff(candidate, windows: false, shareIos: shareIos);
    }
  }

  Future<void> _install(AppUpdateCandidate candidate) async {
    if (_locked || !candidate.canInstall || !identical(candidate, _candidate)) {
      return;
    }
    bool allowed = false;
    bool permissionRead = false;
    await _run(
      '正在读取系统安装权限',
      (token) async {
        allowed = await _service.canInstall();
        token.check();
        permissionRead = true;
      },
      targetLabel:
          '${candidate.offered.version} · 构建 ${candidate.offered.versionCode}',
      retry: _offerReady,
    );
    if (!mounted ||
        !permissionRead ||
        _failed ||
        _backPrompting ||
        !identical(candidate, _candidate)) {
      return;
    }
    if (!allowed) {
      final open = await _prompt(() => showAppUpdatePermissionDialog(context));
      if (open == true && mounted) {
        await _run(
          '正在打开 Triomi 安装权限设置',
          (_) => _service.openUnknownSources(),
          targetLabel:
              '${candidate.offered.version} · 构建 ${candidate.offered.versionCode}',
          cancellable: false,
        );
        if (mounted && !_failed) {
          setState(() {
            _message = '返回后请再次点击安装并确认更新包。';
          });
        }
      }
      return;
    }
    await _handoff(candidate, windows: false);
  }

  Future<void> _handoff(
    AppUpdateCandidate candidate, {
    required bool windows,
    bool shareIos = false,
  }) async {
    final alreadyHandedOff = _handedOff;
    await _run(
      windows
          ? '正在准备安装并重启'
          : _ios
          ? (shareIos ? '正在分享已核验的 IPA' : '正在用其他 App 打开已核验的 IPA')
          : '正在打开系统安装器',
      (token) async {
        _handoffInFlight = candidate;
        _task.handoffInFlight = candidate;
        try {
          if (windows) {
            await _service.installWindowsBundle(candidate, token);
          } else if (shareIos) {
            await _service.shareIos(candidate);
          } else {
            await _service.launchInstaller(candidate);
          }
          _task.markHandedOff(candidate);
          if (windows) await SystemNavigator.pop();
          if (!mounted &&
              candidate.offered.platform == 'android' &&
              !_task.hasConsumers) {
            await _service.abandon(candidate).catchError((Object _) {});
            _task.releaseCandidate(candidate);
          }
          if (mounted) {
            setState(() {
              _handedOff = true;
              _handoffWindows = windows;
            });
          }
        } catch (_) {
          if (!mounted && !_task.hasConsumers) {
            if (!alreadyHandedOff) await _service.abandon(candidate);
            _task.releaseCandidate(candidate);
          }
          rethrow;
        } finally {
          _handoffInFlight = null;
          _task.handoffInFlight = null;
        }
      },
      targetLabel:
          '${candidate.offered.version} · 构建 ${candidate.offered.versionCode}',
      retry: () => _offerReady(shareIos: shareIos),
      cancellable: false,
    );
  }

  Future<void> _discard() async {
    final candidate = _candidate;
    if (candidate == null) return;
    await _run(
      '正在移除更新暂存',
      (_) async {
        await _service.discard(candidate);
        _task.releaseCandidate(candidate);
        if (mounted) {
          setState(() {
            _candidate = null;
            _handedOff = false;
            _handoffWindows = false;
            _message = '已移除本次更新包，应用和个人数据保持不变。';
          });
        }
      },
      targetLabel:
          '${candidate.offered.version} · 构建 ${candidate.offered.versionCode}',
      retry: _discard,
    );
  }

  Future<void> _loadBundledNotes() async {
    final notes = await rootBundle.loadString('assets/release_notes.md');
    if (mounted) setState(() => _bundledNotes = notes.replaceAll('\r\n', '\n'));
  }

  String _installedNotes(String version, AppUpdateRelease? release) =>
      _bundledNotes.startsWith('# $version\n')
      ? appUpdateNotesText(_bundledNotes)
      : appUpdateNotesText(release?.notes ?? '');

  Future<void> _showNotes(String version, String notes) async {
    await _prompt(
      () => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          constraints: const BoxConstraints(maxWidth: 560),
          title: Text('$version · 更新说明'),
          scrollable: true,
          content: SizedBox(width: 480, child: SelectableText(notes)),
          actions: [
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => Navigator.pop(context),
              child: const Text('关闭'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _notesCard({
    required IconData icon,
    required String title,
    required String version,
    required String notes,
    String? package,
    bool download = false,
  }) {
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Icon(
                    icon,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    Text(version, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: AppSpacing.lg),
          Text(
            notes.isEmpty ? '此版本暂无更新说明' : notes,
            maxLines: 6,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium,
          ),
          if (notes.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _locked ? null : () => _showNotes(version, notes),
                child: Text(package != null ? '完整更新说明' : '完整本版说明'),
              ),
            ),
          if (package != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(package, style: theme.textTheme.bodySmall),
          ],
          if (download) ...[
            const SizedBox(height: AppSpacing.xs),
            FilledButton.icon(
              key: const ValueKey('app-update-download'),
              onPressed: _locked ? null : _downloadRelease,
              icon: const Icon(Icons.download_rounded),
              label: const Text('下载更新'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _explainBusyBack() async {
    if (_prompting || _backPrompting || !_busy) return;
    setState(() => _backPrompting = true);
    bool? cancel;
    try {
      cancel = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(_cancellable ? '更新操作正在进行' : '正在交给系统处理'),
          content: SingleChildScrollView(
            child: Text(
              _cancellable
                  ? '离开前请先取消当前操作，等待临时文件清理完成。也可以留在此页继续等待。'
                  : '系统交接尚未返回，请留在此页等待，避免移除系统正在读取的更新包。',
            ),
          ),
          actions: [
            TextButton(
              key: const ValueKey('app-update-back-wait'),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => Navigator.pop(context, false),
              child: const Text('继续等待'),
            ),
            if (_cancellable)
              FilledButton(
                key: const ValueKey('app-update-back-cancel'),
                style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('取消当前操作'),
              ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _backPrompting = false);
    }
    if (cancel == true && mounted && _busy) await _cancelActive();
  }

  @override
  Widget build(BuildContext context) {
    final current = _current;
    final candidate = _candidate;
    final selected = _selected;
    final theme = Theme.of(context);
    final issue = selected == null ? null : _releaseIssue(selected);
    final downloadAsset = current == null || issue != null
        ? null
        : selected?.assetForPlatform(current);
    final canDownload = downloadAsset != null;
    final offer = canDownload ? selected : null;
    final installed = _releases
        ?.where(
          (release) =>
              current != null &&
              release.compareVersionTo(current) == 0 &&
              !release.isNewerThan(current) &&
              release.assetForPlatform(current) != null,
        )
        .firstOrNull;
    final installedNotes = current == null
        ? ''
        : _installedNotes(current.version, installed);
    return PopScope(
      canPop: !_busy || _observingDownload,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _explainBusyBack();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('应用更新')),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 768),
              child: ListView(
                key: ValueKey(_listStage),
                primary: false,
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  if (_busy) ...[
                    AppUpdateTransferView(
                      versionLabel: _operationTarget!,
                      operationLabel: _operation!,
                      progress: _progress,
                      onCancel: _cancellable ? _cancelActive : null,
                      cancelling: _token?.cancelled == true,
                      continuesInBackground: _observingDownload,
                      suspendsInBackground: _ios,
                    ),
                  ],
                  if (_message != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                _failed
                                    ? Icons.error_outline_rounded
                                    : Icons.info_outline_rounded,
                                color: _failed
                                    ? theme.colorScheme.error
                                    : theme.colorScheme.primary,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(child: Text(_message!)),
                            ],
                          ),
                          if (_retry != null) ...[
                            const SizedBox(height: AppSpacing.xs),
                            OutlinedButton.icon(
                              key: const ValueKey('app-update-retry'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(48, 48),
                              ),
                              onPressed: _locked ? null : _retry,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('重试这一步'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  if (candidate != null && !_handedOff) ...[
                    const SizedBox(height: AppSpacing.md),
                    AppUpdateReadyView(
                      candidate: candidate,
                      busy: _locked,
                      onInstall: _supported ? _offerReady : null,
                      onShareIos: _ios
                          ? () => _offerReady(shareIos: true)
                          : null,
                      onRevealWindows: _windows
                          ? () => _run(
                              '正在打开更新包位置',
                              (token) => _service.revealWindowsBundle(
                                candidate,
                                token,
                              ),
                              targetLabel: '手动安装包',
                            )
                          : null,
                      onDiscard: _discard,
                    ),
                  ],
                  if (_handedOff) ...[
                    const SizedBox(height: AppSpacing.md),
                    AppUpdateHandoffView(
                      windows: _handoffWindows,
                      ios: _ios,
                      onRefreshCurrent: _locked ? null : _loadCurrent,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    if (candidate?.canInstall == true)
                      OutlinedButton.icon(
                        key: const ValueKey('app-update-handoff-reopen'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: _locked ? null : _offerReady,
                        icon: Icon(
                          _handoffWindows
                              ? Icons.folder_open_rounded
                              : Icons.install_mobile_rounded,
                        ),
                        label: Text(
                          _ios
                              ? '再次用其他 App 打开 IPA'
                              : _handoffWindows
                              ? '再次打开更新包位置'
                              : '需要时再次打开安装器',
                        ),
                      )
                    else
                      const Text('此更新包已不再适用于当前安装版本，无需再次交接。'),
                    if (_ios && candidate?.canInstall == true)
                      OutlinedButton.icon(
                        key: const ValueKey('app-update-handoff-share-ios'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: _locked
                            ? null
                            : () => _offerReady(shareIos: true),
                        icon: const Icon(Icons.ios_share),
                        label: const Text('分享 / 存储到文件'),
                      ),
                    if (_ios && candidate != null)
                      OutlinedButton.icon(
                        key: const ValueKey('app-update-handoff-discard'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: _locked ? null : _discard,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('移除暂存 IPA'),
                      ),
                  ],
                  if (_busy ||
                      _message != null ||
                      candidate != null ||
                      _handedOff)
                    const SizedBox(height: AppSpacing.md),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _unsupportedPlatform
                              ? '此平台不支持应用内更新'
                              : current == null
                              ? '当前版本'
                              : '当前版本 ${current.version}'
                                    '${current.iosRevision > 0 ? ' · 修订 ${current.iosRevision}' : ''}',
                          key: const ValueKey('app-update-installed-version'),
                          style: theme.textTheme.titleMedium,
                        ),
                        if (!_unsupportedPlatform) ...[
                          if (_releases?.firstOrNull?.fromIosFeed == true) ...[
                            const Text('GitHub API 已限流，当前使用官方发布订阅。'),
                            Text(canDownload ? '有新版本等你体验' : '官方订阅近期未发现更新'),
                          ] else if (_releases?.isNotEmpty == true &&
                              selected == null &&
                              _message == null)
                            const Text('没有可用更新')
                          else if (_releases != null &&
                              selected != null &&
                              !canDownload &&
                              _message == null)
                            const Text('已是最新版本'),
                          const SizedBox(height: AppSpacing.sm),
                          OutlinedButton.icon(
                            key: const ValueKey('app-update-check'),
                            onPressed: _locked ? null : _checkReleases,
                            icon: const Icon(Icons.sync_rounded),
                            label: const Text('检查更新'),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (offer != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    _notesCard(
                      icon: Icons.system_update_alt_rounded,
                      title: '可用更新',
                      version: offer.versionLabel,
                      notes: appUpdateNotesText(offer.notes),
                      package: downloadAsset == null
                          ? null
                          : _downloadPackageLabel(downloadAsset),
                      download: candidate == null,
                    ),
                  ],
                  if (current != null && installedNotes.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    _notesCard(
                      icon: Icons.receipt_long_outlined,
                      title: '本版更新',
                      version: current.version,
                      notes: installedNotes,
                    ),
                  ],
                  if (_android || _windows) ...[
                    const SizedBox(height: AppSpacing.sm),
                    ExpansionTile(
                      key: const ValueKey('app-update-local-packages'),
                      leading: const Icon(Icons.folder_open_outlined),
                      title: const Text('本地更新包'),
                      childrenPadding: const EdgeInsets.all(AppSpacing.md),
                      children: [
                        if (_android)
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: _locked ? null : _pickApk,
                            icon: const Icon(Icons.file_open_outlined),
                            label: const Text('选择本地 APK'),
                          ),
                        if (_windows) ...[
                          TextField(
                            key: const ValueKey('app-update-local-zip'),
                            controller: _zipPath,
                            enabled: !_locked,
                            decoration: const InputDecoration(
                              labelText: '可信 Windows ZIP 完整路径',
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextField(
                            key: const ValueKey('app-update-local-manifest'),
                            controller: _manifestPath,
                            enabled: !_locked,
                            decoration: const InputDecoration(
                              labelText: 'triomi-windows.update.json 完整路径',
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          OutlinedButton(
                            key: const ValueKey('app-update-local-verify'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: _locked ? null : _windowsPackage,
                            child: const Text('核验本地完整更新包'),
                          ),
                        ],
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
