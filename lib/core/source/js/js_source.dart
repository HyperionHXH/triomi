import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:html/parser.dart' as html_parser;

import '../../models/chapter.dart';
import '../../models/media_item.dart';
import '../../models/media_type.dart';
import '../../models/source_descriptor.dart';
import '../../models/source_exception.dart';
import '../../models/source_metadata.dart';
import '../host_features.dart';
import '../http_client.dart';
import '../rule_schema.dart';
import '../selector_engine.dart';
import '../source_api.dart';
import '../source_website.dart';
import '../tag_search.dart';
import 'js_runtime.dart';

/// JS exports are verified when the source is first used. Browsing metadata
/// does not execute downloaded code; invocation still checks the real export.
const Map<String, SourceCapability> jsFunctionCapabilities =
    <String, SourceCapability>{
      'discover': SourceCapability.discover,
      'search': SourceCapability.search,
      'detail': SourceCapability.detail,
      'content': SourceCapability.content,
    };

/// 用 JS 规则实现的能力集合（与 [DeclarativeSource] 同一套契约）。
///
/// 设计取舍：解析这件事**不交给 JS**——`triomi.select` 等宿主函数直接复用
/// [HtmlSelector]（CSS + XPath 双语法、声明式同款字段表），JS 只负责流程编排
/// （拼地址、翻页、条件分支）。这样两种规则共享同一套解析语义，规则作者也
/// 不必在 JS 里重造选择器。
class JsSource
    implements
        DiscoverProvider,
        SearchProvider,
        TagSearchProvider,
        DetailProvider,
        ContentProvider {
  JsSource({
    required this.rule,
    required this.runtime,
    required this.http,
    this.requestOptions,
  });

  final SourceRule rule;
  final JsRuntime runtime;
  final SourceHttpClient http;

  /// Read for each operation; settings changes do not restart unrelated rules.
  final Map<String, Object?> Function()? requestOptions;

  final Set<SourceCapability> _capabilities = <SourceCapability>{};
  static const _detailLimit = 64;
  static const _detailLifetime = Duration(minutes: 2);
  final _detailCache =
      <(MediaType, String, String, String), (DateTime, int, _JsDetail)>{};
  final _detailLoads =
      <
        ((MediaType, String, String, String), SourceRequestCancellation?),
        Future<_JsDetail>
      >{};
  int _detailRequest = 0;
  int _detailRevision = 0;
  String? _loadedBaseUrl;
  bool _ready = false;
  bool _disposed = false;
  Future<void>? _initializing;

  String get _id => rule.descriptor.id;

  String? get runtimeBaseUrl => rule.descriptor.baseUrl;

  @override
  SourceDescriptor get descriptor => rule.descriptor.copyWith(
    capabilities: _ready
        ? _capabilities
        : rule.descriptor.capabilities.isEmpty
        ? jsFunctionCapabilities.values.toSet()
        : rule.descriptor.capabilities,
  );

  @override
  bool get isReady => _ready;

  @override
  List<DiscoverFeed> get feeds => rule.feeds;

  /// 加载脚本、注入宿主函数、探测导出能力。
  ///
  /// 失败抛 [SourceException]（[SourceErrorType.parse]），由注册表记成
  /// 可见的失败项——坏规则不能静默消失。
  Future<void> initialize() async {
    if (_disposed) throw StateError('来源已停用、移除或替换');
    while (!_ready || _loadedBaseUrl != runtimeBaseUrl) {
      await (_initializing ??= _initialize(runtimeBaseUrl)
          .whenComplete(() => _initializing = null));
    }
  }

  Future<void> _initialize(String? baseUrl) async {
    _ready = false;
    SourceHostFeatures.requireSupported(_id, rule.requiresHost);
    final script = rule.jsCode;
    if (script == null || script.trim().isEmpty) {
      throw SourceException(
        sourceId: _id,
        type: SourceErrorType.parse,
        message: 'JS 规则缺少 script',
      );
    }
    try {
      await runtime.load(
        script,
        name: _id,
        bridge: _JsHttpBridge(this),
        baseUrl: baseUrl,
      );
    } on JsRuntimeError catch (error) {
      throw SourceException(
        sourceId: _id,
        type: SourceErrorType.parse,
        message: 'JS 规则加载失败：${error.message}',
      );
    }

    _capabilities.clear();
    for (final entry in jsFunctionCapabilities.entries) {
      if (await runtime.hasFunction(entry.key)) _capabilities.add(entry.value);
    }
    if (_disposed) throw StateError('来源已停用、移除或替换');
    _loadedBaseUrl = baseUrl;
    _ready = true;
  }

  /// Revoke account- or configuration-dependent metadata without losing the rule.
  void invalidateDetailCache() {
    _detailRevision++;
    _detailCache.clear();
  }

  void dispose() {
    _disposed = true;
    _ready = false;
    _detailCache.clear();
    _detailLoads.clear();
    runtime.dispose();
  }

  // ---------------------------------------------------------------- 能力

  @override
  Future<List<MediaItem>> discover(DiscoverFeed feed, {int page = 1}) async {
    // 榜单地址里的 `{page}` / `{offset}` 由宿主渲染并补全为绝对地址，
    // 与声明式规则的语义一致（JS 侧拿到的就是可直接请求的地址）。
    final baseUrl = runtimeBaseUrl ?? '';
    final template = feed.urlTemplate ?? baseUrl;
    final rendered = renderTemplate(template, <String, String>{
      'page': '$page',
      'offset': '${(page - 1) * 20}',
    });
    final url = resolveUrl(baseUrl, rendered) ?? rendered;
    final raw = await _invoke('discover', <Object?>[
      url,
      page,
      if (requestOptions != null) requestOptions!(),
    ]);
    return _toItems(raw);
  }

  @override
  Future<List<MediaItem>> search(String keyword, {int page = 1}) async {
    final raw = await _invoke('search', <Object?>[
      keyword,
      page,
      if (requestOptions != null) requestOptions!(),
    ]);
    return _toItems(raw);
  }

  @override
  Future<List<SearchTag>> searchTags() async {
    await initialize();
    if (!await runtime.hasFunction('searchTags')) return const [];
    final raw = await _invoke('searchTags', <Object?>[
      if (requestOptions != null) requestOptions!(),
    ]);
    if (raw is! List) throw const FormatException('来源标签列表格式无效');
    return [
      for (final row in raw)
        if (row is Map && row['id'] is String && row['label'] is String)
          SearchTag(
            id: row['id'] as String,
            label: row['label'] as String,
            aliases: [
              if (row['aliases'] is List)
                for (final alias in row['aliases'] as List)
                  if (alias is String) alias,
            ],
          ),
    ];
  }

  @override
  Future<List<MediaItem>> searchTagged(
    String keyword, {
    required List<String> tags,
    int page = 1,
  }) async {
    await initialize();
    if (await runtime.hasFunction('searchTagged')) {
      final selected = tags.isEmpty
          ? const <String>[]
          : resolveSearchTagIds(tags, await searchTags());
      return _toItems(
        await _invoke('searchTagged', [
          keyword,
          page,
          selected,
          if (requestOptions != null) requestOptions!(),
        ]),
      );
    }
    // Legacy rules, like MixN's aggregate search, accept tag labels as online
    // keywords. Do not filter their incomplete cached result list on-device.
    return search(
      [...tags, if (keyword.isNotEmpty) keyword].join(' '),
      page: page,
    );
  }

  @override
  Future<MediaItem> detail(MediaItem item, {bool refresh = false}) async =>
      (await _loadDetail(item, refresh: refresh)).item;

  @override
  Future<List<Chapter>> chapters(
    MediaItem item, {
    bool refresh = false,
  }) async => (await _loadDetail(item, refresh: refresh)).chapters;

  @override
  Future<ChapterContent> content(Chapter chapter) async {
    final url = chapter.url ?? '';
    final raw = await _invoke('content', <Object?>[
      url,
      <String, Object?>{
        'sourceId': chapter.sourceId,
        'remoteId': chapter.remoteId,
        'title': chapter.title,
        'url': chapter.url,
        'number': chapter.number,
        'volumeTitle': chapter.volumeTitle,
      },
      if (requestOptions != null) requestOptions!(),
    ]);
    return _toContent(raw, chapterUrl: url);
  }

  // ---------------------------------------------------------------- 内部

  /// 调用 JS 函数并把错误翻译成来源错误。
  Future<Object?> _invoke(String function, List<Object?> args) async {
    if (!_ready || _loadedBaseUrl != runtimeBaseUrl) await initialize();
    final baseUrl = _loadedBaseUrl;
    try {
      final value = await runtime.call(function, args);
      if (_disposed) throw StateError('来源已停用、移除或替换');
      if (baseUrl != runtimeBaseUrl) {
        throw StateError('来源线路已变化，请重新加载');
      }
      return value;
    } on JsRuntimeError catch (error) {
      final hostError = error.hostError;
      if (hostError != null) {
        // 宿主网络错误的分类必须原样透传（例如 auth 不能被降级成 parse）。
        throw SourceException(
          sourceId: _id,
          type: hostError.type,
          message: hostError.message == null
              ? null
              : SourceException.sanitizeMessage(hostError.message!),
        );
      }
      if (error.message.startsWith('TRIOMI_NO_FUNCTION|')) {
        final name = error.message.split('|').last;
        throw SourceException(
          sourceId: _id,
          type: SourceErrorType.parse,
          message: '规则没有导出 $name 函数',
        );
      }
      throw SourceException(
        sourceId: _id,
        type: SourceErrorType.parse,
        message:
            'JS 规则 $function 执行失败：${SourceException.sanitizeMessage(error.message)}',
      );
    }
  }

  /// Pair detail and catalog within a source version, without sharing a
  /// cancellation token between unrelated callers.
  Future<_JsDetail> _loadDetail(
    MediaItem snapshot, {
    required bool refresh,
  }) async {
    final item = snapshot.sourceSnapshot;
    final url = item.url ?? '';
    final options = requestOptions?.call();
    final optionsKey = jsonEncode([runtimeBaseUrl, options]);
    final key = (item.type, item.remoteId, url, optionsKey);
    final owner = SourceRequestCancellation.current;
    final revision = _detailRevision;
    final cached = _detailCache[key];
    final started = DateTime.now();
    if (!refresh &&
        cached != null &&
        started.difference(cached.$1) < _detailLifetime) {
      _detailCache.remove(key);
      _detailCache[key] = cached;
      return cached.$3;
    }
    final flightKey = (key, owner);
    final active = _detailLoads[flightKey];
    if (!refresh && active != null) return active;
    final request = ++_detailRequest;
    final future = () async {
      final raw = await _invoke('detail', <Object?>[
        url,
        item.toJson(),
        ?options,
      ]);
      if (revision != _detailRevision ||
          optionsKey != jsonEncode([runtimeBaseUrl, requestOptions?.call()])) {
        throw StateError('来源设置或登录状态已变化，请重新加载');
      }
      final map = raw is Map<Object?, Object?>
          ? raw
          : const <Object?, Object?>{};
      final value = map['item'];
      return _JsDetail(
        item: value is Map<Object?, Object?> ? _mergeItem(item, value) : item,
        chapters: _toChapters(map['chapters'], url),
      );
    }();
    _detailLoads[flightKey] = future;
    try {
      final result = await future;
      final current = _detailCache[key];
      if (!_disposed &&
          owner?.cancelled != true &&
          identical(_detailLoads[flightKey], future) &&
          (current == null || current.$2 < request)) {
        _detailCache.remove(key);
        _detailCache[key] = (DateTime.now(), request, result);
        if (_detailCache.length > _detailLimit) {
          _detailCache.remove(_detailCache.keys.first);
        }
      }
      return result;
    } finally {
      if (identical(_detailLoads[flightKey], future)) {
        unawaited(_detailLoads.remove(flightKey));
      }
    }
  }

  List<MediaItem> _toItems(Object? raw) {
    if (raw is! List) return const <MediaItem>[];
    final items = <MediaItem>[];
    for (final node in raw) {
      if (node is! Map<Object?, Object?>) continue;
      final item = _toItem(node);
      if (item != null) items.add(item);
    }
    return items;
  }

  MediaItem? _toItem(Map<Object?, Object?> map) {
    final remoteId = map['remoteId']?.toString() ?? '';
    final title = map['title']?.toString() ?? map['name']?.toString() ?? '';
    if (remoteId.isEmpty || title.isEmpty) return null;
    return _buildItem(map, remoteId: remoteId, title: title);
  }

  /// 构造条目；地址一律按规则 baseUrl 补全——JS 侧返回相对地址与
  /// 声明式规则的行为保持一致（JS 侧的 `absolute` 只是可选的提前补全）。
  MediaItem _buildItem(
    Map<Object?, Object?> map, {
    required String remoteId,
    required String title,
  }) {
    return MediaItem(
      sourceId: _id,
      remoteId: remoteId,
      type: MediaType.tryParse(map['type']?.toString()) ?? descriptor.type,
      title: title,
      url: resolveUrl(runtimeBaseUrl ?? '', map['url']?.toString()),
      coverUrl: resolveUrl(runtimeBaseUrl ?? '', map['coverUrl']?.toString()),
      author: map['author']?.toString(),
      description: map['description']?.toString(),
      tags: _tags(map['tags']),
      rating: double.tryParse(map['rating']?.toString() ?? ''),
      status: map['status']?.toString(),
    );
  }

  /// 详情返回的条目可能只带局部字段（如只补了简介），缺的部分沿用列表页的值。
  MediaItem _mergeItem(MediaItem base, Map<Object?, Object?> raw) {
    final remoteId = raw['remoteId']?.toString();
    final title = raw['title']?.toString() ?? raw['name']?.toString();
    return MediaItem(
      sourceId: _id,
      remoteId: remoteId == null || remoteId.isEmpty ? base.remoteId : remoteId,
      type: MediaType.tryParse(raw['type']?.toString()) ?? base.type,
      title: title == null || title.isEmpty ? base.sourceTitle : title,
      url: resolveUrl(runtimeBaseUrl ?? '', raw['url']?.toString()) ?? base.url,
      coverUrl:
          resolveUrl(runtimeBaseUrl ?? '', raw['coverUrl']?.toString()) ??
          base.coverUrl,
      author: raw['author']?.toString() ?? base.sourceAuthor,
      description: raw['description']?.toString() ?? base.sourceDescription,
      tags: raw.containsKey('tags') ? _tags(raw['tags']) : base.tags,
      rating: double.tryParse(raw['rating']?.toString() ?? '') ?? base.rating,
      status: raw['status']?.toString() ?? base.status,
    );
  }

  List<Chapter> _toChapters(Object? raw, String baseUrl) {
    if (raw is! List) return const <Chapter>[];
    final chapters = <Chapter>[];
    var index = 0;
    for (final node in raw) {
      if (node is! Map<Object?, Object?>) continue;
      final remoteId =
          node['remoteId']?.toString() ?? node['url']?.toString() ?? '';
      if (remoteId.isEmpty) continue;
      final rawTitle =
          node['title']?.toString() ?? node['name']?.toString() ?? '';
      final title = rawTitle.isNotEmpty ? rawTitle : '第 ${index + 1} 话';
      chapters.add(
        Chapter(
          sourceId: _id,
          remoteId: remoteId,
          title: title,
          url:
              resolveUrl(baseUrl, node['url']?.toString()) ??
              node['url']?.toString(),
          number:
              double.tryParse(node['number']?.toString() ?? '') ??
              Chapter.parseNumber(title),
          sortIndex: index,
          volumeTitle: node['volumeTitle']?.toString(),
          releaseDate: DateTime.tryParse(node['releaseDate']?.toString() ?? ''),
          locked:
              node['locked'] == true || node['locked']?.toString() == 'true',
          sourceMetadata: descriptor.type == MediaType.anime
              ? SourceMetadata({
                  Chapter.generatedEpisodeTitle: rawTitle.isEmpty,
                })
              : null,
        ),
      );
      index++;
    }
    return chapters;
  }

  ChapterContent _toContent(Object? raw, {required String chapterUrl}) {
    if (raw is! Map<Object?, Object?>) return const ChapterContent();
    final playSources = <PlaySource>[];
    final rawPlay = raw['playSources'] ?? raw['play'];
    if (rawPlay is List) {
      for (final node in rawPlay) {
        if (node is! Map<Object?, Object?>) continue;
        final url = resolveUrl(chapterUrl, node['url']?.toString());
        if (url == null || url.isEmpty) continue;
        final name = node['name']?.toString();
        playSources.add(
          PlaySource(
            name: name == null || name.isEmpty ? '线路' : name,
            url: url,
            headers: {
              if (node['headers'] is Map)
                for (final e in (node['headers'] as Map).entries)
                  e.key.toString(): e.value.toString(),
            },
            webPage: node['webPage'] == true,
            unavailableVideoUrls: [
              for (final url
                  in (node['unavailableVideoUrls'] as List?) ?? const [])
                if (url is String) url,
            ],
          ),
        );
      }
    }
    return ChapterContent(
      images: _resolveList(raw['images'], chapterUrl),
      imageHeaders: {
        ...publicImageHeaders(rule.headers),
        ...publicImageHeaders(raw['headers']),
        ...publicImageHeaders(raw['imageHeaders']),
      },
      text: raw['text']?.toString(),
      html: raw['html']?.toString(),
      playSources: playSources,
      comments: [
        for (final value
            in raw['comments'] is List ? raw['comments'] as List : const [])
          ?ChapterComment.fromJson(value),
      ],
      commentMode: const {'merge', 'separate'}.contains(raw['commentMode'])
          ? raw['commentMode'] as String
          : null,
      danmakuUrl: resolveUrl(
        chapterUrl,
        (raw['danmakuUrl'] ?? raw['danmaku'])?.toString(),
      ),
    );
  }

  List<String> _resolveList(Object? raw, String baseUrl) {
    if (raw is! List) return const <String>[];
    final values = <String>[];
    for (final node in raw) {
      final resolved = resolveUrl(baseUrl, node?.toString());
      if (resolved != null && resolved.isNotEmpty) values.add(resolved);
    }
    return values;
  }

  List<String> _tags(Object? raw) {
    if (raw is List) {
      return <String>[
        for (final tag in raw)
          if (tag != null && tag.toString().trim().isNotEmpty)
            tag.toString().trim(),
      ];
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return <String>[
        for (final tag in raw.split(RegExp(r'[,，/\s]+')))
          if (tag.trim().isNotEmpty) tag.trim(),
      ];
    }
    return const <String>[];
  }
}

class _JsDetail {
  const _JsDetail({required this.item, required this.chapters});

  final MediaItem item;
  final List<Chapter> chapters;
}

/// 宿主桥实现：请求走 [SourceHttpClient]，解析复用 [HtmlSelector]。
class _JsHttpBridge implements JsHostBridge {
  _JsHttpBridge(this._source);

  final JsSource _source;
  static const _browser = MethodChannel('triomi/ios-js-runtime');

  @override
  Future<JsFetchResponse> fetch(JsFetchRequest request) async {
    final selector = request.webViewSelector;
    if (selector != null) return _render(request, selector);
    final response = await _source.http.send(
      SourceRequest(
        url: request.url,
        method: request.method,
        // 规则级请求头先铺底（如固定 Referer），单次请求的头覆盖它。
        headers: <String, String>{..._source.rule.headers, ...request.headers},
        body: request.body,
        bodyType: RequestBodyType.parse(request.bodyType),
      ),
      sourceId: _source._id,
    );
    return JsFetchResponse(
      status: response.statusCode,
      body: response.body,
      url: response.url,
    );
  }

  Future<JsFetchResponse> _render(
    JsFetchRequest request,
    String selector,
  ) async {
    SourceException failure(SourceErrorType type, String message) =>
        SourceException(sourceId: _source._id, type: type, message: message);
    if (!_source.rule.requiresHost.contains(SourceHostFeatures.webView) ||
        !SourceHostFeatures.supported.contains(SourceHostFeatures.webView)) {
      throw failure(SourceErrorType.permission, '网页读取需要声明并支持 js.webview.v1');
    }
    if (request.method != 'GET' ||
        request.body != null ||
        request.bodyType != null ||
        request.headers.isNotEmpty ||
        selector.trim().isEmpty ||
        selector.length > 512) {
      throw failure(SourceErrorType.parse, '网页读取只接受无请求头和正文的 GET，以及有效的 CSS 选择器');
    }
    final Uri url;
    final Uri origin;
    try {
      url = publicSourceWebsiteUri(request.url);
      origin = publicSourceWebsiteUri(_source.runtimeBaseUrl ?? '');
    } on FormatException {
      throw failure(SourceErrorType.permission, '网页读取只允许无凭据的来源 HTTPS 地址');
    }
    if (url.scheme != 'https' || url.origin != origin.origin) {
      throw failure(SourceErrorType.permission, '网页读取只允许来源自身的 HTTPS 地址');
    }
    // The broker binds the native page to the currently executing rule call.
    final context = Zone.current[#triomiIosRuleCall] as (String, String)?;
    if (context == null) {
      throw failure(SourceErrorType.permission, '当前没有可用的 iOS 规则会话');
    }
    try {
      final reply = await _browser.invokeMapMethod<String, Object?>(
        'renderPage',
        {
          'session': context.$1,
          'id': context.$2,
          'url': url.toString(),
          'selector': selector,
        },
      );
      return JsFetchResponse(
        status: reply!['status'] as int,
        body: reply['body'] as String,
        url: reply['url'] as String,
      );
    } on PlatformException catch (error) {
      throw failure(switch (error.code) {
        'rule_web_auth' => SourceErrorType.auth,
        'rule_web_rate' => SourceErrorType.rateLimited,
        'rule_web_missing' => SourceErrorType.notFound,
        'rule_web_timeout' => SourceErrorType.timeout,
        'rule_web_parse' => SourceErrorType.parse,
        'rule_web_permission' ||
        'rule_web_verification' => SourceErrorType.permission,
        _ => SourceErrorType.network,
      }, error.message ?? '无法读取网页');
    }
  }

  @override
  List<Map<String, String>> selectRows(
    String html,
    String selector,
    Map<Object?, Object?>? fields,
    String? baseUrl,
  ) {
    final document = html_parser.parse(html);
    final nodes = HtmlSelector.selectInDocument(document, selector);
    final specs = fields == null ? null : parseFields(fields);
    return <Map<String, String>>[
      for (final node in nodes) _row(node, specs, baseUrl),
    ];
  }

  @override
  String? selectValue(
    String html,
    String selector,
    String attr,
    String? baseUrl,
  ) => HtmlSelector.extract(
    html,
    FieldSpec(selector: selector, attr: attr, absolute: true),
    baseUrl: baseUrl,
  );

  @override
  List<String> selectValues(
    String html,
    String selector,
    String attr,
    String? baseUrl,
  ) => HtmlSelector.extractAll(
    html,
    FieldSpec(selector: selector, attr: attr, absolute: true),
    baseUrl: baseUrl,
  );

  Map<String, String> _row(
    HtmlNode node,
    Map<String, FieldSpec>? specs,
    String? baseUrl,
  ) {
    if (specs == null || specs.isEmpty) {
      return <String, String>{'text': node.value('text')?.trim() ?? ''};
    }
    final row = <String, String>{};
    for (final entry in specs.entries) {
      final value = HtmlSelector.extractWithin(
        node,
        entry.value,
        baseUrl: baseUrl,
      );
      if (value != null && value.isNotEmpty) row[entry.key] = value;
    }
    return row;
  }
}
