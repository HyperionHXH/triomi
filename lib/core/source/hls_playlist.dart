import '../models/media_type.dart';
import '../models/source_exception.dart';

Uri resolveHlsUri(Uri base, String location, String sourceId) {
  final uri = base.resolve(location.trim());
  if (!const {'http', 'https'}.contains(uri.scheme) ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      (base.scheme == 'https' && uri.scheme != 'https')) {
    throw SourceException(
      sourceId: sourceId,
      type: SourceErrorType.parse,
      message: 'HLS 地址无效或发生 HTTPS 降级',
    );
  }
  return uri;
}

class HlsVariant {
  const HlsVariant({required this.uri, required this.bandwidth, this.height});
  final Uri uri;
  final int bandwidth;
  final int? height;
}

/// One independently cached resource; byte ranges become complete local files.
class HlsResource {
  const HlsResource(this.uri, {this.offset, this.length});
  final Uri uri;
  final int? offset, length;
  String get identity => '$uri|${offset ?? ''}|${length ?? ''}';
}

class HlsPlaylist {
  const HlsPlaylist({
    required this.uri,
    this.variants = const [],
    this.segments = const [],
    this.initSegment,
    this.encrypted = false,
    this.resources = const [],
    this.localLines = const [],
    this.complete = false,
    this.externalRenditions = false,
  });
  final Uri uri;
  final List<HlsVariant> variants;
  final List<Uri> segments;
  final Uri? initSegment;
  final bool encrypted, complete, externalRenditions;
  final List<HlsResource> resources;

  /// Tags plus resource placeholders, never network addresses in offline output.
  final List<String> localLines;
  bool get isMaster => variants.isNotEmpty;
  bool get isFragmentedMp4 => initSegment != null;
  Uri? get bestVariant => selectVariant()?.uri;

  /// Only variants that can be opened independently without losing renditions.
  Map<int, HlsVariant> get independentVideoVariants {
    if (externalRenditions || encrypted) return const {};
    final found = <int, HlsVariant>{};
    for (final variant in variants) {
      final height = variant.height;
      if (height != null &&
          (found[height]?.bandwidth ?? -1) < variant.bandwidth) {
        found[height] = variant;
      }
    }
    return found;
  }

  /// Prefer the exact height, then the closest lower height (or lowest above).
  /// Unlabelled masters retain their original highest-bandwidth behavior.
  HlsVariant? selectVariant([int? preferredHeight]) {
    HlsVariant? best;
    for (final candidate in variants) {
      final current = best;
      if (current == null || _prefer(candidate, current, preferredHeight)) {
        best = candidate;
      }
    }
    return best;
  }

  static bool _prefer(HlsVariant a, HlsVariant b, int? target) {
    final h = a.height;
    final other = b.height;
    if (target != null && h != other) {
      if (h == null) return false;
      if (other == null) return true;
      if ((h <= target) != (other <= target)) return h <= target;
      return h <= target ? h > other : h < other;
    }
    return a.bandwidth > b.bandwidth;
  }

  static bool looksLikeHls(String body) =>
      body.trimLeft().startsWith('#EXTM3U');
  String offline(Map<String, String> files) => localLines
      .map((line) {
        final marker = RegExp(r'@RESOURCE:(\d+)@');
        return line.replaceAllMapped(
          marker,
          (m) => files[resources[int.parse(m[1]!)].identity]!,
        );
      })
      .join('\n');

  static HlsPlaylist parse(String body, Uri base, {String sourceId = ''}) {
    Never fail(String text) => throw SourceException(
      sourceId: sourceId,
      type: SourceErrorType.parse,
      message: text,
    );
    if (!looksLikeHls(body)) fail('不是有效的 HLS 播放列表（缺少 #EXTM3U）');
    final variants = <HlsVariant>[];
    final segments = <Uri>[];
    final resources = <HlsResource>[];
    final local = <String>[];
    Uri? init;
    var encrypted = false,
        nextVariant = false,
        complete = false,
        external = false;
    var bandwidth = 0;
    int? height;
    int? rangeLength, rangeOffset;
    Uri? previousRangeUri;
    var previousRangeEnd = 0;
    Uri resolve(String value) => resolveHlsUri(base, value, sourceId);

    HlsResource range(Uri uri, String value, {bool map = false}) {
      final parts = value.split('@');
      final length = int.tryParse(parts.first);
      final explicit = parts.length == 2 ? int.tryParse(parts.last) : null;
      if (length == null ||
          length <= 0 ||
          parts.length > 2 ||
          (parts.length == 2 && (explicit == null || explicit < 0))) {
        fail('HLS BYTERANGE 无效');
      }
      if (explicit == null && (map || previousRangeUri != uri)) {
        fail('HLS 隐式 BYTERANGE 缺少同文件前段');
      }
      final offset = explicit ?? previousRangeEnd;
      if (!map) {
        previousRangeUri = uri;
        previousRangeEnd = offset + length;
      }
      return HlsResource(uri, offset: offset, length: length);
    }

    String add(HlsResource resource) {
      final index = resources.length;
      resources.add(resource);
      return '@RESOURCE:$index@';
    }

    for (final raw in body.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      if (!line.startsWith('#')) {
        final uri = resolve(line);
        if (nextVariant) {
          variants.add(
            HlsVariant(uri: uri, bandwidth: bandwidth, height: height),
          );
          nextVariant = false;
        } else {
          segments.add(uri);
          final resource = rangeLength == null
              ? HlsResource(uri)
              : range(
                  uri,
                  '$rangeLength${rangeOffset == null ? '' : '@$rangeOffset'}',
                );
          if (rangeLength == null) {
            previousRangeUri = null;
            previousRangeEnd = 0;
          }
          rangeLength = null;
          rangeOffset = null;
          local.add(add(resource));
        }
      } else if (line.startsWith('#EXT-X-STREAM-INF:')) {
        if (nextVariant) fail('HLS 画质档位缺少地址');
        nextVariant = true;
        bandwidth = int.tryParse(_attribute(line, 'BANDWIDTH') ?? '') ?? 0;
        final resolution = _attribute(line, 'RESOLUTION');
        final dimensions = _resolution.firstMatch(resolution ?? '');
        final width = dimensions == null ? null : int.tryParse(dimensions[1]!);
        final parsedHeight = dimensions == null
            ? null
            : int.tryParse(dimensions[2]!);
        height =
            width != null &&
                width > 0 &&
                parsedHeight != null &&
                parsedHeight > 0 &&
                parsedHeight <= 16384
            ? parsedHeight
            : null;
      } else if (line.startsWith('#EXT-X-I-FRAME-STREAM-INF:')) {
        // Trick-play indexes are not full audiovisual renditions.
      } else if (line.startsWith('#EXT-X-MEDIA:')) {
        external |= _attribute(line, 'URI') != null;
      } else if (line.startsWith('#EXT-X-MAP:')) {
        final address = _attribute(line, 'URI');
        if (address == null || address.isEmpty) fail('HLS 初始化段没有 URI');
        init = resolve(address);
        final bytes = _attribute(line, 'BYTERANGE');
        final resource = bytes == null
            ? HlsResource(init)
            : range(init, bytes, map: true);
        local.add('#EXT-X-MAP:URI="${add(resource)}"');
      } else if (line.startsWith('#EXT-X-BYTERANGE:')) {
        final value = line.substring('#EXT-X-BYTERANGE:'.length).split('@');
        rangeLength = int.tryParse(value.first);
        rangeOffset = value.length == 2 ? int.tryParse(value.last) : null;
        if (rangeLength == null ||
            rangeLength <= 0 ||
            value.length > 2 ||
            (value.length == 2 && (rangeOffset == null || rangeOffset < 0))) {
          fail('HLS BYTERANGE 无效');
        }
      } else if (line.startsWith('#EXT-X-KEY:') ||
          line.startsWith('#EXT-X-SESSION-KEY:')) {
        encrypted |= (_attribute(line, 'METHOD') ?? '').toUpperCase() != 'NONE';
      } else {
        if (line == '#EXT-X-ENDLIST') complete = true;
        // URI-bearing extension tags are not silently copied into offline files.
        if (_attribute(line, 'URI') != null) fail('HLS 包含尚不支持的外部资源标签');
        local.add(line);
      }
    }
    if (variants.isEmpty && segments.isEmpty) {
      fail('HLS 播放列表里没有分段（也无法识别为多码率列表）');
    }
    if (nextVariant || rangeLength != null) fail('HLS 播放列表结尾不完整');
    return HlsPlaylist(
      uri: base,
      variants: variants,
      segments: segments,
      initSegment: init,
      encrypted: encrypted,
      complete: complete,
      externalRenditions: external,
      resources: resources,
      localLines: local,
    );
  }

  static final _resolution = RegExp(r'^(\d+)[xX](\d+)$');

  static final _attributes = RegExp(
    r'(?:^|,)\s*([A-Z0-9-]+)\s*=\s*(?:"([^"]*)"|([^,]*))',
    caseSensitive: false,
  );

  static String? _attribute(String line, String name) {
    final start = line.indexOf(':') + 1;
    if (start == 0) return null;
    for (final match in _attributes.allMatches(line.substring(start))) {
      if (match[1]!.toUpperCase() == name) return match[2] ?? match[3]!.trim();
    }
    return null;
  }
}
