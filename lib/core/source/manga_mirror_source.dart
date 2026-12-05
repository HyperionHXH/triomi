import '../models/media_type.dart';
import '../storage/preferences.dart';
import 'js/js_source.dart';
import 'rule_schema.dart';

const jmcomicMirrors = {
  'https://18comic.vip': '主站 1',
  'https://18comic.ink': '主站 2',
  'https://jmcomic-zzz.one': '东南亚线路 1',
  'https://jmcomic-zzz.org': '东南亚线路 2',
};

const wnacgMirrors = {
  'https://www.wnacg.buzz': '原线路',
  'https://www.wn07.cfd': '主线路',
  'https://www.wn07.shop': '备用线路 1',
  'https://www.wn06.cfd': '备用线路 2',
  'https://www.wn06.shop': '备用线路 3',
};

bool supportsWnacgMirrors(SourceRule rule) =>
    rule.descriptor.id == 'wnacg' &&
    rule.descriptor.type == MediaType.manga &&
    rule.descriptor.nsfw == true &&
    wnacgMirrors.containsKey(rule.baseUrl);

/// The installed rule and its identity stay unchanged. Only this source's
/// runtime origin changes; users cannot supply arbitrary hosts or credentials.
class MangaMirrorSource extends JsSource {
  MangaMirrorSource({
    required super.rule,
    required super.runtime,
    required super.http,
    super.requestOptions,
    required this.preferences,
    required this.mirrors,
  });

  final Preferences preferences;
  final Map<String, String> mirrors;

  String get _key => 'sources.${rule.descriptor.id}.webMirror';

  @override
  String get runtimeBaseUrl {
    final saved = preferences.get<Object?>(_key);
    return saved is String && mirrors.containsKey(saved) ? saved : rule.baseUrl;
  }

  Future<void> setMirror(String origin) async {
    if (!mirrors.containsKey(origin)) {
      throw ArgumentError('不支持此来源线路');
    }
    if (origin == runtimeBaseUrl) return;
    await preferences.set(_key, origin);
    invalidateDetailCache();
  }

  /// Rewrite a persisted website link only if it is from a known mirror.
  String websiteUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.userInfo.isNotEmpty ||
        uri.port != 443 ||
        !mirrors.containsKey(uri.origin)) {
      return url;
    }
    final host = Uri.parse(runtimeBaseUrl).host;
    return uri.host == host ? url : uri.replace(host: host).toString();
  }
}
