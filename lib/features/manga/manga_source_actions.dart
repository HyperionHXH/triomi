import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/source_exception.dart';
import '../../core/platform/platform_channel.dart';
import '../../core/source/copymanga/copymanga_js_source.dart';
import '../../core/source/ehentai/ehentai_source.dart';
import '../../core/source/js/js_source.dart';
import '../../core/source/kazumi_source.dart';
import '../../core/source/manga_mirror_source.dart';
import '../../core/source/mangadex_preferences.dart';
import '../../core/source/mihon_source.dart';
import '../../core/source/picacomic/picacomic_js_source.dart';
import '../../core/source/source_registry.dart';
import '../../core/source/source_website.dart';
import '../../core/source/windows_source_session.dart';
import '../local/local_comic_library_page.dart';
import '../local/local_manga_source.dart';
import '../sources/copymanga_settings_sheet.dart';
import '../sources/ehentai_settings_sheet.dart';
import '../sources/manga_mirror_settings_sheet.dart';
import '../sources/mangadex_settings_sheet.dart';
import '../sources/picacomic_settings_sheet.dart';
import 'windows_mihon_settings_page.dart';

enum MangaSourceAction { settings, browser, session, localImport }

String mangaSourceSettingsLabel(SourceEntry entry) =>
    entry.source is MihonSource ? '插件来源设置' : '来源设置';

bool mangaSourceHasSettings(SourceEntry entry) => switch (entry.source) {
  final MihonSource source => source.isConfigurable != false,
  CopyMangaJsSource() ||
  EhentaiSource() ||
  PicacomicJsSource() ||
  MangaMirrorSource() => true,
  JsSource() => supportsMangaDexDataSaver(
    entry.descriptor.id,
    entry.descriptor.version,
  ),
  _ => false,
};

bool mangaSourceSupportsSession(SourceEntry entry) =>
    !(entry.source is MihonSource &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.windows);

Future<void> performMangaSourceAction(
  BuildContext context,
  SourceEntry entry,
  MangaSourceAction action,
) async {
  void message(String text) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  try {
    final source = entry.source;
    if (action == MangaSourceAction.localImport) {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const LocalComicLibraryPage()),
      );
      return;
    }
    if (action == MangaSourceAction.settings) {
      switch (source) {
        case CopyMangaJsSource():
          await showCopyMangaSettingsSheet(context, source);
        case EhentaiSource():
          await showEhentaiSettingsSheet(context, source);
        case PicacomicJsSource():
          await showPicacomicSettingsSheet(context, source);
        case MangaMirrorSource():
          await showMangaMirrorSettingsSheet(context, source);
        case MihonSource():
          final opened = await openMihonPreferences(context, source);
          if (!opened) message('当前宿主无法打开此来源设置');
        case JsSource() when mangaSourceHasSettings(entry):
          await showMangaDexSettingsSheet(context);
        default:
          message(entry.enabled ? '此来源没有可配置设置' : '请先启用此来源');
      }
      return;
    }
    if (!entry.enabled || source is MihonSource && !source.enabled) {
      message('此来源已停用；请先在来源或扩展管理中启用已信任的来源');
      return;
    }
    if (action == MangaSourceAction.session && source is MihonSource) {
      if (!mangaSourceSupportsSession(entry)) {
        message('桌面插件使用独立兼容运行时；网站登录请使用插件提供的来源设置，网页会话不冒充已同步');
        return;
      }
      final saved = await source.openWebSession();
      if (saved) message('应用内站点会话已保存；不与外部浏览器共享，不代表验证已通过');
      return;
    }
    final uri = source is MihonSource
        ? await source.websiteUri()
        : publicSourceWebsiteUri(switch (source) {
            CopyMangaJsSource() => source.websiteUrl(
              entry.descriptor.baseUrl ?? '',
            ),
            EhentaiSource() => source.baseUrl,
            MangaMirrorSource() => source.runtimeBaseUrl,
            _ => entry.descriptor.baseUrl ?? '',
          });
    if (action == MangaSourceAction.browser) {
      final opened = await platformChannel.launchExternalUrl(uri.toString());
      if (!opened) message('无法打开外部浏览器：当前平台不支持或没有可用浏览器');
    } else {
      final bool saved;
      if (source is CopyMangaJsSource) {
        saved = await source.openWebsiteSession();
      } else if (source is KazumiSource) {
        saved = await source.openWebSession(url: uri.toString());
      } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
        saved = await WindowsSourceSession.open(
          sourceId: entry.descriptor.id,
          url: uri.toString(),
          userAgent: 'Mozilla/5.0',
        );
      } else {
        saved = await platformChannel.openRuleSession(
          uri.toString(),
          'Mozilla/5.0',
          sourceId: entry.descriptor.id,
        );
      }
      if (saved) message('应用内站点会话已保存；不与外部浏览器共享，不代表验证已通过');
    }
  } on PlatformException catch (error) {
    message(SourceException.sanitizeMessage(error.message ?? error.code));
  } on Object catch (error) {
    message('无法打开来源功能：${SourceException.sanitizeMessage('$error')}');
  }
}

Future<MangaSourceAction?> showMangaSourceActionMenu(
  BuildContext context,
  SourceEntry entry, {
  VoidCallback? onExtensionDetails,
}) => showModalBottomSheet<MangaSourceAction>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (sheetContext) => SafeArea(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(entry.descriptor.name),
            subtitle: Text(entry.enabled ? '已启用' : '已停用；启用后可执行插件设置与会话'),
          ),
          if (onExtensionDetails != null)
            ListTile(
              leading: const Icon(Icons.extension_outlined),
              title: const Text('插件详情与来源设置'),
              onTap: () {
                Navigator.pop(sheetContext);
                onExtensionDetails();
              },
            ),
          if (entry.source is LocalMangaSource)
            ListTile(
              leading: const Icon(Icons.folder_open_outlined),
              title: const Text('本地文件管理'),
              onTap: () =>
                  Navigator.pop(sheetContext, MangaSourceAction.localImport),
            ),
          if (mangaSourceHasSettings(entry))
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: Text(mangaSourceSettingsLabel(entry)),
              enabled: entry.enabled,
              onTap: () =>
                  Navigator.pop(sheetContext, MangaSourceAction.settings),
            ),
          if (entry.source is MihonSource ||
              entry.descriptor.baseUrl != null) ...[
            ListTile(
              leading: const Icon(Icons.open_in_browser),
              title: const Text('在外部浏览器打开'),
              subtitle: const Text('不传递应用内 Cookie 或认证请求头'),
              onTap: () =>
                  Navigator.pop(sheetContext, MangaSourceAction.browser),
            ),
            if (mangaSourceSupportsSession(entry))
              ListTile(
                leading: const Icon(Icons.language),
                title: const Text('应用内网页 / 会话验证'),
                subtitle: const Text('使用此来源的应用内会话，与外部浏览器分开'),
                onTap: () =>
                    Navigator.pop(sheetContext, MangaSourceAction.session),
              ),
          ],
        ],
      ),
    ),
  ),
);
