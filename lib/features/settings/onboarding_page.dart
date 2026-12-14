import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/media_type.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../profile/backup_location_settings.dart';
import '../profile/backup_page.dart';
import '../profile/webdav_page.dart';
import '../sources/sources_page.dart';
import 'onboarding_controller.dart';
import 'settings_controller.dart';

/// First-install setup is deliberately local and does not install sources,
/// enable cloud accounts, or request broad storage access on the user's behalf.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key, this.firstRun = false});
  final bool firstRun;

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  var _step = 0;
  var _saving = false;
  String? _error;
  late ThemeMode _mode;
  late AppAccentPalette _accent;

  @override
  void initState() {
    super.initState();
    final appearance = ref.read(appearanceProvider);
    _mode = appearance.themeMode;
    _accent = appearance.accentPalette;
  }

  Future<void> _finish({bool saveAppearance = true}) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (saveAppearance) {
        final appearance = ref.read(appearanceProvider.notifier);
        await appearance.setThemeMode(_mode);
        await appearance.setAccentPalette(_accent);
      }
      await ref.read(onboardingProvider.notifier).complete();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = '配置未能保存，请检查存储空间后重试。';
        });
      }
    }
  }

  Future<void> _restoreBackup() async {
    final before = ref.read(appearanceProvider);
    await Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => const BackupPage()));
    if (!mounted) return;
    final restored = ref.read(appearanceProvider);
    if (restored.themeMode != before.themeMode ||
        restored.accentPalette != before.accentPalette) {
      setState(() {
        _mode = restored.themeMode;
        _accent = restored.accentPalette;
      });
    }
  }

  Future<void> _openWebDav() => Navigator.of(context)
      .push<void>(MaterialPageRoute(builder: (_) => const WebDavSyncPage()));

  @override
  Widget build(BuildContext context) {
    final brightness = switch (_mode) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system => MediaQuery.platformBrightnessOf(context),
    };
    final covers = ref.watch(appearanceProvider).coverAppearance;
    return Theme(
      data: brightness == Brightness.dark
          ? AppTheme.dark(accent: _accent, covers: covers)
          : AppTheme.light(accent: _accent, covers: covers),
      child: Builder(
        builder: (context) => PopScope(
          canPop: !widget.firstRun && !_saving,
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: !widget.firstRun,
              title: Text(widget.firstRun ? '欢迎使用 Triomi' : '新手设置'),
              actions: [
                if (widget.firstRun)
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => _finish(saveAppearance: false),
                    child: const Text('稍后配置'),
                  ),
              ],
            ),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(switch (_step) {
                                0 => '选一个喜欢的外观',
                                1 => '把备份留在安全的位置',
                                _ => '准备好开始阅读',
                              }, style: Theme.of(context).textTheme.titleLarge),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              '${_step + 1} / 3',
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                          ],
                        ),
                      ),
                      LinearProgressIndicator(value: (_step + 1) / 3),
                      Expanded(
                        child: ListView(
                          key: ValueKey(_step),
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          children: [
                            if (_step == 0) ..._appearance(context),
                            if (_step == 1) ...[
                              const Text('卸载或清除应用数据前，请将备份导出到应用目录以外的位置。'),
                              const SizedBox(height: AppSpacing.md),
                              const BackupLocationSettings(),
                              OutlinedButton.icon(
                                onPressed: _saving ? null : _restoreBackup,
                                icon: const Icon(Icons.restore_outlined),
                                label: const Text('恢复本地备份'),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              _note(
                                context,
                                Icons.cloud_outlined,
                                'WebDAV 备份（可选）',
                                '在 NAS 或支持 WebDAV 的网盘创建应用专用密码，填写服务器地址、用户名和密码，保存并连接后即可上传备份。',
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              OutlinedButton.icon(
                                onPressed: _saving ? null : _openWebDav,
                                icon: const Icon(Icons.settings_outlined),
                                label: const Text('配置 WebDAV 备份'),
                              ),
                            ],
                            if (_step == 2) ...[
                              for (final (type, icon, label) in const [
                                (
                                  MediaType.anime,
                                  Icons.live_tv_outlined,
                                  '番剧来源',
                                ),
                                (
                                  MediaType.manga,
                                  Icons.collections_bookmark_outlined,
                                  '漫画来源',
                                ),
                                (
                                  MediaType.novel,
                                  Icons.menu_book_outlined,
                                  '小说来源',
                                ),
                              ])
                                ListTile(
                                  leading: Icon(icon),
                                  title: Text(label),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: _saving
                                      ? null
                                      : () => Navigator.of(context).push<void>(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                SourcesPage(initialType: type),
                                          ),
                                        ),
                                ),
                              const SizedBox(height: AppSpacing.md),
                              if (defaultTargetPlatform == TargetPlatform.iOS)
                                _note(
                                  context,
                                  Icons.download_outlined,
                                  '下载与备份',
                                  'iOS 下载可在应用前台运行，系统挂起时会暂停。请将备份导出到应用目录以外的位置。',
                                )
                              else if (defaultTargetPlatform == TargetPlatform.android)
                                _note(
                                  context,
                                  Icons.notifications_outlined,
                                  '下载时再申请所需权限',
                                  '后台下载需要通知权限，开始下载时再授权。',
                                ),
                            ],
                            if (_error != null) ...[
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                _error!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          children: [
                            if (_step > 0)
                              TextButton(
                                onPressed: _saving
                                    ? null
                                    : () => setState(() => _step--),
                                child: const Text('上一步'),
                              ),
                            const Spacer(),
                            FilledButton.icon(
                              onPressed: _saving
                                  ? null
                                  : _step == 2
                                  ? _finish
                                  : () => setState(() => _step++),
                              icon: Icon(
                                _step == 2 ? Icons.check : Icons.arrow_forward,
                              ),
                              label: Text(
                                _saving
                                    ? '正在保存…'
                                    : _step == 2
                                    ? '完成设置'
                                    : '下一步',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _appearance(BuildContext context) => [
    Text('主题模式', style: Theme.of(context).textTheme.titleMedium),
    const SizedBox(height: AppSpacing.sm),
    Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final mode in ThemeMode.values)
          ChoiceChip(
            label: Text(switch (mode) {
              ThemeMode.system => '跟随系统',
              ThemeMode.light => '浅色',
              ThemeMode.dark => '深色',
            }),
            selected: _mode == mode,
            onSelected: _saving ? null : (_) => setState(() => _mode = mode),
          ),
      ],
    ),
    const SizedBox(height: AppSpacing.lg),
    Text('强调色', style: Theme.of(context).textTheme.titleMedium),
    const SizedBox(height: AppSpacing.sm),
    Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final accent in AppAccentPalette.values)
          ChoiceChip(
            avatar: Icon(
              Icons.circle,
              size: 18,
              color: Theme.of(context).brightness == Brightness.dark
                  ? accent.dark
                  : accent.light,
            ),
            label: Text(accent.label),
            selected: _accent == accent,
            onSelected: _saving
                ? null
                : (_) => setState(() => _accent = accent),
          ),
      ],
    ),
    const SizedBox(height: AppSpacing.lg),
    Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '追番 · 漫画 · 小说',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Chip(
              avatar: Icon(
                Icons.bookmark_outline,
                color: Theme.of(context).colorScheme.primary,
              ),
              label: const Text('继续阅读'),
            ),
          ],
        ),
      ),
    ),
  ];

  Widget _note(
    BuildContext context,
    IconData icon,
    String title,
    String message,
  ) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(message),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
