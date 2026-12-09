import 'dart:async';
import 'dart:collection';

import '../models/media_type.dart';
import '../models/source_descriptor.dart';
import 'http_client.dart';
import 'source_api.dart';
import 'source_registry.dart';

/// Bounds queued work and prevents results from replaced adapters publishing.
final class SourceSearchRequests {
  static const parallelism = 4;
  final _waiters = Queue<Completer<void>>();
  final _owners = <String, SourceRequestCancellation>{};
  int _running = 0;

  void cancelAll() {
    for (final owner in _owners.values) {
      owner.cancel('搜索已取消');
    }
    _owners.clear();
  }

  Future<(SourceEntry, T)> run<T>({
    required String id,
    required MediaType type,
    required Future<SourceRegistrySnapshot> Function() snapshot,
    required Duration Function(SourceEntry) timeout,
    required Future<T> Function(SourceEntry, SearchProvider) search,
  }) async {
    _owners.remove(id)?.cancel('搜索已替换');
    final owner = _owners[id] = SourceRequestCancellation();
    void check() {
      if (owner.token.cancelError case final error?) throw error;
    }

    if (_running == parallelism) {
      final waiter = Completer<void>();
      _waiters.add(waiter);
      await Future.any<void>([waiter.future, owner.token.whenCancel.then<void>((_) {})]);
      if (_waiters.remove(waiter)) {
        check();
      }
    } else {
      _running++;
    }
    try {
      check();
      Future<SourceEntry> resolve() async {
        final entry = (await snapshot()).enabledEntries.where((entry) =>
          entry.descriptor.id == id && entry.descriptor.type == type &&
          entry.supports(SourceCapability.search) && entry.source is SearchProvider,
        ).firstOrNull;
        check();
        if (entry == null) throw StateError('来源已停用或不支持搜索');
        return entry;
      }

      final active = await Future.any<SourceEntry>([
        resolve(),
        owner.token.whenCancel.then((error) => throw error),
      ]);
      return await Future.any<(SourceEntry, T)>([owner.run(() async {
        final result = await search(active, active.source as SearchProvider);
        check();
        final current = await resolve();
        if (!current.sameRevisionAs(active)) throw StateError('来源已更新，请重试');
        return (active, result);
      }), owner.token.whenCancel.then((error) => throw error)]).timeout(timeout(active), onTimeout: () {
        owner.cancel('搜索超时');
        throw TimeoutException('搜索来源超时');
      });
    } finally {
      if (identical(_owners[id], owner)) _owners.remove(id);
      if (_waiters.isEmpty) {
        _running--;
      } else {
        _waiters.removeFirst().complete();
      }
    }
  }
}
