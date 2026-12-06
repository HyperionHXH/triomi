import 'package:flutter/material.dart';

import '../../core/models/chapter.dart';
import '../../core/models/media_item.dart';
import '../../core/models/source_exception.dart';
import '../../core/source/http_client.dart';
import '../../core/source/kazumi_source.dart';
import '../../core/widgets/page_scaffold.dart';

/// 针对单条 Kazumi 番剧规则的联调页。
///
/// 只调用现有来源实现，按搜索、选集、线路三段展示真实返回值；验证码只提示
/// 人工处理，不注入脚本、不写规则、不请求视频。
class KazumiRuleTestPage extends StatefulWidget {
  const KazumiRuleTestPage({super.key, required this.source});

  final KazumiSource source;

  @override
  State<KazumiRuleTestPage> createState() => _KazumiRuleTestPageState();
}

class _KazumiRuleTestPageState extends State<KazumiRuleTestPage> {
  static const _maxMatches = 50;
  static const _maxEpisodes = 200;

  final _keyword = TextEditingController();
  SourceRequestCancellation? _searchOwner, _episodeOwner;
  int _searchRun = 0, _episodeRun = 0, _contentRun = 0;

  bool _inspectingContent = false;
  bool _searching = false, _loadingEpisodes = false;
  String? _inputError, _searchError, _episodeError, _contentError;
  int _matchTotal = 0, _episodeTotal = 0;
  List<MediaItem> _matches = const <MediaItem>[];
  MediaItem? _selected;
  List<Chapter> _episodes = const <Chapter>[];
  Chapter? _episode;
  List<PlaySource> _playSources = const <PlaySource>[];

  @override
  void dispose() {
    _searchOwner?.cancel();
    _episodeOwner?.cancel();
    _keyword.dispose();
    super.dispose();
  }

  void _cancelActive() {
    _searchOwner?.cancel();
    _episodeOwner?.cancel();
    _searchOwner = null;
    _episodeOwner = null;
    _searchRun++;
    _episodeRun++;
    _contentRun++;
    _inspectingContent = false;
    if (mounted) {
      setState(() {
        _searching = false;
        _loadingEpisodes = false;
      });
    }
  }

  void _reset() {
    _cancelActive();
    _keyword.clear();
    if (!mounted) return;
    setState(() {
      _inputError = null;
      _searchError = null;
      _episodeError = null;
      _contentError = null;
      _matchTotal = 0;
      _episodeTotal = 0;
      _matches = const <MediaItem>[];
      _selected = null;
      _episodes = const <Chapter>[];
      _episode = null;
      _playSources = const <PlaySource>[];
      _inspectingContent = false;
    });
  }

  void _clearStages() {
    _searchError = null;
    _episodeError = null;
    _contentError = null;
    _matchTotal = 0;
    _episodeTotal = 0;
    _matches = const <MediaItem>[];
    _selected = null;
    _episodes = const <Chapter>[];
    _episode = null;
    _playSources = const <PlaySource>[];
    _inspectingContent = false;
  }

  Future<void> _search() async {
    final keyword = _keyword.text.trim();
    if (keyword.isEmpty) {
      setState(() => _inputError = '请输入关键词');
      return;
    }
    _searchOwner?.cancel();
    _episodeOwner?.cancel();
    _episodeRun++;
    final run = ++_searchRun;
    _contentRun++;
    final owner = _searchOwner = SourceRequestCancellation();
    setState(() {
      _searching = true;
      _inputError = null;
      _loadingEpisodes = false;
      _clearStages();
    });
    try {
      final items = await owner.run(() => widget.source.search(keyword));
      if (!mounted || run != _searchRun || owner.cancelled) return;
      final shown = items.take(_maxMatches).toList(growable: false);
      setState(() {
        _matches = shown;
        _matchTotal = items.length;
        if (items.isEmpty) {
          _searchError = '没有匹配结果。检查关键词、searchURL 和搜索结果 XPath。';
        }
      });
    } catch (error) {
      if (!mounted || run != _searchRun || owner.cancelled) return;
      setState(() => _searchError = _describe(error));
    } finally {
      if (mounted && run == _searchRun && !owner.cancelled) {
        setState(() => _searching = false);
      }
    }
  }

  Future<void> _loadEpisodes(MediaItem item) async {
    _episodeOwner?.cancel();
    final run = ++_episodeRun;
    final owner = _episodeOwner = SourceRequestCancellation();
    setState(() {
      _selected = item;
      _loadingEpisodes = true;
      _episodeError = null;
      _episodeTotal = 0;
      _episodes = const <Chapter>[];
      _episode = null;
      _playSources = const <PlaySource>[];
      _contentError = null;
      _contentRun++;
    });
    try {
      final episodes = await owner.run(() => widget.source.chapters(item));
      if (!mounted || run != _episodeRun || owner.cancelled) return;
      setState(() {
        _episodes = episodes.take(_maxEpisodes).toList(growable: false);
        _episodeTotal = episodes.length;
      });
    } catch (error) {
      if (!mounted || run != _episodeRun || owner.cancelled) return;
      setState(() => _episodeError = _describe(error));
    } finally {
      if (mounted && run == _episodeRun && !owner.cancelled) {
        setState(() => _loadingEpisodes = false);
      }
    }
  }

  Future<void> _inspect(Chapter chapter) async {
    final run = ++_contentRun;
    setState(() {
      _inspectingContent = true;
      _episode = chapter;
      _playSources = const <PlaySource>[];
      _contentError = null;
    });
    try {
      final content = await widget.source.content(chapter);
      if (!mounted || run != _contentRun) return;
      setState(() {
        _playSources = content.playSources;
        _inspectingContent = false;
      });
    } catch (error) {
      if (!mounted || run != _contentRun) return;
      setState(() {
        _contentError = _describe(error);
        _inspectingContent = false;
      });
    }
  }

  String _describe(Object error) {
    if (error is KazumiVerificationRequired) {
      return '${error.userMessage}。请返回来源列表，经「打开站点与验证」人工完成后重试。';
    }
    final text = error is SourceException ? error.userMessage : '$error';
    final safe = SourceException.sanitizeMessage(text);
    return safe.startsWith('Bad state: ') ? safe.substring(11) : safe;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final descriptor = widget.source.descriptor;
    final busy = _searching || _loadingEpisodes;
    return PageScaffold(
      title: '测试规则',
      actions: <Widget>[
        IconButton(
          tooltip: '重置',
          onPressed: _reset,
          icon: const Icon(Icons.restart_alt),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text(
            <String>[
              descriptor.name,
              ?descriptor.baseUrl,
              if (descriptor.version case final version?) 'v$version',
            ].join(' · '),
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _keyword,
                  enabled: !_searching,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  onChanged: (_) {
                    if (_inputError != null) {
                      setState(() => _inputError = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: '关键词',
                    hintText: '输入番剧名称',
                    errorText: _inputError,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _searching ? null : _search,
                icon: const Icon(Icons.search),
                label: const Text('搜索'),
              ),
              if (busy) ...<Widget>[
                const SizedBox(width: 4),
                TextButton(
                  onPressed: _cancelActive,
                  child: const Text('停止'),
                ),
              ],
            ],
          ),
          if (_searchError case final error?) ...<Widget>[
            const SizedBox(height: 12),
            _errorPanel('搜索失败', error),
          ],
          if (_searching) ...<Widget>[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (_matches.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            _sectionTitle('匹配 $_matchTotal'),
            for (final item in _matches)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  _selected?.remoteId == item.remoteId
                      ? Icons.check_circle_outline
                      : Icons.movie_outlined,
                ),
                title: Text(item.title),
                subtitle: Text(
                  item.url ?? item.remoteId,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: _loadingEpisodes &&
                        _selected?.remoteId == item.remoteId
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : null,
                onTap: () => _loadEpisodes(item),
              ),
            if (_matchTotal > _matches.length)
              Text(
                '仅显示前 ${_matches.length} 项',
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
          ],
          if (_selected case final item?) ...<Widget>[
            const SizedBox(height: 16),
            _sectionTitle('剧集 · ${item.title}'),
            if (_episodeError case final error?) _errorPanel('选集失败', error),
            if (_loadingEpisodes) const LinearProgressIndicator(),
            for (final road in _roads)
              ...<Widget>[
                if (road.name.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      road.name,
                      style: theme.textTheme.labelLarge?.copyWith(color: muted),
                    ),
                  ),
                for (final chapter in road.episodes)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: Icon(
                      _episode?.remoteId == chapter.remoteId
                          ? Icons.check_circle_outline
                          : Icons.play_circle_outline,
                    ),
                    title: Text(chapter.title),
                    subtitle: chapter.url == null
                        ? null
                        : Text(
                            chapter.url!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                    onTap: () => _inspect(chapter),
                  ),
              ],
            if (_episodeTotal > _episodes.length)
              Text(
                '仅显示前 ${_episodes.length} 集',
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
          ],
          if (_episode case final chapter?) ...<Widget>[
            const SizedBox(height: 16),
            _sectionTitle('线路 · ${chapter.title}'),
            if (_contentError case final error?) _errorPanel('线路失败', error),
            if (_inspectingContent) const LinearProgressIndicator(),
            if (!_inspectingContent &&
                _playSources.isEmpty &&
                _contentError == null)
              Text(
                '规则没有返回播放线路。',
                style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              ),
            for (final source in _playSources)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.route_outlined),
                title: Text(source.name),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(source.webPage ? '播放页（需再解析）' : '媒体直链'),
                    SelectableText(
                      source.url,
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    ),
                    if (source.useLegacyParser)
                      Text(
                        '旧版解析',
                        style: theme.textTheme.bodySmall?.copyWith(color: muted),
                      ),
                  ],
                ),
              ),
            if (_playSources.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '仅显示规则返回的地址；未请求视频，未验证可播放或解码。',
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );

  Widget _errorPanel(String title, String message) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.errorContainer,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(Icons.error_outline, size: 20, color: colors.error),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: colors.onErrorContainer,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onErrorContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_Road> get _roads {
    final roads = <_Road>[];
    for (final chapter in _episodes) {
      final name = chapter.volumeTitle ?? '';
      if (roads.isEmpty || roads.last.name != name) {
        roads.add(_Road(name));
      }
      roads.last.episodes.add(chapter);
    }
    return roads;
  }
}

class _Road {
  _Road(this.name);

  final String name;
  final List<Chapter> episodes = <Chapter>[];
}
