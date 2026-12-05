import 'dart:convert';

import '../models/media_type.dart';
import '../models/source_exception.dart';
import 'hls_playlist.dart';
import 'http_client.dart';

bool isHlsUri(Uri uri) {
  final path = uri.path.toLowerCase();
  return path.endsWith('.m3u8') || path.endsWith('.m3u');
}

bool isHlsMime(String? value) => const {
  'application/vnd.apple.mpegurl',
  'application/x-mpegurl',
  'audio/mpegurl',
  'audio/x-mpegurl',
}.contains(value?.split(';').first.trim().toLowerCase());

Map<String, String> mediaHeadersForOrigin(
  Map<String, String> headers,
  Uri origin,
  Uri target,
) => origin.origin == target.origin
    ? headers
    : {
        for (final e in headers.entries)
          if (!const {'cookie', 'authorization'}.contains(e.key.toLowerCase()))
            e.key: e.value,
      };

const hlsManifestByteLimit = 2 * 1024 * 1024;

/// Request just the manifest, with the same redirect and credential policy as
/// fragment transfers. Relative variants resolve against the final URI.
Future<HlsPlaylist> fetchHlsManifest({
  required SourceHttpClient http,
  required String sourceId,
  required Uri uri,
  required Future<Map<String, String>> Function(Uri) headersFor,
  Future<void> Function()? check,
  SourceRequestCancellation? cancellation,
}) async {
  for (var hop = 0; ; hop++) {
    await check?.call();
    final response = await http.send(
      SourceRequest(
        url: uri.toString(),
        headers: await headersFor(uri),
        followRedirects: false,
        checkStatus: false,
        cancellation: cancellation,
        responseBytes: true,
        maxResponseBytes: hlsManifestByteLimit,
      ),
      sourceId: sourceId,
    );
    final status = response.statusCode;
    if (const {301, 302, 303, 307, 308}.contains(status)) {
      final target = response.headers['location'];
      if (target == null || hop == 5) {
        throw SourceException(
          sourceId: sourceId,
          type: SourceErrorType.parse,
          message: 'HLS 重定向无效或次数过多',
        );
      }
      uri = resolveHlsUri(uri, target, sourceId);
      continue;
    }
    if (status < 200 || status >= 300) {
      throw SourceException(
        sourceId: sourceId,
        type: status == 429
            ? SourceErrorType.rateLimited
            : status == 401 || status == 403
            ? SourceErrorType.auth
            : SourceErrorType.network,
        message: 'HLS 列表 HTTP $status',
        statusCode: status,
        retryAfter: SourceException.parseRetryAfter(
          response.headers['retry-after'],
        ),
      );
    }
    final base = response.url.isEmpty
        ? uri
        : resolveHlsUri(uri, response.url, sourceId);
    return HlsPlaylist.parse(
      response.bodyBytes == null
          ? response.body
          : utf8.decode(response.bodyBytes!),
      base,
      sourceId: sourceId,
    );
  }
}
