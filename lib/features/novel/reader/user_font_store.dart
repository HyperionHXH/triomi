import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 用户导入的字体。
class UserFont {
  const UserFont({
    required this.fileName,
    required this.filePath,
    required this.sizeBytes,
  });

  /// 显示名（去扩展名的文件名）。
  String get displayName => fileName.contains('.')
      ? fileName.substring(0, fileName.lastIndexOf('.'))
      : fileName;

  /// 注册进引擎后可用的 fontFamily 名。
  String get familyName => '${UserFontStore.familyPrefix}$displayName';

  final String fileName;
  final String filePath;
  final int sizeBytes;
}

/// 字体仓库：导入（来自 SAF 拷贝的缓存路径）、列表、删除、运行时注册。
///
/// 字体文件落盘在 <文档>/fonts/，注册用 [FontLoader]（无需打包期声明）。
class UserFontStore {
  UserFontStore._();

  static final UserFontStore instance = UserFontStore._();

  static const String familyPrefix = 'triomi-user-';
  static const String pickChannel = 'triomi/platform';
  static const maxBytes = 64 * 1024 * 1024;

  /// 已注册进引擎的 family（进程内缓存，避免重复注册抛错）。
  final Set<String> _registered = <String>{};
  final _families = <String, String>{};

  String? renderFamily(String? preference) =>
      preference != null && preference.startsWith(familyPrefix)
      ? _families[preference]
      : preference;

  Future<Directory> _directory() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = await Directory(p.join(docs.path, 'fonts')).create(recursive: true);
    return dir;
  }

  Future<List<UserFont>> list() async {
    final dir = await _directory();
    final fonts = <UserFont>[];
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is! File) continue;
      final ext = entity.path.toLowerCase();
      if (!ext.endsWith('.ttf') && !ext.endsWith('.otf')) continue;
      fonts.add(
        UserFont(
          fileName: entity.uri.pathSegments.last,
          filePath: entity.path,
          sizeBytes: await entity.length(),
        ),
      );
    }
    fonts.sort((a, b) => a.fileName.compareTo(b.fileName));
    return fonts;
  }

  /// 拉起系统文件选择器；返回导入后的字体，取消返回 null。
  Future<UserFont?> pickAndImport() async {
    const channel = MethodChannel(pickChannel);
    final pickedPath = await channel.invokeMethod<String>('pickFontFile');
    if (pickedPath == null) return null;
    try {
      return await importFrom(pickedPath);
    } finally {
      if (Platform.isAndroid) {
        // The Android picker copies into a unique private staging directory.
        final file = File(pickedPath);
        await file.parent.delete(recursive: true);
      }
    }
  }

  /// 从字节导入（在线下载的字体走这里）。
  ///
  /// [fileName] 必须带 ttf/otf 扩展名，作为落盘文件名与显示名来源。
  Future<UserFont> importBytes(String fileName, List<int> bytes) async {
    final lower = fileName.toLowerCase();
    if (p.basename(fileName) != fileName || fileName.contains('\\') ||
        !(lower.endsWith('.ttf') || lower.endsWith('.otf'))) {
      throw const FormatException('只支持 TTF / OTF 字体文件');
    }
    if (bytes.length > maxBytes) throw const FormatException('字体文件不能超过 64 MiB');
    if (bytes.length < 12) throw const FormatException('字体文件不完整');
    final data = ByteData.sublistView(bytes is Uint8List ? bytes : Uint8List.fromList(bytes));
    const signatures = {0x00010000, 0x4f54544f, 0x74727565};
    final tables = data.getUint16(4);
    if (!signatures.contains(data.getUint32(0)) || tables == 0 || 12 + tables * 16 > bytes.length) {
      throw const FormatException('无效的 TTF / OTF 字体');
    }
    for (var i = 0; i < tables; i++) {
      final offset = 12 + i * 16;
      if (data.getUint32(offset + 8) + data.getUint32(offset + 12) > bytes.length) {
        throw const FormatException('字体文件不完整');
      }
    }
    final dir = await _directory();
    final target = File(p.join(dir.path, fileName));
    final staging = await dir.createTemp('.font-');
    try {
      final file = await File(p.join(staging.path, 'font.part')).writeAsBytes(bytes, flush: true);
      await file.rename(target.path);
    } finally {
      await staging.delete(recursive: true);
    }
    final font = UserFont(
      fileName: fileName,
      filePath: target.path,
      sizeBytes: bytes.length,
    );
    _families.remove(font.familyName);
    return font;
  }

  /// 从本地路径导入（拷贝进应用目录，保证不被系统清理）。
  Future<UserFont> importFrom(String sourcePath) async {
    final source = File(sourcePath);
    if (await source.length() > maxBytes) throw const FormatException('字体文件不能超过 64 MiB');
    final builder = BytesBuilder(copy: false);
    await for (final chunk in source.openRead(0, maxBytes + 1)) {
      builder.add(chunk);
    }
    return importBytes(p.basename(sourcePath), builder.takeBytes());
  }

  Future<void> delete(UserFont font) async {
    final file = File(font.filePath);
    if (await file.exists()) await file.delete();
    _families.remove(font.familyName);
  }

  /// A replacement gets a fresh engine family while the saved choice stays stable.
  Future<void> ensureLoaded([List<UserFont>? localFonts]) async {
    try {
      final fonts = localFonts ?? await list();
      for (final font in fonts) {
        if (font.sizeBytes > maxBytes) continue;
        final name = font.familyName;
        if (_families.containsKey(name)) continue;
        try {
          final bytes = await File(font.filePath).readAsBytes();
          final digest = sha256.convert(bytes);
          final family = '$name-$digest';
          if (!_registered.contains(family)) {
            final loader = FontLoader(family)
              ..addFont(Future.value(ByteData.sublistView(bytes)));
            await loader.load();
            _registered.add(family);
          }
          _families[name] = family;
        } catch (_) {
          // A damaged font does not prevent remaining fonts from loading.
        }
      }
    } on IOException {
      // Documents storage can be unavailable when entering the reader.
    } on MissingPluginException {
      // Tests and hosts without a document directory keep the platform font.
    }
  }
}
