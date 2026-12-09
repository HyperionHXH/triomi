import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

import '../../core/models/media_type.dart';
import '../../core/models/source_exception.dart';
import '../../core/source/kazumi_source.dart';

enum DiagnosticPhase {
  playerCatalog('player_catalog'),
  playerResolve('player_resolve'),
  playerPlayback('player_playback'),
  download('download'),
  sourceSearch('source_search');

  const DiagnosticPhase(this.code);

  final String code;
}

enum FailureDiagnosticCategory {
  auth('auth'),
  rateLimited('rate_limited'),
  timeout('timeout'),
  parse('parse'),
  permission('permission'),
  notFound('not_found'),
  network('network'),
  server('server'),
  client('client'),
  verification('verification'),
  sourceUnavailable('source_unavailable'),
  locked('locked'),
  storage('storage'),
  playback('playback'),
  cancelled('cancelled'),
  unknown('unknown');

  const FailureDiagnosticCategory(this.code);

  final String code;
}

enum DiagnosticRetryability {
  retryable('retryable'),
  nonRetryable('non_retryable');

  const DiagnosticRetryability(this.code);

  final String code;
}

/// Structured, credential-free failure diagnostic shared across player,
/// download, and source search failures.
///
/// Only five fixed fields are formatted: phase, safe source display name,
/// typed failure category, optional numeric HTTP status code, and retryability.
/// Raw exception text, URLs, and credentials are never stored or emitted.
class FailureDiagnostic {
  FailureDiagnostic({
    required this.phase,
    required String? sourceName,
    required this.category,
    int? statusCode,
    required this.retryability,
  }) : sourceName = sanitizeSourceDisplayName(sourceName),
       statusCode = _normalizeStatusCode(statusCode);

  final DiagnosticPhase phase;
  final String sourceName;
  final FailureDiagnosticCategory category;
  final int? statusCode;
  final DiagnosticRetryability retryability;

  String format() => [
    'phase: ${phase.code}',
    'source: $sourceName',
    'category: ${category.code}',
    'status: ${statusCode ?? 'none'}',
    'retryable: ${retryability.code}',
  ].join('\n');

  static String sanitizeSourceDisplayName(String? raw) {
    if (raw == null) return 'unknown';
    final cleaned = raw
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) return 'unknown';
    if (_looksUnsafeDisplayName(cleaned)) return 'unknown';
    if (cleaned.length <= 64) return cleaned;
    return cleaned.substring(0, 64).trim();
  }

  static FailureDiagnostic fromError({
    required DiagnosticPhase phase,
    required String? sourceName,
    Object? error,
    bool sourceUnavailable = false,
  }) {
    if (sourceUnavailable) {
      return FailureDiagnostic(
        phase: phase,
        sourceName: sourceName,
        category: FailureDiagnosticCategory.sourceUnavailable,
        retryability: DiagnosticRetryability.nonRetryable,
      );
    }
    if (error == null) {
      return FailureDiagnostic(
        phase: phase,
        sourceName: sourceName,
        category: phase == DiagnosticPhase.playerPlayback
            ? FailureDiagnosticCategory.playback
            : FailureDiagnosticCategory.unknown,
        retryability: phase == DiagnosticPhase.playerPlayback
            ? DiagnosticRetryability.retryable
            : DiagnosticRetryability.nonRetryable,
      );
    }
    if (error is KazumiVerificationRequired) {
      return FailureDiagnostic(
        phase: phase,
        sourceName: sourceName,
        category: FailureDiagnosticCategory.verification,
        retryability: DiagnosticRetryability.nonRetryable,
      );
    }
    if (error is SourceException) {
      final status = _normalizeStatusCode(
        error.statusCode ?? _extractStatusCode(error.message),
      );
      final category = _categoryFromSourceException(error, status);
      return FailureDiagnostic(
        phase: phase,
        sourceName: sourceName,
        category: category,
        statusCode: status,
        retryability: _retryabilityFor(category, status, phase: phase),
      );
    }
    if (error is DioException) {
      final status = _normalizeStatusCode(error.response?.statusCode);
      final category = switch (error.type) {
        DioExceptionType.cancel => FailureDiagnosticCategory.cancelled,
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => FailureDiagnosticCategory.timeout,
        _ =>
          status != null
              ? _categoryFromStatus(status)
              : FailureDiagnosticCategory.network,
      };
      return FailureDiagnostic(
        phase: phase,
        sourceName: sourceName,
        category: category,
        statusCode: status,
        retryability: _retryabilityFor(category, status, phase: phase),
      );
    }
    if (error is TimeoutException) {
      return FailureDiagnostic(
        phase: phase,
        sourceName: sourceName,
        category: FailureDiagnosticCategory.timeout,
        retryability: DiagnosticRetryability.retryable,
      );
    }
    if (error is SocketException) {
      return FailureDiagnostic(
        phase: phase,
        sourceName: sourceName,
        category: FailureDiagnosticCategory.network,
        retryability: DiagnosticRetryability.retryable,
      );
    }
    if (error is FileSystemException) {
      return FailureDiagnostic(
        phase: phase,
        sourceName: sourceName,
        category: FailureDiagnosticCategory.storage,
        retryability: DiagnosticRetryability.nonRetryable,
      );
    }
    if (error is FormatException) {
      return FailureDiagnostic(
        phase: phase,
        sourceName: sourceName,
        category: FailureDiagnosticCategory.parse,
        retryability: DiagnosticRetryability.nonRetryable,
      );
    }
    // Classify from raw text only to pick a typed enum + numeric status;
    // never retain or emit the text itself.
    final raw = '$error';
    final status = _extractStatusCode(raw);
    final category = _categoryFromText(raw, status: status, phase: phase);
    return FailureDiagnostic(
      phase: phase,
      sourceName: sourceName,
      category: category,
      statusCode: status,
      retryability: _retryabilityFor(category, status, phase: phase),
    );
  }

  static FailureDiagnostic fromPlaybackMessage({
    required String? sourceName,
    required String message,
    DiagnosticPhase phase = DiagnosticPhase.playerPlayback,
    bool sourceUnavailable = false,
  }) {
    if (sourceUnavailable) {
      return FailureDiagnostic(
        phase: phase,
        sourceName: sourceName,
        category: FailureDiagnosticCategory.sourceUnavailable,
        retryability: DiagnosticRetryability.nonRetryable,
      );
    }
    final status = _extractStatusCode(message);
    final category = _categoryFromText(message, status: status, phase: phase);
    return FailureDiagnostic(
      phase: phase,
      sourceName: sourceName,
      category: category,
      statusCode: status,
      retryability: _retryabilityFor(category, status, phase: phase),
    );
  }

  static FailureDiagnostic fromDownload({
    required String? sourceName,
    required String sourceId,
    String? errorMessage,
    bool scheduledRetry = false,
  }) {
    final status = _extractStatusCode(errorMessage);
    final category = _categoryFromText(
      errorMessage ?? '',
      status: status,
      phase: DiagnosticPhase.download,
    );
    final retryability = sourceId == 'local-comic'
        ? DiagnosticRetryability.nonRetryable
        : scheduledRetry
        ? DiagnosticRetryability.retryable
        : _retryabilityFor(category, status, phase: DiagnosticPhase.download);
    return FailureDiagnostic(
      phase: DiagnosticPhase.download,
      sourceName: sourceName,
      category: category,
      statusCode: status,
      retryability: retryability,
    );
  }

  static bool _looksUnsafeDisplayName(String value) {
    if (RegExp(r'[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(value)) return true;
    if (RegExp(
      r'^(?:https?|ftp|wss?|file):|^www\.',
      caseSensitive: false,
    ).hasMatch(value)) {
      return true;
    }
    if (RegExp(r'\S+:\S+@|[^\s@]+@[^\s@]+\.[^\s@]+').hasMatch(value)) {
      return true;
    }
    if (RegExp(r'[?&][a-zA-Z0-9_.-]+=').hasMatch(value)) return true;
    if (RegExp(
      r'(?:\b[a-zA-Z0-9-]+\.[a-zA-Z]{2,}|\b(?:\d{1,3}\.){3}\d{1,3})(?:[:/]|\b)',
    ).hasMatch(value)) {
      return true;
    }
    if (RegExp(
      r'^[a-zA-Z]:\\|^/(?:Users|home|data|var|tmp|storage)/',
    ).hasMatch(value)) {
      return true;
    }
    if (RegExp(
      r'\b(?:bearer|basic|authorization|cookie|set-cookie|token|password|passwd|secret|apikey|api_key|session|jwt|credential)\b|-----begin',
      caseSensitive: false,
    ).hasMatch(value)) {
      return true;
    }
    if (RegExp(
      r'\b(?:exception|stacktrace|bad state|stateerror|formatexception|socketexception|dioexception)\b',
      caseSensitive: false,
    ).hasMatch(value)) {
      return true;
    }
    return false;
  }

  static int? _normalizeStatusCode(int? code) =>
      code != null && code >= 100 && code <= 599 ? code : null;

  static int? _extractStatusCode(String? text) {
    if (text == null || text.isEmpty) return null;
    final match = RegExp(
      r'\b(?:http(?:/\d(?:\.\d)?)?|status(?:\s+code)?|error)\s*[:=]?\s*([1-5]\d\d)\b',
      caseSensitive: false,
    ).firstMatch(text);
    if (match == null) return null;
    return _normalizeStatusCode(int.tryParse(match.group(1)!));
  }

  static FailureDiagnosticCategory _categoryFromSourceException(
    SourceException error,
    int? status,
  ) {
    final text = (error.message ?? '').toLowerCase();
    if (RegExp(r'captcha|challenge|cloudflare|站点验证|网站验证').hasMatch(text)) {
      return FailureDiagnosticCategory.verification;
    }
    if (RegExp(r'锁定|付费|解锁').hasMatch(text)) {
      return FailureDiagnosticCategory.locked;
    }
    if (RegExp(r'来源已停用|来源已移除|来源不可用|播放来源已停用').hasMatch(text)) {
      return FailureDiagnosticCategory.sourceUnavailable;
    }
    return switch (error.type) {
      SourceErrorType.auth => FailureDiagnosticCategory.auth,
      SourceErrorType.rateLimited => FailureDiagnosticCategory.rateLimited,
      SourceErrorType.timeout => FailureDiagnosticCategory.timeout,
      SourceErrorType.parse => FailureDiagnosticCategory.parse,
      SourceErrorType.permission => FailureDiagnosticCategory.permission,
      SourceErrorType.notFound => FailureDiagnosticCategory.notFound,
      SourceErrorType.network =>
        status != null
            ? _categoryFromStatus(status)
            : FailureDiagnosticCategory.network,
    };
  }

  static FailureDiagnosticCategory _categoryFromStatus(int status) =>
      switch (status) {
        401 || 403 => FailureDiagnosticCategory.auth,
        404 || 410 => FailureDiagnosticCategory.notFound,
        408 => FailureDiagnosticCategory.timeout,
        429 => FailureDiagnosticCategory.rateLimited,
        >= 500 && <= 599 => FailureDiagnosticCategory.server,
        >= 400 && <= 499 => FailureDiagnosticCategory.client,
        _ => FailureDiagnosticCategory.network,
      };

  static FailureDiagnosticCategory _categoryFromText(
    String raw, {
    required int? status,
    required DiagnosticPhase phase,
  }) {
    final text = raw.toLowerCase();
    if (RegExp(r'锁定|付费|解锁|locked').hasMatch(text)) {
      return FailureDiagnosticCategory.locked;
    }
    if (RegExp(r'来源已停用|来源已移除|来源不可用|无目录能力|不支持搜索').hasMatch(text)) {
      return FailureDiagnosticCategory.sourceUnavailable;
    }
    if (RegExp(r'captcha|challenge|cloudflare|站点验证|网站验证').hasMatch(text)) {
      return FailureDiagnosticCategory.verification;
    }
    if (status != null) return _categoryFromStatus(status);
    if (RegExp(r'超时|timeout|timed out').hasMatch(text)) {
      return FailureDiagnosticCategory.timeout;
    }
    if (RegExp(r'登录|登陆|未授权|unauthorized|forbidden|auth').hasMatch(text)) {
      return FailureDiagnosticCategory.auth;
    }
    if (RegExp(r'权限|permission').hasMatch(text)) {
      return FailureDiagnosticCategory.permission;
    }
    if (RegExp(r'频繁|rate\s*limit').hasMatch(text)) {
      return FailureDiagnosticCategory.rateLimited;
    }
    if (RegExp(r'不存在|已移除|not\s*found').hasMatch(text)) {
      return FailureDiagnosticCategory.notFound;
    }
    if (RegExp(r'解析|正文为空|选择器|parse|format|codec|decode').hasMatch(text)) {
      return FailureDiagnosticCategory.parse;
    }
    if (RegExp(r'空间|磁盘|存储|storage|filesystem').hasMatch(text)) {
      return FailureDiagnosticCategory.storage;
    }
    if (RegExp(r'取消|cancel').hasMatch(text)) {
      return FailureDiagnosticCategory.cancelled;
    }
    if (RegExp(
      r'网络|socket|dns|tls|ssl|connect|handshake|eof|reset|broken pipe|network',
    ).hasMatch(text)) {
      return FailureDiagnosticCategory.network;
    }
    if (phase == DiagnosticPhase.playerPlayback) {
      return FailureDiagnosticCategory.playback;
    }
    return FailureDiagnosticCategory.unknown;
  }

  static DiagnosticRetryability _retryabilityFor(
    FailureDiagnosticCategory category,
    int? status, {
    required DiagnosticPhase phase,
  }) {
    if (status != null) {
      if (status == 408 || status == 429 || (status >= 500 && status <= 599)) {
        return DiagnosticRetryability.retryable;
      }
      if (status >= 400 && status <= 499) {
        return DiagnosticRetryability.nonRetryable;
      }
    }
    return switch (category) {
      FailureDiagnosticCategory.network ||
      FailureDiagnosticCategory.timeout ||
      FailureDiagnosticCategory.rateLimited ||
      FailureDiagnosticCategory.server => DiagnosticRetryability.retryable,
      FailureDiagnosticCategory.playback => DiagnosticRetryability.retryable,
      _ =>
        phase == DiagnosticPhase.playerPlayback &&
                category == FailureDiagnosticCategory.unknown
            ? DiagnosticRetryability.retryable
            : DiagnosticRetryability.nonRetryable,
    };
  }
}
