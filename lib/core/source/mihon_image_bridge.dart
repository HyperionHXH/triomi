import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'http_client.dart';

typedef MihonImageLoader = Future<Map<String, Object?>> Function();

/// Owns every lazy URL returned for one chapter. Readers can transfer a
/// warm chapter into the active slot without expiring its registered URLs.
final class MihonImageLease {
  static final _cleanup = Finalizer<List<String>>((paths) {
    for (final path in paths) {
      MihonImageBridge._remove(path);
    }
  });
  final _paths = <String>[];
  bool _closed = false;

  MihonImageLease() {
    _cleanup.attach(this, _paths, detach: this);
  }

  Future<String> register(String key, MihonImageLoader loader) async {
    if (_closed) throw StateError('图片会话已关闭');
    final url = await MihonImageBridge.register(
      '${MihonImageBridge._nextId++}-$key',
      loader,
    );
    final path = Uri.parse(url).path;
    MihonImageBridge._identities[path] = key;
    if (_closed) {
      MihonImageBridge._remove(path);
      throw StateError('图片会话已关闭');
    }
    _paths.add(path);
    return url;
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _cleanup.detach(this);
    for (final path in _paths) {
      MihonImageBridge._remove(path);
    }
    _paths.clear();
  }
}

/// The reader and downloader consume HTTP images. This loopback-only bridge
/// defers the native plugin request until a page is visible and streams the
/// host's cached file without passing full image bytes over MethodChannel.
abstract final class MihonImageBridge {
  static Future<HttpServer>? _server;
  static int _nextId = 0;
  static final _token = List.generate(
    24,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  static final _loaders = <String, MihonImageLoader>{};
  static final _pending = <String, Future<Map<String, Object?>>>{};
  static final _identities = <String, String>{};

  static void _remove(String path) {
    _loaders.remove(path);
    _identities.remove(path);
  }

  /// The URL carries an ephemeral lease. Checkpoints use the source's hashed
  /// image identity instead, so reopening a chapter can reuse verified pages.
  static String checkpointIdentity(String url) {
    final uri = Uri.tryParse(url);
    if (uri?.host != '127.0.0.1' || uri?.scheme != 'http') return url;
    return _identities[uri!.path] ?? url;
  }

  static Future<String> register(String key, MihonImageLoader loader) async {
    final Future<HttpServer> pending =
        _server ?? Zone.root.run<Future<HttpServer>>(_start);
    _server = pending;
    final server = await pending;
    final path = '/$_token/$key';
    _loaders[path] = loader;
    return 'http://127.0.0.1:${server.port}$path';
  }

  /// Preserve the request owner and structured upstream errors across the host
  /// seam, rather than fetching the same bytes over loopback HTTP.
  static Future<File?> tryLoadFile(String value) async {
    final uri = Uri.tryParse(value);
    final server = _server;
    if (server == null ||
        uri == null ||
        uri.scheme != 'http' ||
        uri.host != '127.0.0.1' ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      return null;
    }
    if (uri.port != (await server).port) return null;
    final loader = _loaders[uri.path];
    if (loader == null) return null;
    final cancellation = SourceRequestCancellation.current;
    if (cancellation?.cancelled == true) throw cancellation!.token.cancelError!;
    final result = await loader();
    if (cancellation?.cancelled == true) throw cancellation!.token.cancelError!;
    final path = result['filePath'];
    if (path is! String) throw StateError('Missing plugin image file');
    return File(path);
  }

  static Future<List<int>?> tryLoadBytes(String value, {int? maxBytes}) async {
    final file = await tryLoadFile(value);
    if (file == null) return null;
    final cancellation = SourceRequestCancellation.current;
    if (maxBytes != null && await file.length() > maxBytes) {
      throw const FormatException('图片超过预读预算');
    }
    final bytes = await file.readAsBytes();
    if (cancellation?.cancelled == true) throw cancellation!.token.cancelError!;
    return bytes;
  }

  static Future<HttpServer> _start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) => unawaited(_serve(request)));
    return server;
  }

  static Future<void> _serve(HttpRequest request) async {
    try {
      final loader = _loaders[request.uri.path];
      if (loader == null || !['GET', 'HEAD'].contains(request.method)) {
        request.response.statusCode = HttpStatus.notFound;
        return;
      }
      final path = request.uri.path;
      final future = _pending.putIfAbsent(path, loader);
      Map<String, Object?> result;
      try {
        result = await future;
      } finally {
        if (identical(_pending[path], future)) {
          unawaited(_pending.remove(path));
        }
      }
      final filePath = result['filePath'];
      if (filePath is! String) throw StateError('Missing plugin image file');
      final file = File(filePath);
      request.response.headers.contentType = ContentType.parse(
        '${result['mime'] ?? 'image/jpeg'}',
      );
      request.response.contentLength = await file.length();
      if (request.method == 'GET') {
        await request.response.addStream(file.openRead());
      }
    } catch (_) {
      request.response.statusCode = HttpStatus.badGateway;
    } finally {
      try {
        await request.response.close();
      } on IOException {
        // A disposed image widget may have closed its connection already.
      }
    }
  }
}
