import '../../models/media_type.dart';
import '../../storage/preferences.dart';
import '../http_client.dart';
import '../js/js_runtime.dart';
import '../manga_mirror_source.dart';
import '../rule_schema.dart';
import 'jmcomic_client.dart';

class JmcomicJsSource extends MangaMirrorSource {
  static const _apiHostKey = 'sources.jmcomic.apiHost';

  static String? _readApiHost(Preferences preferences) {
    final value = preferences.get<Object?>(_apiHostKey);
    return value is String && jmFallbackHosts.contains(value) ? value : null;
  }

  factory JmcomicJsSource({
    required SourceRule rule,
    required JsRuntime runtime,
    required SourceHttpClient http,
    required Preferences preferences,
  }) {
    if (rule.descriptor.id != 'jmcomic' ||
        rule.descriptor.type != MediaType.manga ||
        rule.descriptor.nsfw != true ||
        !jmcomicMirrors.containsKey(rule.baseUrl)) {
      throw const RuleFormatException('JM 规则需要声明官方镜像和 NSFW 分级');
    }
    return JmcomicJsSource._(
      rule, runtime, JmcomicClient(http, apiHost: () => _readApiHost(preferences)),
      preferences,
    );
  }

  JmcomicJsSource._(
    SourceRule rule,
    JsRuntime runtime,
    this.client,
    Preferences preferences,
  ) : super(
        rule: rule,
        runtime: runtime,
        http: client,
        preferences: preferences,
        requestOptions: () => {'apiHost': _readApiHost(preferences)},
        mirrors: jmcomicMirrors,
      );
  final JmcomicClient client;

  String? get apiHost => _readApiHost(preferences);

  Future<void> setApiHost(String? host) async {
    if (host != null && !jmFallbackHosts.contains(host)) {
      throw ArgumentError('不支持此 JM API 线路');
    }
    if (host == apiHost) return;
    if (host == null) {
      await preferences.remove(_apiHostKey);
    } else {
      await preferences.set(_apiHostKey, host);
    }
    invalidateDetailCache();
  }

  @override
  void dispose() {
    client.close();
    super.dispose();
  }
}
