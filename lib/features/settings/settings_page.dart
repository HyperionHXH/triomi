import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/models/media_type.dart';
import '../../core/router/app_router.dart';
import '../../core/source/bangumi_route_policy.dart';
import '../../core/source/network_proxy.dart';
import '../../core/source/source_providers.dart';
import '../../core/storage/preferences.dart';
import '../../core/storage/secure_store.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/page_scaffold.dart';
import '../library/library_categories_page.dart';
import '../library/migration_plans_page.dart';
import '../local/local_comic_library_page.dart';
import '../novel/novel_workspace_page.dart';
import '../player/data/danmaku_settings.dart';
import '../player/data/player_settings.dart';
import 'app_update_page.dart';
import 'cache_management_page.dart';
import 'cover_appearance_settings_page.dart';
import 'onboarding_page.dart';
import 'settings_controller.dart';

/// 通用设置；界面外观与阅读器排版分别在独立页面配置。
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PageScaffold(
      title: '通用设置',
      child: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        children: <Widget>[
          if (ref.watch(secureStoreRecoveryProvider))
            ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text('安全存储暂不可用'),
              subtitle: const Text('已保存的账号暂时无法读取'),
              trailing: TextButton(
                onPressed: () => ref.read(secureStoreRecoveryProvider.notifier).retry(),
                child: const Text('重试'),
              ),
            ),
          SettingsGroup(
            title: '界面',
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: const Text('封面与外观'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const CoverAppearanceSettingsPage(),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.tune_outlined),
                title: const Text('新手设置'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(builder: (_) => const OnboardingPage()),
                ),
              ),
            ],
          ),
          SettingsGroup(
            title: '播放',
            children: [
              ListTile(
                leading: const Icon(Icons.tune_rounded),
                title: const Text('播放偏好'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => const PlaybackPreferencesPage(),
                  ),
                ),
              ),
              if (danmakuFeatureEnabled)
                ListTile(
                  leading: const Icon(Icons.speaker_notes_outlined),
                  title: const Text('弹幕设置'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.danmakuSettings),
                ),
            ],
          ),
          SettingsGroup(
            title: '网络与存储',
            children: <Widget>[
              SwitchListTile(
                key: const ValueKey('public-network-acceleration'),
                secondary: const Icon(Icons.public_rounded),
                title: const Text('公共网络加速'),
                subtitle: const Text('公开资料镜像、搜索与评论加速'),
                value: ref.watch(bangumiMirrorEnabledProvider),
                onChanged: (enabled) async {
                  try {
                    await ref
                        .read(bangumiMirrorEnabledProvider.notifier)
                        .setEnabled(enabled);
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('网络设置未保存，请重试')),
                      );
                    }
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.wifi_outlined),
                title: const Text('来源 HTTP 代理'),
                subtitle: Text(
                  ref.watch(sourceProxyProvider).isEmpty
                      ? '未填写 · 跟随系统网络与代理'
                      : ref.watch(sourceProxyProvider),
                ),
                onTap: () => _editProxy(context, ref),
              ),
              ListTile(
                leading: const Icon(Icons.cleaning_services_outlined),
                title: const Text('缓存与存储'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const CacheManagementPage(),
                  ),
                ),
              ),
            ],
          ),
          SettingsGroup(
            title: '关于',
            children: <Widget>[
              SwitchListTile(
                key: const ValueKey('automatic-app-update-check'),
                secondary: const Icon(Icons.update_outlined),
                title: const Text('启动时检查应用更新'),
                value: ref.watch(automaticAppUpdateCheckProvider),
                onChanged: (enabled) => ref
                    .read(automaticAppUpdateCheckProvider.notifier)
                    .setEnabled(enabled),
              ),
              ListTile(
                leading: const Icon(Icons.system_update_outlined),
                title: const Text('版本管理与应用更新'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const AppUpdatePage(),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.balance_outlined),
                title: const Text('开源许可'),
                subtitle: const Text('GPL-3.0'),
                onTap: () async {
                  final package = await PackageInfo.fromPlatform();
                  if (!context.mounted) return;
                  showLicensePage(
                    context: context,
                    applicationName: 'Triomi',
                    applicationVersion:
                        '${package.version}+${package.buildNumber}',
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Future<void> _editProxy(BuildContext context, WidgetRef ref) async {
    final text = TextEditingController(text: ref.read(sourceProxyProvider));
    String? error;
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('来源 HTTP 代理'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '用于公开番剧资料、评论、来源规则与轻之国度等 HTTP 请求。填写时优先使用此代理；清空后，Windows/Android 跟随系统已配置的代理，系统未配置则直连。轻书架专用连接与原生视频不使用此设置。',
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: text,
                  decoration: InputDecoration(
                    labelText: '代理地址',
                    hintText: 'http://127.0.0.1:7890',
                    errorText: error,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () async {
                  try {
                    await ref
                        .read(sourceProxyProvider.notifier)
                        .setProxy(text.text);
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                  } on FormatException catch (e) {
                    setState(() => error = e.message);
                  }
                },
                child: const Text('保存'),
              ),
            ],
          ),
        ),
      );
    } finally {
      // The closing route can still build the field during its exit animation.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      text.dispose();
    }
  }
}

/// Each hub exposes only its own media's accounts and existing controls.
class WorkspaceSettingsPage extends ConsumerWidget {
  const WorkspaceSettingsPage({super.key, required this.type});

  final MediaType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget route(
      IconData icon,
      String title,
      String path, {
      String? subtitle,
    }) => ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(path),
    );
    Widget page(
      IconData icon,
      String title,
      Widget destination, {
      bool refreshSources = false,
    }) => ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        await Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => destination));
        if (!context.mounted || !refreshSources) return;
        ref.invalidate(sourceRegistryProvider);
        await ref.read(sourcesProvider.notifier).refresh();
      },
    );

    return PageScaffold(
      title: '${type == MediaType.anime ? '追番' : type.label}设置',
      child: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        children: [
          if (type == MediaType.anime) ...[
            SettingsGroup(
              title: '账号',
              children: [
                route(
                  Icons.sync_outlined,
                  '追番追踪账号',
                  '${AppRoutes.tracking}?type=anime',
                  subtitle: 'Bangumi / AniList',
                ),
              ],
            ),
            SettingsGroup(
              title: '来源',
              children: [
                route(
                  Icons.extension_outlined,
                  '番剧规则与来源',
                  '${AppRoutes.sources}?type=anime',
                ),
              ],
            ),
          ],
          if (type == MediaType.manga) ...[
            SettingsGroup(
              title: '来源与账号',
              children: [
                route(
                  Icons.language_outlined,
                  '漫画规则与来源',
                  '${AppRoutes.sources}?type=manga',
                ),
                route(
                  Icons.sync_outlined,
                  '漫画追踪账号',
                  '${AppRoutes.tracking}?type=manga',
                  subtitle: 'Bangumi / AniList',
                ),
              ],
            ),
            SettingsGroup(
              title: '书库与阅读',
              children: [
                page(
                  Icons.folder_open_outlined,
                  '本地漫画库',
                  const LocalComicLibraryPage(),
                ),
                page(
                  Icons.label_outline,
                  '漫画本地分类',
                  const LibraryCategoriesPage(type: MediaType.manga),
                ),
                page(Icons.swap_horiz, '迁移管理', const MigrationPlansPage()),
              ],
            ),
          ],
          if (type == MediaType.novel) ...[
            SettingsGroup(
              title: '轻之国度',
              children: [
                route(
                  Icons.account_circle_outlined,
                  '账号与签到',
                  AppRoutes.lkAccount,
                ),
                route(
                  Icons.mark_email_unread_outlined,
                  '消息中心',
                  AppRoutes.lkMessages,
                ),
              ],
            ),
            SettingsGroup(
              title: '轻书架',
              children: [
                route(
                  Icons.account_circle_outlined,
                  '账号与签到',
                  AppRoutes.lnsAccount,
                ),
              ],
            ),
            SettingsGroup(
              title: '书架与阅读',
              children: [
                route(
                  Icons.sync_outlined,
                  '小说追踪账号',
                  '${AppRoutes.tracking}?type=novel',
                  subtitle: 'Bangumi / AniList',
                ),
                route(
                  Icons.bookmarks_outlined,
                  '站点远端书架',
                  AppRoutes.remoteShelf,
                ),
                route(Icons.font_download_outlined, '阅读字体', AppRoutes.fonts),
                page(
                  Icons.label_outline,
                  '小说本地分类',
                  const LibraryCategoriesPage(type: MediaType.novel),
                ),
                ListTile(
                  leading: const Icon(Icons.ios_share_outlined),
                  title: const Text('导出小说'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showNovelExportChooser(context),
                ),
                route(
                  Icons.language_outlined,
                  '小说来源管理',
                  '${AppRoutes.sources}?type=novel',
                ),
              ],
            ),
          ],
          SettingsGroup(
            title: '记录与下载',
            children: [
              if (type != MediaType.anime)
                route(Icons.history, '阅读历史', AppRoutes.historyFor(type)),
              route(
                Icons.download_outlined,
                '下载管理',
                AppRoutes.downloadsFor(type),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class PlaybackPreferencesPage extends ConsumerStatefulWidget {
  const PlaybackPreferencesPage({super.key});

  @override
  ConsumerState<PlaybackPreferencesPage> createState() =>
      _PlaybackPreferencesState();
}

class _PlaybackPreferencesState extends ConsumerState<PlaybackPreferencesPage> {
  bool _saving = false;

  Future<void> _save(PlayerSettings Function(PlayerSettings) change) async {
    final preferences = ref.read(preferencesProvider);
    setState(() => _saving = true);
    try {
      await change(PlayerSettings.load(preferences)).save(preferences);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('设置未保存')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = PlayerSettings.load(ref.watch(preferencesProvider));
    return PageScaffold(
      title: '播放偏好',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SettingsGroup(
            title: '播放',
            children: [
              if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
                SwitchListTile(
                  secondary: const Icon(Icons.picture_in_picture_alt_outlined),
                  title: const Text('离开应用自动小窗'),
                  value: settings.autoPip,
                  onChanged: _saving
                      ? null
                      : (v) => _save((s) => s.copyWith(autoPip: v)),
                ),
              SwitchListTile(
                secondary: const Icon(Icons.headphones_outlined),
                title: const Text('后台音频'),
                value: settings.backgroundAudio,
                onChanged: _saving
                    ? null
                    : (v) => _save((s) => s.copyWith(backgroundAudio: v)),
              ),
              ListTile(
                leading: const Icon(Icons.touch_app_outlined),
                title: const Text('长按倍速'),
                trailing: DropdownButton<double>(
                  value: settings.holdSpeed,
                  items: [
                    for (final rate in {
                      1.0,
                      1.5,
                      2.0,
                      2.5,
                      3.0,
                      settings.holdSpeed,
                    }.toList()..sort())
                      DropdownMenuItem(value: rate, child: Text('$rate×')),
                  ],
                  onChanged: _saving
                      ? null
                      : (v) async {
                          if (v != null) {
                            await _save((s) => s.copyWith(holdSpeed: v));
                          }
                        },
                ),
              ),
              if (PlayerSettings.supportsDoubleTapSeek)
                SwitchListTile(
                  secondary: const Icon(Icons.fast_forward_rounded),
                  title: const Text('双击两侧跳转 15 秒'),
                  value: settings.doubleTapSeek,
                  onChanged: _saving
                      ? null
                      : (v) => _save((s) => s.copyWith(doubleTapSeek: v)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
