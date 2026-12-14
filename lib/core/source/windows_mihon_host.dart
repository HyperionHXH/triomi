import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'http_client.dart' show SourceRequestCancellation;
import 'suwayomi_client.dart';

class WindowsMihonInstallationIssue {
  const WindowsMihonInstallationIssue(
    this.message, {
    this.requiresReinstall = false,
  });
  final String message;
  final bool requiresReinstall;
}

/// App-owned desktop host, not a connection to a user's external Suwayomi.
/// The Windows job owns the JVM; credentials/port never enter portable records.
class WindowsMihonHost {
  WindowsMihonHost._();
  static final instance = WindowsMihonHost._();
  static const _channel = MethodChannel('triomi/platform');
  static const _serverHash =
      'af9feb20af9d7ebe9e30769e6c6ebc7fc7ab1c447388d42e0280b1da5fe07bfd';
  late Directory _root;
  late Directory _payload;
  final _records = <String, Map<String, Object?>>{};
  Future<void>? _prepared, _runtime;
  Future<SuwayomiClient>? _started, _connecting;
  Future<void> _tail = Future.value(), _saving = Future.value();
  RandomAccessFile? _lock;
  String _proxy = '';
  final _requests = SuwayomiRequestRegistry();

  /// Presence is not execution/trust verification. This read-only check keeps
  /// historical UI metadata from hiding the reinstall action after data loss.
  static Future<WindowsMihonInstallationIssue?> installationIssue(
    String package, {
    required Directory root,
  }) async {
    const missing = WindowsMihonInstallationIssue(
      '桌面扩展安装原件或本机状态缺失，需重新安装；保留书架、历史与原启用偏好。',
      requiresReinstall: true,
    );
    try {
      final state = File(p.join(root.path, 'state.json'));
      final raw = jsonDecode(await state.readAsString());
      final record = raw is Map ? raw[package] : null;
      if (record is! Map) return missing;
      final apk = record['stagedPath'];
      final jar = record['desktopJarPath'];
      final runtimeFile = record['runtimeFile'];
      if (apk is! String ||
          await File(apk).length() == 0 ||
          jar != null && (jar is! String || await File(jar).length() == 0) ||
          runtimeFile is! String ||
          p.basename(runtimeFile) != runtimeFile ||
          await File(p.join(root.path, 'extensions', runtimeFile)).length() ==
              0) {
        return missing;
      }
      return null;
    } on FileSystemException catch (error) {
      // Only an explicit not-found error proves missing bytes. Permissions or
      // transient I/O failures must not be presented as a removed installation.
      if (error.osError?.errorCode == 2 || error.osError?.errorCode == 3) {
        return missing;
      }
      return const WindowsMihonInstallationIssue(
        '无法读取桌面扩展安装原件，当前不可用；请检查文件权限后重试。',
      );
    } on FormatException {
      return const WindowsMihonInstallationIssue(
        '桌面扩展本机安装状态损坏，需重新安装；不会从历史元数据恢复执行信任。',
        requiresReinstall: true,
      );
    }
  }

  /// A local HTTP 500 cannot distinguish bytecode errors from site/auth errors.
  /// Only valid source identities are required here; filters may need settings.
  static Future<Map<String, Object?>> probeSourceFilters(
    SuwayomiClient client,
    List<Map<String, Object?>> sources, {
    Duration budget = const Duration(seconds: 15),
  }) async {
    final identities = <String>{};
    for (final source in sources) {
      final id = source['id'];
      if (id is! String ||
          !RegExp(r'^-?\d+$').hasMatch(id) ||
          !identities.add(id) ||
          source['name'] is! String ||
          (source['name'] as String).isEmpty ||
          source['lang'] is! String) {
        throw StateError('桌面兼容运行时返回无效的来源结构，拒绝加载');
      }
    }
    if (sources.isEmpty) throw StateError('桌面兼容运行时未能加载此扩展的来源');
    final deadline = DateTime.now().add(budget);
    final probes = <Map<String, Object?>>[];
    for (final source in sources) {
      final remaining = deadline.difference(DateTime.now());
      var passed = false;
      if (remaining > Duration.zero) {
        final owner = SourceRequestCancellation();
        try {
          final result = await owner
              .run(
                () => client.request(
                  sourceId: source['id'] as String,
                  operation: 'filters',
                ),
              )
              .timeout(remaining);
          passed = result['ok'] == true;
        } on Object {
          // Network-dependent filters can throw before settings are supplied.
          // Do not infer a verifier error from the local API's generic failure.
        } finally {
          owner.cancel();
        }
      }
      probes.add({
        'sourceId': source['id'],
        'status': passed ? 'passed' : 'unknown',
      });
    }
    return {
      'filterProbe': probes.every((probe) => probe['status'] == 'passed')
          ? 'passed'
          : 'unknown',
      'filterProbeSources': probes,
    };
  }

  Future<void> configureProxy(String value) => _mutate(() async {
    final uri = value.isEmpty ? null : Uri.tryParse(value);
    if (value.isNotEmpty &&
        (uri == null ||
            uri.scheme != 'http' ||
            uri.host.isEmpty ||
            uri.userInfo.isNotEmpty ||
            !uri.hasPort ||
            uri.port < 1 ||
            uri.port > 65535 ||
            uri.hasQuery ||
            uri.hasFragment ||
            uri.path.isNotEmpty && uri.path != '/')) {
      throw const FormatException('桌面扩展代理必须是无账号、无路径的HTTP主机与端口');
    }
    if (_proxy == value) return;
    if (_started != null || _connecting != null) await _stopClient();
    _proxy = value;
  });

  Future<T> _mutate<T>(Future<T> Function() action) {
    final result = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        result.complete(await action());
      } catch (error, stack) {
        result.completeError(error, stack);
      }
    });
    return result.future;
  }

  Future<void> _prepare() => _prepared ??= () async {
    _root = Directory(
      p.join((await getApplicationSupportDirectory()).path, 'mihon-desktop'),
    );
    await _root.create(recursive: true);
    _payload = Directory(
      p.join(p.dirname(Platform.resolvedExecutable), 'extension-runtime'),
    );
    final state = File(p.join(_root.path, 'state.json'));
    if (await state.exists()) {
      final raw = jsonDecode(await state.readAsString()) as Map;
      for (final entry in raw.entries) {
        _records['${entry.key}'] = Map<String, Object?>.from(
          entry.value as Map,
        );
      }
    }
  }();

  Future<String> _hash(File file) async =>
      (await sha256.bind(file.openRead()).first).toString();

  Future<void> _prepareRuntime() => _runtime ??= () async {
    await _prepare();
    final provenanceFile = File(p.join(_payload.path, 'provenance.json'));
    if (!await provenanceFile.exists()) {
      throw StateError('缺少桌面扩展运行时，请完整解压或安装新版Windows包，不要只复制EXE');
    }
    final metadata = jsonDecode(await provenanceFile.readAsString()) as Map;
    final server = metadata['suwayomi'] as Map;
    if (metadata['format'] != 2 || server['sha256'] != _serverHash) {
      throw StateError('桌面扩展运行时版本不匹配，请完整安装新版 Windows 包');
    }
    final launcher = File(p.join(_payload.path, 'triomi-apk-inspector.jar'));
    if (metadata['launcherSourceSha256'] is! String ||
        !await launcher.exists() ||
        await _hash(launcher) != metadata['inspectorJarSha256']) {
      throw StateError('桌面扩展启动器缺失或损坏，请完整安装新版 Windows 包');
    }
    final apksig = File(p.join(_payload.path, 'apksig.jar'));
    if (!await apksig.exists() ||
        await _hash(apksig) !=
            'c070ed1394629d74641aa0906f60b2ffa1ee77e6366a1f93437f59717b1aeb89') {
      throw StateError('扩展签名校验组件损坏，请重新安装 Windows 包');
    }
    final jars = server['jars'] as List;
    if (jars.length != _serverJars.length) {
      throw const FormatException('桌面扩展运行时清单无效');
    }
    for (var i = 0; i < _serverJars.length; i++) {
      final entry = jars[i] as Map;
      final name = _serverJars[i];
      final file = File(p.join(_payload.path, name));
      if (entry['file'] != name ||
          await FileSystemEntity.type(file.path, followLinks: false) !=
              FileSystemEntityType.file ||
          await file.length() != entry['size'] ||
          await _hash(file) != entry['sha256']) {
        throw StateError('桌面扩展运行时损坏，请重新安装 Windows 包');
      }
    }
  }();

  static const _serverJars = ['suwayomi-core.jar', 'suwayomi-languages.jar'];
  String get _java => p.join(_payload.path, 'java', 'bin', 'java.exe');

  Future<void> _removeLegacyRuntime() async {
    // Old portable upgrades overlay existing files. Clean only exact known
    // runtime bytes after starting the replacement under the host lock.
    final obsolete = [
      (p.join(_root.path, 'runtime', 'suwayomi.jar'), 182952426, _serverHash),
      (
        p.join(_payload.path, 'suwayomi.jar.part0'),
        67108864,
        '8025bc711ab68ff67b45e4448bbccc0003e167143f617bb7e1787bc1ea762a7c',
      ),
      (
        p.join(_payload.path, 'suwayomi.jar.part1'),
        67108864,
        '179a2dc978c90d7567fd41d7dad961dbbb1d5c7c67bf1234d3cf070c55f36cc6',
      ),
      (
        p.join(_payload.path, 'suwayomi.jar.part2'),
        48734698,
        '3ba9a9d8a2a28e77dd0dd810da2b88329c54ddd19550c1f7ad2b047587030a88',
      ),
    ];
    for (final (path, size, digest) in obsolete) {
      try {
        final file = File(path);
        if (await FileSystemEntity.type(path, followLinks: false) ==
                FileSystemEntityType.file &&
            await file.length() == size &&
            await _hash(file) == digest) {
          await file.delete();
        }
      } on FileSystemException {
        // A lock or a read-only installation can defer cleanup to another start.
      }
    }
  }

  Future<Map<String, Object?>> _inspect(
    String path,
    String package,
    int version, {
    String? jar,
  }) async {
    await _prepareRuntime();
    if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9_]*(?:\.[a-zA-Z0-9_]+)+$')
            .hasMatch(package) ||
        version < 0) {
      throw const FormatException('扩展包身份无效');
    }
    final process = await Process.start(_java, [
      '-Xmx128m',
      '-cp',
      [
        p.join(_payload.path, 'triomi-apk-inspector.jar'),
        for (final name in _serverJars) p.join(_payload.path, name),
        p.join(_payload.path, 'apksig.jar'),
      ].join(';'),
      'triomi.desktop.ApkInspector',
      path,
      package,
      '$version',
      ?jar,
    ]);
    final stdout = process.stdout.transform(utf8.decoder).join();
    final stderr = process.stderr.drain<void>();
    late int exitCode;
    try {
      final tracked = await _channel.invokeMethod<bool>(
        'desktopMihonTrackVerifier',
        {'pid': process.pid},
      );
      if (tracked != true) throw StateError('无法安全启动扩展静态核验进程');
      exitCode = await process.exitCode.timeout(const Duration(seconds: 45));
    } finally {
      process.kill();
      await process.exitCode;
      await _channel.invokeMethod<bool>('desktopMihonUntrackVerifier', {
        'pid': process.pid,
      });
      await stderr;
    }
    if (exitCode != 0) throw StateError('桌面扩展静态核验失败：APK签名、包名、版本或配套JAR不匹配');
    final value = Map<String, Object?>.from(
      jsonDecode((await stdout).trim()) as Map,
    );
    if (value['ok'] != true || value['signatureVerified'] != true) {
      throw StateError('APK密码学签名核验失败');
    }
    return value;
  }

  Future<Map<String, Object?>> inspectMetadata(
    String path,
    String package,
    int version,
  ) async {
    final value = await _inspect(path, package, version);
    final staged = await _stage(
      File(path),
      package,
      '${value['sha256']}',
      'apk',
    );
    return {...value, 'stagedPath': staged.path};
  }

  Future<File> _stage(
    File input,
    String package,
    String hash,
    String suffix,
  ) async {
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(hash)) {
      throw const FormatException('扩展指纹无效');
    }
    final output = File(
      p.join(_root.path, 'verified', package, '$hash.$suffix'),
    );
    await output.parent.create(recursive: true);
    if (!await output.exists() || await _hash(output) != hash) {
      final candidate = File('${output.path}.part');
      await input.copy(candidate.path);
      if (await _hash(candidate) != hash) {
        await candidate.delete();
        throw StateError('核验后扩展文件已改变');
      }
      if (await output.exists()) await output.delete();
      await candidate.rename(output.path);
    }
    return output;
  }

  Future<void> _save() {
    final result = Completer<void>();
    _saving = _saving.then((_) async {
      try {
        final state = File(p.join(_root.path, 'state.json'));
        final candidate = File('${state.path}.part');
        final snapshot = jsonEncode(_records);
        await candidate.writeAsString(snapshot, flush: true);
        await _channel.invokeMethod<bool>('desktopMihonReplaceFile', {
          'source': candidate.path,
          'destination': state.path,
        });
        result.complete();
      } catch (error, stack) {
        result.completeError(error, stack);
      }
    });
    return result.future;
  }

  Future<SuwayomiClient> _client() =>
      // Bootstrap/reconciliation is shared by readers. Its HTTP must not
      // inherit the cancellation owner of whichever reader starts the JVM.
      _connecting ??= SourceRequestCancellation()
          .run(_ensureClient)
          .whenComplete(() => _connecting = null);

  Future<SuwayomiClient> _ensureClient() async {
    final existing = _started;
    if (existing != null) {
      final client = await existing;
      if (await _channel.invokeMethod<bool>('desktopMihonAlive') == true) {
        return client;
      }
      // Never replay a possibly completed mutation. Restart before the next
      // request only after the owned process handle confirms that it exited.
      if (identical(_started, existing)) {
        _started = null;
        client.dio.close(force: true);
        final previousLock = _lock;
        _lock = null;
        await previousLock?.close();
      }
    }
    return _started ??= _startClient();
  }

  Future<void> _stopClient() async {
    final connecting = _connecting;
    if (connecting != null) {
      try {
        await connecting;
      } catch (_) {
        // A failed startup already stopped its owned JVM.
      }
    }
    await _channel.invokeMethod<Object?>('desktopMihonStop');
    final started = _started;
    _started = null;
    if (started != null) {
      try {
        (await started).dio.close(force: true);
      } catch (_) {
        // Failed startup has no reusable transport.
      }
    }
    final previousLock = _lock;
    _lock = null;
    await previousLock?.close();
  }

  Future<SuwayomiClient> _startClient() async {
    await _prepareRuntime();
    _lock = await File(p.join(_root.path, 'runtime.lock'))
        .open(mode: FileMode.append);
    try {
      await _lock!.lock(FileLock.exclusive).timeout(const Duration(seconds: 2));
      // Only verified, app-owned original bytes may be reused after restart.
      for (final entry in _records.entries) {
        final record = entry.value;
        final apk = File('${record['stagedPath']}');
        final jar = record['desktopJarPath'] as String?;
        final checked = await _inspect(
          apk.path,
          entry.key,
          record['versionCode'] as int,
          jar: jar,
        );
        if (checked['sha256'] != record['sha256'] ||
            checked['signerSha256'] != record['signerSha256'] ||
            checked['jarSha256'] != record['desktopJarSha256']) {
          throw StateError('已安装桌面扩展文件已改变；保留原收藏，请重新核验扩展');
        }
      }
      // Sources are lazy-loaded upstream. Quarantine unrecorded/changed JARs
      // before starting Java, then reconcile its database before any source API.
      final extensions = Directory(p.join(_root.path, 'extensions'));
      if (await extensions.exists()) {
        final allowed = {
          for (final record in _records.values)
            record['runtimeFile']: record['runtimeFileSha256'],
        };
        await for (final file in extensions.list()) {
          if (file is! File || p.extension(file.path) != '.jar') continue;
          if (allowed[p.basename(file.path)] == await _hash(file)) continue;
          final quarantine = Directory(p.join(_root.path, 'quarantine'));
          await quarantine.create(recursive: true);
          await file.rename(
            p.join(
              quarantine.path,
              '${DateTime.now().microsecondsSinceEpoch}-${p.basename(file.path)}',
            ),
          );
        }
      }
      final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = socket.port;
      await socket.close();
      final secret = List.generate(
        32,
        (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      final settings = <String, Object>{
        'ip': '127.0.0.1',
        'port': port,
        'authMode': 'BASIC_AUTH',
        'authUsername': 'triomi',
        'authPassword': secret,
        'webUIEnabled': false,
        'initialOpenInBrowserEnabled': false,
        'systemTrayEnabled': false,
        'kcefEnabled': false,
        'globalUpdateInterval': 0.0,
        'backupInterval': 0,
        'extensionStores': <String>[],
        'webUIUpdateCheckInterval': 0.0,
        'maxLogFiles': 1,
      };
      await File(p.join(_root.path, 'server.conf')).writeAsString(
        settings.entries
            .map((entry) => 'server.${entry.key} = ${jsonEncode(entry.value)}')
            .join('\n'),
        flush: true,
      );
      final dio = Dio(
        BaseOptions(
          baseUrl: 'http://127.0.0.1:$port',
          followRedirects: false,
          connectTimeout: const Duration(seconds: 2),
          receiveTimeout: const Duration(seconds: 90),
          headers: {
            'Authorization':
                'Basic ${base64Encode(utf8.encode('triomi:$secret'))}',
          },
        ),
      );
      (dio.httpClientAdapter as IOHttpClientAdapter).createHttpClient = () =>
          HttpClient()..findProxy = (_) => 'DIRECT';
      await _channel.invokeMethod<Object?>('desktopMihonStart', {
        'root': _root.path,
        if (_proxy.isNotEmpty) ...{
          'proxyHost': Uri.parse(_proxy).host,
          'proxyPort': Uri.parse(_proxy).port,
        },
      });
      final deadline = DateTime.now().add(const Duration(seconds: 60));
      while (true) {
        try {
          await dio.get<Object?>('/api/v1/settings/about');
          break;
        } on DioException catch (error) {
          if (error.response != null || DateTime.now().isAfter(deadline)) {
            rethrow;
          }
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
      }
      final client = SuwayomiClient(
        dio: dio,
        cache: Directory(p.join(_root.path, 'image-cache')),
      );
      await _reconcile(client);
      await _removeLegacyRuntime();
      return client;
    } catch (_) {
      await _channel.invokeMethod<Object?>('desktopMihonStop');
      await _lock?.close();
      _lock = null;
      _started = null;
      rethrow;
    }
  }

  Future<List<Map<String, Object?>>> _installed(SuwayomiClient client) async {
    final response = await client.dio.get<Object?>('/api/v1/extension/list');
    return [
      for (final row in response.data as List)
        if (row is Map && row['installed'] == true)
          Map<String, Object?>.from(row),
    ];
  }

  Future<Map<String, Object?>> _runtimeIdentity(
    SuwayomiClient client,
    String package,
    Map<String, Object?> record,
  ) async {
    final installed = (await _installed(client))
        .firstWhere((row) => row['pkgName'] == package);
    if (installed['versionCode'] != record['versionCode']) {
      throw StateError('运行时安装版本与已核验扩展不同');
    }
    final name = '${installed['apkName']}'.replaceFirst(
      RegExp(r'\.apk$'),
      '.jar',
    );
    if (p.basename(name) != name) throw const FormatException('运行时文件名无效');
    final hash = await _hash(File(p.join(_root.path, 'extensions', name)));
    if (record['desktopJarSha256'] != null &&
        hash != record['desktopJarSha256']) {
      throw StateError('实际执行JAR与已确认指纹不同，拒绝加载');
    }
    return {'runtimeFile': name, 'runtimeFileSha256': hash};
  }

  Future<void> _installRecord(
    SuwayomiClient client,
    String package,
    Map<String, Object?> record,
  ) async {
    await client.install(
      File('${record['desktopJarPath'] ?? record['stagedPath']}'),
      nativeJar: record['desktopJarPath'] != null,
    );
    record.addAll(await _runtimeIdentity(client, package, record));
  }

  Future<void> _reconcile(SuwayomiClient client) async {
    final installed = await _installed(client);
    final valid = <String>{};
    for (final row in installed) {
      final package = '${row['pkgName']}';
      final record = _records[package];
      var matches = false;
      if (record != null) {
        try {
          final identity = await _runtimeIdentity(client, package, record);
          matches =
              identity['runtimeFile'] == record['runtimeFile'] &&
              identity['runtimeFileSha256'] == record['runtimeFileSha256'];
        } on FileSystemException {
          // Interrupted installation or quarantined, modified executable.
        } on StateError {
          // Runtime metadata does not match the last committed trust record.
        }
      }
      if (matches) {
        valid.add(package);
      } else {
        await client.uninstall(package);
      }
    }
    for (final entry in _records.entries) {
      if (!valid.contains(entry.key)) {
        await _installRecord(client, entry.key, entry.value);
      }
    }
    await _save();
  }

  Future<Map<String, Object?>> inspectExtension({
    required String path,
    required String package,
    required int version,
    required String signer,
    required String hash,
    String? jarPath,
    String? jarHash,
  }) => _mutate(() async {
    final metadata = await _inspect(path, package, version, jar: jarPath);
    if (metadata['sha256'] != hash ||
        metadata['signerSha256'] != signer ||
        metadata['jarSha256'] != jarHash) {
      throw StateError('待加载扩展与已确认指纹不同');
    }
    final old = _records[package];
    if (old != null &&
        (old['signerSha256'] != signer ||
            (old['versionCode'] as int) > version ||
            old['versionCode'] == version && old['sha256'] != hash)) {
      throw StateError('扩展更新身份与已信任版本不一致，保留原版本');
    }
    final apk = await _stage(File(path), package, hash, 'apk');
    final jar = jarPath == null
        ? null
        : await _stage(File(jarPath), package, jarHash!, 'jar');
    final provenance = <String, Object?>{
      'desktopCodeKind': jar == null ? 'apkConversion' : 'nativeJar',
      if (jar == null) ...{
        'derivedFromApkSha256': hash,
        'converterVersion': 'Suwayomi-Server v2.4.2366',
        'converterSha256': _serverHash,
      },
    };
    final client = await _client();
    if (old != null &&
        old['sha256'] == hash &&
        old['desktopJarSha256'] == jarHash) {
      final sources = await client.extensionSources(package);
      final probe = await probeSourceFilters(client, sources);
      old.addAll({...provenance, ...probe});
      old['sources'] = sources;
      if (probe['filterProbe'] == 'unknown') old['enabled'] = false;
      await _save();
      return old;
    }
    try {
      if (old != null) await client.uninstall(package);
      final record = <String, Object?>{
        ...metadata,
        'stagedPath': apk.path,
        'desktopJarPath': jar?.path,
        'desktopJarSha256': jarHash,
        ...provenance,
      };
      await _installRecord(client, package, record);
      final sources = await client.extensionSources(package);
      final probe = await probeSourceFilters(client, sources);
      record.addAll({
        ...probe,
        'enabled': probe['filterProbe'] == 'passed' && old?['enabled'] == true,
        'sources': sources,
        'sourceCount': sources.length,
        'executable': true,
        'factoryLoaded': true,
      });
      _records[package] = record;
      await _save();
      return record;
    } catch (error) {
      if (old == null) {
        _records.remove(package);
      } else {
        _records[package] = old;
      }
      try {
        // The upstream install coroutine can outlive its HTTP connection.
        // Terminate and await Java before recovery; never race a late commit.
        await _stopClient();
        await _client();
      } catch (_) {
        await _stopClient();
        throw StateError('扩展安装失败且回滚未完成，已停止运行时；重试将核验并恢复原版本。原因：$error');
      }
      rethrow;
    }
  });

  Future<bool> setEnabled(String package, bool enabled) => _mutate(() async {
    await _prepare();
    final record = _records[package];
    if (record == null) return false;
    // Disabling must remain available when a runtime payload is missing or an
    // installed plugin cannot start. Enabling still proves the host can load.
    if (enabled) await _client();
    final previous = record['enabled'];
    record['enabled'] = enabled;
    try {
      await _save();
    } catch (_) {
      record['enabled'] = previous;
      rethrow;
    }
    return true;
  });

  Future<bool> uninstall(String package) => _mutate(() async {
    if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9_]*(?:\.[a-zA-Z0-9_]+)+$')
        .hasMatch(package)) {
      throw const FormatException('扩展包身份无效');
    }
    await _prepare();
    final record = _records[package];
    final runtimeFile = record?['runtimeFile'] as String?;
    if (runtimeFile != null &&
        (p.basename(runtimeFile) != runtimeFile ||
            p.extension(runtimeFile) != '.jar')) {
      throw const FormatException('已安装扩展运行时文件名无效');
    }
    final started = _started;
    if (started != null) {
      try {
        await (await started).uninstall(package);
      } catch (_) {
        // A broken/offline plugin must remain removable. Stop the owned JVM
        // before removing its executable; reconciliation clears inert server
        // metadata via the same uninstall API on the next successful startup.
      }
    }
    await _stopClient();
    final verified = Directory(p.join(_root.path, 'verified', package));
    final quarantine = Directory(
      p.join(_root.path, 'verified', '.uninstall-$package'),
    );
    if (await verified.exists()) {
      if (await quarantine.exists()) await quarantine.delete(recursive: true);
      await verified.rename(quarantine.path);
    }
    final runtimePath = runtimeFile == null
        ? null
        : p.join(_root.path, 'extensions', runtimeFile);
    final runtime = runtimePath == null ? null : File(runtimePath);
    final runtimeQuarantine = runtime == null
        ? null
        : File('${runtime.path}.uninstall-$package');
    try {
      if (runtime != null && await runtime.exists()) {
        await runtime.rename(runtimeQuarantine!.path);
      }
      _records.remove(package);
      try {
        await _save();
      } catch (_) {
        if (record != null) _records[package] = record;
        rethrow;
      }
      // A quarantine is outside the executable directory; if its final
      // deletion fails, the uninstall remains safe and the next retry removes it.
      if (runtimeQuarantine != null && await runtimeQuarantine.exists()) {
        try {
          await runtimeQuarantine.delete();
        } catch (_) {}
      }
      if (await quarantine.exists()) {
        try {
          await quarantine.delete(recursive: true);
        } catch (_) {}
      }
      return true;
    } catch (_) {
      if (runtimeQuarantine != null &&
          await runtimeQuarantine.exists() &&
          runtime != null &&
          !await runtime.exists()) {
        await runtimeQuarantine.rename(runtime.path);
      }
      if (await quarantine.exists() && !await verified.exists()) {
        await quarantine.rename(verified.path);
      }
      rethrow;
    }
  });

  Future<Map<String, Object?>> _active(
    String package,
    String source, {
    int? version,
    String? signer,
  }) async {
    await _tail;
    await _prepare();
    final record = _records[package];
    if (record == null ||
        record['enabled'] != true ||
        !(record['sources'] as List).any(
          (row) => row is Map && '${row['id']}' == source,
        ) ||
        version != null && record['versionCode'] != version ||
        signer != null && record['signerSha256'] != signer) {
      throw StateError('桌面扩展未启用、未受信任或版本已改变，请在扩展管理中核验');
    }
    return record;
  }

  /// Cancels only the named invocation and waits for its local I/O cleanup.
  /// The pinned upstream API has no per-fetch job ID/cancel endpoint; closing
  /// local HTTP does not prove that its independent JVM coroutine has stopped.
  Future<void> cancelRequest(String requestId) => _requests.cancel(requestId);

  Future<Map<String, Object?>> request({
    required String package,
    required String sourceId,
    required String operation,
    String? requestId,
    int? version,
    String? signer,
    int page = 1,
    String query = '',
    Map<String, Object?>? manga,
    Map<String, Object?>? chapter,
    Map<String, Object?>? pageData,
    List<Map<String, Object?>>? filters,
  }) => _requests.run(requestId, () async {
    await SuwayomiRequestRegistry.wait(
      _active(package, sourceId, version: version, signer: signer),
    );
    final client = await SuwayomiRequestRegistry.wait(_client());
    return client.request(
      sourceId: sourceId,
      operation: operation,
      page: page,
      query: query,
      manga: manga,
      chapter: chapter,
      pageData: pageData,
      filters: filters,
    );
  });

  Future<List<Map<String, Object?>>> preferences(
    String package,
    String source,
  ) async {
    await _active(package, source);
    return (await _client()).preferences(source);
  }

  Future<void> setPreference(
    String package,
    String source,
    int position,
    Object? value,
  ) async {
    await _active(package, source);
    await (await _client()).setPreference(source, position, value);
  }

  Future<List<int>> coverBytes(String value, String descriptorId) async {
    final parts = descriptorId.split(':');
    final uri = Uri.parse(value);
    if (parts.length != 3 ||
        parts[0] != 'mihon' ||
        uri.scheme != 'mihon-cover' ||
        uri.host != 'source' ||
        uri.queryParameters['source'] != parts[2]) {
      throw const FormatException('桌面扩展封面与来源不匹配');
    }
    await _active(parts[1], parts[2]);
    return (await _client()).coverBytes(uri);
  }
}
