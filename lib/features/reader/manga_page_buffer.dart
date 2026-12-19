import 'dart:typed_data';

import '../../core/models/media_type.dart';
import '../../core/models/source_exception.dart';
import '../../core/source/http_client.dart';
import '../../core/source/mihon_image_bridge.dart';

/// Reader-session buffer. Keep the earliest upcoming pages, never evict them
/// to make room for speculative later pages. Nothing is written to disk.
class MangaPageBuffer {
  MangaPageBuffer({this.capacity = 48 * 1024 * 1024});

  final int capacity;
  final _pages = <(String, String, Map<String, String>), Uint8List>{};
  final _pending =
      <
        (String, String, Map<String, String>),
        (Future<Uint8List>, SourceRequestCancellation?)
      >{};
  SourceHttpClient? _client;
  int _bytes = 0;
  int _generation = 0;
  final _cooldowns = <String, (DateTime, SourceException)>{};

  void _use(SourceHttpClient client) {
    if (identical(client, _client)) return;
    _pages.clear();
    _pending.clear();
    _generation++;
    _bytes = 0;
    _client = client;
  }

  Future<Uint8List> load(
    SourceHttpClient client,
    String sourceId,
    String url, {
    SourceRequestCancellation? owner,
    Map<String, String> headers = const {},
  }) async {
    _use(client);
    final generation = _generation;
    final key = (sourceId, url, headers);
    final cached = owner == null ? _pages.remove(key) : _pages[key];
    if (cached != null) {
      if (owner == null) _bytes -= cached.length;
      return cached;
    }
    if (_cooldowns[sourceId] case final blocked?) {
      if (blocked.$1.isAfter(DateTime.now())) throw blocked.$2;
      _cooldowns.remove(sourceId);
    }
    if (_pending[key] case (final transfer, final previous)?) {
      try {
        final bytes = await transfer;
        if (owner == null && generation == _generation) {
          _bytes -= _pages.remove(key)?.length ?? 0;
        }
        return bytes;
      } catch (_) {
        if (owner != null ||
            previous?.cancelled != true ||
            generation != _generation) {
          rethrow;
        }
        return load(client, sourceId, url, headers: headers);
      }
    }
    Future<Uint8List> fetch() async {
      final native = await MihonImageBridge.tryLoadBytes(
        url,
        maxBytes: owner == null ? null : capacity - _bytes,
      );
      final result = native == null && owner != null
          ? await client.send(
              SourceRequest(
                url: url,
                headers: headers,
                responseBytes: true,
                maxResponseBytes: capacity - _bytes,
              ),
              sourceId: sourceId,
            )
          : null;
      if (result != null && !result.isSuccess) {
        throw SourceException(
          sourceId: sourceId,
          type: result.statusCode == 429
              ? SourceErrorType.rateLimited
              : SourceErrorType.network,
          statusCode: result.statusCode,
          retryAfter: SourceException.parseRetryAfter(
            result.headers['retry-after'],
          ),
        );
      }
      final data =
          native ??
          (owner == null
              ? await client.fetchBytes(
                  url,
                  sourceId: sourceId,
                  headers: headers,
                )
              : result?.bodyBytes);
      if (data == null || data.isEmpty) {
        throw SourceException(
          sourceId: sourceId,
          type: SourceErrorType.parse,
          message: '图片为空',
        );
      }
      final bytes = data is Uint8List ? data : Uint8List.fromList(data);
      if (owner != null &&
          !owner.cancelled &&
          generation == _generation &&
          bytes.length <= capacity - _bytes) {
        _pages[key] = bytes;
        _bytes += bytes.length;
      }
      return bytes;
    }

    Future<Uint8List> transfer() async {
      try {
        return await (owner == null ? fetch() : owner.run(fetch));
      } on SourceException catch (error) {
        if (generation == _generation &&
            (error.statusCode == 429 ||
                error.type == SourceErrorType.rateLimited ||
                error.retryAfter != null)) {
          final minimum = DateTime.now().add(const Duration(seconds: 30));
          final server = error.retryAfter;
          final until = server != null && server.isAfter(minimum)
              ? server
              : minimum;
          final previous = _cooldowns[sourceId];
          if (previous == null || until.isAfter(previous.$1)) {
            _cooldowns[sourceId] = (until, error);
          }
        }
        rethrow;
      } finally {
        if (generation == _generation) _pending.remove(key);
      }
    }

    final pending = transfer();
    _pending[key] = (pending, owner);
    return pending;
  }

  void retain(Set<(String, String)> keys) => _pages.removeWhere((key, bytes) {
    if (keys.contains((key.$1, key.$2))) return false;
    _bytes -= bytes.length;
    return true;
  });

  Future<bool> preload(
    SourceHttpClient client,
    String sourceId,
    String url,
    SourceRequestCancellation owner, {
    Map<String, String> headers = const {},
  }) async {
    if (owner.cancelled) return false;
    _use(client);
    final key = (sourceId, url, headers);
    if (_pages.containsKey(key)) return true;
    final uri = Uri.tryParse(url);
    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty) {
      return true;
    }
    if (_bytes >= capacity) return false;
    await load(client, sourceId, url, owner: owner, headers: headers);
    return !owner.cancelled && identical(client, _client);
  }
}
