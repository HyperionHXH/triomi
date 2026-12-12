// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SourcesTable extends Sources with TableInfo<$SourcesTable, SourceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SourcesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<MediaType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<MediaType>($SourcesTable.$convertertype);
  static const VerificationMeta _langMeta = const VerificationMeta('lang');
  @override
  late final GeneratedColumn<String> lang = GeneratedColumn<String>(
    'lang',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('zh'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<SourceKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SourceKind>($SourcesTable.$converterkind);
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<String> version = GeneratedColumn<String>(
    'version',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _ruleTextMeta = const VerificationMeta(
    'ruleText',
  );
  @override
  late final GeneratedColumn<String> ruleText = GeneratedColumn<String>(
    'rule_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repoUrlMeta = const VerificationMeta(
    'repoUrl',
  );
  @override
  late final GeneratedColumn<String> repoUrl = GeneratedColumn<String>(
    'repo_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    type,
    lang,
    kind,
    version,
    enabled,
    ruleText,
    repoUrl,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sources';
  @override
  VerificationContext validateIntegrity(
    Insertable<SourceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('lang')) {
      context.handle(
        _langMeta,
        lang.isAcceptableOrUnknown(data['lang']!, _langMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('rule_text')) {
      context.handle(
        _ruleTextMeta,
        ruleText.isAcceptableOrUnknown(data['rule_text']!, _ruleTextMeta),
      );
    }
    if (data.containsKey('repo_url')) {
      context.handle(
        _repoUrlMeta,
        repoUrl.isAcceptableOrUnknown(data['repo_url']!, _repoUrlMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SourceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SourceRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: $SourcesTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      lang: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lang'],
      )!,
      kind: $SourcesTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}version'],
      ),
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      ruleText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rule_text'],
      ),
      repoUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}repo_url'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $SourcesTable createAlias(String alias) {
    return $SourcesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<MediaType, String, String> $convertertype =
      const EnumNameConverter<MediaType>(MediaType.values);
  static JsonTypeConverter2<SourceKind, String, String> $converterkind =
      const EnumNameConverter<SourceKind>(SourceKind.values);
}

class SourceRow extends DataClass implements Insertable<SourceRow> {
  /// 稳定本地标识，非站点数字 ID。
  final String id;
  final String name;

  /// 该源提供的内容形态，见 [MediaType]。
  final MediaType type;
  final String lang;

  /// 来源类型，见 [SourceKind]。
  final SourceKind kind;

  /// 扩展源版本号（内置源为 null）。
  final String? version;
  final bool enabled;

  /// 规则正文：声明式规则存 JSON，JS 扩展源存脚本源码（内置源为 null）。
  final String? ruleText;

  /// 扩展源所属仓库地址。
  final String? repoUrl;
  final DateTime? updatedAt;
  const SourceRow({
    required this.id,
    required this.name,
    required this.type,
    required this.lang,
    required this.kind,
    this.version,
    required this.enabled,
    this.ruleText,
    this.repoUrl,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    {
      map['type'] = Variable<String>($SourcesTable.$convertertype.toSql(type));
    }
    map['lang'] = Variable<String>(lang);
    {
      map['kind'] = Variable<String>($SourcesTable.$converterkind.toSql(kind));
    }
    if (!nullToAbsent || version != null) {
      map['version'] = Variable<String>(version);
    }
    map['enabled'] = Variable<bool>(enabled);
    if (!nullToAbsent || ruleText != null) {
      map['rule_text'] = Variable<String>(ruleText);
    }
    if (!nullToAbsent || repoUrl != null) {
      map['repo_url'] = Variable<String>(repoUrl);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  SourcesCompanion toCompanion(bool nullToAbsent) {
    return SourcesCompanion(
      id: Value(id),
      name: Value(name),
      type: Value(type),
      lang: Value(lang),
      kind: Value(kind),
      version: version == null && nullToAbsent
          ? const Value.absent()
          : Value(version),
      enabled: Value(enabled),
      ruleText: ruleText == null && nullToAbsent
          ? const Value.absent()
          : Value(ruleText),
      repoUrl: repoUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(repoUrl),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory SourceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SourceRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      type: $SourcesTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      lang: serializer.fromJson<String>(json['lang']),
      kind: $SourcesTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      version: serializer.fromJson<String?>(json['version']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      ruleText: serializer.fromJson<String?>(json['ruleText']),
      repoUrl: serializer.fromJson<String?>(json['repoUrl']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(
        $SourcesTable.$convertertype.toJson(type),
      ),
      'lang': serializer.toJson<String>(lang),
      'kind': serializer.toJson<String>(
        $SourcesTable.$converterkind.toJson(kind),
      ),
      'version': serializer.toJson<String?>(version),
      'enabled': serializer.toJson<bool>(enabled),
      'ruleText': serializer.toJson<String?>(ruleText),
      'repoUrl': serializer.toJson<String?>(repoUrl),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  SourceRow copyWith({
    String? id,
    String? name,
    MediaType? type,
    String? lang,
    SourceKind? kind,
    Value<String?> version = const Value.absent(),
    bool? enabled,
    Value<String?> ruleText = const Value.absent(),
    Value<String?> repoUrl = const Value.absent(),
    Value<DateTime?> updatedAt = const Value.absent(),
  }) => SourceRow(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    lang: lang ?? this.lang,
    kind: kind ?? this.kind,
    version: version.present ? version.value : this.version,
    enabled: enabled ?? this.enabled,
    ruleText: ruleText.present ? ruleText.value : this.ruleText,
    repoUrl: repoUrl.present ? repoUrl.value : this.repoUrl,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  SourceRow copyWithCompanion(SourcesCompanion data) {
    return SourceRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      lang: data.lang.present ? data.lang.value : this.lang,
      kind: data.kind.present ? data.kind.value : this.kind,
      version: data.version.present ? data.version.value : this.version,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      ruleText: data.ruleText.present ? data.ruleText.value : this.ruleText,
      repoUrl: data.repoUrl.present ? data.repoUrl.value : this.repoUrl,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SourceRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('lang: $lang, ')
          ..write('kind: $kind, ')
          ..write('version: $version, ')
          ..write('enabled: $enabled, ')
          ..write('ruleText: $ruleText, ')
          ..write('repoUrl: $repoUrl, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    type,
    lang,
    kind,
    version,
    enabled,
    ruleText,
    repoUrl,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SourceRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.type == this.type &&
          other.lang == this.lang &&
          other.kind == this.kind &&
          other.version == this.version &&
          other.enabled == this.enabled &&
          other.ruleText == this.ruleText &&
          other.repoUrl == this.repoUrl &&
          other.updatedAt == this.updatedAt);
}

class SourcesCompanion extends UpdateCompanion<SourceRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<MediaType> type;
  final Value<String> lang;
  final Value<SourceKind> kind;
  final Value<String?> version;
  final Value<bool> enabled;
  final Value<String?> ruleText;
  final Value<String?> repoUrl;
  final Value<DateTime?> updatedAt;
  final Value<int> rowid;
  const SourcesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.lang = const Value.absent(),
    this.kind = const Value.absent(),
    this.version = const Value.absent(),
    this.enabled = const Value.absent(),
    this.ruleText = const Value.absent(),
    this.repoUrl = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SourcesCompanion.insert({
    required String id,
    required String name,
    required MediaType type,
    this.lang = const Value.absent(),
    required SourceKind kind,
    this.version = const Value.absent(),
    this.enabled = const Value.absent(),
    this.ruleText = const Value.absent(),
    this.repoUrl = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       type = Value(type),
       kind = Value(kind);
  static Insertable<SourceRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? lang,
    Expression<String>? kind,
    Expression<String>? version,
    Expression<bool>? enabled,
    Expression<String>? ruleText,
    Expression<String>? repoUrl,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (lang != null) 'lang': lang,
      if (kind != null) 'kind': kind,
      if (version != null) 'version': version,
      if (enabled != null) 'enabled': enabled,
      if (ruleText != null) 'rule_text': ruleText,
      if (repoUrl != null) 'repo_url': repoUrl,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SourcesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<MediaType>? type,
    Value<String>? lang,
    Value<SourceKind>? kind,
    Value<String?>? version,
    Value<bool>? enabled,
    Value<String?>? ruleText,
    Value<String?>? repoUrl,
    Value<DateTime?>? updatedAt,
    Value<int>? rowid,
  }) {
    return SourcesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      lang: lang ?? this.lang,
      kind: kind ?? this.kind,
      version: version ?? this.version,
      enabled: enabled ?? this.enabled,
      ruleText: ruleText ?? this.ruleText,
      repoUrl: repoUrl ?? this.repoUrl,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $SourcesTable.$convertertype.toSql(type.value),
      );
    }
    if (lang.present) {
      map['lang'] = Variable<String>(lang.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $SourcesTable.$converterkind.toSql(kind.value),
      );
    }
    if (version.present) {
      map['version'] = Variable<String>(version.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (ruleText.present) {
      map['rule_text'] = Variable<String>(ruleText.value);
    }
    if (repoUrl.present) {
      map['repo_url'] = Variable<String>(repoUrl.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SourcesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('lang: $lang, ')
          ..write('kind: $kind, ')
          ..write('version: $version, ')
          ..write('enabled: $enabled, ')
          ..write('ruleText: $ruleText, ')
          ..write('repoUrl: $repoUrl, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MediaItemsTable extends MediaItems
    with TableInfo<$MediaItemsTable, MediaItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MediaItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<MediaType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<MediaType>($MediaItemsTable.$convertertype);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverUrlMeta = const VerificationMeta(
    'coverUrl',
  );
  @override
  late final GeneratedColumn<String> coverUrl = GeneratedColumn<String>(
    'cover_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _authorMeta = const VerificationMeta('author');
  @override
  late final GeneratedColumn<String> author = GeneratedColumn<String>(
    'author',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tagsJsonMeta = const VerificationMeta(
    'tagsJson',
  );
  @override
  late final GeneratedColumn<String> tagsJson = GeneratedColumn<String>(
    'tags_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<double> rating = GeneratedColumn<double>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _detailJsonMeta = const VerificationMeta(
    'detailJson',
  );
  @override
  late final GeneratedColumn<String> detailJson = GeneratedColumn<String>(
    'detail_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceMetadataJsonMeta =
      const VerificationMeta('sourceMetadataJson');
  @override
  late final GeneratedColumn<String> sourceMetadataJson =
      GeneratedColumn<String>(
        'source_metadata_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sourceId,
    remoteId,
    type,
    title,
    url,
    coverUrl,
    author,
    description,
    tagsJson,
    rating,
    status,
    detailJson,
    sourceMetadataJson,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<MediaItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    }
    if (data.containsKey('cover_url')) {
      context.handle(
        _coverUrlMeta,
        coverUrl.isAcceptableOrUnknown(data['cover_url']!, _coverUrlMeta),
      );
    }
    if (data.containsKey('author')) {
      context.handle(
        _authorMeta,
        author.isAcceptableOrUnknown(data['author']!, _authorMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('tags_json')) {
      context.handle(
        _tagsJsonMeta,
        tagsJson.isAcceptableOrUnknown(data['tags_json']!, _tagsJsonMeta),
      );
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('detail_json')) {
      context.handle(
        _detailJsonMeta,
        detailJson.isAcceptableOrUnknown(data['detail_json']!, _detailJsonMeta),
      );
    }
    if (data.containsKey('source_metadata_json')) {
      context.handle(
        _sourceMetadataJsonMeta,
        sourceMetadataJson.isAcceptableOrUnknown(
          data['source_metadata_json']!,
          _sourceMetadataJsonMeta,
        ),
      );
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceId, remoteId};
  @override
  MediaItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaItemRow(
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      )!,
      type: $MediaItemsTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      ),
      coverUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_url'],
      ),
      author: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author'],
      ),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      tagsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags_json'],
      ),
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rating'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      ),
      detailJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail_json'],
      ),
      sourceMetadataJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_metadata_json'],
      ),
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      ),
    );
  }

  @override
  $MediaItemsTable createAlias(String alias) {
    return $MediaItemsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<MediaType, String, String> $convertertype =
      const EnumNameConverter<MediaType>(MediaType.values);
}

class MediaItemRow extends DataClass implements Insertable<MediaItemRow> {
  final String sourceId;
  final String remoteId;
  final MediaType type;
  final String title;

  /// 详情页地址（相对地址在入库前已补全为绝对地址）。
  ///
  /// 必须持久化：从书架点进详情要靠它，丢了就得重新搜一次。
  final String? url;
  final String? coverUrl;
  final String? author;
  final String? description;

  /// 标签 / 题材，JSON 数组字符串。
  final String? tagsJson;
  final double? rating;

  /// 连载中 / 已完结 / 未知（原样保留来源文案）。
  final String? status;

  /// 详情页扩展字段（同书版本、关联推荐等），JSON。
  final String? detailJson;
  final String? sourceMetadataJson;
  final DateTime? cachedAt;
  const MediaItemRow({
    required this.sourceId,
    required this.remoteId,
    required this.type,
    required this.title,
    this.url,
    this.coverUrl,
    this.author,
    this.description,
    this.tagsJson,
    this.rating,
    this.status,
    this.detailJson,
    this.sourceMetadataJson,
    this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['remote_id'] = Variable<String>(remoteId);
    {
      map['type'] = Variable<String>(
        $MediaItemsTable.$convertertype.toSql(type),
      );
    }
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || url != null) {
      map['url'] = Variable<String>(url);
    }
    if (!nullToAbsent || coverUrl != null) {
      map['cover_url'] = Variable<String>(coverUrl);
    }
    if (!nullToAbsent || author != null) {
      map['author'] = Variable<String>(author);
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || tagsJson != null) {
      map['tags_json'] = Variable<String>(tagsJson);
    }
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<double>(rating);
    }
    if (!nullToAbsent || status != null) {
      map['status'] = Variable<String>(status);
    }
    if (!nullToAbsent || detailJson != null) {
      map['detail_json'] = Variable<String>(detailJson);
    }
    if (!nullToAbsent || sourceMetadataJson != null) {
      map['source_metadata_json'] = Variable<String>(sourceMetadataJson);
    }
    if (!nullToAbsent || cachedAt != null) {
      map['cached_at'] = Variable<DateTime>(cachedAt);
    }
    return map;
  }

  MediaItemsCompanion toCompanion(bool nullToAbsent) {
    return MediaItemsCompanion(
      sourceId: Value(sourceId),
      remoteId: Value(remoteId),
      type: Value(type),
      title: Value(title),
      url: url == null && nullToAbsent ? const Value.absent() : Value(url),
      coverUrl: coverUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(coverUrl),
      author: author == null && nullToAbsent
          ? const Value.absent()
          : Value(author),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      tagsJson: tagsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(tagsJson),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
      status: status == null && nullToAbsent
          ? const Value.absent()
          : Value(status),
      detailJson: detailJson == null && nullToAbsent
          ? const Value.absent()
          : Value(detailJson),
      sourceMetadataJson: sourceMetadataJson == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceMetadataJson),
      cachedAt: cachedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(cachedAt),
    );
  }

  factory MediaItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaItemRow(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      remoteId: serializer.fromJson<String>(json['remoteId']),
      type: $MediaItemsTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      title: serializer.fromJson<String>(json['title']),
      url: serializer.fromJson<String?>(json['url']),
      coverUrl: serializer.fromJson<String?>(json['coverUrl']),
      author: serializer.fromJson<String?>(json['author']),
      description: serializer.fromJson<String?>(json['description']),
      tagsJson: serializer.fromJson<String?>(json['tagsJson']),
      rating: serializer.fromJson<double?>(json['rating']),
      status: serializer.fromJson<String?>(json['status']),
      detailJson: serializer.fromJson<String?>(json['detailJson']),
      sourceMetadataJson: serializer.fromJson<String?>(
        json['sourceMetadataJson'],
      ),
      cachedAt: serializer.fromJson<DateTime?>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'remoteId': serializer.toJson<String>(remoteId),
      'type': serializer.toJson<String>(
        $MediaItemsTable.$convertertype.toJson(type),
      ),
      'title': serializer.toJson<String>(title),
      'url': serializer.toJson<String?>(url),
      'coverUrl': serializer.toJson<String?>(coverUrl),
      'author': serializer.toJson<String?>(author),
      'description': serializer.toJson<String?>(description),
      'tagsJson': serializer.toJson<String?>(tagsJson),
      'rating': serializer.toJson<double?>(rating),
      'status': serializer.toJson<String?>(status),
      'detailJson': serializer.toJson<String?>(detailJson),
      'sourceMetadataJson': serializer.toJson<String?>(sourceMetadataJson),
      'cachedAt': serializer.toJson<DateTime?>(cachedAt),
    };
  }

  MediaItemRow copyWith({
    String? sourceId,
    String? remoteId,
    MediaType? type,
    String? title,
    Value<String?> url = const Value.absent(),
    Value<String?> coverUrl = const Value.absent(),
    Value<String?> author = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<String?> tagsJson = const Value.absent(),
    Value<double?> rating = const Value.absent(),
    Value<String?> status = const Value.absent(),
    Value<String?> detailJson = const Value.absent(),
    Value<String?> sourceMetadataJson = const Value.absent(),
    Value<DateTime?> cachedAt = const Value.absent(),
  }) => MediaItemRow(
    sourceId: sourceId ?? this.sourceId,
    remoteId: remoteId ?? this.remoteId,
    type: type ?? this.type,
    title: title ?? this.title,
    url: url.present ? url.value : this.url,
    coverUrl: coverUrl.present ? coverUrl.value : this.coverUrl,
    author: author.present ? author.value : this.author,
    description: description.present ? description.value : this.description,
    tagsJson: tagsJson.present ? tagsJson.value : this.tagsJson,
    rating: rating.present ? rating.value : this.rating,
    status: status.present ? status.value : this.status,
    detailJson: detailJson.present ? detailJson.value : this.detailJson,
    sourceMetadataJson: sourceMetadataJson.present
        ? sourceMetadataJson.value
        : this.sourceMetadataJson,
    cachedAt: cachedAt.present ? cachedAt.value : this.cachedAt,
  );
  MediaItemRow copyWithCompanion(MediaItemsCompanion data) {
    return MediaItemRow(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      type: data.type.present ? data.type.value : this.type,
      title: data.title.present ? data.title.value : this.title,
      url: data.url.present ? data.url.value : this.url,
      coverUrl: data.coverUrl.present ? data.coverUrl.value : this.coverUrl,
      author: data.author.present ? data.author.value : this.author,
      description: data.description.present
          ? data.description.value
          : this.description,
      tagsJson: data.tagsJson.present ? data.tagsJson.value : this.tagsJson,
      rating: data.rating.present ? data.rating.value : this.rating,
      status: data.status.present ? data.status.value : this.status,
      detailJson: data.detailJson.present
          ? data.detailJson.value
          : this.detailJson,
      sourceMetadataJson: data.sourceMetadataJson.present
          ? data.sourceMetadataJson.value
          : this.sourceMetadataJson,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaItemRow(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('type: $type, ')
          ..write('title: $title, ')
          ..write('url: $url, ')
          ..write('coverUrl: $coverUrl, ')
          ..write('author: $author, ')
          ..write('description: $description, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('rating: $rating, ')
          ..write('status: $status, ')
          ..write('detailJson: $detailJson, ')
          ..write('sourceMetadataJson: $sourceMetadataJson, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sourceId,
    remoteId,
    type,
    title,
    url,
    coverUrl,
    author,
    description,
    tagsJson,
    rating,
    status,
    detailJson,
    sourceMetadataJson,
    cachedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaItemRow &&
          other.sourceId == this.sourceId &&
          other.remoteId == this.remoteId &&
          other.type == this.type &&
          other.title == this.title &&
          other.url == this.url &&
          other.coverUrl == this.coverUrl &&
          other.author == this.author &&
          other.description == this.description &&
          other.tagsJson == this.tagsJson &&
          other.rating == this.rating &&
          other.status == this.status &&
          other.detailJson == this.detailJson &&
          other.sourceMetadataJson == this.sourceMetadataJson &&
          other.cachedAt == this.cachedAt);
}

class MediaItemsCompanion extends UpdateCompanion<MediaItemRow> {
  final Value<String> sourceId;
  final Value<String> remoteId;
  final Value<MediaType> type;
  final Value<String> title;
  final Value<String?> url;
  final Value<String?> coverUrl;
  final Value<String?> author;
  final Value<String?> description;
  final Value<String?> tagsJson;
  final Value<double?> rating;
  final Value<String?> status;
  final Value<String?> detailJson;
  final Value<String?> sourceMetadataJson;
  final Value<DateTime?> cachedAt;
  final Value<int> rowid;
  const MediaItemsCompanion({
    this.sourceId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.type = const Value.absent(),
    this.title = const Value.absent(),
    this.url = const Value.absent(),
    this.coverUrl = const Value.absent(),
    this.author = const Value.absent(),
    this.description = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.rating = const Value.absent(),
    this.status = const Value.absent(),
    this.detailJson = const Value.absent(),
    this.sourceMetadataJson = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MediaItemsCompanion.insert({
    required String sourceId,
    required String remoteId,
    required MediaType type,
    required String title,
    this.url = const Value.absent(),
    this.coverUrl = const Value.absent(),
    this.author = const Value.absent(),
    this.description = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.rating = const Value.absent(),
    this.status = const Value.absent(),
    this.detailJson = const Value.absent(),
    this.sourceMetadataJson = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       remoteId = Value(remoteId),
       type = Value(type),
       title = Value(title);
  static Insertable<MediaItemRow> custom({
    Expression<String>? sourceId,
    Expression<String>? remoteId,
    Expression<String>? type,
    Expression<String>? title,
    Expression<String>? url,
    Expression<String>? coverUrl,
    Expression<String>? author,
    Expression<String>? description,
    Expression<String>? tagsJson,
    Expression<double>? rating,
    Expression<String>? status,
    Expression<String>? detailJson,
    Expression<String>? sourceMetadataJson,
    Expression<DateTime>? cachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (remoteId != null) 'remote_id': remoteId,
      if (type != null) 'type': type,
      if (title != null) 'title': title,
      if (url != null) 'url': url,
      if (coverUrl != null) 'cover_url': coverUrl,
      if (author != null) 'author': author,
      if (description != null) 'description': description,
      if (tagsJson != null) 'tags_json': tagsJson,
      if (rating != null) 'rating': rating,
      if (status != null) 'status': status,
      if (detailJson != null) 'detail_json': detailJson,
      if (sourceMetadataJson != null)
        'source_metadata_json': sourceMetadataJson,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MediaItemsCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? remoteId,
    Value<MediaType>? type,
    Value<String>? title,
    Value<String?>? url,
    Value<String?>? coverUrl,
    Value<String?>? author,
    Value<String?>? description,
    Value<String?>? tagsJson,
    Value<double?>? rating,
    Value<String?>? status,
    Value<String?>? detailJson,
    Value<String?>? sourceMetadataJson,
    Value<DateTime?>? cachedAt,
    Value<int>? rowid,
  }) {
    return MediaItemsCompanion(
      sourceId: sourceId ?? this.sourceId,
      remoteId: remoteId ?? this.remoteId,
      type: type ?? this.type,
      title: title ?? this.title,
      url: url ?? this.url,
      coverUrl: coverUrl ?? this.coverUrl,
      author: author ?? this.author,
      description: description ?? this.description,
      tagsJson: tagsJson ?? this.tagsJson,
      rating: rating ?? this.rating,
      status: status ?? this.status,
      detailJson: detailJson ?? this.detailJson,
      sourceMetadataJson: sourceMetadataJson ?? this.sourceMetadataJson,
      cachedAt: cachedAt ?? this.cachedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $MediaItemsTable.$convertertype.toSql(type.value),
      );
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (coverUrl.present) {
      map['cover_url'] = Variable<String>(coverUrl.value);
    }
    if (author.present) {
      map['author'] = Variable<String>(author.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (tagsJson.present) {
      map['tags_json'] = Variable<String>(tagsJson.value);
    }
    if (rating.present) {
      map['rating'] = Variable<double>(rating.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (detailJson.present) {
      map['detail_json'] = Variable<String>(detailJson.value);
    }
    if (sourceMetadataJson.present) {
      map['source_metadata_json'] = Variable<String>(sourceMetadataJson.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaItemsCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('type: $type, ')
          ..write('title: $title, ')
          ..write('url: $url, ')
          ..write('coverUrl: $coverUrl, ')
          ..write('author: $author, ')
          ..write('description: $description, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('rating: $rating, ')
          ..write('status: $status, ')
          ..write('detailJson: $detailJson, ')
          ..write('sourceMetadataJson: $sourceMetadataJson, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChaptersTable extends Chapters
    with TableInfo<$ChaptersTable, ChapterRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChaptersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemSourceIdMeta = const VerificationMeta(
    'itemSourceId',
  );
  @override
  late final GeneratedColumn<String> itemSourceId = GeneratedColumn<String>(
    'item_source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemRemoteIdMeta = const VerificationMeta(
    'itemRemoteId',
  );
  @override
  late final GeneratedColumn<String> itemRemoteId = GeneratedColumn<String>(
    'item_remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  @override
  late final GeneratedColumn<double> number = GeneratedColumn<double>(
    'number',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortIndexMeta = const VerificationMeta(
    'sortIndex',
  );
  @override
  late final GeneratedColumn<int> sortIndex = GeneratedColumn<int>(
    'sort_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _volumeTitleMeta = const VerificationMeta(
    'volumeTitle',
  );
  @override
  late final GeneratedColumn<String> volumeTitle = GeneratedColumn<String>(
    'volume_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _releaseDateMeta = const VerificationMeta(
    'releaseDate',
  );
  @override
  late final GeneratedColumn<DateTime> releaseDate = GeneratedColumn<DateTime>(
    'release_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lockedMeta = const VerificationMeta('locked');
  @override
  late final GeneratedColumn<bool> locked = GeneratedColumn<bool>(
    'locked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("locked" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _contentJsonMeta = const VerificationMeta(
    'contentJson',
  );
  @override
  late final GeneratedColumn<String> contentJson = GeneratedColumn<String>(
    'content_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceMetadataJsonMeta =
      const VerificationMeta('sourceMetadataJson');
  @override
  late final GeneratedColumn<String> sourceMetadataJson =
      GeneratedColumn<String>(
        'source_metadata_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    sourceId,
    remoteId,
    itemSourceId,
    itemRemoteId,
    title,
    url,
    number,
    sortIndex,
    volumeTitle,
    releaseDate,
    locked,
    contentJson,
    sourceMetadataJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'chapters';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChapterRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteIdMeta);
    }
    if (data.containsKey('item_source_id')) {
      context.handle(
        _itemSourceIdMeta,
        itemSourceId.isAcceptableOrUnknown(
          data['item_source_id']!,
          _itemSourceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_itemSourceIdMeta);
    }
    if (data.containsKey('item_remote_id')) {
      context.handle(
        _itemRemoteIdMeta,
        itemRemoteId.isAcceptableOrUnknown(
          data['item_remote_id']!,
          _itemRemoteIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_itemRemoteIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    }
    if (data.containsKey('sort_index')) {
      context.handle(
        _sortIndexMeta,
        sortIndex.isAcceptableOrUnknown(data['sort_index']!, _sortIndexMeta),
      );
    }
    if (data.containsKey('volume_title')) {
      context.handle(
        _volumeTitleMeta,
        volumeTitle.isAcceptableOrUnknown(
          data['volume_title']!,
          _volumeTitleMeta,
        ),
      );
    }
    if (data.containsKey('release_date')) {
      context.handle(
        _releaseDateMeta,
        releaseDate.isAcceptableOrUnknown(
          data['release_date']!,
          _releaseDateMeta,
        ),
      );
    }
    if (data.containsKey('locked')) {
      context.handle(
        _lockedMeta,
        locked.isAcceptableOrUnknown(data['locked']!, _lockedMeta),
      );
    }
    if (data.containsKey('content_json')) {
      context.handle(
        _contentJsonMeta,
        contentJson.isAcceptableOrUnknown(
          data['content_json']!,
          _contentJsonMeta,
        ),
      );
    }
    if (data.containsKey('source_metadata_json')) {
      context.handle(
        _sourceMetadataJsonMeta,
        sourceMetadataJson.isAcceptableOrUnknown(
          data['source_metadata_json']!,
          _sourceMetadataJsonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceId, remoteId};
  @override
  ChapterRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChapterRow(
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      )!,
      itemSourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_source_id'],
      )!,
      itemRemoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_remote_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      ),
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}number'],
      ),
      sortIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_index'],
      )!,
      volumeTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}volume_title'],
      ),
      releaseDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}release_date'],
      ),
      locked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}locked'],
      )!,
      contentJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_json'],
      ),
      sourceMetadataJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_metadata_json'],
      ),
    );
  }

  @override
  $ChaptersTable createAlias(String alias) {
    return $ChaptersTable(attachedDatabase, alias);
  }
}

class ChapterRow extends DataClass implements Insertable<ChapterRow> {
  final String sourceId;
  final String remoteId;

  /// 所属作品的外键（复合）。
  final String itemSourceId;
  final String itemRemoteId;
  final String title;

  /// 章节页地址（取正文要用）。
  final String? url;

  /// 章节号，支持 4.5 / 4.a 这类小数与字母后缀（参考 Mihon 的章节号识别）。
  final double? number;

  /// 排序用序号，避免章节号缺失时顺序错乱。
  final int sortIndex;
  final String? volumeTitle;
  final DateTime? releaseDate;

  /// 付费 / 锁定章节：只标注，不绕过、不缓存、不导出。
  final bool locked;

  /// 正文 / 图片列表 / 播放线路，JSON。
  final String? contentJson;
  final String? sourceMetadataJson;
  const ChapterRow({
    required this.sourceId,
    required this.remoteId,
    required this.itemSourceId,
    required this.itemRemoteId,
    required this.title,
    this.url,
    this.number,
    required this.sortIndex,
    this.volumeTitle,
    this.releaseDate,
    required this.locked,
    this.contentJson,
    this.sourceMetadataJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['remote_id'] = Variable<String>(remoteId);
    map['item_source_id'] = Variable<String>(itemSourceId);
    map['item_remote_id'] = Variable<String>(itemRemoteId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || url != null) {
      map['url'] = Variable<String>(url);
    }
    if (!nullToAbsent || number != null) {
      map['number'] = Variable<double>(number);
    }
    map['sort_index'] = Variable<int>(sortIndex);
    if (!nullToAbsent || volumeTitle != null) {
      map['volume_title'] = Variable<String>(volumeTitle);
    }
    if (!nullToAbsent || releaseDate != null) {
      map['release_date'] = Variable<DateTime>(releaseDate);
    }
    map['locked'] = Variable<bool>(locked);
    if (!nullToAbsent || contentJson != null) {
      map['content_json'] = Variable<String>(contentJson);
    }
    if (!nullToAbsent || sourceMetadataJson != null) {
      map['source_metadata_json'] = Variable<String>(sourceMetadataJson);
    }
    return map;
  }

  ChaptersCompanion toCompanion(bool nullToAbsent) {
    return ChaptersCompanion(
      sourceId: Value(sourceId),
      remoteId: Value(remoteId),
      itemSourceId: Value(itemSourceId),
      itemRemoteId: Value(itemRemoteId),
      title: Value(title),
      url: url == null && nullToAbsent ? const Value.absent() : Value(url),
      number: number == null && nullToAbsent
          ? const Value.absent()
          : Value(number),
      sortIndex: Value(sortIndex),
      volumeTitle: volumeTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(volumeTitle),
      releaseDate: releaseDate == null && nullToAbsent
          ? const Value.absent()
          : Value(releaseDate),
      locked: Value(locked),
      contentJson: contentJson == null && nullToAbsent
          ? const Value.absent()
          : Value(contentJson),
      sourceMetadataJson: sourceMetadataJson == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceMetadataJson),
    );
  }

  factory ChapterRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChapterRow(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      remoteId: serializer.fromJson<String>(json['remoteId']),
      itemSourceId: serializer.fromJson<String>(json['itemSourceId']),
      itemRemoteId: serializer.fromJson<String>(json['itemRemoteId']),
      title: serializer.fromJson<String>(json['title']),
      url: serializer.fromJson<String?>(json['url']),
      number: serializer.fromJson<double?>(json['number']),
      sortIndex: serializer.fromJson<int>(json['sortIndex']),
      volumeTitle: serializer.fromJson<String?>(json['volumeTitle']),
      releaseDate: serializer.fromJson<DateTime?>(json['releaseDate']),
      locked: serializer.fromJson<bool>(json['locked']),
      contentJson: serializer.fromJson<String?>(json['contentJson']),
      sourceMetadataJson: serializer.fromJson<String?>(
        json['sourceMetadataJson'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'remoteId': serializer.toJson<String>(remoteId),
      'itemSourceId': serializer.toJson<String>(itemSourceId),
      'itemRemoteId': serializer.toJson<String>(itemRemoteId),
      'title': serializer.toJson<String>(title),
      'url': serializer.toJson<String?>(url),
      'number': serializer.toJson<double?>(number),
      'sortIndex': serializer.toJson<int>(sortIndex),
      'volumeTitle': serializer.toJson<String?>(volumeTitle),
      'releaseDate': serializer.toJson<DateTime?>(releaseDate),
      'locked': serializer.toJson<bool>(locked),
      'contentJson': serializer.toJson<String?>(contentJson),
      'sourceMetadataJson': serializer.toJson<String?>(sourceMetadataJson),
    };
  }

  ChapterRow copyWith({
    String? sourceId,
    String? remoteId,
    String? itemSourceId,
    String? itemRemoteId,
    String? title,
    Value<String?> url = const Value.absent(),
    Value<double?> number = const Value.absent(),
    int? sortIndex,
    Value<String?> volumeTitle = const Value.absent(),
    Value<DateTime?> releaseDate = const Value.absent(),
    bool? locked,
    Value<String?> contentJson = const Value.absent(),
    Value<String?> sourceMetadataJson = const Value.absent(),
  }) => ChapterRow(
    sourceId: sourceId ?? this.sourceId,
    remoteId: remoteId ?? this.remoteId,
    itemSourceId: itemSourceId ?? this.itemSourceId,
    itemRemoteId: itemRemoteId ?? this.itemRemoteId,
    title: title ?? this.title,
    url: url.present ? url.value : this.url,
    number: number.present ? number.value : this.number,
    sortIndex: sortIndex ?? this.sortIndex,
    volumeTitle: volumeTitle.present ? volumeTitle.value : this.volumeTitle,
    releaseDate: releaseDate.present ? releaseDate.value : this.releaseDate,
    locked: locked ?? this.locked,
    contentJson: contentJson.present ? contentJson.value : this.contentJson,
    sourceMetadataJson: sourceMetadataJson.present
        ? sourceMetadataJson.value
        : this.sourceMetadataJson,
  );
  ChapterRow copyWithCompanion(ChaptersCompanion data) {
    return ChapterRow(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      itemSourceId: data.itemSourceId.present
          ? data.itemSourceId.value
          : this.itemSourceId,
      itemRemoteId: data.itemRemoteId.present
          ? data.itemRemoteId.value
          : this.itemRemoteId,
      title: data.title.present ? data.title.value : this.title,
      url: data.url.present ? data.url.value : this.url,
      number: data.number.present ? data.number.value : this.number,
      sortIndex: data.sortIndex.present ? data.sortIndex.value : this.sortIndex,
      volumeTitle: data.volumeTitle.present
          ? data.volumeTitle.value
          : this.volumeTitle,
      releaseDate: data.releaseDate.present
          ? data.releaseDate.value
          : this.releaseDate,
      locked: data.locked.present ? data.locked.value : this.locked,
      contentJson: data.contentJson.present
          ? data.contentJson.value
          : this.contentJson,
      sourceMetadataJson: data.sourceMetadataJson.present
          ? data.sourceMetadataJson.value
          : this.sourceMetadataJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChapterRow(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('itemSourceId: $itemSourceId, ')
          ..write('itemRemoteId: $itemRemoteId, ')
          ..write('title: $title, ')
          ..write('url: $url, ')
          ..write('number: $number, ')
          ..write('sortIndex: $sortIndex, ')
          ..write('volumeTitle: $volumeTitle, ')
          ..write('releaseDate: $releaseDate, ')
          ..write('locked: $locked, ')
          ..write('contentJson: $contentJson, ')
          ..write('sourceMetadataJson: $sourceMetadataJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sourceId,
    remoteId,
    itemSourceId,
    itemRemoteId,
    title,
    url,
    number,
    sortIndex,
    volumeTitle,
    releaseDate,
    locked,
    contentJson,
    sourceMetadataJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChapterRow &&
          other.sourceId == this.sourceId &&
          other.remoteId == this.remoteId &&
          other.itemSourceId == this.itemSourceId &&
          other.itemRemoteId == this.itemRemoteId &&
          other.title == this.title &&
          other.url == this.url &&
          other.number == this.number &&
          other.sortIndex == this.sortIndex &&
          other.volumeTitle == this.volumeTitle &&
          other.releaseDate == this.releaseDate &&
          other.locked == this.locked &&
          other.contentJson == this.contentJson &&
          other.sourceMetadataJson == this.sourceMetadataJson);
}

class ChaptersCompanion extends UpdateCompanion<ChapterRow> {
  final Value<String> sourceId;
  final Value<String> remoteId;
  final Value<String> itemSourceId;
  final Value<String> itemRemoteId;
  final Value<String> title;
  final Value<String?> url;
  final Value<double?> number;
  final Value<int> sortIndex;
  final Value<String?> volumeTitle;
  final Value<DateTime?> releaseDate;
  final Value<bool> locked;
  final Value<String?> contentJson;
  final Value<String?> sourceMetadataJson;
  final Value<int> rowid;
  const ChaptersCompanion({
    this.sourceId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.itemSourceId = const Value.absent(),
    this.itemRemoteId = const Value.absent(),
    this.title = const Value.absent(),
    this.url = const Value.absent(),
    this.number = const Value.absent(),
    this.sortIndex = const Value.absent(),
    this.volumeTitle = const Value.absent(),
    this.releaseDate = const Value.absent(),
    this.locked = const Value.absent(),
    this.contentJson = const Value.absent(),
    this.sourceMetadataJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChaptersCompanion.insert({
    required String sourceId,
    required String remoteId,
    required String itemSourceId,
    required String itemRemoteId,
    required String title,
    this.url = const Value.absent(),
    this.number = const Value.absent(),
    this.sortIndex = const Value.absent(),
    this.volumeTitle = const Value.absent(),
    this.releaseDate = const Value.absent(),
    this.locked = const Value.absent(),
    this.contentJson = const Value.absent(),
    this.sourceMetadataJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       remoteId = Value(remoteId),
       itemSourceId = Value(itemSourceId),
       itemRemoteId = Value(itemRemoteId),
       title = Value(title);
  static Insertable<ChapterRow> custom({
    Expression<String>? sourceId,
    Expression<String>? remoteId,
    Expression<String>? itemSourceId,
    Expression<String>? itemRemoteId,
    Expression<String>? title,
    Expression<String>? url,
    Expression<double>? number,
    Expression<int>? sortIndex,
    Expression<String>? volumeTitle,
    Expression<DateTime>? releaseDate,
    Expression<bool>? locked,
    Expression<String>? contentJson,
    Expression<String>? sourceMetadataJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (remoteId != null) 'remote_id': remoteId,
      if (itemSourceId != null) 'item_source_id': itemSourceId,
      if (itemRemoteId != null) 'item_remote_id': itemRemoteId,
      if (title != null) 'title': title,
      if (url != null) 'url': url,
      if (number != null) 'number': number,
      if (sortIndex != null) 'sort_index': sortIndex,
      if (volumeTitle != null) 'volume_title': volumeTitle,
      if (releaseDate != null) 'release_date': releaseDate,
      if (locked != null) 'locked': locked,
      if (contentJson != null) 'content_json': contentJson,
      if (sourceMetadataJson != null)
        'source_metadata_json': sourceMetadataJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChaptersCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? remoteId,
    Value<String>? itemSourceId,
    Value<String>? itemRemoteId,
    Value<String>? title,
    Value<String?>? url,
    Value<double?>? number,
    Value<int>? sortIndex,
    Value<String?>? volumeTitle,
    Value<DateTime?>? releaseDate,
    Value<bool>? locked,
    Value<String?>? contentJson,
    Value<String?>? sourceMetadataJson,
    Value<int>? rowid,
  }) {
    return ChaptersCompanion(
      sourceId: sourceId ?? this.sourceId,
      remoteId: remoteId ?? this.remoteId,
      itemSourceId: itemSourceId ?? this.itemSourceId,
      itemRemoteId: itemRemoteId ?? this.itemRemoteId,
      title: title ?? this.title,
      url: url ?? this.url,
      number: number ?? this.number,
      sortIndex: sortIndex ?? this.sortIndex,
      volumeTitle: volumeTitle ?? this.volumeTitle,
      releaseDate: releaseDate ?? this.releaseDate,
      locked: locked ?? this.locked,
      contentJson: contentJson ?? this.contentJson,
      sourceMetadataJson: sourceMetadataJson ?? this.sourceMetadataJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (itemSourceId.present) {
      map['item_source_id'] = Variable<String>(itemSourceId.value);
    }
    if (itemRemoteId.present) {
      map['item_remote_id'] = Variable<String>(itemRemoteId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (number.present) {
      map['number'] = Variable<double>(number.value);
    }
    if (sortIndex.present) {
      map['sort_index'] = Variable<int>(sortIndex.value);
    }
    if (volumeTitle.present) {
      map['volume_title'] = Variable<String>(volumeTitle.value);
    }
    if (releaseDate.present) {
      map['release_date'] = Variable<DateTime>(releaseDate.value);
    }
    if (locked.present) {
      map['locked'] = Variable<bool>(locked.value);
    }
    if (contentJson.present) {
      map['content_json'] = Variable<String>(contentJson.value);
    }
    if (sourceMetadataJson.present) {
      map['source_metadata_json'] = Variable<String>(sourceMetadataJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChaptersCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('itemSourceId: $itemSourceId, ')
          ..write('itemRemoteId: $itemRemoteId, ')
          ..write('title: $title, ')
          ..write('url: $url, ')
          ..write('number: $number, ')
          ..write('sortIndex: $sortIndex, ')
          ..write('volumeTitle: $volumeTitle, ')
          ..write('releaseDate: $releaseDate, ')
          ..write('locked: $locked, ')
          ..write('contentJson: $contentJson, ')
          ..write('sourceMetadataJson: $sourceMetadataJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LibraryEntriesTable extends LibraryEntries
    with TableInfo<$LibraryEntriesTable, LibraryEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LibraryEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<MediaType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<MediaType>($LibraryEntriesTable.$convertertype);
  static const VerificationMeta _progressMeta = const VerificationMeta(
    'progress',
  );
  @override
  late final GeneratedColumn<double> progress = GeneratedColumn<double>(
    'progress',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant<double>(0),
  );
  static const VerificationMeta _scoreMeta = const VerificationMeta('score');
  @override
  late final GeneratedColumn<int> score = GeneratedColumn<int>(
    'score',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('doing'),
  );
  static const VerificationMeta _pinnedMeta = const VerificationMeta('pinned');
  @override
  late final GeneratedColumn<bool> pinned = GeneratedColumn<bool>(
    'pinned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("pinned" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _unreadCountMeta = const VerificationMeta(
    'unreadCount',
  );
  @override
  late final GeneratedColumn<int> unreadCount = GeneratedColumn<int>(
    'unread_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sourceId,
    remoteId,
    type,
    progress,
    score,
    status,
    pinned,
    unreadCount,
    addedAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'library_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<LibraryEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteIdMeta);
    }
    if (data.containsKey('progress')) {
      context.handle(
        _progressMeta,
        progress.isAcceptableOrUnknown(data['progress']!, _progressMeta),
      );
    }
    if (data.containsKey('score')) {
      context.handle(
        _scoreMeta,
        score.isAcceptableOrUnknown(data['score']!, _scoreMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('pinned')) {
      context.handle(
        _pinnedMeta,
        pinned.isAcceptableOrUnknown(data['pinned']!, _pinnedMeta),
      );
    }
    if (data.containsKey('unread_count')) {
      context.handle(
        _unreadCountMeta,
        unreadCount.isAcceptableOrUnknown(
          data['unread_count']!,
          _unreadCountMeta,
        ),
      );
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceId, remoteId};
  @override
  LibraryEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LibraryEntryRow(
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      )!,
      type: $LibraryEntriesTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      progress: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}progress'],
      )!,
      score: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}score'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      pinned: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}pinned'],
      )!,
      unreadCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unread_count'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LibraryEntriesTable createAlias(String alias) {
    return $LibraryEntriesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<MediaType, String, String> $convertertype =
      const EnumNameConverter<MediaType>(MediaType.values);
}

class LibraryEntryRow extends DataClass implements Insertable<LibraryEntryRow> {
  final String sourceId;
  final String remoteId;
  final MediaType type;

  /// 看到第几章（番剧为集数）。
  final double progress;

  /// 用户评分（0~10，未评为 null）。
  final int? score;

  /// 在看 / 想看 / 看过 / 搁置 / 抛弃（对齐 Bangumi 五态）。
  final String status;
  final bool pinned;

  /// 来源报告的未读/新增章数（LK 有此能力，其他源靠刷新对比）。
  final int unreadCount;
  final DateTime addedAt;
  final DateTime updatedAt;
  const LibraryEntryRow({
    required this.sourceId,
    required this.remoteId,
    required this.type,
    required this.progress,
    this.score,
    required this.status,
    required this.pinned,
    required this.unreadCount,
    required this.addedAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['remote_id'] = Variable<String>(remoteId);
    {
      map['type'] = Variable<String>(
        $LibraryEntriesTable.$convertertype.toSql(type),
      );
    }
    map['progress'] = Variable<double>(progress);
    if (!nullToAbsent || score != null) {
      map['score'] = Variable<int>(score);
    }
    map['status'] = Variable<String>(status);
    map['pinned'] = Variable<bool>(pinned);
    map['unread_count'] = Variable<int>(unreadCount);
    map['added_at'] = Variable<DateTime>(addedAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LibraryEntriesCompanion toCompanion(bool nullToAbsent) {
    return LibraryEntriesCompanion(
      sourceId: Value(sourceId),
      remoteId: Value(remoteId),
      type: Value(type),
      progress: Value(progress),
      score: score == null && nullToAbsent
          ? const Value.absent()
          : Value(score),
      status: Value(status),
      pinned: Value(pinned),
      unreadCount: Value(unreadCount),
      addedAt: Value(addedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory LibraryEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LibraryEntryRow(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      remoteId: serializer.fromJson<String>(json['remoteId']),
      type: $LibraryEntriesTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      progress: serializer.fromJson<double>(json['progress']),
      score: serializer.fromJson<int?>(json['score']),
      status: serializer.fromJson<String>(json['status']),
      pinned: serializer.fromJson<bool>(json['pinned']),
      unreadCount: serializer.fromJson<int>(json['unreadCount']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'remoteId': serializer.toJson<String>(remoteId),
      'type': serializer.toJson<String>(
        $LibraryEntriesTable.$convertertype.toJson(type),
      ),
      'progress': serializer.toJson<double>(progress),
      'score': serializer.toJson<int?>(score),
      'status': serializer.toJson<String>(status),
      'pinned': serializer.toJson<bool>(pinned),
      'unreadCount': serializer.toJson<int>(unreadCount),
      'addedAt': serializer.toJson<DateTime>(addedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LibraryEntryRow copyWith({
    String? sourceId,
    String? remoteId,
    MediaType? type,
    double? progress,
    Value<int?> score = const Value.absent(),
    String? status,
    bool? pinned,
    int? unreadCount,
    DateTime? addedAt,
    DateTime? updatedAt,
  }) => LibraryEntryRow(
    sourceId: sourceId ?? this.sourceId,
    remoteId: remoteId ?? this.remoteId,
    type: type ?? this.type,
    progress: progress ?? this.progress,
    score: score.present ? score.value : this.score,
    status: status ?? this.status,
    pinned: pinned ?? this.pinned,
    unreadCount: unreadCount ?? this.unreadCount,
    addedAt: addedAt ?? this.addedAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LibraryEntryRow copyWithCompanion(LibraryEntriesCompanion data) {
    return LibraryEntryRow(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      type: data.type.present ? data.type.value : this.type,
      progress: data.progress.present ? data.progress.value : this.progress,
      score: data.score.present ? data.score.value : this.score,
      status: data.status.present ? data.status.value : this.status,
      pinned: data.pinned.present ? data.pinned.value : this.pinned,
      unreadCount: data.unreadCount.present
          ? data.unreadCount.value
          : this.unreadCount,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LibraryEntryRow(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('type: $type, ')
          ..write('progress: $progress, ')
          ..write('score: $score, ')
          ..write('status: $status, ')
          ..write('pinned: $pinned, ')
          ..write('unreadCount: $unreadCount, ')
          ..write('addedAt: $addedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sourceId,
    remoteId,
    type,
    progress,
    score,
    status,
    pinned,
    unreadCount,
    addedAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LibraryEntryRow &&
          other.sourceId == this.sourceId &&
          other.remoteId == this.remoteId &&
          other.type == this.type &&
          other.progress == this.progress &&
          other.score == this.score &&
          other.status == this.status &&
          other.pinned == this.pinned &&
          other.unreadCount == this.unreadCount &&
          other.addedAt == this.addedAt &&
          other.updatedAt == this.updatedAt);
}

class LibraryEntriesCompanion extends UpdateCompanion<LibraryEntryRow> {
  final Value<String> sourceId;
  final Value<String> remoteId;
  final Value<MediaType> type;
  final Value<double> progress;
  final Value<int?> score;
  final Value<String> status;
  final Value<bool> pinned;
  final Value<int> unreadCount;
  final Value<DateTime> addedAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LibraryEntriesCompanion({
    this.sourceId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.type = const Value.absent(),
    this.progress = const Value.absent(),
    this.score = const Value.absent(),
    this.status = const Value.absent(),
    this.pinned = const Value.absent(),
    this.unreadCount = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LibraryEntriesCompanion.insert({
    required String sourceId,
    required String remoteId,
    required MediaType type,
    this.progress = const Value.absent(),
    this.score = const Value.absent(),
    this.status = const Value.absent(),
    this.pinned = const Value.absent(),
    this.unreadCount = const Value.absent(),
    required DateTime addedAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       remoteId = Value(remoteId),
       type = Value(type),
       addedAt = Value(addedAt),
       updatedAt = Value(updatedAt);
  static Insertable<LibraryEntryRow> custom({
    Expression<String>? sourceId,
    Expression<String>? remoteId,
    Expression<String>? type,
    Expression<double>? progress,
    Expression<int>? score,
    Expression<String>? status,
    Expression<bool>? pinned,
    Expression<int>? unreadCount,
    Expression<DateTime>? addedAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (remoteId != null) 'remote_id': remoteId,
      if (type != null) 'type': type,
      if (progress != null) 'progress': progress,
      if (score != null) 'score': score,
      if (status != null) 'status': status,
      if (pinned != null) 'pinned': pinned,
      if (unreadCount != null) 'unread_count': unreadCount,
      if (addedAt != null) 'added_at': addedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LibraryEntriesCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? remoteId,
    Value<MediaType>? type,
    Value<double>? progress,
    Value<int?>? score,
    Value<String>? status,
    Value<bool>? pinned,
    Value<int>? unreadCount,
    Value<DateTime>? addedAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return LibraryEntriesCompanion(
      sourceId: sourceId ?? this.sourceId,
      remoteId: remoteId ?? this.remoteId,
      type: type ?? this.type,
      progress: progress ?? this.progress,
      score: score ?? this.score,
      status: status ?? this.status,
      pinned: pinned ?? this.pinned,
      unreadCount: unreadCount ?? this.unreadCount,
      addedAt: addedAt ?? this.addedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $LibraryEntriesTable.$convertertype.toSql(type.value),
      );
    }
    if (progress.present) {
      map['progress'] = Variable<double>(progress.value);
    }
    if (score.present) {
      map['score'] = Variable<int>(score.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (pinned.present) {
      map['pinned'] = Variable<bool>(pinned.value);
    }
    if (unreadCount.present) {
      map['unread_count'] = Variable<int>(unreadCount.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LibraryEntriesCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('type: $type, ')
          ..write('progress: $progress, ')
          ..write('score: $score, ')
          ..write('status: $status, ')
          ..write('pinned: $pinned, ')
          ..write('unreadCount: $unreadCount, ')
          ..write('addedAt: $addedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, CategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _moduleMeta = const VerificationMeta('module');
  @override
  late final GeneratedColumn<String> module = GeneratedColumn<String>(
    'module',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manga'),
  );
  static const VerificationMeta _sortIndexMeta = const VerificationMeta(
    'sortIndex',
  );
  @override
  late final GeneratedColumn<int> sortIndex = GeneratedColumn<int>(
    'sort_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _hiddenMeta = const VerificationMeta('hidden');
  @override
  late final GeneratedColumn<bool> hidden = GeneratedColumn<bool>(
    'hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hidden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _rulesJsonMeta = const VerificationMeta(
    'rulesJson',
  );
  @override
  late final GeneratedColumn<String> rulesJson = GeneratedColumn<String>(
    'rules_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    module,
    sortIndex,
    hidden,
    rulesJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('module')) {
      context.handle(
        _moduleMeta,
        module.isAcceptableOrUnknown(data['module']!, _moduleMeta),
      );
    }
    if (data.containsKey('sort_index')) {
      context.handle(
        _sortIndexMeta,
        sortIndex.isAcceptableOrUnknown(data['sort_index']!, _sortIndexMeta),
      );
    }
    if (data.containsKey('hidden')) {
      context.handle(
        _hiddenMeta,
        hidden.isAcceptableOrUnknown(data['hidden']!, _hiddenMeta),
      );
    }
    if (data.containsKey('rules_json')) {
      context.handle(
        _rulesJsonMeta,
        rulesJson.isAcceptableOrUnknown(data['rules_json']!, _rulesJsonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      module: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}module'],
      )!,
      sortIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_index'],
      )!,
      hidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hidden'],
      )!,
      rulesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rules_json'],
      ),
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class CategoryRow extends DataClass implements Insertable<CategoryRow> {
  final int id;
  final String name;

  /// Owning workspace, persisted as MediaType.name. Real writes set this explicitly.
  final String module;
  final int sortIndex;
  final bool hidden;

  /// null 为手动分类；非空为版本化的本地筛选规则。
  final String? rulesJson;
  const CategoryRow({
    required this.id,
    required this.name,
    required this.module,
    required this.sortIndex,
    required this.hidden,
    this.rulesJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['module'] = Variable<String>(module);
    map['sort_index'] = Variable<int>(sortIndex);
    map['hidden'] = Variable<bool>(hidden);
    if (!nullToAbsent || rulesJson != null) {
      map['rules_json'] = Variable<String>(rulesJson);
    }
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      module: Value(module),
      sortIndex: Value(sortIndex),
      hidden: Value(hidden),
      rulesJson: rulesJson == null && nullToAbsent
          ? const Value.absent()
          : Value(rulesJson),
    );
  }

  factory CategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      module: serializer.fromJson<String>(json['module']),
      sortIndex: serializer.fromJson<int>(json['sortIndex']),
      hidden: serializer.fromJson<bool>(json['hidden']),
      rulesJson: serializer.fromJson<String?>(json['rulesJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'module': serializer.toJson<String>(module),
      'sortIndex': serializer.toJson<int>(sortIndex),
      'hidden': serializer.toJson<bool>(hidden),
      'rulesJson': serializer.toJson<String?>(rulesJson),
    };
  }

  CategoryRow copyWith({
    int? id,
    String? name,
    String? module,
    int? sortIndex,
    bool? hidden,
    Value<String?> rulesJson = const Value.absent(),
  }) => CategoryRow(
    id: id ?? this.id,
    name: name ?? this.name,
    module: module ?? this.module,
    sortIndex: sortIndex ?? this.sortIndex,
    hidden: hidden ?? this.hidden,
    rulesJson: rulesJson.present ? rulesJson.value : this.rulesJson,
  );
  CategoryRow copyWithCompanion(CategoriesCompanion data) {
    return CategoryRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      module: data.module.present ? data.module.value : this.module,
      sortIndex: data.sortIndex.present ? data.sortIndex.value : this.sortIndex,
      hidden: data.hidden.present ? data.hidden.value : this.hidden,
      rulesJson: data.rulesJson.present ? data.rulesJson.value : this.rulesJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('module: $module, ')
          ..write('sortIndex: $sortIndex, ')
          ..write('hidden: $hidden, ')
          ..write('rulesJson: $rulesJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, module, sortIndex, hidden, rulesJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.module == this.module &&
          other.sortIndex == this.sortIndex &&
          other.hidden == this.hidden &&
          other.rulesJson == this.rulesJson);
}

class CategoriesCompanion extends UpdateCompanion<CategoryRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> module;
  final Value<int> sortIndex;
  final Value<bool> hidden;
  final Value<String?> rulesJson;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.module = const Value.absent(),
    this.sortIndex = const Value.absent(),
    this.hidden = const Value.absent(),
    this.rulesJson = const Value.absent(),
  });
  CategoriesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.module = const Value.absent(),
    this.sortIndex = const Value.absent(),
    this.hidden = const Value.absent(),
    this.rulesJson = const Value.absent(),
  }) : name = Value(name);
  static Insertable<CategoryRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? module,
    Expression<int>? sortIndex,
    Expression<bool>? hidden,
    Expression<String>? rulesJson,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (module != null) 'module': module,
      if (sortIndex != null) 'sort_index': sortIndex,
      if (hidden != null) 'hidden': hidden,
      if (rulesJson != null) 'rules_json': rulesJson,
    });
  }

  CategoriesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? module,
    Value<int>? sortIndex,
    Value<bool>? hidden,
    Value<String?>? rulesJson,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      module: module ?? this.module,
      sortIndex: sortIndex ?? this.sortIndex,
      hidden: hidden ?? this.hidden,
      rulesJson: rulesJson ?? this.rulesJson,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (module.present) {
      map['module'] = Variable<String>(module.value);
    }
    if (sortIndex.present) {
      map['sort_index'] = Variable<int>(sortIndex.value);
    }
    if (hidden.present) {
      map['hidden'] = Variable<bool>(hidden.value);
    }
    if (rulesJson.present) {
      map['rules_json'] = Variable<String>(rulesJson.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('module: $module, ')
          ..write('sortIndex: $sortIndex, ')
          ..write('hidden: $hidden, ')
          ..write('rulesJson: $rulesJson')
          ..write(')'))
        .toString();
  }
}

class $LibraryCategoryLinksTable extends LibraryCategoryLinks
    with TableInfo<$LibraryCategoryLinksTable, LibraryCategoryLinkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LibraryCategoryLinksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [sourceId, remoteId, categoryId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'library_category_links';
  @override
  VerificationContext validateIntegrity(
    Insertable<LibraryCategoryLinkRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceId, remoteId, categoryId};
  @override
  LibraryCategoryLinkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LibraryCategoryLinkRow(
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      )!,
    );
  }

  @override
  $LibraryCategoryLinksTable createAlias(String alias) {
    return $LibraryCategoryLinksTable(attachedDatabase, alias);
  }
}

class LibraryCategoryLinkRow extends DataClass
    implements Insertable<LibraryCategoryLinkRow> {
  final String sourceId;
  final String remoteId;
  final int categoryId;
  const LibraryCategoryLinkRow({
    required this.sourceId,
    required this.remoteId,
    required this.categoryId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['remote_id'] = Variable<String>(remoteId);
    map['category_id'] = Variable<int>(categoryId);
    return map;
  }

  LibraryCategoryLinksCompanion toCompanion(bool nullToAbsent) {
    return LibraryCategoryLinksCompanion(
      sourceId: Value(sourceId),
      remoteId: Value(remoteId),
      categoryId: Value(categoryId),
    );
  }

  factory LibraryCategoryLinkRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LibraryCategoryLinkRow(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      remoteId: serializer.fromJson<String>(json['remoteId']),
      categoryId: serializer.fromJson<int>(json['categoryId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'remoteId': serializer.toJson<String>(remoteId),
      'categoryId': serializer.toJson<int>(categoryId),
    };
  }

  LibraryCategoryLinkRow copyWith({
    String? sourceId,
    String? remoteId,
    int? categoryId,
  }) => LibraryCategoryLinkRow(
    sourceId: sourceId ?? this.sourceId,
    remoteId: remoteId ?? this.remoteId,
    categoryId: categoryId ?? this.categoryId,
  );
  LibraryCategoryLinkRow copyWithCompanion(LibraryCategoryLinksCompanion data) {
    return LibraryCategoryLinkRow(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LibraryCategoryLinkRow(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('categoryId: $categoryId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sourceId, remoteId, categoryId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LibraryCategoryLinkRow &&
          other.sourceId == this.sourceId &&
          other.remoteId == this.remoteId &&
          other.categoryId == this.categoryId);
}

class LibraryCategoryLinksCompanion
    extends UpdateCompanion<LibraryCategoryLinkRow> {
  final Value<String> sourceId;
  final Value<String> remoteId;
  final Value<int> categoryId;
  final Value<int> rowid;
  const LibraryCategoryLinksCompanion({
    this.sourceId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LibraryCategoryLinksCompanion.insert({
    required String sourceId,
    required String remoteId,
    required int categoryId,
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       remoteId = Value(remoteId),
       categoryId = Value(categoryId);
  static Insertable<LibraryCategoryLinkRow> custom({
    Expression<String>? sourceId,
    Expression<String>? remoteId,
    Expression<int>? categoryId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (remoteId != null) 'remote_id': remoteId,
      if (categoryId != null) 'category_id': categoryId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LibraryCategoryLinksCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? remoteId,
    Value<int>? categoryId,
    Value<int>? rowid,
  }) {
    return LibraryCategoryLinksCompanion(
      sourceId: sourceId ?? this.sourceId,
      remoteId: remoteId ?? this.remoteId,
      categoryId: categoryId ?? this.categoryId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LibraryCategoryLinksCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('categoryId: $categoryId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HistoriesTable extends Histories
    with TableInfo<$HistoriesTable, HistoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HistoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterSourceIdMeta = const VerificationMeta(
    'chapterSourceId',
  );
  @override
  late final GeneratedColumn<String> chapterSourceId = GeneratedColumn<String>(
    'chapter_source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterRemoteIdMeta = const VerificationMeta(
    'chapterRemoteId',
  );
  @override
  late final GeneratedColumn<String> chapterRemoteId = GeneratedColumn<String>(
    'chapter_remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<double> position = GeneratedColumn<double>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant<double>(0),
  );
  static const VerificationMeta _mangaPartMeta = const VerificationMeta(
    'mangaPart',
  );
  @override
  late final GeneratedColumn<int> mangaPart = GeneratedColumn<int>(
    'manga_part',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isCompleteMeta = const VerificationMeta(
    'isComplete',
  );
  @override
  late final GeneratedColumn<bool> isComplete = GeneratedColumn<bool>(
    'is_complete',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_complete" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _totalUnitsMeta = const VerificationMeta(
    'totalUnits',
  );
  @override
  late final GeneratedColumn<double> totalUnits = GeneratedColumn<double>(
    'total_units',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deviceMeta = const VerificationMeta('device');
  @override
  late final GeneratedColumn<String> device = GeneratedColumn<String>(
    'device',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _visitedAtMeta = const VerificationMeta(
    'visitedAt',
  );
  @override
  late final GeneratedColumn<DateTime> visitedAt = GeneratedColumn<DateTime>(
    'visited_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _incognitoMeta = const VerificationMeta(
    'incognito',
  );
  @override
  late final GeneratedColumn<bool> incognito = GeneratedColumn<bool>(
    'incognito',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("incognito" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sourceId,
    remoteId,
    chapterSourceId,
    chapterRemoteId,
    position,
    mangaPart,
    isComplete,
    totalUnits,
    device,
    visitedAt,
    incognito,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'histories';
  @override
  VerificationContext validateIntegrity(
    Insertable<HistoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteIdMeta);
    }
    if (data.containsKey('chapter_source_id')) {
      context.handle(
        _chapterSourceIdMeta,
        chapterSourceId.isAcceptableOrUnknown(
          data['chapter_source_id']!,
          _chapterSourceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_chapterSourceIdMeta);
    }
    if (data.containsKey('chapter_remote_id')) {
      context.handle(
        _chapterRemoteIdMeta,
        chapterRemoteId.isAcceptableOrUnknown(
          data['chapter_remote_id']!,
          _chapterRemoteIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_chapterRemoteIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('manga_part')) {
      context.handle(
        _mangaPartMeta,
        mangaPart.isAcceptableOrUnknown(data['manga_part']!, _mangaPartMeta),
      );
    }
    if (data.containsKey('is_complete')) {
      context.handle(
        _isCompleteMeta,
        isComplete.isAcceptableOrUnknown(data['is_complete']!, _isCompleteMeta),
      );
    }
    if (data.containsKey('total_units')) {
      context.handle(
        _totalUnitsMeta,
        totalUnits.isAcceptableOrUnknown(data['total_units']!, _totalUnitsMeta),
      );
    }
    if (data.containsKey('device')) {
      context.handle(
        _deviceMeta,
        device.isAcceptableOrUnknown(data['device']!, _deviceMeta),
      );
    }
    if (data.containsKey('visited_at')) {
      context.handle(
        _visitedAtMeta,
        visitedAt.isAcceptableOrUnknown(data['visited_at']!, _visitedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_visitedAtMeta);
    }
    if (data.containsKey('incognito')) {
      context.handle(
        _incognitoMeta,
        incognito.isAcceptableOrUnknown(data['incognito']!, _incognitoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HistoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HistoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      )!,
      chapterSourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_source_id'],
      )!,
      chapterRemoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_remote_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}position'],
      )!,
      mangaPart: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}manga_part'],
      )!,
      isComplete: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_complete'],
      )!,
      totalUnits: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}total_units'],
      ),
      device: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device'],
      ),
      visitedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}visited_at'],
      )!,
      incognito: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}incognito'],
      )!,
    );
  }

  @override
  $HistoriesTable createAlias(String alias) {
    return $HistoriesTable(attachedDatabase, alias);
  }
}

class HistoryRow extends DataClass implements Insertable<HistoryRow> {
  final int id;
  final String sourceId;
  final String remoteId;
  final String chapterSourceId;
  final String chapterRemoteId;

  /// 位置：番剧为秒，漫画为页，小说为段落偏移。
  final double position;

  /// Manga display region: 0 = whole image, 1 = left half, 2 = right half.
  final int mangaPart;

  /// Chapter finished at its actual end. Explicit manga read state wins.
  final bool isComplete;

  /// Total countable units: anime seconds, manga pages, novel layout blocks.
  final double? totalUnits;

  /// 产生该记录的设备标识（多设备同步时用于冲突判断）。
  final String? device;
  final DateTime visitedAt;

  /// 无痕模式产生的记录不参与同步。
  final bool incognito;
  const HistoryRow({
    required this.id,
    required this.sourceId,
    required this.remoteId,
    required this.chapterSourceId,
    required this.chapterRemoteId,
    required this.position,
    required this.mangaPart,
    required this.isComplete,
    this.totalUnits,
    this.device,
    required this.visitedAt,
    required this.incognito,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['source_id'] = Variable<String>(sourceId);
    map['remote_id'] = Variable<String>(remoteId);
    map['chapter_source_id'] = Variable<String>(chapterSourceId);
    map['chapter_remote_id'] = Variable<String>(chapterRemoteId);
    map['position'] = Variable<double>(position);
    map['manga_part'] = Variable<int>(mangaPart);
    map['is_complete'] = Variable<bool>(isComplete);
    if (!nullToAbsent || totalUnits != null) {
      map['total_units'] = Variable<double>(totalUnits);
    }
    if (!nullToAbsent || device != null) {
      map['device'] = Variable<String>(device);
    }
    map['visited_at'] = Variable<DateTime>(visitedAt);
    map['incognito'] = Variable<bool>(incognito);
    return map;
  }

  HistoriesCompanion toCompanion(bool nullToAbsent) {
    return HistoriesCompanion(
      id: Value(id),
      sourceId: Value(sourceId),
      remoteId: Value(remoteId),
      chapterSourceId: Value(chapterSourceId),
      chapterRemoteId: Value(chapterRemoteId),
      position: Value(position),
      mangaPart: Value(mangaPart),
      isComplete: Value(isComplete),
      totalUnits: totalUnits == null && nullToAbsent
          ? const Value.absent()
          : Value(totalUnits),
      device: device == null && nullToAbsent
          ? const Value.absent()
          : Value(device),
      visitedAt: Value(visitedAt),
      incognito: Value(incognito),
    );
  }

  factory HistoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HistoryRow(
      id: serializer.fromJson<int>(json['id']),
      sourceId: serializer.fromJson<String>(json['sourceId']),
      remoteId: serializer.fromJson<String>(json['remoteId']),
      chapterSourceId: serializer.fromJson<String>(json['chapterSourceId']),
      chapterRemoteId: serializer.fromJson<String>(json['chapterRemoteId']),
      position: serializer.fromJson<double>(json['position']),
      mangaPart: serializer.fromJson<int>(json['mangaPart']),
      isComplete: serializer.fromJson<bool>(json['isComplete']),
      totalUnits: serializer.fromJson<double?>(json['totalUnits']),
      device: serializer.fromJson<String?>(json['device']),
      visitedAt: serializer.fromJson<DateTime>(json['visitedAt']),
      incognito: serializer.fromJson<bool>(json['incognito']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sourceId': serializer.toJson<String>(sourceId),
      'remoteId': serializer.toJson<String>(remoteId),
      'chapterSourceId': serializer.toJson<String>(chapterSourceId),
      'chapterRemoteId': serializer.toJson<String>(chapterRemoteId),
      'position': serializer.toJson<double>(position),
      'mangaPart': serializer.toJson<int>(mangaPart),
      'isComplete': serializer.toJson<bool>(isComplete),
      'totalUnits': serializer.toJson<double?>(totalUnits),
      'device': serializer.toJson<String?>(device),
      'visitedAt': serializer.toJson<DateTime>(visitedAt),
      'incognito': serializer.toJson<bool>(incognito),
    };
  }

  HistoryRow copyWith({
    int? id,
    String? sourceId,
    String? remoteId,
    String? chapterSourceId,
    String? chapterRemoteId,
    double? position,
    int? mangaPart,
    bool? isComplete,
    Value<double?> totalUnits = const Value.absent(),
    Value<String?> device = const Value.absent(),
    DateTime? visitedAt,
    bool? incognito,
  }) => HistoryRow(
    id: id ?? this.id,
    sourceId: sourceId ?? this.sourceId,
    remoteId: remoteId ?? this.remoteId,
    chapterSourceId: chapterSourceId ?? this.chapterSourceId,
    chapterRemoteId: chapterRemoteId ?? this.chapterRemoteId,
    position: position ?? this.position,
    mangaPart: mangaPart ?? this.mangaPart,
    isComplete: isComplete ?? this.isComplete,
    totalUnits: totalUnits.present ? totalUnits.value : this.totalUnits,
    device: device.present ? device.value : this.device,
    visitedAt: visitedAt ?? this.visitedAt,
    incognito: incognito ?? this.incognito,
  );
  HistoryRow copyWithCompanion(HistoriesCompanion data) {
    return HistoryRow(
      id: data.id.present ? data.id.value : this.id,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      chapterSourceId: data.chapterSourceId.present
          ? data.chapterSourceId.value
          : this.chapterSourceId,
      chapterRemoteId: data.chapterRemoteId.present
          ? data.chapterRemoteId.value
          : this.chapterRemoteId,
      position: data.position.present ? data.position.value : this.position,
      mangaPart: data.mangaPart.present ? data.mangaPart.value : this.mangaPart,
      isComplete: data.isComplete.present
          ? data.isComplete.value
          : this.isComplete,
      totalUnits: data.totalUnits.present
          ? data.totalUnits.value
          : this.totalUnits,
      device: data.device.present ? data.device.value : this.device,
      visitedAt: data.visitedAt.present ? data.visitedAt.value : this.visitedAt,
      incognito: data.incognito.present ? data.incognito.value : this.incognito,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HistoryRow(')
          ..write('id: $id, ')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('chapterSourceId: $chapterSourceId, ')
          ..write('chapterRemoteId: $chapterRemoteId, ')
          ..write('position: $position, ')
          ..write('mangaPart: $mangaPart, ')
          ..write('isComplete: $isComplete, ')
          ..write('totalUnits: $totalUnits, ')
          ..write('device: $device, ')
          ..write('visitedAt: $visitedAt, ')
          ..write('incognito: $incognito')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sourceId,
    remoteId,
    chapterSourceId,
    chapterRemoteId,
    position,
    mangaPart,
    isComplete,
    totalUnits,
    device,
    visitedAt,
    incognito,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HistoryRow &&
          other.id == this.id &&
          other.sourceId == this.sourceId &&
          other.remoteId == this.remoteId &&
          other.chapterSourceId == this.chapterSourceId &&
          other.chapterRemoteId == this.chapterRemoteId &&
          other.position == this.position &&
          other.mangaPart == this.mangaPart &&
          other.isComplete == this.isComplete &&
          other.totalUnits == this.totalUnits &&
          other.device == this.device &&
          other.visitedAt == this.visitedAt &&
          other.incognito == this.incognito);
}

class HistoriesCompanion extends UpdateCompanion<HistoryRow> {
  final Value<int> id;
  final Value<String> sourceId;
  final Value<String> remoteId;
  final Value<String> chapterSourceId;
  final Value<String> chapterRemoteId;
  final Value<double> position;
  final Value<int> mangaPart;
  final Value<bool> isComplete;
  final Value<double?> totalUnits;
  final Value<String?> device;
  final Value<DateTime> visitedAt;
  final Value<bool> incognito;
  const HistoriesCompanion({
    this.id = const Value.absent(),
    this.sourceId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.chapterSourceId = const Value.absent(),
    this.chapterRemoteId = const Value.absent(),
    this.position = const Value.absent(),
    this.mangaPart = const Value.absent(),
    this.isComplete = const Value.absent(),
    this.totalUnits = const Value.absent(),
    this.device = const Value.absent(),
    this.visitedAt = const Value.absent(),
    this.incognito = const Value.absent(),
  });
  HistoriesCompanion.insert({
    this.id = const Value.absent(),
    required String sourceId,
    required String remoteId,
    required String chapterSourceId,
    required String chapterRemoteId,
    this.position = const Value.absent(),
    this.mangaPart = const Value.absent(),
    this.isComplete = const Value.absent(),
    this.totalUnits = const Value.absent(),
    this.device = const Value.absent(),
    required DateTime visitedAt,
    this.incognito = const Value.absent(),
  }) : sourceId = Value(sourceId),
       remoteId = Value(remoteId),
       chapterSourceId = Value(chapterSourceId),
       chapterRemoteId = Value(chapterRemoteId),
       visitedAt = Value(visitedAt);
  static Insertable<HistoryRow> custom({
    Expression<int>? id,
    Expression<String>? sourceId,
    Expression<String>? remoteId,
    Expression<String>? chapterSourceId,
    Expression<String>? chapterRemoteId,
    Expression<double>? position,
    Expression<int>? mangaPart,
    Expression<bool>? isComplete,
    Expression<double>? totalUnits,
    Expression<String>? device,
    Expression<DateTime>? visitedAt,
    Expression<bool>? incognito,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceId != null) 'source_id': sourceId,
      if (remoteId != null) 'remote_id': remoteId,
      if (chapterSourceId != null) 'chapter_source_id': chapterSourceId,
      if (chapterRemoteId != null) 'chapter_remote_id': chapterRemoteId,
      if (position != null) 'position': position,
      if (mangaPart != null) 'manga_part': mangaPart,
      if (isComplete != null) 'is_complete': isComplete,
      if (totalUnits != null) 'total_units': totalUnits,
      if (device != null) 'device': device,
      if (visitedAt != null) 'visited_at': visitedAt,
      if (incognito != null) 'incognito': incognito,
    });
  }

  HistoriesCompanion copyWith({
    Value<int>? id,
    Value<String>? sourceId,
    Value<String>? remoteId,
    Value<String>? chapterSourceId,
    Value<String>? chapterRemoteId,
    Value<double>? position,
    Value<int>? mangaPart,
    Value<bool>? isComplete,
    Value<double?>? totalUnits,
    Value<String?>? device,
    Value<DateTime>? visitedAt,
    Value<bool>? incognito,
  }) {
    return HistoriesCompanion(
      id: id ?? this.id,
      sourceId: sourceId ?? this.sourceId,
      remoteId: remoteId ?? this.remoteId,
      chapterSourceId: chapterSourceId ?? this.chapterSourceId,
      chapterRemoteId: chapterRemoteId ?? this.chapterRemoteId,
      position: position ?? this.position,
      mangaPart: mangaPart ?? this.mangaPart,
      isComplete: isComplete ?? this.isComplete,
      totalUnits: totalUnits ?? this.totalUnits,
      device: device ?? this.device,
      visitedAt: visitedAt ?? this.visitedAt,
      incognito: incognito ?? this.incognito,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (chapterSourceId.present) {
      map['chapter_source_id'] = Variable<String>(chapterSourceId.value);
    }
    if (chapterRemoteId.present) {
      map['chapter_remote_id'] = Variable<String>(chapterRemoteId.value);
    }
    if (position.present) {
      map['position'] = Variable<double>(position.value);
    }
    if (mangaPart.present) {
      map['manga_part'] = Variable<int>(mangaPart.value);
    }
    if (isComplete.present) {
      map['is_complete'] = Variable<bool>(isComplete.value);
    }
    if (totalUnits.present) {
      map['total_units'] = Variable<double>(totalUnits.value);
    }
    if (device.present) {
      map['device'] = Variable<String>(device.value);
    }
    if (visitedAt.present) {
      map['visited_at'] = Variable<DateTime>(visitedAt.value);
    }
    if (incognito.present) {
      map['incognito'] = Variable<bool>(incognito.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HistoriesCompanion(')
          ..write('id: $id, ')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('chapterSourceId: $chapterSourceId, ')
          ..write('chapterRemoteId: $chapterRemoteId, ')
          ..write('position: $position, ')
          ..write('mangaPart: $mangaPart, ')
          ..write('isComplete: $isComplete, ')
          ..write('totalUnits: $totalUnits, ')
          ..write('device: $device, ')
          ..write('visitedAt: $visitedAt, ')
          ..write('incognito: $incognito')
          ..write(')'))
        .toString();
  }
}

class $DownloadsTable extends Downloads
    with TableInfo<$DownloadsTable, DownloadRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DownloadsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterSourceIdMeta = const VerificationMeta(
    'chapterSourceId',
  );
  @override
  late final GeneratedColumn<String> chapterSourceId = GeneratedColumn<String>(
    'chapter_source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterRemoteIdMeta = const VerificationMeta(
    'chapterRemoteId',
  );
  @override
  late final GeneratedColumn<String> chapterRemoteId = GeneratedColumn<String>(
    'chapter_remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _progressMeta = const VerificationMeta(
    'progress',
  );
  @override
  late final GeneratedColumn<double> progress = GeneratedColumn<double>(
    'progress',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant<double>(0),
  );
  static const VerificationMeta _queuePositionMeta = const VerificationMeta(
    'queuePosition',
  );
  @override
  late final GeneratedColumn<int> queuePosition = GeneratedColumn<int>(
    'queue_position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _retryCountMeta = const VerificationMeta(
    'retryCount',
  );
  @override
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
    'retry_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _retryAtMeta = const VerificationMeta(
    'retryAt',
  );
  @override
  late final GeneratedColumn<DateTime> retryAt = GeneratedColumn<DateTime>(
    'retry_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _receivedBytesMeta = const VerificationMeta(
    'receivedBytes',
  );
  @override
  late final GeneratedColumn<int> receivedBytes = GeneratedColumn<int>(
    'received_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalBytesMeta = const VerificationMeta(
    'totalBytes',
  );
  @override
  late final GeneratedColumn<int> totalBytes = GeneratedColumn<int>(
    'total_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _completedPagesMeta = const VerificationMeta(
    'completedPages',
  );
  @override
  late final GeneratedColumn<int> completedPages = GeneratedColumn<int>(
    'completed_pages',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalPagesMeta = const VerificationMeta(
    'totalPages',
  );
  @override
  late final GeneratedColumn<int> totalPages = GeneratedColumn<int>(
    'total_pages',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _speedBytesPerSecondMeta =
      const VerificationMeta('speedBytesPerSecond');
  @override
  late final GeneratedColumn<double> speedBytesPerSecond =
      GeneratedColumn<double>(
        'speed_bytes_per_second',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
        defaultValue: const Constant<double>(0),
      );
  static const VerificationMeta _preferredHeightMeta = const VerificationMeta(
    'preferredHeight',
  );
  @override
  late final GeneratedColumn<int> preferredHeight = GeneratedColumn<int>(
    'preferred_height',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _videoHeightMeta = const VerificationMeta(
    'videoHeight',
  );
  @override
  late final GeneratedColumn<int> videoHeight = GeneratedColumn<int>(
    'video_height',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _errorMessageMeta = const VerificationMeta(
    'errorMessage',
  );
  @override
  late final GeneratedColumn<String> errorMessage = GeneratedColumn<String>(
    'error_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta(
    'finishedAt',
  );
  @override
  late final GeneratedColumn<DateTime> finishedAt = GeneratedColumn<DateTime>(
    'finished_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sourceId,
    remoteId,
    chapterSourceId,
    chapterRemoteId,
    status,
    progress,
    queuePosition,
    retryCount,
    retryAt,
    receivedBytes,
    totalBytes,
    completedPages,
    totalPages,
    speedBytesPerSecond,
    preferredHeight,
    videoHeight,
    path,
    errorMessage,
    createdAt,
    finishedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'downloads';
  @override
  VerificationContext validateIntegrity(
    Insertable<DownloadRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteIdMeta);
    }
    if (data.containsKey('chapter_source_id')) {
      context.handle(
        _chapterSourceIdMeta,
        chapterSourceId.isAcceptableOrUnknown(
          data['chapter_source_id']!,
          _chapterSourceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_chapterSourceIdMeta);
    }
    if (data.containsKey('chapter_remote_id')) {
      context.handle(
        _chapterRemoteIdMeta,
        chapterRemoteId.isAcceptableOrUnknown(
          data['chapter_remote_id']!,
          _chapterRemoteIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_chapterRemoteIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('progress')) {
      context.handle(
        _progressMeta,
        progress.isAcceptableOrUnknown(data['progress']!, _progressMeta),
      );
    }
    if (data.containsKey('queue_position')) {
      context.handle(
        _queuePositionMeta,
        queuePosition.isAcceptableOrUnknown(
          data['queue_position']!,
          _queuePositionMeta,
        ),
      );
    }
    if (data.containsKey('retry_count')) {
      context.handle(
        _retryCountMeta,
        retryCount.isAcceptableOrUnknown(data['retry_count']!, _retryCountMeta),
      );
    }
    if (data.containsKey('retry_at')) {
      context.handle(
        _retryAtMeta,
        retryAt.isAcceptableOrUnknown(data['retry_at']!, _retryAtMeta),
      );
    }
    if (data.containsKey('received_bytes')) {
      context.handle(
        _receivedBytesMeta,
        receivedBytes.isAcceptableOrUnknown(
          data['received_bytes']!,
          _receivedBytesMeta,
        ),
      );
    }
    if (data.containsKey('total_bytes')) {
      context.handle(
        _totalBytesMeta,
        totalBytes.isAcceptableOrUnknown(data['total_bytes']!, _totalBytesMeta),
      );
    }
    if (data.containsKey('completed_pages')) {
      context.handle(
        _completedPagesMeta,
        completedPages.isAcceptableOrUnknown(
          data['completed_pages']!,
          _completedPagesMeta,
        ),
      );
    }
    if (data.containsKey('total_pages')) {
      context.handle(
        _totalPagesMeta,
        totalPages.isAcceptableOrUnknown(data['total_pages']!, _totalPagesMeta),
      );
    }
    if (data.containsKey('speed_bytes_per_second')) {
      context.handle(
        _speedBytesPerSecondMeta,
        speedBytesPerSecond.isAcceptableOrUnknown(
          data['speed_bytes_per_second']!,
          _speedBytesPerSecondMeta,
        ),
      );
    }
    if (data.containsKey('preferred_height')) {
      context.handle(
        _preferredHeightMeta,
        preferredHeight.isAcceptableOrUnknown(
          data['preferred_height']!,
          _preferredHeightMeta,
        ),
      );
    }
    if (data.containsKey('video_height')) {
      context.handle(
        _videoHeightMeta,
        videoHeight.isAcceptableOrUnknown(
          data['video_height']!,
          _videoHeightMeta,
        ),
      );
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    }
    if (data.containsKey('error_message')) {
      context.handle(
        _errorMessageMeta,
        errorMessage.isAcceptableOrUnknown(
          data['error_message']!,
          _errorMessageMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('finished_at')) {
      context.handle(
        _finishedAtMeta,
        finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DownloadRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DownloadRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      )!,
      chapterSourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_source_id'],
      )!,
      chapterRemoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_remote_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      progress: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}progress'],
      )!,
      queuePosition: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}queue_position'],
      )!,
      retryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_count'],
      )!,
      retryAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}retry_at'],
      ),
      receivedBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_bytes'],
      )!,
      totalBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_bytes'],
      ),
      completedPages: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completed_pages'],
      )!,
      totalPages: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_pages'],
      ),
      speedBytesPerSecond: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}speed_bytes_per_second'],
      )!,
      preferredHeight: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}preferred_height'],
      ),
      videoHeight: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}video_height'],
      ),
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      ),
      errorMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_message'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      finishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}finished_at'],
      ),
    );
  }

  @override
  $DownloadsTable createAlias(String alias) {
    return $DownloadsTable(attachedDatabase, alias);
  }
}

class DownloadRow extends DataClass implements Insertable<DownloadRow> {
  final int id;
  final String sourceId;
  final String remoteId;
  final String chapterSourceId;
  final String chapterRemoteId;

  /// queued / running / done / failed。
  final String status;
  final double progress;

  /// Persistent next-task order. A running task is never preempted by reordering.
  final int queuePosition;
  final int retryCount;
  final DateTime? retryAt;
  final int receivedBytes;
  final int? totalBytes;
  final int completedPages;
  final int? totalPages;
  final double speedBytesPerSecond;

  /// 目标分辨率高度（p）；null 表示来源默认线路。
  final int? preferredHeight;

  /// 实际下载分辨率高度（p）；null 表示未知，绝不回填偏好值。
  final int? videoHeight;
  final String? path;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime? finishedAt;
  const DownloadRow({
    required this.id,
    required this.sourceId,
    required this.remoteId,
    required this.chapterSourceId,
    required this.chapterRemoteId,
    required this.status,
    required this.progress,
    required this.queuePosition,
    required this.retryCount,
    this.retryAt,
    required this.receivedBytes,
    this.totalBytes,
    required this.completedPages,
    this.totalPages,
    required this.speedBytesPerSecond,
    this.preferredHeight,
    this.videoHeight,
    this.path,
    this.errorMessage,
    required this.createdAt,
    this.finishedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['source_id'] = Variable<String>(sourceId);
    map['remote_id'] = Variable<String>(remoteId);
    map['chapter_source_id'] = Variable<String>(chapterSourceId);
    map['chapter_remote_id'] = Variable<String>(chapterRemoteId);
    map['status'] = Variable<String>(status);
    map['progress'] = Variable<double>(progress);
    map['queue_position'] = Variable<int>(queuePosition);
    map['retry_count'] = Variable<int>(retryCount);
    if (!nullToAbsent || retryAt != null) {
      map['retry_at'] = Variable<DateTime>(retryAt);
    }
    map['received_bytes'] = Variable<int>(receivedBytes);
    if (!nullToAbsent || totalBytes != null) {
      map['total_bytes'] = Variable<int>(totalBytes);
    }
    map['completed_pages'] = Variable<int>(completedPages);
    if (!nullToAbsent || totalPages != null) {
      map['total_pages'] = Variable<int>(totalPages);
    }
    map['speed_bytes_per_second'] = Variable<double>(speedBytesPerSecond);
    if (!nullToAbsent || preferredHeight != null) {
      map['preferred_height'] = Variable<int>(preferredHeight);
    }
    if (!nullToAbsent || videoHeight != null) {
      map['video_height'] = Variable<int>(videoHeight);
    }
    if (!nullToAbsent || path != null) {
      map['path'] = Variable<String>(path);
    }
    if (!nullToAbsent || errorMessage != null) {
      map['error_message'] = Variable<String>(errorMessage);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<DateTime>(finishedAt);
    }
    return map;
  }

  DownloadsCompanion toCompanion(bool nullToAbsent) {
    return DownloadsCompanion(
      id: Value(id),
      sourceId: Value(sourceId),
      remoteId: Value(remoteId),
      chapterSourceId: Value(chapterSourceId),
      chapterRemoteId: Value(chapterRemoteId),
      status: Value(status),
      progress: Value(progress),
      queuePosition: Value(queuePosition),
      retryCount: Value(retryCount),
      retryAt: retryAt == null && nullToAbsent
          ? const Value.absent()
          : Value(retryAt),
      receivedBytes: Value(receivedBytes),
      totalBytes: totalBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(totalBytes),
      completedPages: Value(completedPages),
      totalPages: totalPages == null && nullToAbsent
          ? const Value.absent()
          : Value(totalPages),
      speedBytesPerSecond: Value(speedBytesPerSecond),
      preferredHeight: preferredHeight == null && nullToAbsent
          ? const Value.absent()
          : Value(preferredHeight),
      videoHeight: videoHeight == null && nullToAbsent
          ? const Value.absent()
          : Value(videoHeight),
      path: path == null && nullToAbsent ? const Value.absent() : Value(path),
      errorMessage: errorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(errorMessage),
      createdAt: Value(createdAt),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
    );
  }

  factory DownloadRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DownloadRow(
      id: serializer.fromJson<int>(json['id']),
      sourceId: serializer.fromJson<String>(json['sourceId']),
      remoteId: serializer.fromJson<String>(json['remoteId']),
      chapterSourceId: serializer.fromJson<String>(json['chapterSourceId']),
      chapterRemoteId: serializer.fromJson<String>(json['chapterRemoteId']),
      status: serializer.fromJson<String>(json['status']),
      progress: serializer.fromJson<double>(json['progress']),
      queuePosition: serializer.fromJson<int>(json['queuePosition']),
      retryCount: serializer.fromJson<int>(json['retryCount']),
      retryAt: serializer.fromJson<DateTime?>(json['retryAt']),
      receivedBytes: serializer.fromJson<int>(json['receivedBytes']),
      totalBytes: serializer.fromJson<int?>(json['totalBytes']),
      completedPages: serializer.fromJson<int>(json['completedPages']),
      totalPages: serializer.fromJson<int?>(json['totalPages']),
      speedBytesPerSecond: serializer.fromJson<double>(
        json['speedBytesPerSecond'],
      ),
      preferredHeight: serializer.fromJson<int?>(json['preferredHeight']),
      videoHeight: serializer.fromJson<int?>(json['videoHeight']),
      path: serializer.fromJson<String?>(json['path']),
      errorMessage: serializer.fromJson<String?>(json['errorMessage']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      finishedAt: serializer.fromJson<DateTime?>(json['finishedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sourceId': serializer.toJson<String>(sourceId),
      'remoteId': serializer.toJson<String>(remoteId),
      'chapterSourceId': serializer.toJson<String>(chapterSourceId),
      'chapterRemoteId': serializer.toJson<String>(chapterRemoteId),
      'status': serializer.toJson<String>(status),
      'progress': serializer.toJson<double>(progress),
      'queuePosition': serializer.toJson<int>(queuePosition),
      'retryCount': serializer.toJson<int>(retryCount),
      'retryAt': serializer.toJson<DateTime?>(retryAt),
      'receivedBytes': serializer.toJson<int>(receivedBytes),
      'totalBytes': serializer.toJson<int?>(totalBytes),
      'completedPages': serializer.toJson<int>(completedPages),
      'totalPages': serializer.toJson<int?>(totalPages),
      'speedBytesPerSecond': serializer.toJson<double>(speedBytesPerSecond),
      'preferredHeight': serializer.toJson<int?>(preferredHeight),
      'videoHeight': serializer.toJson<int?>(videoHeight),
      'path': serializer.toJson<String?>(path),
      'errorMessage': serializer.toJson<String?>(errorMessage),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'finishedAt': serializer.toJson<DateTime?>(finishedAt),
    };
  }

  DownloadRow copyWith({
    int? id,
    String? sourceId,
    String? remoteId,
    String? chapterSourceId,
    String? chapterRemoteId,
    String? status,
    double? progress,
    int? queuePosition,
    int? retryCount,
    Value<DateTime?> retryAt = const Value.absent(),
    int? receivedBytes,
    Value<int?> totalBytes = const Value.absent(),
    int? completedPages,
    Value<int?> totalPages = const Value.absent(),
    double? speedBytesPerSecond,
    Value<int?> preferredHeight = const Value.absent(),
    Value<int?> videoHeight = const Value.absent(),
    Value<String?> path = const Value.absent(),
    Value<String?> errorMessage = const Value.absent(),
    DateTime? createdAt,
    Value<DateTime?> finishedAt = const Value.absent(),
  }) => DownloadRow(
    id: id ?? this.id,
    sourceId: sourceId ?? this.sourceId,
    remoteId: remoteId ?? this.remoteId,
    chapterSourceId: chapterSourceId ?? this.chapterSourceId,
    chapterRemoteId: chapterRemoteId ?? this.chapterRemoteId,
    status: status ?? this.status,
    progress: progress ?? this.progress,
    queuePosition: queuePosition ?? this.queuePosition,
    retryCount: retryCount ?? this.retryCount,
    retryAt: retryAt.present ? retryAt.value : this.retryAt,
    receivedBytes: receivedBytes ?? this.receivedBytes,
    totalBytes: totalBytes.present ? totalBytes.value : this.totalBytes,
    completedPages: completedPages ?? this.completedPages,
    totalPages: totalPages.present ? totalPages.value : this.totalPages,
    speedBytesPerSecond: speedBytesPerSecond ?? this.speedBytesPerSecond,
    preferredHeight: preferredHeight.present
        ? preferredHeight.value
        : this.preferredHeight,
    videoHeight: videoHeight.present ? videoHeight.value : this.videoHeight,
    path: path.present ? path.value : this.path,
    errorMessage: errorMessage.present ? errorMessage.value : this.errorMessage,
    createdAt: createdAt ?? this.createdAt,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
  );
  DownloadRow copyWithCompanion(DownloadsCompanion data) {
    return DownloadRow(
      id: data.id.present ? data.id.value : this.id,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      chapterSourceId: data.chapterSourceId.present
          ? data.chapterSourceId.value
          : this.chapterSourceId,
      chapterRemoteId: data.chapterRemoteId.present
          ? data.chapterRemoteId.value
          : this.chapterRemoteId,
      status: data.status.present ? data.status.value : this.status,
      progress: data.progress.present ? data.progress.value : this.progress,
      queuePosition: data.queuePosition.present
          ? data.queuePosition.value
          : this.queuePosition,
      retryCount: data.retryCount.present
          ? data.retryCount.value
          : this.retryCount,
      retryAt: data.retryAt.present ? data.retryAt.value : this.retryAt,
      receivedBytes: data.receivedBytes.present
          ? data.receivedBytes.value
          : this.receivedBytes,
      totalBytes: data.totalBytes.present
          ? data.totalBytes.value
          : this.totalBytes,
      completedPages: data.completedPages.present
          ? data.completedPages.value
          : this.completedPages,
      totalPages: data.totalPages.present
          ? data.totalPages.value
          : this.totalPages,
      speedBytesPerSecond: data.speedBytesPerSecond.present
          ? data.speedBytesPerSecond.value
          : this.speedBytesPerSecond,
      preferredHeight: data.preferredHeight.present
          ? data.preferredHeight.value
          : this.preferredHeight,
      videoHeight: data.videoHeight.present
          ? data.videoHeight.value
          : this.videoHeight,
      path: data.path.present ? data.path.value : this.path,
      errorMessage: data.errorMessage.present
          ? data.errorMessage.value
          : this.errorMessage,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      finishedAt: data.finishedAt.present
          ? data.finishedAt.value
          : this.finishedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DownloadRow(')
          ..write('id: $id, ')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('chapterSourceId: $chapterSourceId, ')
          ..write('chapterRemoteId: $chapterRemoteId, ')
          ..write('status: $status, ')
          ..write('progress: $progress, ')
          ..write('queuePosition: $queuePosition, ')
          ..write('retryCount: $retryCount, ')
          ..write('retryAt: $retryAt, ')
          ..write('receivedBytes: $receivedBytes, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('completedPages: $completedPages, ')
          ..write('totalPages: $totalPages, ')
          ..write('speedBytesPerSecond: $speedBytesPerSecond, ')
          ..write('preferredHeight: $preferredHeight, ')
          ..write('videoHeight: $videoHeight, ')
          ..write('path: $path, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('createdAt: $createdAt, ')
          ..write('finishedAt: $finishedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    sourceId,
    remoteId,
    chapterSourceId,
    chapterRemoteId,
    status,
    progress,
    queuePosition,
    retryCount,
    retryAt,
    receivedBytes,
    totalBytes,
    completedPages,
    totalPages,
    speedBytesPerSecond,
    preferredHeight,
    videoHeight,
    path,
    errorMessage,
    createdAt,
    finishedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DownloadRow &&
          other.id == this.id &&
          other.sourceId == this.sourceId &&
          other.remoteId == this.remoteId &&
          other.chapterSourceId == this.chapterSourceId &&
          other.chapterRemoteId == this.chapterRemoteId &&
          other.status == this.status &&
          other.progress == this.progress &&
          other.queuePosition == this.queuePosition &&
          other.retryCount == this.retryCount &&
          other.retryAt == this.retryAt &&
          other.receivedBytes == this.receivedBytes &&
          other.totalBytes == this.totalBytes &&
          other.completedPages == this.completedPages &&
          other.totalPages == this.totalPages &&
          other.speedBytesPerSecond == this.speedBytesPerSecond &&
          other.preferredHeight == this.preferredHeight &&
          other.videoHeight == this.videoHeight &&
          other.path == this.path &&
          other.errorMessage == this.errorMessage &&
          other.createdAt == this.createdAt &&
          other.finishedAt == this.finishedAt);
}

class DownloadsCompanion extends UpdateCompanion<DownloadRow> {
  final Value<int> id;
  final Value<String> sourceId;
  final Value<String> remoteId;
  final Value<String> chapterSourceId;
  final Value<String> chapterRemoteId;
  final Value<String> status;
  final Value<double> progress;
  final Value<int> queuePosition;
  final Value<int> retryCount;
  final Value<DateTime?> retryAt;
  final Value<int> receivedBytes;
  final Value<int?> totalBytes;
  final Value<int> completedPages;
  final Value<int?> totalPages;
  final Value<double> speedBytesPerSecond;
  final Value<int?> preferredHeight;
  final Value<int?> videoHeight;
  final Value<String?> path;
  final Value<String?> errorMessage;
  final Value<DateTime> createdAt;
  final Value<DateTime?> finishedAt;
  const DownloadsCompanion({
    this.id = const Value.absent(),
    this.sourceId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.chapterSourceId = const Value.absent(),
    this.chapterRemoteId = const Value.absent(),
    this.status = const Value.absent(),
    this.progress = const Value.absent(),
    this.queuePosition = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.retryAt = const Value.absent(),
    this.receivedBytes = const Value.absent(),
    this.totalBytes = const Value.absent(),
    this.completedPages = const Value.absent(),
    this.totalPages = const Value.absent(),
    this.speedBytesPerSecond = const Value.absent(),
    this.preferredHeight = const Value.absent(),
    this.videoHeight = const Value.absent(),
    this.path = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
  });
  DownloadsCompanion.insert({
    this.id = const Value.absent(),
    required String sourceId,
    required String remoteId,
    required String chapterSourceId,
    required String chapterRemoteId,
    required String status,
    this.progress = const Value.absent(),
    this.queuePosition = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.retryAt = const Value.absent(),
    this.receivedBytes = const Value.absent(),
    this.totalBytes = const Value.absent(),
    this.completedPages = const Value.absent(),
    this.totalPages = const Value.absent(),
    this.speedBytesPerSecond = const Value.absent(),
    this.preferredHeight = const Value.absent(),
    this.videoHeight = const Value.absent(),
    this.path = const Value.absent(),
    this.errorMessage = const Value.absent(),
    required DateTime createdAt,
    this.finishedAt = const Value.absent(),
  }) : sourceId = Value(sourceId),
       remoteId = Value(remoteId),
       chapterSourceId = Value(chapterSourceId),
       chapterRemoteId = Value(chapterRemoteId),
       status = Value(status),
       createdAt = Value(createdAt);
  static Insertable<DownloadRow> custom({
    Expression<int>? id,
    Expression<String>? sourceId,
    Expression<String>? remoteId,
    Expression<String>? chapterSourceId,
    Expression<String>? chapterRemoteId,
    Expression<String>? status,
    Expression<double>? progress,
    Expression<int>? queuePosition,
    Expression<int>? retryCount,
    Expression<DateTime>? retryAt,
    Expression<int>? receivedBytes,
    Expression<int>? totalBytes,
    Expression<int>? completedPages,
    Expression<int>? totalPages,
    Expression<double>? speedBytesPerSecond,
    Expression<int>? preferredHeight,
    Expression<int>? videoHeight,
    Expression<String>? path,
    Expression<String>? errorMessage,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? finishedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceId != null) 'source_id': sourceId,
      if (remoteId != null) 'remote_id': remoteId,
      if (chapterSourceId != null) 'chapter_source_id': chapterSourceId,
      if (chapterRemoteId != null) 'chapter_remote_id': chapterRemoteId,
      if (status != null) 'status': status,
      if (progress != null) 'progress': progress,
      if (queuePosition != null) 'queue_position': queuePosition,
      if (retryCount != null) 'retry_count': retryCount,
      if (retryAt != null) 'retry_at': retryAt,
      if (receivedBytes != null) 'received_bytes': receivedBytes,
      if (totalBytes != null) 'total_bytes': totalBytes,
      if (completedPages != null) 'completed_pages': completedPages,
      if (totalPages != null) 'total_pages': totalPages,
      if (speedBytesPerSecond != null)
        'speed_bytes_per_second': speedBytesPerSecond,
      if (preferredHeight != null) 'preferred_height': preferredHeight,
      if (videoHeight != null) 'video_height': videoHeight,
      if (path != null) 'path': path,
      if (errorMessage != null) 'error_message': errorMessage,
      if (createdAt != null) 'created_at': createdAt,
      if (finishedAt != null) 'finished_at': finishedAt,
    });
  }

  DownloadsCompanion copyWith({
    Value<int>? id,
    Value<String>? sourceId,
    Value<String>? remoteId,
    Value<String>? chapterSourceId,
    Value<String>? chapterRemoteId,
    Value<String>? status,
    Value<double>? progress,
    Value<int>? queuePosition,
    Value<int>? retryCount,
    Value<DateTime?>? retryAt,
    Value<int>? receivedBytes,
    Value<int?>? totalBytes,
    Value<int>? completedPages,
    Value<int?>? totalPages,
    Value<double>? speedBytesPerSecond,
    Value<int?>? preferredHeight,
    Value<int?>? videoHeight,
    Value<String?>? path,
    Value<String?>? errorMessage,
    Value<DateTime>? createdAt,
    Value<DateTime?>? finishedAt,
  }) {
    return DownloadsCompanion(
      id: id ?? this.id,
      sourceId: sourceId ?? this.sourceId,
      remoteId: remoteId ?? this.remoteId,
      chapterSourceId: chapterSourceId ?? this.chapterSourceId,
      chapterRemoteId: chapterRemoteId ?? this.chapterRemoteId,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      queuePosition: queuePosition ?? this.queuePosition,
      retryCount: retryCount ?? this.retryCount,
      retryAt: retryAt ?? this.retryAt,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      completedPages: completedPages ?? this.completedPages,
      totalPages: totalPages ?? this.totalPages,
      speedBytesPerSecond: speedBytesPerSecond ?? this.speedBytesPerSecond,
      preferredHeight: preferredHeight ?? this.preferredHeight,
      videoHeight: videoHeight ?? this.videoHeight,
      path: path ?? this.path,
      errorMessage: errorMessage ?? this.errorMessage,
      createdAt: createdAt ?? this.createdAt,
      finishedAt: finishedAt ?? this.finishedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (chapterSourceId.present) {
      map['chapter_source_id'] = Variable<String>(chapterSourceId.value);
    }
    if (chapterRemoteId.present) {
      map['chapter_remote_id'] = Variable<String>(chapterRemoteId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (progress.present) {
      map['progress'] = Variable<double>(progress.value);
    }
    if (queuePosition.present) {
      map['queue_position'] = Variable<int>(queuePosition.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (retryAt.present) {
      map['retry_at'] = Variable<DateTime>(retryAt.value);
    }
    if (receivedBytes.present) {
      map['received_bytes'] = Variable<int>(receivedBytes.value);
    }
    if (totalBytes.present) {
      map['total_bytes'] = Variable<int>(totalBytes.value);
    }
    if (completedPages.present) {
      map['completed_pages'] = Variable<int>(completedPages.value);
    }
    if (totalPages.present) {
      map['total_pages'] = Variable<int>(totalPages.value);
    }
    if (speedBytesPerSecond.present) {
      map['speed_bytes_per_second'] = Variable<double>(
        speedBytesPerSecond.value,
      );
    }
    if (preferredHeight.present) {
      map['preferred_height'] = Variable<int>(preferredHeight.value);
    }
    if (videoHeight.present) {
      map['video_height'] = Variable<int>(videoHeight.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (errorMessage.present) {
      map['error_message'] = Variable<String>(errorMessage.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<DateTime>(finishedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DownloadsCompanion(')
          ..write('id: $id, ')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('chapterSourceId: $chapterSourceId, ')
          ..write('chapterRemoteId: $chapterRemoteId, ')
          ..write('status: $status, ')
          ..write('progress: $progress, ')
          ..write('queuePosition: $queuePosition, ')
          ..write('retryCount: $retryCount, ')
          ..write('retryAt: $retryAt, ')
          ..write('receivedBytes: $receivedBytes, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('completedPages: $completedPages, ')
          ..write('totalPages: $totalPages, ')
          ..write('speedBytesPerSecond: $speedBytesPerSecond, ')
          ..write('preferredHeight: $preferredHeight, ')
          ..write('videoHeight: $videoHeight, ')
          ..write('path: $path, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('createdAt: $createdAt, ')
          ..write('finishedAt: $finishedAt')
          ..write(')'))
        .toString();
  }
}

class $TrackBindsTable extends TrackBinds
    with TableInfo<$TrackBindsTable, TrackBindRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrackBindsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serviceMeta = const VerificationMeta(
    'service',
  );
  @override
  late final GeneratedColumn<String> service = GeneratedColumn<String>(
    'service',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteTrackIdMeta = const VerificationMeta(
    'remoteTrackId',
  );
  @override
  late final GeneratedColumn<String> remoteTrackId = GeneratedColumn<String>(
    'remote_track_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sourceId,
    remoteId,
    service,
    remoteTrackId,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'track_binds';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrackBindRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteIdMeta);
    }
    if (data.containsKey('service')) {
      context.handle(
        _serviceMeta,
        service.isAcceptableOrUnknown(data['service']!, _serviceMeta),
      );
    } else if (isInserting) {
      context.missing(_serviceMeta);
    }
    if (data.containsKey('remote_track_id')) {
      context.handle(
        _remoteTrackIdMeta,
        remoteTrackId.isAcceptableOrUnknown(
          data['remote_track_id']!,
          _remoteTrackIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_remoteTrackIdMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceId, remoteId, service};
  @override
  TrackBindRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrackBindRow(
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      )!,
      service: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}service'],
      )!,
      remoteTrackId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_track_id'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $TrackBindsTable createAlias(String alias) {
    return $TrackBindsTable(attachedDatabase, alias);
  }
}

class TrackBindRow extends DataClass implements Insertable<TrackBindRow> {
  final String sourceId;
  final String remoteId;

  /// bangumi / anilist / mal。
  final String service;

  /// 远端条目 ID。
  final String remoteTrackId;
  final DateTime? syncedAt;
  const TrackBindRow({
    required this.sourceId,
    required this.remoteId,
    required this.service,
    required this.remoteTrackId,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['remote_id'] = Variable<String>(remoteId);
    map['service'] = Variable<String>(service);
    map['remote_track_id'] = Variable<String>(remoteTrackId);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    return map;
  }

  TrackBindsCompanion toCompanion(bool nullToAbsent) {
    return TrackBindsCompanion(
      sourceId: Value(sourceId),
      remoteId: Value(remoteId),
      service: Value(service),
      remoteTrackId: Value(remoteTrackId),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory TrackBindRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrackBindRow(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      remoteId: serializer.fromJson<String>(json['remoteId']),
      service: serializer.fromJson<String>(json['service']),
      remoteTrackId: serializer.fromJson<String>(json['remoteTrackId']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'remoteId': serializer.toJson<String>(remoteId),
      'service': serializer.toJson<String>(service),
      'remoteTrackId': serializer.toJson<String>(remoteTrackId),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
    };
  }

  TrackBindRow copyWith({
    String? sourceId,
    String? remoteId,
    String? service,
    String? remoteTrackId,
    Value<DateTime?> syncedAt = const Value.absent(),
  }) => TrackBindRow(
    sourceId: sourceId ?? this.sourceId,
    remoteId: remoteId ?? this.remoteId,
    service: service ?? this.service,
    remoteTrackId: remoteTrackId ?? this.remoteTrackId,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  TrackBindRow copyWithCompanion(TrackBindsCompanion data) {
    return TrackBindRow(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      service: data.service.present ? data.service.value : this.service,
      remoteTrackId: data.remoteTrackId.present
          ? data.remoteTrackId.value
          : this.remoteTrackId,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrackBindRow(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('service: $service, ')
          ..write('remoteTrackId: $remoteTrackId, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(sourceId, remoteId, service, remoteTrackId, syncedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrackBindRow &&
          other.sourceId == this.sourceId &&
          other.remoteId == this.remoteId &&
          other.service == this.service &&
          other.remoteTrackId == this.remoteTrackId &&
          other.syncedAt == this.syncedAt);
}

class TrackBindsCompanion extends UpdateCompanion<TrackBindRow> {
  final Value<String> sourceId;
  final Value<String> remoteId;
  final Value<String> service;
  final Value<String> remoteTrackId;
  final Value<DateTime?> syncedAt;
  final Value<int> rowid;
  const TrackBindsCompanion({
    this.sourceId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.service = const Value.absent(),
    this.remoteTrackId = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TrackBindsCompanion.insert({
    required String sourceId,
    required String remoteId,
    required String service,
    required String remoteTrackId,
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       remoteId = Value(remoteId),
       service = Value(service),
       remoteTrackId = Value(remoteTrackId);
  static Insertable<TrackBindRow> custom({
    Expression<String>? sourceId,
    Expression<String>? remoteId,
    Expression<String>? service,
    Expression<String>? remoteTrackId,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (remoteId != null) 'remote_id': remoteId,
      if (service != null) 'service': service,
      if (remoteTrackId != null) 'remote_track_id': remoteTrackId,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TrackBindsCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? remoteId,
    Value<String>? service,
    Value<String>? remoteTrackId,
    Value<DateTime?>? syncedAt,
    Value<int>? rowid,
  }) {
    return TrackBindsCompanion(
      sourceId: sourceId ?? this.sourceId,
      remoteId: remoteId ?? this.remoteId,
      service: service ?? this.service,
      remoteTrackId: remoteTrackId ?? this.remoteTrackId,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (service.present) {
      map['service'] = Variable<String>(service.value);
    }
    if (remoteTrackId.present) {
      map['remote_track_id'] = Variable<String>(remoteTrackId.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrackBindsCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('service: $service, ')
          ..write('remoteTrackId: $remoteTrackId, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BackupImportJournalsTable extends BackupImportJournals
    with TableInfo<$BackupImportJournalsTable, BackupImportJournal> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BackupImportJournalsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _previousValuesJsonMeta =
      const VerificationMeta('previousValuesJson');
  @override
  late final GeneratedColumn<String> previousValuesJson =
      GeneratedColumn<String>(
        'previous_values_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _missingKeysJsonMeta = const VerificationMeta(
    'missingKeysJson',
  );
  @override
  late final GeneratedColumn<String> missingKeysJson = GeneratedColumn<String>(
    'missing_keys_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    previousValuesJson,
    missingKeysJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'backup_import_journals';
  @override
  VerificationContext validateIntegrity(
    Insertable<BackupImportJournal> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('previous_values_json')) {
      context.handle(
        _previousValuesJsonMeta,
        previousValuesJson.isAcceptableOrUnknown(
          data['previous_values_json']!,
          _previousValuesJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_previousValuesJsonMeta);
    }
    if (data.containsKey('missing_keys_json')) {
      context.handle(
        _missingKeysJsonMeta,
        missingKeysJson.isAcceptableOrUnknown(
          data['missing_keys_json']!,
          _missingKeysJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_missingKeysJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BackupImportJournal map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BackupImportJournal(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      previousValuesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}previous_values_json'],
      )!,
      missingKeysJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}missing_keys_json'],
      )!,
    );
  }

  @override
  $BackupImportJournalsTable createAlias(String alias) {
    return $BackupImportJournalsTable(attachedDatabase, alias);
  }
}

class BackupImportJournal extends DataClass
    implements Insertable<BackupImportJournal> {
  final int id;
  final String previousValuesJson;
  final String missingKeysJson;
  const BackupImportJournal({
    required this.id,
    required this.previousValuesJson,
    required this.missingKeysJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['previous_values_json'] = Variable<String>(previousValuesJson);
    map['missing_keys_json'] = Variable<String>(missingKeysJson);
    return map;
  }

  BackupImportJournalsCompanion toCompanion(bool nullToAbsent) {
    return BackupImportJournalsCompanion(
      id: Value(id),
      previousValuesJson: Value(previousValuesJson),
      missingKeysJson: Value(missingKeysJson),
    );
  }

  factory BackupImportJournal.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BackupImportJournal(
      id: serializer.fromJson<int>(json['id']),
      previousValuesJson: serializer.fromJson<String>(
        json['previousValuesJson'],
      ),
      missingKeysJson: serializer.fromJson<String>(json['missingKeysJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'previousValuesJson': serializer.toJson<String>(previousValuesJson),
      'missingKeysJson': serializer.toJson<String>(missingKeysJson),
    };
  }

  BackupImportJournal copyWith({
    int? id,
    String? previousValuesJson,
    String? missingKeysJson,
  }) => BackupImportJournal(
    id: id ?? this.id,
    previousValuesJson: previousValuesJson ?? this.previousValuesJson,
    missingKeysJson: missingKeysJson ?? this.missingKeysJson,
  );
  BackupImportJournal copyWithCompanion(BackupImportJournalsCompanion data) {
    return BackupImportJournal(
      id: data.id.present ? data.id.value : this.id,
      previousValuesJson: data.previousValuesJson.present
          ? data.previousValuesJson.value
          : this.previousValuesJson,
      missingKeysJson: data.missingKeysJson.present
          ? data.missingKeysJson.value
          : this.missingKeysJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BackupImportJournal(')
          ..write('id: $id, ')
          ..write('previousValuesJson: $previousValuesJson, ')
          ..write('missingKeysJson: $missingKeysJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, previousValuesJson, missingKeysJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BackupImportJournal &&
          other.id == this.id &&
          other.previousValuesJson == this.previousValuesJson &&
          other.missingKeysJson == this.missingKeysJson);
}

class BackupImportJournalsCompanion
    extends UpdateCompanion<BackupImportJournal> {
  final Value<int> id;
  final Value<String> previousValuesJson;
  final Value<String> missingKeysJson;
  const BackupImportJournalsCompanion({
    this.id = const Value.absent(),
    this.previousValuesJson = const Value.absent(),
    this.missingKeysJson = const Value.absent(),
  });
  BackupImportJournalsCompanion.insert({
    this.id = const Value.absent(),
    required String previousValuesJson,
    required String missingKeysJson,
  }) : previousValuesJson = Value(previousValuesJson),
       missingKeysJson = Value(missingKeysJson);
  static Insertable<BackupImportJournal> custom({
    Expression<int>? id,
    Expression<String>? previousValuesJson,
    Expression<String>? missingKeysJson,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (previousValuesJson != null)
        'previous_values_json': previousValuesJson,
      if (missingKeysJson != null) 'missing_keys_json': missingKeysJson,
    });
  }

  BackupImportJournalsCompanion copyWith({
    Value<int>? id,
    Value<String>? previousValuesJson,
    Value<String>? missingKeysJson,
  }) {
    return BackupImportJournalsCompanion(
      id: id ?? this.id,
      previousValuesJson: previousValuesJson ?? this.previousValuesJson,
      missingKeysJson: missingKeysJson ?? this.missingKeysJson,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (previousValuesJson.present) {
      map['previous_values_json'] = Variable<String>(previousValuesJson.value);
    }
    if (missingKeysJson.present) {
      map['missing_keys_json'] = Variable<String>(missingKeysJson.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BackupImportJournalsCompanion(')
          ..write('id: $id, ')
          ..write('previousValuesJson: $previousValuesJson, ')
          ..write('missingKeysJson: $missingKeysJson')
          ..write(')'))
        .toString();
  }
}

class $AnimeSourceLinksTable extends AnimeSourceLinks
    with TableInfo<$AnimeSourceLinksTable, AnimeSourceLinkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AnimeSourceLinksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _subjectSourceIdMeta = const VerificationMeta(
    'subjectSourceId',
  );
  @override
  late final GeneratedColumn<String> subjectSourceId = GeneratedColumn<String>(
    'subject_source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectRemoteIdMeta = const VerificationMeta(
    'subjectRemoteId',
  );
  @override
  late final GeneratedColumn<String> subjectRemoteId = GeneratedColumn<String>(
    'subject_remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _aliasMeta = const VerificationMeta('alias');
  @override
  late final GeneratedColumn<String> alias = GeneratedColumn<String>(
    'alias',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _lastChapterIdMeta = const VerificationMeta(
    'lastChapterId',
  );
  @override
  late final GeneratedColumn<String> lastChapterId = GeneratedColumn<String>(
    'last_chapter_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _selectedAtMeta = const VerificationMeta(
    'selectedAt',
  );
  @override
  late final GeneratedColumn<DateTime> selectedAt = GeneratedColumn<DateTime>(
    'selected_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    subjectSourceId,
    subjectRemoteId,
    sourceId,
    remoteId,
    alias,
    lastChapterId,
    selectedAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'anime_source_links';
  @override
  VerificationContext validateIntegrity(
    Insertable<AnimeSourceLinkRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('subject_source_id')) {
      context.handle(
        _subjectSourceIdMeta,
        subjectSourceId.isAcceptableOrUnknown(
          data['subject_source_id']!,
          _subjectSourceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_subjectSourceIdMeta);
    }
    if (data.containsKey('subject_remote_id')) {
      context.handle(
        _subjectRemoteIdMeta,
        subjectRemoteId.isAcceptableOrUnknown(
          data['subject_remote_id']!,
          _subjectRemoteIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_subjectRemoteIdMeta);
    }
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    }
    if (data.containsKey('alias')) {
      context.handle(
        _aliasMeta,
        alias.isAcceptableOrUnknown(data['alias']!, _aliasMeta),
      );
    }
    if (data.containsKey('last_chapter_id')) {
      context.handle(
        _lastChapterIdMeta,
        lastChapterId.isAcceptableOrUnknown(
          data['last_chapter_id']!,
          _lastChapterIdMeta,
        ),
      );
    }
    if (data.containsKey('selected_at')) {
      context.handle(
        _selectedAtMeta,
        selectedAt.isAcceptableOrUnknown(data['selected_at']!, _selectedAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    subjectSourceId,
    subjectRemoteId,
    sourceId,
  };
  @override
  AnimeSourceLinkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AnimeSourceLinkRow(
      subjectSourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject_source_id'],
      )!,
      subjectRemoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject_remote_id'],
      )!,
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      ),
      alias: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alias'],
      )!,
      lastChapterId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_chapter_id'],
      ),
      selectedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}selected_at'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $AnimeSourceLinksTable createAlias(String alias) {
    return $AnimeSourceLinksTable(attachedDatabase, alias);
  }
}

class AnimeSourceLinkRow extends DataClass
    implements Insertable<AnimeSourceLinkRow> {
  final String subjectSourceId;
  final String subjectRemoteId;
  final String sourceId;
  final String? remoteId;
  final String alias;
  final String? lastChapterId;
  final DateTime? selectedAt;
  final DateTime updatedAt;
  const AnimeSourceLinkRow({
    required this.subjectSourceId,
    required this.subjectRemoteId,
    required this.sourceId,
    this.remoteId,
    required this.alias,
    this.lastChapterId,
    this.selectedAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['subject_source_id'] = Variable<String>(subjectSourceId);
    map['subject_remote_id'] = Variable<String>(subjectRemoteId);
    map['source_id'] = Variable<String>(sourceId);
    if (!nullToAbsent || remoteId != null) {
      map['remote_id'] = Variable<String>(remoteId);
    }
    map['alias'] = Variable<String>(alias);
    if (!nullToAbsent || lastChapterId != null) {
      map['last_chapter_id'] = Variable<String>(lastChapterId);
    }
    if (!nullToAbsent || selectedAt != null) {
      map['selected_at'] = Variable<DateTime>(selectedAt);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  AnimeSourceLinksCompanion toCompanion(bool nullToAbsent) {
    return AnimeSourceLinksCompanion(
      subjectSourceId: Value(subjectSourceId),
      subjectRemoteId: Value(subjectRemoteId),
      sourceId: Value(sourceId),
      remoteId: remoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteId),
      alias: Value(alias),
      lastChapterId: lastChapterId == null && nullToAbsent
          ? const Value.absent()
          : Value(lastChapterId),
      selectedAt: selectedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(selectedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory AnimeSourceLinkRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AnimeSourceLinkRow(
      subjectSourceId: serializer.fromJson<String>(json['subjectSourceId']),
      subjectRemoteId: serializer.fromJson<String>(json['subjectRemoteId']),
      sourceId: serializer.fromJson<String>(json['sourceId']),
      remoteId: serializer.fromJson<String?>(json['remoteId']),
      alias: serializer.fromJson<String>(json['alias']),
      lastChapterId: serializer.fromJson<String?>(json['lastChapterId']),
      selectedAt: serializer.fromJson<DateTime?>(json['selectedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'subjectSourceId': serializer.toJson<String>(subjectSourceId),
      'subjectRemoteId': serializer.toJson<String>(subjectRemoteId),
      'sourceId': serializer.toJson<String>(sourceId),
      'remoteId': serializer.toJson<String?>(remoteId),
      'alias': serializer.toJson<String>(alias),
      'lastChapterId': serializer.toJson<String?>(lastChapterId),
      'selectedAt': serializer.toJson<DateTime?>(selectedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  AnimeSourceLinkRow copyWith({
    String? subjectSourceId,
    String? subjectRemoteId,
    String? sourceId,
    Value<String?> remoteId = const Value.absent(),
    String? alias,
    Value<String?> lastChapterId = const Value.absent(),
    Value<DateTime?> selectedAt = const Value.absent(),
    DateTime? updatedAt,
  }) => AnimeSourceLinkRow(
    subjectSourceId: subjectSourceId ?? this.subjectSourceId,
    subjectRemoteId: subjectRemoteId ?? this.subjectRemoteId,
    sourceId: sourceId ?? this.sourceId,
    remoteId: remoteId.present ? remoteId.value : this.remoteId,
    alias: alias ?? this.alias,
    lastChapterId: lastChapterId.present
        ? lastChapterId.value
        : this.lastChapterId,
    selectedAt: selectedAt.present ? selectedAt.value : this.selectedAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  AnimeSourceLinkRow copyWithCompanion(AnimeSourceLinksCompanion data) {
    return AnimeSourceLinkRow(
      subjectSourceId: data.subjectSourceId.present
          ? data.subjectSourceId.value
          : this.subjectSourceId,
      subjectRemoteId: data.subjectRemoteId.present
          ? data.subjectRemoteId.value
          : this.subjectRemoteId,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      alias: data.alias.present ? data.alias.value : this.alias,
      lastChapterId: data.lastChapterId.present
          ? data.lastChapterId.value
          : this.lastChapterId,
      selectedAt: data.selectedAt.present
          ? data.selectedAt.value
          : this.selectedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AnimeSourceLinkRow(')
          ..write('subjectSourceId: $subjectSourceId, ')
          ..write('subjectRemoteId: $subjectRemoteId, ')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('alias: $alias, ')
          ..write('lastChapterId: $lastChapterId, ')
          ..write('selectedAt: $selectedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    subjectSourceId,
    subjectRemoteId,
    sourceId,
    remoteId,
    alias,
    lastChapterId,
    selectedAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AnimeSourceLinkRow &&
          other.subjectSourceId == this.subjectSourceId &&
          other.subjectRemoteId == this.subjectRemoteId &&
          other.sourceId == this.sourceId &&
          other.remoteId == this.remoteId &&
          other.alias == this.alias &&
          other.lastChapterId == this.lastChapterId &&
          other.selectedAt == this.selectedAt &&
          other.updatedAt == this.updatedAt);
}

class AnimeSourceLinksCompanion extends UpdateCompanion<AnimeSourceLinkRow> {
  final Value<String> subjectSourceId;
  final Value<String> subjectRemoteId;
  final Value<String> sourceId;
  final Value<String?> remoteId;
  final Value<String> alias;
  final Value<String?> lastChapterId;
  final Value<DateTime?> selectedAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const AnimeSourceLinksCompanion({
    this.subjectSourceId = const Value.absent(),
    this.subjectRemoteId = const Value.absent(),
    this.sourceId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.alias = const Value.absent(),
    this.lastChapterId = const Value.absent(),
    this.selectedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AnimeSourceLinksCompanion.insert({
    required String subjectSourceId,
    required String subjectRemoteId,
    required String sourceId,
    this.remoteId = const Value.absent(),
    this.alias = const Value.absent(),
    this.lastChapterId = const Value.absent(),
    this.selectedAt = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : subjectSourceId = Value(subjectSourceId),
       subjectRemoteId = Value(subjectRemoteId),
       sourceId = Value(sourceId),
       updatedAt = Value(updatedAt);
  static Insertable<AnimeSourceLinkRow> custom({
    Expression<String>? subjectSourceId,
    Expression<String>? subjectRemoteId,
    Expression<String>? sourceId,
    Expression<String>? remoteId,
    Expression<String>? alias,
    Expression<String>? lastChapterId,
    Expression<DateTime>? selectedAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (subjectSourceId != null) 'subject_source_id': subjectSourceId,
      if (subjectRemoteId != null) 'subject_remote_id': subjectRemoteId,
      if (sourceId != null) 'source_id': sourceId,
      if (remoteId != null) 'remote_id': remoteId,
      if (alias != null) 'alias': alias,
      if (lastChapterId != null) 'last_chapter_id': lastChapterId,
      if (selectedAt != null) 'selected_at': selectedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AnimeSourceLinksCompanion copyWith({
    Value<String>? subjectSourceId,
    Value<String>? subjectRemoteId,
    Value<String>? sourceId,
    Value<String?>? remoteId,
    Value<String>? alias,
    Value<String?>? lastChapterId,
    Value<DateTime?>? selectedAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return AnimeSourceLinksCompanion(
      subjectSourceId: subjectSourceId ?? this.subjectSourceId,
      subjectRemoteId: subjectRemoteId ?? this.subjectRemoteId,
      sourceId: sourceId ?? this.sourceId,
      remoteId: remoteId ?? this.remoteId,
      alias: alias ?? this.alias,
      lastChapterId: lastChapterId ?? this.lastChapterId,
      selectedAt: selectedAt ?? this.selectedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (subjectSourceId.present) {
      map['subject_source_id'] = Variable<String>(subjectSourceId.value);
    }
    if (subjectRemoteId.present) {
      map['subject_remote_id'] = Variable<String>(subjectRemoteId.value);
    }
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (alias.present) {
      map['alias'] = Variable<String>(alias.value);
    }
    if (lastChapterId.present) {
      map['last_chapter_id'] = Variable<String>(lastChapterId.value);
    }
    if (selectedAt.present) {
      map['selected_at'] = Variable<DateTime>(selectedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AnimeSourceLinksCompanion(')
          ..write('subjectSourceId: $subjectSourceId, ')
          ..write('subjectRemoteId: $subjectRemoteId, ')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('alias: $alias, ')
          ..write('lastChapterId: $lastChapterId, ')
          ..write('selectedAt: $selectedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MangaFeedsTable extends MangaFeeds
    with TableInfo<$MangaFeedsTable, MangaFeedRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MangaFeedsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _feedIdMeta = const VerificationMeta('feedId');
  @override
  late final GeneratedColumn<String> feedId = GeneratedColumn<String>(
    'feed_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('popular'),
  );
  static const VerificationMeta _queryMeta = const VerificationMeta('query');
  @override
  late final GeneratedColumn<String> query = GeneratedColumn<String>(
    'query',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _filtersJsonMeta = const VerificationMeta(
    'filtersJson',
  );
  @override
  late final GeneratedColumn<String> filtersJson = GeneratedColumn<String>(
    'filters_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _hiddenMeta = const VerificationMeta('hidden');
  @override
  late final GeneratedColumn<bool> hidden = GeneratedColumn<bool>(
    'hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hidden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sourceId,
    name,
    kind,
    feedId,
    query,
    filtersJson,
    hidden,
    position,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'manga_feeds';
  @override
  VerificationContext validateIntegrity(
    Insertable<MangaFeedRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('feed_id')) {
      context.handle(
        _feedIdMeta,
        feedId.isAcceptableOrUnknown(data['feed_id']!, _feedIdMeta),
      );
    }
    if (data.containsKey('query')) {
      context.handle(
        _queryMeta,
        query.isAcceptableOrUnknown(data['query']!, _queryMeta),
      );
    }
    if (data.containsKey('filters_json')) {
      context.handle(
        _filtersJsonMeta,
        filtersJson.isAcceptableOrUnknown(
          data['filters_json']!,
          _filtersJsonMeta,
        ),
      );
    }
    if (data.containsKey('hidden')) {
      context.handle(
        _hiddenMeta,
        hidden.isAcceptableOrUnknown(data['hidden']!, _hiddenMeta),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MangaFeedRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MangaFeedRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      feedId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feed_id'],
      )!,
      query: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}query'],
      )!,
      filtersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}filters_json'],
      )!,
      hidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hidden'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MangaFeedsTable createAlias(String alias) {
    return $MangaFeedsTable(attachedDatabase, alias);
  }
}

class MangaFeedRow extends DataClass implements Insertable<MangaFeedRow> {
  final String id;
  final String sourceId;
  final String name;
  final String kind;
  final String feedId;
  final String query;
  final String filtersJson;
  final bool hidden;
  final int position;
  final DateTime updatedAt;
  const MangaFeedRow({
    required this.id,
    required this.sourceId,
    required this.name,
    required this.kind,
    required this.feedId,
    required this.query,
    required this.filtersJson,
    required this.hidden,
    required this.position,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['source_id'] = Variable<String>(sourceId);
    map['name'] = Variable<String>(name);
    map['kind'] = Variable<String>(kind);
    map['feed_id'] = Variable<String>(feedId);
    map['query'] = Variable<String>(query);
    map['filters_json'] = Variable<String>(filtersJson);
    map['hidden'] = Variable<bool>(hidden);
    map['position'] = Variable<int>(position);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MangaFeedsCompanion toCompanion(bool nullToAbsent) {
    return MangaFeedsCompanion(
      id: Value(id),
      sourceId: Value(sourceId),
      name: Value(name),
      kind: Value(kind),
      feedId: Value(feedId),
      query: Value(query),
      filtersJson: Value(filtersJson),
      hidden: Value(hidden),
      position: Value(position),
      updatedAt: Value(updatedAt),
    );
  }

  factory MangaFeedRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MangaFeedRow(
      id: serializer.fromJson<String>(json['id']),
      sourceId: serializer.fromJson<String>(json['sourceId']),
      name: serializer.fromJson<String>(json['name']),
      kind: serializer.fromJson<String>(json['kind']),
      feedId: serializer.fromJson<String>(json['feedId']),
      query: serializer.fromJson<String>(json['query']),
      filtersJson: serializer.fromJson<String>(json['filtersJson']),
      hidden: serializer.fromJson<bool>(json['hidden']),
      position: serializer.fromJson<int>(json['position']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sourceId': serializer.toJson<String>(sourceId),
      'name': serializer.toJson<String>(name),
      'kind': serializer.toJson<String>(kind),
      'feedId': serializer.toJson<String>(feedId),
      'query': serializer.toJson<String>(query),
      'filtersJson': serializer.toJson<String>(filtersJson),
      'hidden': serializer.toJson<bool>(hidden),
      'position': serializer.toJson<int>(position),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  MangaFeedRow copyWith({
    String? id,
    String? sourceId,
    String? name,
    String? kind,
    String? feedId,
    String? query,
    String? filtersJson,
    bool? hidden,
    int? position,
    DateTime? updatedAt,
  }) => MangaFeedRow(
    id: id ?? this.id,
    sourceId: sourceId ?? this.sourceId,
    name: name ?? this.name,
    kind: kind ?? this.kind,
    feedId: feedId ?? this.feedId,
    query: query ?? this.query,
    filtersJson: filtersJson ?? this.filtersJson,
    hidden: hidden ?? this.hidden,
    position: position ?? this.position,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MangaFeedRow copyWithCompanion(MangaFeedsCompanion data) {
    return MangaFeedRow(
      id: data.id.present ? data.id.value : this.id,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      name: data.name.present ? data.name.value : this.name,
      kind: data.kind.present ? data.kind.value : this.kind,
      feedId: data.feedId.present ? data.feedId.value : this.feedId,
      query: data.query.present ? data.query.value : this.query,
      filtersJson: data.filtersJson.present
          ? data.filtersJson.value
          : this.filtersJson,
      hidden: data.hidden.present ? data.hidden.value : this.hidden,
      position: data.position.present ? data.position.value : this.position,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MangaFeedRow(')
          ..write('id: $id, ')
          ..write('sourceId: $sourceId, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('feedId: $feedId, ')
          ..write('query: $query, ')
          ..write('filtersJson: $filtersJson, ')
          ..write('hidden: $hidden, ')
          ..write('position: $position, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sourceId,
    name,
    kind,
    feedId,
    query,
    filtersJson,
    hidden,
    position,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MangaFeedRow &&
          other.id == this.id &&
          other.sourceId == this.sourceId &&
          other.name == this.name &&
          other.kind == this.kind &&
          other.feedId == this.feedId &&
          other.query == this.query &&
          other.filtersJson == this.filtersJson &&
          other.hidden == this.hidden &&
          other.position == this.position &&
          other.updatedAt == this.updatedAt);
}

class MangaFeedsCompanion extends UpdateCompanion<MangaFeedRow> {
  final Value<String> id;
  final Value<String> sourceId;
  final Value<String> name;
  final Value<String> kind;
  final Value<String> feedId;
  final Value<String> query;
  final Value<String> filtersJson;
  final Value<bool> hidden;
  final Value<int> position;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const MangaFeedsCompanion({
    this.id = const Value.absent(),
    this.sourceId = const Value.absent(),
    this.name = const Value.absent(),
    this.kind = const Value.absent(),
    this.feedId = const Value.absent(),
    this.query = const Value.absent(),
    this.filtersJson = const Value.absent(),
    this.hidden = const Value.absent(),
    this.position = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MangaFeedsCompanion.insert({
    required String id,
    required String sourceId,
    required String name,
    required String kind,
    this.feedId = const Value.absent(),
    this.query = const Value.absent(),
    this.filtersJson = const Value.absent(),
    this.hidden = const Value.absent(),
    required int position,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sourceId = Value(sourceId),
       name = Value(name),
       kind = Value(kind),
       position = Value(position),
       updatedAt = Value(updatedAt);
  static Insertable<MangaFeedRow> custom({
    Expression<String>? id,
    Expression<String>? sourceId,
    Expression<String>? name,
    Expression<String>? kind,
    Expression<String>? feedId,
    Expression<String>? query,
    Expression<String>? filtersJson,
    Expression<bool>? hidden,
    Expression<int>? position,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceId != null) 'source_id': sourceId,
      if (name != null) 'name': name,
      if (kind != null) 'kind': kind,
      if (feedId != null) 'feed_id': feedId,
      if (query != null) 'query': query,
      if (filtersJson != null) 'filters_json': filtersJson,
      if (hidden != null) 'hidden': hidden,
      if (position != null) 'position': position,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MangaFeedsCompanion copyWith({
    Value<String>? id,
    Value<String>? sourceId,
    Value<String>? name,
    Value<String>? kind,
    Value<String>? feedId,
    Value<String>? query,
    Value<String>? filtersJson,
    Value<bool>? hidden,
    Value<int>? position,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return MangaFeedsCompanion(
      id: id ?? this.id,
      sourceId: sourceId ?? this.sourceId,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      feedId: feedId ?? this.feedId,
      query: query ?? this.query,
      filtersJson: filtersJson ?? this.filtersJson,
      hidden: hidden ?? this.hidden,
      position: position ?? this.position,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (feedId.present) {
      map['feed_id'] = Variable<String>(feedId.value);
    }
    if (query.present) {
      map['query'] = Variable<String>(query.value);
    }
    if (filtersJson.present) {
      map['filters_json'] = Variable<String>(filtersJson.value);
    }
    if (hidden.present) {
      map['hidden'] = Variable<bool>(hidden.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MangaFeedsCompanion(')
          ..write('id: $id, ')
          ..write('sourceId: $sourceId, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('feedId: $feedId, ')
          ..write('query: $query, ')
          ..write('filtersJson: $filtersJson, ')
          ..write('hidden: $hidden, ')
          ..write('position: $position, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MangaUpdatesTable extends MangaUpdates
    with TableInfo<$MangaUpdatesTable, MangaUpdateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MangaUpdatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('queued'),
  );
  static const VerificationMeta _errorMeta = const VerificationMeta('error');
  @override
  late final GeneratedColumn<String> error = GeneratedColumn<String>(
    'error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addedMeta = const VerificationMeta('added');
  @override
  late final GeneratedColumn<int> added = GeneratedColumn<int>(
    'added',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _generationMeta = const VerificationMeta(
    'generation',
  );
  @override
  late final GeneratedColumn<int> generation = GeneratedColumn<int>(
    'generation',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _notifiedGenerationMeta =
      const VerificationMeta('notifiedGeneration');
  @override
  late final GeneratedColumn<int> notifiedGeneration = GeneratedColumn<int>(
    'notified_generation',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _checkedAtMeta = const VerificationMeta(
    'checkedAt',
  );
  @override
  late final GeneratedColumn<DateTime> checkedAt = GeneratedColumn<DateTime>(
    'checked_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notifiedAtMeta = const VerificationMeta(
    'notifiedAt',
  );
  @override
  late final GeneratedColumn<DateTime> notifiedAt = GeneratedColumn<DateTime>(
    'notified_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sourceId,
    remoteId,
    status,
    error,
    added,
    generation,
    notifiedGeneration,
    checkedAt,
    notifiedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'manga_updates';
  @override
  VerificationContext validateIntegrity(
    Insertable<MangaUpdateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('error')) {
      context.handle(
        _errorMeta,
        error.isAcceptableOrUnknown(data['error']!, _errorMeta),
      );
    }
    if (data.containsKey('added')) {
      context.handle(
        _addedMeta,
        added.isAcceptableOrUnknown(data['added']!, _addedMeta),
      );
    }
    if (data.containsKey('generation')) {
      context.handle(
        _generationMeta,
        generation.isAcceptableOrUnknown(data['generation']!, _generationMeta),
      );
    }
    if (data.containsKey('notified_generation')) {
      context.handle(
        _notifiedGenerationMeta,
        notifiedGeneration.isAcceptableOrUnknown(
          data['notified_generation']!,
          _notifiedGenerationMeta,
        ),
      );
    }
    if (data.containsKey('checked_at')) {
      context.handle(
        _checkedAtMeta,
        checkedAt.isAcceptableOrUnknown(data['checked_at']!, _checkedAtMeta),
      );
    }
    if (data.containsKey('notified_at')) {
      context.handle(
        _notifiedAtMeta,
        notifiedAt.isAcceptableOrUnknown(data['notified_at']!, _notifiedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceId, remoteId};
  @override
  MangaUpdateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MangaUpdateRow(
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      error: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error'],
      ),
      added: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}added'],
      )!,
      generation: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}generation'],
      )!,
      notifiedGeneration: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}notified_generation'],
      )!,
      checkedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}checked_at'],
      ),
      notifiedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}notified_at'],
      ),
    );
  }

  @override
  $MangaUpdatesTable createAlias(String alias) {
    return $MangaUpdatesTable(attachedDatabase, alias);
  }
}

class MangaUpdateRow extends DataClass implements Insertable<MangaUpdateRow> {
  final String sourceId;
  final String remoteId;
  final String status;
  final String? error;
  final int added;
  final int generation;
  final int notifiedGeneration;
  final DateTime? checkedAt;
  final DateTime? notifiedAt;
  const MangaUpdateRow({
    required this.sourceId,
    required this.remoteId,
    required this.status,
    this.error,
    required this.added,
    required this.generation,
    required this.notifiedGeneration,
    this.checkedAt,
    this.notifiedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['remote_id'] = Variable<String>(remoteId);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || error != null) {
      map['error'] = Variable<String>(error);
    }
    map['added'] = Variable<int>(added);
    map['generation'] = Variable<int>(generation);
    map['notified_generation'] = Variable<int>(notifiedGeneration);
    if (!nullToAbsent || checkedAt != null) {
      map['checked_at'] = Variable<DateTime>(checkedAt);
    }
    if (!nullToAbsent || notifiedAt != null) {
      map['notified_at'] = Variable<DateTime>(notifiedAt);
    }
    return map;
  }

  MangaUpdatesCompanion toCompanion(bool nullToAbsent) {
    return MangaUpdatesCompanion(
      sourceId: Value(sourceId),
      remoteId: Value(remoteId),
      status: Value(status),
      error: error == null && nullToAbsent
          ? const Value.absent()
          : Value(error),
      added: Value(added),
      generation: Value(generation),
      notifiedGeneration: Value(notifiedGeneration),
      checkedAt: checkedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(checkedAt),
      notifiedAt: notifiedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(notifiedAt),
    );
  }

  factory MangaUpdateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MangaUpdateRow(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      remoteId: serializer.fromJson<String>(json['remoteId']),
      status: serializer.fromJson<String>(json['status']),
      error: serializer.fromJson<String?>(json['error']),
      added: serializer.fromJson<int>(json['added']),
      generation: serializer.fromJson<int>(json['generation']),
      notifiedGeneration: serializer.fromJson<int>(json['notifiedGeneration']),
      checkedAt: serializer.fromJson<DateTime?>(json['checkedAt']),
      notifiedAt: serializer.fromJson<DateTime?>(json['notifiedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'remoteId': serializer.toJson<String>(remoteId),
      'status': serializer.toJson<String>(status),
      'error': serializer.toJson<String?>(error),
      'added': serializer.toJson<int>(added),
      'generation': serializer.toJson<int>(generation),
      'notifiedGeneration': serializer.toJson<int>(notifiedGeneration),
      'checkedAt': serializer.toJson<DateTime?>(checkedAt),
      'notifiedAt': serializer.toJson<DateTime?>(notifiedAt),
    };
  }

  MangaUpdateRow copyWith({
    String? sourceId,
    String? remoteId,
    String? status,
    Value<String?> error = const Value.absent(),
    int? added,
    int? generation,
    int? notifiedGeneration,
    Value<DateTime?> checkedAt = const Value.absent(),
    Value<DateTime?> notifiedAt = const Value.absent(),
  }) => MangaUpdateRow(
    sourceId: sourceId ?? this.sourceId,
    remoteId: remoteId ?? this.remoteId,
    status: status ?? this.status,
    error: error.present ? error.value : this.error,
    added: added ?? this.added,
    generation: generation ?? this.generation,
    notifiedGeneration: notifiedGeneration ?? this.notifiedGeneration,
    checkedAt: checkedAt.present ? checkedAt.value : this.checkedAt,
    notifiedAt: notifiedAt.present ? notifiedAt.value : this.notifiedAt,
  );
  MangaUpdateRow copyWithCompanion(MangaUpdatesCompanion data) {
    return MangaUpdateRow(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      status: data.status.present ? data.status.value : this.status,
      error: data.error.present ? data.error.value : this.error,
      added: data.added.present ? data.added.value : this.added,
      generation: data.generation.present
          ? data.generation.value
          : this.generation,
      notifiedGeneration: data.notifiedGeneration.present
          ? data.notifiedGeneration.value
          : this.notifiedGeneration,
      checkedAt: data.checkedAt.present ? data.checkedAt.value : this.checkedAt,
      notifiedAt: data.notifiedAt.present
          ? data.notifiedAt.value
          : this.notifiedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MangaUpdateRow(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('status: $status, ')
          ..write('error: $error, ')
          ..write('added: $added, ')
          ..write('generation: $generation, ')
          ..write('notifiedGeneration: $notifiedGeneration, ')
          ..write('checkedAt: $checkedAt, ')
          ..write('notifiedAt: $notifiedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sourceId,
    remoteId,
    status,
    error,
    added,
    generation,
    notifiedGeneration,
    checkedAt,
    notifiedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MangaUpdateRow &&
          other.sourceId == this.sourceId &&
          other.remoteId == this.remoteId &&
          other.status == this.status &&
          other.error == this.error &&
          other.added == this.added &&
          other.generation == this.generation &&
          other.notifiedGeneration == this.notifiedGeneration &&
          other.checkedAt == this.checkedAt &&
          other.notifiedAt == this.notifiedAt);
}

class MangaUpdatesCompanion extends UpdateCompanion<MangaUpdateRow> {
  final Value<String> sourceId;
  final Value<String> remoteId;
  final Value<String> status;
  final Value<String?> error;
  final Value<int> added;
  final Value<int> generation;
  final Value<int> notifiedGeneration;
  final Value<DateTime?> checkedAt;
  final Value<DateTime?> notifiedAt;
  final Value<int> rowid;
  const MangaUpdatesCompanion({
    this.sourceId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.status = const Value.absent(),
    this.error = const Value.absent(),
    this.added = const Value.absent(),
    this.generation = const Value.absent(),
    this.notifiedGeneration = const Value.absent(),
    this.checkedAt = const Value.absent(),
    this.notifiedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MangaUpdatesCompanion.insert({
    required String sourceId,
    required String remoteId,
    this.status = const Value.absent(),
    this.error = const Value.absent(),
    this.added = const Value.absent(),
    this.generation = const Value.absent(),
    this.notifiedGeneration = const Value.absent(),
    this.checkedAt = const Value.absent(),
    this.notifiedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       remoteId = Value(remoteId);
  static Insertable<MangaUpdateRow> custom({
    Expression<String>? sourceId,
    Expression<String>? remoteId,
    Expression<String>? status,
    Expression<String>? error,
    Expression<int>? added,
    Expression<int>? generation,
    Expression<int>? notifiedGeneration,
    Expression<DateTime>? checkedAt,
    Expression<DateTime>? notifiedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (remoteId != null) 'remote_id': remoteId,
      if (status != null) 'status': status,
      if (error != null) 'error': error,
      if (added != null) 'added': added,
      if (generation != null) 'generation': generation,
      if (notifiedGeneration != null) 'notified_generation': notifiedGeneration,
      if (checkedAt != null) 'checked_at': checkedAt,
      if (notifiedAt != null) 'notified_at': notifiedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MangaUpdatesCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? remoteId,
    Value<String>? status,
    Value<String?>? error,
    Value<int>? added,
    Value<int>? generation,
    Value<int>? notifiedGeneration,
    Value<DateTime?>? checkedAt,
    Value<DateTime?>? notifiedAt,
    Value<int>? rowid,
  }) {
    return MangaUpdatesCompanion(
      sourceId: sourceId ?? this.sourceId,
      remoteId: remoteId ?? this.remoteId,
      status: status ?? this.status,
      error: error ?? this.error,
      added: added ?? this.added,
      generation: generation ?? this.generation,
      notifiedGeneration: notifiedGeneration ?? this.notifiedGeneration,
      checkedAt: checkedAt ?? this.checkedAt,
      notifiedAt: notifiedAt ?? this.notifiedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (error.present) {
      map['error'] = Variable<String>(error.value);
    }
    if (added.present) {
      map['added'] = Variable<int>(added.value);
    }
    if (generation.present) {
      map['generation'] = Variable<int>(generation.value);
    }
    if (notifiedGeneration.present) {
      map['notified_generation'] = Variable<int>(notifiedGeneration.value);
    }
    if (checkedAt.present) {
      map['checked_at'] = Variable<DateTime>(checkedAt.value);
    }
    if (notifiedAt.present) {
      map['notified_at'] = Variable<DateTime>(notifiedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MangaUpdatesCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('status: $status, ')
          ..write('error: $error, ')
          ..write('added: $added, ')
          ..write('generation: $generation, ')
          ..write('notifiedGeneration: $notifiedGeneration, ')
          ..write('checkedAt: $checkedAt, ')
          ..write('notifiedAt: $notifiedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MangaUpdateChaptersTable extends MangaUpdateChapters
    with TableInfo<$MangaUpdateChaptersTable, MangaUpdateChapterRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MangaUpdateChaptersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterIdMeta = const VerificationMeta(
    'chapterId',
  );
  @override
  late final GeneratedColumn<String> chapterId = GeneratedColumn<String>(
    'chapter_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _discoveredAtMeta = const VerificationMeta(
    'discoveredAt',
  );
  @override
  late final GeneratedColumn<DateTime> discoveredAt = GeneratedColumn<DateTime>(
    'discovered_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sourceId,
    remoteId,
    chapterId,
    discoveredAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'manga_update_chapters';
  @override
  VerificationContext validateIntegrity(
    Insertable<MangaUpdateChapterRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteIdMeta);
    }
    if (data.containsKey('chapter_id')) {
      context.handle(
        _chapterIdMeta,
        chapterId.isAcceptableOrUnknown(data['chapter_id']!, _chapterIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chapterIdMeta);
    }
    if (data.containsKey('discovered_at')) {
      context.handle(
        _discoveredAtMeta,
        discoveredAt.isAcceptableOrUnknown(
          data['discovered_at']!,
          _discoveredAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_discoveredAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceId, remoteId, chapterId};
  @override
  MangaUpdateChapterRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MangaUpdateChapterRow(
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      )!,
      chapterId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_id'],
      )!,
      discoveredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}discovered_at'],
      )!,
    );
  }

  @override
  $MangaUpdateChaptersTable createAlias(String alias) {
    return $MangaUpdateChaptersTable(attachedDatabase, alias);
  }
}

class MangaUpdateChapterRow extends DataClass
    implements Insertable<MangaUpdateChapterRow> {
  final String sourceId;
  final String remoteId;
  final String chapterId;
  final DateTime discoveredAt;
  const MangaUpdateChapterRow({
    required this.sourceId,
    required this.remoteId,
    required this.chapterId,
    required this.discoveredAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['remote_id'] = Variable<String>(remoteId);
    map['chapter_id'] = Variable<String>(chapterId);
    map['discovered_at'] = Variable<DateTime>(discoveredAt);
    return map;
  }

  MangaUpdateChaptersCompanion toCompanion(bool nullToAbsent) {
    return MangaUpdateChaptersCompanion(
      sourceId: Value(sourceId),
      remoteId: Value(remoteId),
      chapterId: Value(chapterId),
      discoveredAt: Value(discoveredAt),
    );
  }

  factory MangaUpdateChapterRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MangaUpdateChapterRow(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      remoteId: serializer.fromJson<String>(json['remoteId']),
      chapterId: serializer.fromJson<String>(json['chapterId']),
      discoveredAt: serializer.fromJson<DateTime>(json['discoveredAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'remoteId': serializer.toJson<String>(remoteId),
      'chapterId': serializer.toJson<String>(chapterId),
      'discoveredAt': serializer.toJson<DateTime>(discoveredAt),
    };
  }

  MangaUpdateChapterRow copyWith({
    String? sourceId,
    String? remoteId,
    String? chapterId,
    DateTime? discoveredAt,
  }) => MangaUpdateChapterRow(
    sourceId: sourceId ?? this.sourceId,
    remoteId: remoteId ?? this.remoteId,
    chapterId: chapterId ?? this.chapterId,
    discoveredAt: discoveredAt ?? this.discoveredAt,
  );
  MangaUpdateChapterRow copyWithCompanion(MangaUpdateChaptersCompanion data) {
    return MangaUpdateChapterRow(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      chapterId: data.chapterId.present ? data.chapterId.value : this.chapterId,
      discoveredAt: data.discoveredAt.present
          ? data.discoveredAt.value
          : this.discoveredAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MangaUpdateChapterRow(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('chapterId: $chapterId, ')
          ..write('discoveredAt: $discoveredAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sourceId, remoteId, chapterId, discoveredAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MangaUpdateChapterRow &&
          other.sourceId == this.sourceId &&
          other.remoteId == this.remoteId &&
          other.chapterId == this.chapterId &&
          other.discoveredAt == this.discoveredAt);
}

class MangaUpdateChaptersCompanion
    extends UpdateCompanion<MangaUpdateChapterRow> {
  final Value<String> sourceId;
  final Value<String> remoteId;
  final Value<String> chapterId;
  final Value<DateTime> discoveredAt;
  final Value<int> rowid;
  const MangaUpdateChaptersCompanion({
    this.sourceId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.chapterId = const Value.absent(),
    this.discoveredAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MangaUpdateChaptersCompanion.insert({
    required String sourceId,
    required String remoteId,
    required String chapterId,
    required DateTime discoveredAt,
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       remoteId = Value(remoteId),
       chapterId = Value(chapterId),
       discoveredAt = Value(discoveredAt);
  static Insertable<MangaUpdateChapterRow> custom({
    Expression<String>? sourceId,
    Expression<String>? remoteId,
    Expression<String>? chapterId,
    Expression<DateTime>? discoveredAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (remoteId != null) 'remote_id': remoteId,
      if (chapterId != null) 'chapter_id': chapterId,
      if (discoveredAt != null) 'discovered_at': discoveredAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MangaUpdateChaptersCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? remoteId,
    Value<String>? chapterId,
    Value<DateTime>? discoveredAt,
    Value<int>? rowid,
  }) {
    return MangaUpdateChaptersCompanion(
      sourceId: sourceId ?? this.sourceId,
      remoteId: remoteId ?? this.remoteId,
      chapterId: chapterId ?? this.chapterId,
      discoveredAt: discoveredAt ?? this.discoveredAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (chapterId.present) {
      map['chapter_id'] = Variable<String>(chapterId.value);
    }
    if (discoveredAt.present) {
      map['discovered_at'] = Variable<DateTime>(discoveredAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MangaUpdateChaptersCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('chapterId: $chapterId, ')
          ..write('discoveredAt: $discoveredAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MangaAutoDownloadIntentsTable extends MangaAutoDownloadIntents
    with TableInfo<$MangaAutoDownloadIntentsTable, MangaAutoDownloadIntent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MangaAutoDownloadIntentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterIdMeta = const VerificationMeta(
    'chapterId',
  );
  @override
  late final GeneratedColumn<String> chapterId = GeneratedColumn<String>(
    'chapter_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [sourceId, remoteId, chapterId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'manga_auto_download_intents';
  @override
  VerificationContext validateIntegrity(
    Insertable<MangaAutoDownloadIntent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteIdMeta);
    }
    if (data.containsKey('chapter_id')) {
      context.handle(
        _chapterIdMeta,
        chapterId.isAcceptableOrUnknown(data['chapter_id']!, _chapterIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chapterIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceId, remoteId, chapterId};
  @override
  MangaAutoDownloadIntent map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MangaAutoDownloadIntent(
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      )!,
      chapterId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_id'],
      )!,
    );
  }

  @override
  $MangaAutoDownloadIntentsTable createAlias(String alias) {
    return $MangaAutoDownloadIntentsTable(attachedDatabase, alias);
  }
}

class MangaAutoDownloadIntent extends DataClass
    implements Insertable<MangaAutoDownloadIntent> {
  final String sourceId;
  final String remoteId;
  final String chapterId;
  const MangaAutoDownloadIntent({
    required this.sourceId,
    required this.remoteId,
    required this.chapterId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['remote_id'] = Variable<String>(remoteId);
    map['chapter_id'] = Variable<String>(chapterId);
    return map;
  }

  MangaAutoDownloadIntentsCompanion toCompanion(bool nullToAbsent) {
    return MangaAutoDownloadIntentsCompanion(
      sourceId: Value(sourceId),
      remoteId: Value(remoteId),
      chapterId: Value(chapterId),
    );
  }

  factory MangaAutoDownloadIntent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MangaAutoDownloadIntent(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      remoteId: serializer.fromJson<String>(json['remoteId']),
      chapterId: serializer.fromJson<String>(json['chapterId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'remoteId': serializer.toJson<String>(remoteId),
      'chapterId': serializer.toJson<String>(chapterId),
    };
  }

  MangaAutoDownloadIntent copyWith({
    String? sourceId,
    String? remoteId,
    String? chapterId,
  }) => MangaAutoDownloadIntent(
    sourceId: sourceId ?? this.sourceId,
    remoteId: remoteId ?? this.remoteId,
    chapterId: chapterId ?? this.chapterId,
  );
  MangaAutoDownloadIntent copyWithCompanion(
    MangaAutoDownloadIntentsCompanion data,
  ) {
    return MangaAutoDownloadIntent(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      chapterId: data.chapterId.present ? data.chapterId.value : this.chapterId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MangaAutoDownloadIntent(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('chapterId: $chapterId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sourceId, remoteId, chapterId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MangaAutoDownloadIntent &&
          other.sourceId == this.sourceId &&
          other.remoteId == this.remoteId &&
          other.chapterId == this.chapterId);
}

class MangaAutoDownloadIntentsCompanion
    extends UpdateCompanion<MangaAutoDownloadIntent> {
  final Value<String> sourceId;
  final Value<String> remoteId;
  final Value<String> chapterId;
  final Value<int> rowid;
  const MangaAutoDownloadIntentsCompanion({
    this.sourceId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.chapterId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MangaAutoDownloadIntentsCompanion.insert({
    required String sourceId,
    required String remoteId,
    required String chapterId,
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       remoteId = Value(remoteId),
       chapterId = Value(chapterId);
  static Insertable<MangaAutoDownloadIntent> custom({
    Expression<String>? sourceId,
    Expression<String>? remoteId,
    Expression<String>? chapterId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (remoteId != null) 'remote_id': remoteId,
      if (chapterId != null) 'chapter_id': chapterId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MangaAutoDownloadIntentsCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? remoteId,
    Value<String>? chapterId,
    Value<int>? rowid,
  }) {
    return MangaAutoDownloadIntentsCompanion(
      sourceId: sourceId ?? this.sourceId,
      remoteId: remoteId ?? this.remoteId,
      chapterId: chapterId ?? this.chapterId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (chapterId.present) {
      map['chapter_id'] = Variable<String>(chapterId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MangaAutoDownloadIntentsCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('chapterId: $chapterId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MigrationPlansTable extends MigrationPlans
    with TableInfo<$MigrationPlansTable, MigrationPlanRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MigrationPlansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('ready'),
  );
  static const VerificationMeta _errorMeta = const VerificationMeta('error');
  @override
  late final GeneratedColumn<String> error = GeneratedColumn<String>(
    'error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, payload, status, error, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'migration_plans';
  @override
  VerificationContext validateIntegrity(
    Insertable<MigrationPlanRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('error')) {
      context.handle(
        _errorMeta,
        error.isAcceptableOrUnknown(data['error']!, _errorMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MigrationPlanRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MigrationPlanRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      error: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $MigrationPlansTable createAlias(String alias) {
    return $MigrationPlansTable(attachedDatabase, alias);
  }
}

class MigrationPlanRow extends DataClass
    implements Insertable<MigrationPlanRow> {
  final String id;
  final String payload;
  final String status;
  final String? error;
  final DateTime createdAt;
  const MigrationPlanRow({
    required this.id,
    required this.payload,
    required this.status,
    this.error,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payload'] = Variable<String>(payload);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || error != null) {
      map['error'] = Variable<String>(error);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  MigrationPlansCompanion toCompanion(bool nullToAbsent) {
    return MigrationPlansCompanion(
      id: Value(id),
      payload: Value(payload),
      status: Value(status),
      error: error == null && nullToAbsent
          ? const Value.absent()
          : Value(error),
      createdAt: Value(createdAt),
    );
  }

  factory MigrationPlanRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MigrationPlanRow(
      id: serializer.fromJson<String>(json['id']),
      payload: serializer.fromJson<String>(json['payload']),
      status: serializer.fromJson<String>(json['status']),
      error: serializer.fromJson<String?>(json['error']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payload': serializer.toJson<String>(payload),
      'status': serializer.toJson<String>(status),
      'error': serializer.toJson<String?>(error),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  MigrationPlanRow copyWith({
    String? id,
    String? payload,
    String? status,
    Value<String?> error = const Value.absent(),
    DateTime? createdAt,
  }) => MigrationPlanRow(
    id: id ?? this.id,
    payload: payload ?? this.payload,
    status: status ?? this.status,
    error: error.present ? error.value : this.error,
    createdAt: createdAt ?? this.createdAt,
  );
  MigrationPlanRow copyWithCompanion(MigrationPlansCompanion data) {
    return MigrationPlanRow(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
      status: data.status.present ? data.status.value : this.status,
      error: data.error.present ? data.error.value : this.error,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MigrationPlanRow(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('status: $status, ')
          ..write('error: $error, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, payload, status, error, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MigrationPlanRow &&
          other.id == this.id &&
          other.payload == this.payload &&
          other.status == this.status &&
          other.error == this.error &&
          other.createdAt == this.createdAt);
}

class MigrationPlansCompanion extends UpdateCompanion<MigrationPlanRow> {
  final Value<String> id;
  final Value<String> payload;
  final Value<String> status;
  final Value<String?> error;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const MigrationPlansCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.status = const Value.absent(),
    this.error = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MigrationPlansCompanion.insert({
    required String id,
    required String payload,
    this.status = const Value.absent(),
    this.error = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payload = Value(payload),
       createdAt = Value(createdAt);
  static Insertable<MigrationPlanRow> custom({
    Expression<String>? id,
    Expression<String>? payload,
    Expression<String>? status,
    Expression<String>? error,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (status != null) 'status': status,
      if (error != null) 'error': error,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MigrationPlansCompanion copyWith({
    Value<String>? id,
    Value<String>? payload,
    Value<String>? status,
    Value<String?>? error,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return MigrationPlansCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
      status: status ?? this.status,
      error: error ?? this.error,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (error.present) {
      map['error'] = Variable<String>(error.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MigrationPlansCompanion(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('status: $status, ')
          ..write('error: $error, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MergedMangaReferencesTable extends MergedMangaReferences
    with TableInfo<$MergedMangaReferencesTable, MergedMangaReferenceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MergedMangaReferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _membersJsonMeta = const VerificationMeta(
    'membersJson',
  );
  @override
  late final GeneratedColumn<String> membersJson = GeneratedColumn<String>(
    'members_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterGroupsJsonMeta = const VerificationMeta(
    'chapterGroupsJson',
  );
  @override
  late final GeneratedColumn<String> chapterGroupsJson =
      GeneratedColumn<String>(
        'chapter_groups_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sourceId,
    remoteId,
    membersJson,
    chapterGroupsJson,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'merged_manga_references';
  @override
  VerificationContext validateIntegrity(
    Insertable<MergedMangaReferenceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteIdMeta);
    }
    if (data.containsKey('members_json')) {
      context.handle(
        _membersJsonMeta,
        membersJson.isAcceptableOrUnknown(
          data['members_json']!,
          _membersJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_membersJsonMeta);
    }
    if (data.containsKey('chapter_groups_json')) {
      context.handle(
        _chapterGroupsJsonMeta,
        chapterGroupsJson.isAcceptableOrUnknown(
          data['chapter_groups_json']!,
          _chapterGroupsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_chapterGroupsJsonMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceId, remoteId};
  @override
  MergedMangaReferenceRow map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MergedMangaReferenceRow(
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      )!,
      membersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}members_json'],
      )!,
      chapterGroupsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_groups_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MergedMangaReferencesTable createAlias(String alias) {
    return $MergedMangaReferencesTable(attachedDatabase, alias);
  }
}

class MergedMangaReferenceRow extends DataClass
    implements Insertable<MergedMangaReferenceRow> {
  final String sourceId;
  final String remoteId;
  final String membersJson;
  final String chapterGroupsJson;
  final DateTime updatedAt;
  const MergedMangaReferenceRow({
    required this.sourceId,
    required this.remoteId,
    required this.membersJson,
    required this.chapterGroupsJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['remote_id'] = Variable<String>(remoteId);
    map['members_json'] = Variable<String>(membersJson);
    map['chapter_groups_json'] = Variable<String>(chapterGroupsJson);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MergedMangaReferencesCompanion toCompanion(bool nullToAbsent) {
    return MergedMangaReferencesCompanion(
      sourceId: Value(sourceId),
      remoteId: Value(remoteId),
      membersJson: Value(membersJson),
      chapterGroupsJson: Value(chapterGroupsJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory MergedMangaReferenceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MergedMangaReferenceRow(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      remoteId: serializer.fromJson<String>(json['remoteId']),
      membersJson: serializer.fromJson<String>(json['membersJson']),
      chapterGroupsJson: serializer.fromJson<String>(json['chapterGroupsJson']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'remoteId': serializer.toJson<String>(remoteId),
      'membersJson': serializer.toJson<String>(membersJson),
      'chapterGroupsJson': serializer.toJson<String>(chapterGroupsJson),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  MergedMangaReferenceRow copyWith({
    String? sourceId,
    String? remoteId,
    String? membersJson,
    String? chapterGroupsJson,
    DateTime? updatedAt,
  }) => MergedMangaReferenceRow(
    sourceId: sourceId ?? this.sourceId,
    remoteId: remoteId ?? this.remoteId,
    membersJson: membersJson ?? this.membersJson,
    chapterGroupsJson: chapterGroupsJson ?? this.chapterGroupsJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MergedMangaReferenceRow copyWithCompanion(
    MergedMangaReferencesCompanion data,
  ) {
    return MergedMangaReferenceRow(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      membersJson: data.membersJson.present
          ? data.membersJson.value
          : this.membersJson,
      chapterGroupsJson: data.chapterGroupsJson.present
          ? data.chapterGroupsJson.value
          : this.chapterGroupsJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MergedMangaReferenceRow(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('membersJson: $membersJson, ')
          ..write('chapterGroupsJson: $chapterGroupsJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sourceId,
    remoteId,
    membersJson,
    chapterGroupsJson,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MergedMangaReferenceRow &&
          other.sourceId == this.sourceId &&
          other.remoteId == this.remoteId &&
          other.membersJson == this.membersJson &&
          other.chapterGroupsJson == this.chapterGroupsJson &&
          other.updatedAt == this.updatedAt);
}

class MergedMangaReferencesCompanion
    extends UpdateCompanion<MergedMangaReferenceRow> {
  final Value<String> sourceId;
  final Value<String> remoteId;
  final Value<String> membersJson;
  final Value<String> chapterGroupsJson;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const MergedMangaReferencesCompanion({
    this.sourceId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.membersJson = const Value.absent(),
    this.chapterGroupsJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MergedMangaReferencesCompanion.insert({
    required String sourceId,
    required String remoteId,
    required String membersJson,
    required String chapterGroupsJson,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       remoteId = Value(remoteId),
       membersJson = Value(membersJson),
       chapterGroupsJson = Value(chapterGroupsJson),
       updatedAt = Value(updatedAt);
  static Insertable<MergedMangaReferenceRow> custom({
    Expression<String>? sourceId,
    Expression<String>? remoteId,
    Expression<String>? membersJson,
    Expression<String>? chapterGroupsJson,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (remoteId != null) 'remote_id': remoteId,
      if (membersJson != null) 'members_json': membersJson,
      if (chapterGroupsJson != null) 'chapter_groups_json': chapterGroupsJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MergedMangaReferencesCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? remoteId,
    Value<String>? membersJson,
    Value<String>? chapterGroupsJson,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return MergedMangaReferencesCompanion(
      sourceId: sourceId ?? this.sourceId,
      remoteId: remoteId ?? this.remoteId,
      membersJson: membersJson ?? this.membersJson,
      chapterGroupsJson: chapterGroupsJson ?? this.chapterGroupsJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (membersJson.present) {
      map['members_json'] = Variable<String>(membersJson.value);
    }
    if (chapterGroupsJson.present) {
      map['chapter_groups_json'] = Variable<String>(chapterGroupsJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MergedMangaReferencesCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('membersJson: $membersJson, ')
          ..write('chapterGroupsJson: $chapterGroupsJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AnimeFollowSyncStatesTable extends AnimeFollowSyncStates
    with TableInfo<$AnimeFollowSyncStatesTable, AnimeFollowSyncStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AnimeFollowSyncStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountKeyMeta = const VerificationMeta(
    'accountKey',
  );
  @override
  late final GeneratedColumn<String> accountKey = GeneratedColumn<String>(
    'account_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _changedAtMeta = const VerificationMeta(
    'changedAt',
  );
  @override
  late final GeneratedColumn<DateTime> changedAt = GeneratedColumn<DateTime>(
    'changed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountKey,
    sourceId,
    remoteId,
    changedAt,
    deleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'anime_follow_sync_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<AnimeFollowSyncStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_key')) {
      context.handle(
        _accountKeyMeta,
        accountKey.isAcceptableOrUnknown(data['account_key']!, _accountKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_accountKeyMeta);
    }
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteIdMeta);
    }
    if (data.containsKey('changed_at')) {
      context.handle(
        _changedAtMeta,
        changedAt.isAcceptableOrUnknown(data['changed_at']!, _changedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_changedAtMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountKey, sourceId, remoteId};
  @override
  AnimeFollowSyncStateRow map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AnimeFollowSyncStateRow(
      accountKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_key'],
      )!,
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      )!,
      changedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}changed_at'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
    );
  }

  @override
  $AnimeFollowSyncStatesTable createAlias(String alias) {
    return $AnimeFollowSyncStatesTable(attachedDatabase, alias);
  }
}

class AnimeFollowSyncStateRow extends DataClass
    implements Insertable<AnimeFollowSyncStateRow> {
  final String accountKey;
  final String sourceId;
  final String remoteId;
  final DateTime changedAt;
  final bool deleted;
  const AnimeFollowSyncStateRow({
    required this.accountKey,
    required this.sourceId,
    required this.remoteId,
    required this.changedAt,
    required this.deleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_key'] = Variable<String>(accountKey);
    map['source_id'] = Variable<String>(sourceId);
    map['remote_id'] = Variable<String>(remoteId);
    map['changed_at'] = Variable<DateTime>(changedAt);
    map['deleted'] = Variable<bool>(deleted);
    return map;
  }

  AnimeFollowSyncStatesCompanion toCompanion(bool nullToAbsent) {
    return AnimeFollowSyncStatesCompanion(
      accountKey: Value(accountKey),
      sourceId: Value(sourceId),
      remoteId: Value(remoteId),
      changedAt: Value(changedAt),
      deleted: Value(deleted),
    );
  }

  factory AnimeFollowSyncStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AnimeFollowSyncStateRow(
      accountKey: serializer.fromJson<String>(json['accountKey']),
      sourceId: serializer.fromJson<String>(json['sourceId']),
      remoteId: serializer.fromJson<String>(json['remoteId']),
      changedAt: serializer.fromJson<DateTime>(json['changedAt']),
      deleted: serializer.fromJson<bool>(json['deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountKey': serializer.toJson<String>(accountKey),
      'sourceId': serializer.toJson<String>(sourceId),
      'remoteId': serializer.toJson<String>(remoteId),
      'changedAt': serializer.toJson<DateTime>(changedAt),
      'deleted': serializer.toJson<bool>(deleted),
    };
  }

  AnimeFollowSyncStateRow copyWith({
    String? accountKey,
    String? sourceId,
    String? remoteId,
    DateTime? changedAt,
    bool? deleted,
  }) => AnimeFollowSyncStateRow(
    accountKey: accountKey ?? this.accountKey,
    sourceId: sourceId ?? this.sourceId,
    remoteId: remoteId ?? this.remoteId,
    changedAt: changedAt ?? this.changedAt,
    deleted: deleted ?? this.deleted,
  );
  AnimeFollowSyncStateRow copyWithCompanion(
    AnimeFollowSyncStatesCompanion data,
  ) {
    return AnimeFollowSyncStateRow(
      accountKey: data.accountKey.present
          ? data.accountKey.value
          : this.accountKey,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      changedAt: data.changedAt.present ? data.changedAt.value : this.changedAt,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AnimeFollowSyncStateRow(')
          ..write('accountKey: $accountKey, ')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('changedAt: $changedAt, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(accountKey, sourceId, remoteId, changedAt, deleted);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AnimeFollowSyncStateRow &&
          other.accountKey == this.accountKey &&
          other.sourceId == this.sourceId &&
          other.remoteId == this.remoteId &&
          other.changedAt == this.changedAt &&
          other.deleted == this.deleted);
}

class AnimeFollowSyncStatesCompanion
    extends UpdateCompanion<AnimeFollowSyncStateRow> {
  final Value<String> accountKey;
  final Value<String> sourceId;
  final Value<String> remoteId;
  final Value<DateTime> changedAt;
  final Value<bool> deleted;
  final Value<int> rowid;
  const AnimeFollowSyncStatesCompanion({
    this.accountKey = const Value.absent(),
    this.sourceId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.changedAt = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AnimeFollowSyncStatesCompanion.insert({
    required String accountKey,
    required String sourceId,
    required String remoteId,
    required DateTime changedAt,
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountKey = Value(accountKey),
       sourceId = Value(sourceId),
       remoteId = Value(remoteId),
       changedAt = Value(changedAt);
  static Insertable<AnimeFollowSyncStateRow> custom({
    Expression<String>? accountKey,
    Expression<String>? sourceId,
    Expression<String>? remoteId,
    Expression<DateTime>? changedAt,
    Expression<bool>? deleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountKey != null) 'account_key': accountKey,
      if (sourceId != null) 'source_id': sourceId,
      if (remoteId != null) 'remote_id': remoteId,
      if (changedAt != null) 'changed_at': changedAt,
      if (deleted != null) 'deleted': deleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AnimeFollowSyncStatesCompanion copyWith({
    Value<String>? accountKey,
    Value<String>? sourceId,
    Value<String>? remoteId,
    Value<DateTime>? changedAt,
    Value<bool>? deleted,
    Value<int>? rowid,
  }) {
    return AnimeFollowSyncStatesCompanion(
      accountKey: accountKey ?? this.accountKey,
      sourceId: sourceId ?? this.sourceId,
      remoteId: remoteId ?? this.remoteId,
      changedAt: changedAt ?? this.changedAt,
      deleted: deleted ?? this.deleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountKey.present) {
      map['account_key'] = Variable<String>(accountKey.value);
    }
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (changedAt.present) {
      map['changed_at'] = Variable<DateTime>(changedAt.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AnimeFollowSyncStatesCompanion(')
          ..write('accountKey: $accountKey, ')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('changedAt: $changedAt, ')
          ..write('deleted: $deleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MangaChapterStatesTable extends MangaChapterStates
    with TableInfo<$MangaChapterStatesTable, MangaChapterStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MangaChapterStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterSourceIdMeta = const VerificationMeta(
    'chapterSourceId',
  );
  @override
  late final GeneratedColumn<String> chapterSourceId = GeneratedColumn<String>(
    'chapter_source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterRemoteIdMeta = const VerificationMeta(
    'chapterRemoteId',
  );
  @override
  late final GeneratedColumn<String> chapterRemoteId = GeneratedColumn<String>(
    'chapter_remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isReadMeta = const VerificationMeta('isRead');
  @override
  late final GeneratedColumn<bool> isRead = GeneratedColumn<bool>(
    'is_read',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_read" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _bookmarkedMeta = const VerificationMeta(
    'bookmarked',
  );
  @override
  late final GeneratedColumn<bool> bookmarked = GeneratedColumn<bool>(
    'bookmarked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("bookmarked" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _totalPagesMeta = const VerificationMeta(
    'totalPages',
  );
  @override
  late final GeneratedColumn<int> totalPages = GeneratedColumn<int>(
    'total_pages',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _historyResetAtMeta = const VerificationMeta(
    'historyResetAt',
  );
  @override
  late final GeneratedColumn<DateTime> historyResetAt =
      GeneratedColumn<DateTime>(
        'history_reset_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sourceId,
    remoteId,
    chapterSourceId,
    chapterRemoteId,
    isRead,
    bookmarked,
    totalPages,
    historyResetAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'manga_chapter_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<MangaChapterStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteIdMeta);
    }
    if (data.containsKey('chapter_source_id')) {
      context.handle(
        _chapterSourceIdMeta,
        chapterSourceId.isAcceptableOrUnknown(
          data['chapter_source_id']!,
          _chapterSourceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_chapterSourceIdMeta);
    }
    if (data.containsKey('chapter_remote_id')) {
      context.handle(
        _chapterRemoteIdMeta,
        chapterRemoteId.isAcceptableOrUnknown(
          data['chapter_remote_id']!,
          _chapterRemoteIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_chapterRemoteIdMeta);
    }
    if (data.containsKey('is_read')) {
      context.handle(
        _isReadMeta,
        isRead.isAcceptableOrUnknown(data['is_read']!, _isReadMeta),
      );
    }
    if (data.containsKey('bookmarked')) {
      context.handle(
        _bookmarkedMeta,
        bookmarked.isAcceptableOrUnknown(data['bookmarked']!, _bookmarkedMeta),
      );
    }
    if (data.containsKey('total_pages')) {
      context.handle(
        _totalPagesMeta,
        totalPages.isAcceptableOrUnknown(data['total_pages']!, _totalPagesMeta),
      );
    }
    if (data.containsKey('history_reset_at')) {
      context.handle(
        _historyResetAtMeta,
        historyResetAt.isAcceptableOrUnknown(
          data['history_reset_at']!,
          _historyResetAtMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    sourceId,
    remoteId,
    chapterSourceId,
    chapterRemoteId,
  };
  @override
  MangaChapterStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MangaChapterStateRow(
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      )!,
      chapterSourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_source_id'],
      )!,
      chapterRemoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_remote_id'],
      )!,
      isRead: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_read'],
      )!,
      bookmarked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}bookmarked'],
      )!,
      totalPages: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_pages'],
      ),
      historyResetAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}history_reset_at'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MangaChapterStatesTable createAlias(String alias) {
    return $MangaChapterStatesTable(attachedDatabase, alias);
  }
}

class MangaChapterStateRow extends DataClass
    implements Insertable<MangaChapterStateRow> {
  final String sourceId;
  final String remoteId;
  final String chapterSourceId;
  final String chapterRemoteId;
  final bool isRead;
  final bool bookmarked;
  final int? totalPages;

  /// Explicit unread reset; older synchronized positions must not revive.
  final DateTime? historyResetAt;
  final DateTime updatedAt;
  const MangaChapterStateRow({
    required this.sourceId,
    required this.remoteId,
    required this.chapterSourceId,
    required this.chapterRemoteId,
    required this.isRead,
    required this.bookmarked,
    this.totalPages,
    this.historyResetAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['remote_id'] = Variable<String>(remoteId);
    map['chapter_source_id'] = Variable<String>(chapterSourceId);
    map['chapter_remote_id'] = Variable<String>(chapterRemoteId);
    map['is_read'] = Variable<bool>(isRead);
    map['bookmarked'] = Variable<bool>(bookmarked);
    if (!nullToAbsent || totalPages != null) {
      map['total_pages'] = Variable<int>(totalPages);
    }
    if (!nullToAbsent || historyResetAt != null) {
      map['history_reset_at'] = Variable<DateTime>(historyResetAt);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MangaChapterStatesCompanion toCompanion(bool nullToAbsent) {
    return MangaChapterStatesCompanion(
      sourceId: Value(sourceId),
      remoteId: Value(remoteId),
      chapterSourceId: Value(chapterSourceId),
      chapterRemoteId: Value(chapterRemoteId),
      isRead: Value(isRead),
      bookmarked: Value(bookmarked),
      totalPages: totalPages == null && nullToAbsent
          ? const Value.absent()
          : Value(totalPages),
      historyResetAt: historyResetAt == null && nullToAbsent
          ? const Value.absent()
          : Value(historyResetAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory MangaChapterStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MangaChapterStateRow(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      remoteId: serializer.fromJson<String>(json['remoteId']),
      chapterSourceId: serializer.fromJson<String>(json['chapterSourceId']),
      chapterRemoteId: serializer.fromJson<String>(json['chapterRemoteId']),
      isRead: serializer.fromJson<bool>(json['isRead']),
      bookmarked: serializer.fromJson<bool>(json['bookmarked']),
      totalPages: serializer.fromJson<int?>(json['totalPages']),
      historyResetAt: serializer.fromJson<DateTime?>(json['historyResetAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'remoteId': serializer.toJson<String>(remoteId),
      'chapterSourceId': serializer.toJson<String>(chapterSourceId),
      'chapterRemoteId': serializer.toJson<String>(chapterRemoteId),
      'isRead': serializer.toJson<bool>(isRead),
      'bookmarked': serializer.toJson<bool>(bookmarked),
      'totalPages': serializer.toJson<int?>(totalPages),
      'historyResetAt': serializer.toJson<DateTime?>(historyResetAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  MangaChapterStateRow copyWith({
    String? sourceId,
    String? remoteId,
    String? chapterSourceId,
    String? chapterRemoteId,
    bool? isRead,
    bool? bookmarked,
    Value<int?> totalPages = const Value.absent(),
    Value<DateTime?> historyResetAt = const Value.absent(),
    DateTime? updatedAt,
  }) => MangaChapterStateRow(
    sourceId: sourceId ?? this.sourceId,
    remoteId: remoteId ?? this.remoteId,
    chapterSourceId: chapterSourceId ?? this.chapterSourceId,
    chapterRemoteId: chapterRemoteId ?? this.chapterRemoteId,
    isRead: isRead ?? this.isRead,
    bookmarked: bookmarked ?? this.bookmarked,
    totalPages: totalPages.present ? totalPages.value : this.totalPages,
    historyResetAt: historyResetAt.present
        ? historyResetAt.value
        : this.historyResetAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MangaChapterStateRow copyWithCompanion(MangaChapterStatesCompanion data) {
    return MangaChapterStateRow(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      chapterSourceId: data.chapterSourceId.present
          ? data.chapterSourceId.value
          : this.chapterSourceId,
      chapterRemoteId: data.chapterRemoteId.present
          ? data.chapterRemoteId.value
          : this.chapterRemoteId,
      isRead: data.isRead.present ? data.isRead.value : this.isRead,
      bookmarked: data.bookmarked.present
          ? data.bookmarked.value
          : this.bookmarked,
      totalPages: data.totalPages.present
          ? data.totalPages.value
          : this.totalPages,
      historyResetAt: data.historyResetAt.present
          ? data.historyResetAt.value
          : this.historyResetAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MangaChapterStateRow(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('chapterSourceId: $chapterSourceId, ')
          ..write('chapterRemoteId: $chapterRemoteId, ')
          ..write('isRead: $isRead, ')
          ..write('bookmarked: $bookmarked, ')
          ..write('totalPages: $totalPages, ')
          ..write('historyResetAt: $historyResetAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sourceId,
    remoteId,
    chapterSourceId,
    chapterRemoteId,
    isRead,
    bookmarked,
    totalPages,
    historyResetAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MangaChapterStateRow &&
          other.sourceId == this.sourceId &&
          other.remoteId == this.remoteId &&
          other.chapterSourceId == this.chapterSourceId &&
          other.chapterRemoteId == this.chapterRemoteId &&
          other.isRead == this.isRead &&
          other.bookmarked == this.bookmarked &&
          other.totalPages == this.totalPages &&
          other.historyResetAt == this.historyResetAt &&
          other.updatedAt == this.updatedAt);
}

class MangaChapterStatesCompanion
    extends UpdateCompanion<MangaChapterStateRow> {
  final Value<String> sourceId;
  final Value<String> remoteId;
  final Value<String> chapterSourceId;
  final Value<String> chapterRemoteId;
  final Value<bool> isRead;
  final Value<bool> bookmarked;
  final Value<int?> totalPages;
  final Value<DateTime?> historyResetAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const MangaChapterStatesCompanion({
    this.sourceId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.chapterSourceId = const Value.absent(),
    this.chapterRemoteId = const Value.absent(),
    this.isRead = const Value.absent(),
    this.bookmarked = const Value.absent(),
    this.totalPages = const Value.absent(),
    this.historyResetAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MangaChapterStatesCompanion.insert({
    required String sourceId,
    required String remoteId,
    required String chapterSourceId,
    required String chapterRemoteId,
    this.isRead = const Value.absent(),
    this.bookmarked = const Value.absent(),
    this.totalPages = const Value.absent(),
    this.historyResetAt = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       remoteId = Value(remoteId),
       chapterSourceId = Value(chapterSourceId),
       chapterRemoteId = Value(chapterRemoteId),
       updatedAt = Value(updatedAt);
  static Insertable<MangaChapterStateRow> custom({
    Expression<String>? sourceId,
    Expression<String>? remoteId,
    Expression<String>? chapterSourceId,
    Expression<String>? chapterRemoteId,
    Expression<bool>? isRead,
    Expression<bool>? bookmarked,
    Expression<int>? totalPages,
    Expression<DateTime>? historyResetAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (remoteId != null) 'remote_id': remoteId,
      if (chapterSourceId != null) 'chapter_source_id': chapterSourceId,
      if (chapterRemoteId != null) 'chapter_remote_id': chapterRemoteId,
      if (isRead != null) 'is_read': isRead,
      if (bookmarked != null) 'bookmarked': bookmarked,
      if (totalPages != null) 'total_pages': totalPages,
      if (historyResetAt != null) 'history_reset_at': historyResetAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MangaChapterStatesCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? remoteId,
    Value<String>? chapterSourceId,
    Value<String>? chapterRemoteId,
    Value<bool>? isRead,
    Value<bool>? bookmarked,
    Value<int?>? totalPages,
    Value<DateTime?>? historyResetAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return MangaChapterStatesCompanion(
      sourceId: sourceId ?? this.sourceId,
      remoteId: remoteId ?? this.remoteId,
      chapterSourceId: chapterSourceId ?? this.chapterSourceId,
      chapterRemoteId: chapterRemoteId ?? this.chapterRemoteId,
      isRead: isRead ?? this.isRead,
      bookmarked: bookmarked ?? this.bookmarked,
      totalPages: totalPages ?? this.totalPages,
      historyResetAt: historyResetAt ?? this.historyResetAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (chapterSourceId.present) {
      map['chapter_source_id'] = Variable<String>(chapterSourceId.value);
    }
    if (chapterRemoteId.present) {
      map['chapter_remote_id'] = Variable<String>(chapterRemoteId.value);
    }
    if (isRead.present) {
      map['is_read'] = Variable<bool>(isRead.value);
    }
    if (bookmarked.present) {
      map['bookmarked'] = Variable<bool>(bookmarked.value);
    }
    if (totalPages.present) {
      map['total_pages'] = Variable<int>(totalPages.value);
    }
    if (historyResetAt.present) {
      map['history_reset_at'] = Variable<DateTime>(historyResetAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MangaChapterStatesCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('remoteId: $remoteId, ')
          ..write('chapterSourceId: $chapterSourceId, ')
          ..write('chapterRemoteId: $chapterRemoteId, ')
          ..write('isRead: $isRead, ')
          ..write('bookmarked: $bookmarked, ')
          ..write('totalPages: $totalPages, ')
          ..write('historyResetAt: $historyResetAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SourcesTable sources = $SourcesTable(this);
  late final $MediaItemsTable mediaItems = $MediaItemsTable(this);
  late final $ChaptersTable chapters = $ChaptersTable(this);
  late final $LibraryEntriesTable libraryEntries = $LibraryEntriesTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $LibraryCategoryLinksTable libraryCategoryLinks =
      $LibraryCategoryLinksTable(this);
  late final $HistoriesTable histories = $HistoriesTable(this);
  late final $DownloadsTable downloads = $DownloadsTable(this);
  late final $TrackBindsTable trackBinds = $TrackBindsTable(this);
  late final $BackupImportJournalsTable backupImportJournals =
      $BackupImportJournalsTable(this);
  late final $AnimeSourceLinksTable animeSourceLinks = $AnimeSourceLinksTable(
    this,
  );
  late final $MangaFeedsTable mangaFeeds = $MangaFeedsTable(this);
  late final $MangaUpdatesTable mangaUpdates = $MangaUpdatesTable(this);
  late final $MangaUpdateChaptersTable mangaUpdateChapters =
      $MangaUpdateChaptersTable(this);
  late final $MangaAutoDownloadIntentsTable mangaAutoDownloadIntents =
      $MangaAutoDownloadIntentsTable(this);
  late final $MigrationPlansTable migrationPlans = $MigrationPlansTable(this);
  late final $MergedMangaReferencesTable mergedMangaReferences =
      $MergedMangaReferencesTable(this);
  late final $AnimeFollowSyncStatesTable animeFollowSyncStates =
      $AnimeFollowSyncStatesTable(this);
  late final $MangaChapterStatesTable mangaChapterStates =
      $MangaChapterStatesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    sources,
    mediaItems,
    chapters,
    libraryEntries,
    categories,
    libraryCategoryLinks,
    histories,
    downloads,
    trackBinds,
    backupImportJournals,
    animeSourceLinks,
    mangaFeeds,
    mangaUpdates,
    mangaUpdateChapters,
    mangaAutoDownloadIntents,
    migrationPlans,
    mergedMangaReferences,
    animeFollowSyncStates,
    mangaChapterStates,
  ];
}

typedef $$SourcesTableCreateCompanionBuilder = SourcesCompanion Function({
  required String id,
  required String name,
  required MediaType type,
  Value<String> lang,
  required SourceKind kind,
  Value<String?> version,
  Value<bool> enabled,
  Value<String?> ruleText,
  Value<String?> repoUrl,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});
typedef $$SourcesTableUpdateCompanionBuilder = SourcesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<MediaType> type,
  Value<String> lang,
  Value<SourceKind> kind,
  Value<String?> version,
  Value<bool> enabled,
  Value<String?> ruleText,
  Value<String?> repoUrl,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});

class $$SourcesTableFilterComposer
    extends Composer<_$AppDatabase, $SourcesTable> {
  $$SourcesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<MediaType, MediaType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get lang => $composableBuilder(
    column: $table.lang,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SourceKind, SourceKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ruleText => $composableBuilder(
    column: $table.ruleText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get repoUrl => $composableBuilder(
    column: $table.repoUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SourcesTableOrderingComposer
    extends Composer<_$AppDatabase, $SourcesTable> {
  $$SourcesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lang => $composableBuilder(
    column: $table.lang,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ruleText => $composableBuilder(
    column: $table.ruleText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get repoUrl => $composableBuilder(
    column: $table.repoUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SourcesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SourcesTable> {
  $$SourcesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MediaType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get lang =>
      $composableBuilder(column: $table.lang, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SourceKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<String> get ruleText =>
      $composableBuilder(column: $table.ruleText, builder: (column) => column);

  GeneratedColumn<String> get repoUrl =>
      $composableBuilder(column: $table.repoUrl, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SourcesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SourcesTable,
          SourceRow,
          $$SourcesTableFilterComposer,
          $$SourcesTableOrderingComposer,
          $$SourcesTableAnnotationComposer,
          $$SourcesTableCreateCompanionBuilder,
          $$SourcesTableUpdateCompanionBuilder,
          (SourceRow, BaseReferences<_$AppDatabase, $SourcesTable, SourceRow>),
          SourceRow,
          PrefetchHooks Function()
        > {
  $$SourcesTableTableManager(_$AppDatabase db, $SourcesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SourcesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SourcesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SourcesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<MediaType> type = const Value.absent(),
                Value<String> lang = const Value.absent(),
                Value<SourceKind> kind = const Value.absent(),
                Value<String?> version = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<String?> ruleText = const Value.absent(),
                Value<String?> repoUrl = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SourcesCompanion(
                id: id,
                name: name,
                type: type,
                lang: lang,
                kind: kind,
                version: version,
                enabled: enabled,
                ruleText: ruleText,
                repoUrl: repoUrl,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required MediaType type,
                Value<String> lang = const Value.absent(),
                required SourceKind kind,
                Value<String?> version = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<String?> ruleText = const Value.absent(),
                Value<String?> repoUrl = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SourcesCompanion.insert(
                id: id,
                name: name,
                type: type,
                lang: lang,
                kind: kind,
                version: version,
                enabled: enabled,
                ruleText: ruleText,
                repoUrl: repoUrl,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SourcesTable, SourceRow>(table),
                  BaseReferences<_$AppDatabase, $SourcesTable, SourceRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SourcesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SourcesTable,
      SourceRow,
      $$SourcesTableFilterComposer,
      $$SourcesTableOrderingComposer,
      $$SourcesTableAnnotationComposer,
      $$SourcesTableCreateCompanionBuilder,
      $$SourcesTableUpdateCompanionBuilder,
      (SourceRow, BaseReferences<_$AppDatabase, $SourcesTable, SourceRow>),
      SourceRow,
      PrefetchHooks Function()
    >;
typedef $$MediaItemsTableCreateCompanionBuilder = MediaItemsCompanion Function({
  required String sourceId,
  required String remoteId,
  required MediaType type,
  required String title,
  Value<String?> url,
  Value<String?> coverUrl,
  Value<String?> author,
  Value<String?> description,
  Value<String?> tagsJson,
  Value<double?> rating,
  Value<String?> status,
  Value<String?> detailJson,
  Value<String?> sourceMetadataJson,
  Value<DateTime?> cachedAt,
  Value<int> rowid,
});
typedef $$MediaItemsTableUpdateCompanionBuilder = MediaItemsCompanion Function({
  Value<String> sourceId,
  Value<String> remoteId,
  Value<MediaType> type,
  Value<String> title,
  Value<String?> url,
  Value<String?> coverUrl,
  Value<String?> author,
  Value<String?> description,
  Value<String?> tagsJson,
  Value<double?> rating,
  Value<String?> status,
  Value<String?> detailJson,
  Value<String?> sourceMetadataJson,
  Value<DateTime?> cachedAt,
  Value<int> rowid,
});

class $$MediaItemsTableFilterComposer
    extends Composer<_$AppDatabase, $MediaItemsTable> {
  $$MediaItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<MediaType, MediaType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverUrl => $composableBuilder(
    column: $table.coverUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detailJson => $composableBuilder(
    column: $table.detailJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceMetadataJson => $composableBuilder(
    column: $table.sourceMetadataJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MediaItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $MediaItemsTable> {
  $$MediaItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverUrl => $composableBuilder(
    column: $table.coverUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detailJson => $composableBuilder(
    column: $table.detailJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceMetadataJson => $composableBuilder(
    column: $table.sourceMetadataJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MediaItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MediaItemsTable> {
  $$MediaItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MediaType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get coverUrl =>
      $composableBuilder(column: $table.coverUrl, builder: (column) => column);

  GeneratedColumn<String> get author =>
      $composableBuilder(column: $table.author, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tagsJson =>
      $composableBuilder(column: $table.tagsJson, builder: (column) => column);

  GeneratedColumn<double> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get detailJson => $composableBuilder(
    column: $table.detailJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceMetadataJson => $composableBuilder(
    column: $table.sourceMetadataJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$MediaItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MediaItemsTable,
          MediaItemRow,
          $$MediaItemsTableFilterComposer,
          $$MediaItemsTableOrderingComposer,
          $$MediaItemsTableAnnotationComposer,
          $$MediaItemsTableCreateCompanionBuilder,
          $$MediaItemsTableUpdateCompanionBuilder,
          (
            MediaItemRow,
            BaseReferences<_$AppDatabase, $MediaItemsTable, MediaItemRow>,
          ),
          MediaItemRow,
          PrefetchHooks Function()
        > {
  $$MediaItemsTableTableManager(_$AppDatabase db, $MediaItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MediaItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MediaItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MediaItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> remoteId = const Value.absent(),
                Value<MediaType> type = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> url = const Value.absent(),
                Value<String?> coverUrl = const Value.absent(),
                Value<String?> author = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> tagsJson = const Value.absent(),
                Value<double?> rating = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<String?> detailJson = const Value.absent(),
                Value<String?> sourceMetadataJson = const Value.absent(),
                Value<DateTime?> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaItemsCompanion(
                sourceId: sourceId,
                remoteId: remoteId,
                type: type,
                title: title,
                url: url,
                coverUrl: coverUrl,
                author: author,
                description: description,
                tagsJson: tagsJson,
                rating: rating,
                status: status,
                detailJson: detailJson,
                sourceMetadataJson: sourceMetadataJson,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String remoteId,
                required MediaType type,
                required String title,
                Value<String?> url = const Value.absent(),
                Value<String?> coverUrl = const Value.absent(),
                Value<String?> author = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> tagsJson = const Value.absent(),
                Value<double?> rating = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<String?> detailJson = const Value.absent(),
                Value<String?> sourceMetadataJson = const Value.absent(),
                Value<DateTime?> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaItemsCompanion.insert(
                sourceId: sourceId,
                remoteId: remoteId,
                type: type,
                title: title,
                url: url,
                coverUrl: coverUrl,
                author: author,
                description: description,
                tagsJson: tagsJson,
                rating: rating,
                status: status,
                detailJson: detailJson,
                sourceMetadataJson: sourceMetadataJson,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MediaItemsTable, MediaItemRow>(table),
                  BaseReferences<_$AppDatabase, $MediaItemsTable, MediaItemRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MediaItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MediaItemsTable,
      MediaItemRow,
      $$MediaItemsTableFilterComposer,
      $$MediaItemsTableOrderingComposer,
      $$MediaItemsTableAnnotationComposer,
      $$MediaItemsTableCreateCompanionBuilder,
      $$MediaItemsTableUpdateCompanionBuilder,
      (
        MediaItemRow,
        BaseReferences<_$AppDatabase, $MediaItemsTable, MediaItemRow>,
      ),
      MediaItemRow,
      PrefetchHooks Function()
    >;
typedef $$ChaptersTableCreateCompanionBuilder = ChaptersCompanion Function({
  required String sourceId,
  required String remoteId,
  required String itemSourceId,
  required String itemRemoteId,
  required String title,
  Value<String?> url,
  Value<double?> number,
  Value<int> sortIndex,
  Value<String?> volumeTitle,
  Value<DateTime?> releaseDate,
  Value<bool> locked,
  Value<String?> contentJson,
  Value<String?> sourceMetadataJson,
  Value<int> rowid,
});
typedef $$ChaptersTableUpdateCompanionBuilder = ChaptersCompanion Function({
  Value<String> sourceId,
  Value<String> remoteId,
  Value<String> itemSourceId,
  Value<String> itemRemoteId,
  Value<String> title,
  Value<String?> url,
  Value<double?> number,
  Value<int> sortIndex,
  Value<String?> volumeTitle,
  Value<DateTime?> releaseDate,
  Value<bool> locked,
  Value<String?> contentJson,
  Value<String?> sourceMetadataJson,
  Value<int> rowid,
});

class $$ChaptersTableFilterComposer
    extends Composer<_$AppDatabase, $ChaptersTable> {
  $$ChaptersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemSourceId => $composableBuilder(
    column: $table.itemSourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemRemoteId => $composableBuilder(
    column: $table.itemRemoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortIndex => $composableBuilder(
    column: $table.sortIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get volumeTitle => $composableBuilder(
    column: $table.volumeTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get releaseDate => $composableBuilder(
    column: $table.releaseDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get locked => $composableBuilder(
    column: $table.locked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentJson => $composableBuilder(
    column: $table.contentJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceMetadataJson => $composableBuilder(
    column: $table.sourceMetadataJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ChaptersTableOrderingComposer
    extends Composer<_$AppDatabase, $ChaptersTable> {
  $$ChaptersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemSourceId => $composableBuilder(
    column: $table.itemSourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemRemoteId => $composableBuilder(
    column: $table.itemRemoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortIndex => $composableBuilder(
    column: $table.sortIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get volumeTitle => $composableBuilder(
    column: $table.volumeTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get releaseDate => $composableBuilder(
    column: $table.releaseDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get locked => $composableBuilder(
    column: $table.locked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentJson => $composableBuilder(
    column: $table.contentJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceMetadataJson => $composableBuilder(
    column: $table.sourceMetadataJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ChaptersTableAnnotationComposer
    extends Composer<_$AppDatabase, $ChaptersTable> {
  $$ChaptersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get itemSourceId => $composableBuilder(
    column: $table.itemSourceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get itemRemoteId => $composableBuilder(
    column: $table.itemRemoteId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<double> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<int> get sortIndex =>
      $composableBuilder(column: $table.sortIndex, builder: (column) => column);

  GeneratedColumn<String> get volumeTitle => $composableBuilder(
    column: $table.volumeTitle,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get releaseDate => $composableBuilder(
    column: $table.releaseDate,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get locked =>
      $composableBuilder(column: $table.locked, builder: (column) => column);

  GeneratedColumn<String> get contentJson => $composableBuilder(
    column: $table.contentJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceMetadataJson => $composableBuilder(
    column: $table.sourceMetadataJson,
    builder: (column) => column,
  );
}

class $$ChaptersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ChaptersTable,
          ChapterRow,
          $$ChaptersTableFilterComposer,
          $$ChaptersTableOrderingComposer,
          $$ChaptersTableAnnotationComposer,
          $$ChaptersTableCreateCompanionBuilder,
          $$ChaptersTableUpdateCompanionBuilder,
          (
            ChapterRow,
            BaseReferences<_$AppDatabase, $ChaptersTable, ChapterRow>,
          ),
          ChapterRow,
          PrefetchHooks Function()
        > {
  $$ChaptersTableTableManager(_$AppDatabase db, $ChaptersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChaptersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChaptersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChaptersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> remoteId = const Value.absent(),
                Value<String> itemSourceId = const Value.absent(),
                Value<String> itemRemoteId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> url = const Value.absent(),
                Value<double?> number = const Value.absent(),
                Value<int> sortIndex = const Value.absent(),
                Value<String?> volumeTitle = const Value.absent(),
                Value<DateTime?> releaseDate = const Value.absent(),
                Value<bool> locked = const Value.absent(),
                Value<String?> contentJson = const Value.absent(),
                Value<String?> sourceMetadataJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChaptersCompanion(
                sourceId: sourceId,
                remoteId: remoteId,
                itemSourceId: itemSourceId,
                itemRemoteId: itemRemoteId,
                title: title,
                url: url,
                number: number,
                sortIndex: sortIndex,
                volumeTitle: volumeTitle,
                releaseDate: releaseDate,
                locked: locked,
                contentJson: contentJson,
                sourceMetadataJson: sourceMetadataJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String remoteId,
                required String itemSourceId,
                required String itemRemoteId,
                required String title,
                Value<String?> url = const Value.absent(),
                Value<double?> number = const Value.absent(),
                Value<int> sortIndex = const Value.absent(),
                Value<String?> volumeTitle = const Value.absent(),
                Value<DateTime?> releaseDate = const Value.absent(),
                Value<bool> locked = const Value.absent(),
                Value<String?> contentJson = const Value.absent(),
                Value<String?> sourceMetadataJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChaptersCompanion.insert(
                sourceId: sourceId,
                remoteId: remoteId,
                itemSourceId: itemSourceId,
                itemRemoteId: itemRemoteId,
                title: title,
                url: url,
                number: number,
                sortIndex: sortIndex,
                volumeTitle: volumeTitle,
                releaseDate: releaseDate,
                locked: locked,
                contentJson: contentJson,
                sourceMetadataJson: sourceMetadataJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ChaptersTable, ChapterRow>(table),
                  BaseReferences<_$AppDatabase, $ChaptersTable, ChapterRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ChaptersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ChaptersTable,
      ChapterRow,
      $$ChaptersTableFilterComposer,
      $$ChaptersTableOrderingComposer,
      $$ChaptersTableAnnotationComposer,
      $$ChaptersTableCreateCompanionBuilder,
      $$ChaptersTableUpdateCompanionBuilder,
      (ChapterRow, BaseReferences<_$AppDatabase, $ChaptersTable, ChapterRow>),
      ChapterRow,
      PrefetchHooks Function()
    >;
typedef $$LibraryEntriesTableCreateCompanionBuilder =
    LibraryEntriesCompanion Function({
      required String sourceId,
      required String remoteId,
      required MediaType type,
      Value<double> progress,
      Value<int?> score,
      Value<String> status,
      Value<bool> pinned,
      Value<int> unreadCount,
      required DateTime addedAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$LibraryEntriesTableUpdateCompanionBuilder =
    LibraryEntriesCompanion Function({
      Value<String> sourceId,
      Value<String> remoteId,
      Value<MediaType> type,
      Value<double> progress,
      Value<int?> score,
      Value<String> status,
      Value<bool> pinned,
      Value<int> unreadCount,
      Value<DateTime> addedAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$LibraryEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $LibraryEntriesTable> {
  $$LibraryEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<MediaType, MediaType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<double> get progress => $composableBuilder(
    column: $table.progress,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get pinned => $composableBuilder(
    column: $table.pinned,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unreadCount => $composableBuilder(
    column: $table.unreadCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LibraryEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $LibraryEntriesTable> {
  $$LibraryEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get progress => $composableBuilder(
    column: $table.progress,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get pinned => $composableBuilder(
    column: $table.pinned,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unreadCount => $composableBuilder(
    column: $table.unreadCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LibraryEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LibraryEntriesTable> {
  $$LibraryEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MediaType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<double> get progress =>
      $composableBuilder(column: $table.progress, builder: (column) => column);

  GeneratedColumn<int> get score =>
      $composableBuilder(column: $table.score, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<bool> get pinned =>
      $composableBuilder(column: $table.pinned, builder: (column) => column);

  GeneratedColumn<int> get unreadCount => $composableBuilder(
    column: $table.unreadCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LibraryEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LibraryEntriesTable,
          LibraryEntryRow,
          $$LibraryEntriesTableFilterComposer,
          $$LibraryEntriesTableOrderingComposer,
          $$LibraryEntriesTableAnnotationComposer,
          $$LibraryEntriesTableCreateCompanionBuilder,
          $$LibraryEntriesTableUpdateCompanionBuilder,
          (
            LibraryEntryRow,
            BaseReferences<
              _$AppDatabase,
              $LibraryEntriesTable,
              LibraryEntryRow
            >,
          ),
          LibraryEntryRow,
          PrefetchHooks Function()
        > {
  $$LibraryEntriesTableTableManager(
    _$AppDatabase db,
    $LibraryEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LibraryEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LibraryEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LibraryEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> remoteId = const Value.absent(),
                Value<MediaType> type = const Value.absent(),
                Value<double> progress = const Value.absent(),
                Value<int?> score = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> pinned = const Value.absent(),
                Value<int> unreadCount = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LibraryEntriesCompanion(
                sourceId: sourceId,
                remoteId: remoteId,
                type: type,
                progress: progress,
                score: score,
                status: status,
                pinned: pinned,
                unreadCount: unreadCount,
                addedAt: addedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String remoteId,
                required MediaType type,
                Value<double> progress = const Value.absent(),
                Value<int?> score = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> pinned = const Value.absent(),
                Value<int> unreadCount = const Value.absent(),
                required DateTime addedAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LibraryEntriesCompanion.insert(
                sourceId: sourceId,
                remoteId: remoteId,
                type: type,
                progress: progress,
                score: score,
                status: status,
                pinned: pinned,
                unreadCount: unreadCount,
                addedAt: addedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LibraryEntriesTable, LibraryEntryRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LibraryEntriesTable,
                    LibraryEntryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LibraryEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LibraryEntriesTable,
      LibraryEntryRow,
      $$LibraryEntriesTableFilterComposer,
      $$LibraryEntriesTableOrderingComposer,
      $$LibraryEntriesTableAnnotationComposer,
      $$LibraryEntriesTableCreateCompanionBuilder,
      $$LibraryEntriesTableUpdateCompanionBuilder,
      (
        LibraryEntryRow,
        BaseReferences<_$AppDatabase, $LibraryEntriesTable, LibraryEntryRow>,
      ),
      LibraryEntryRow,
      PrefetchHooks Function()
    >;
typedef $$CategoriesTableCreateCompanionBuilder = CategoriesCompanion Function({
  Value<int> id,
  required String name,
  Value<String> module,
  Value<int> sortIndex,
  Value<bool> hidden,
  Value<String?> rulesJson,
});
typedef $$CategoriesTableUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> module,
  Value<int> sortIndex,
  Value<bool> hidden,
  Value<String?> rulesJson,
});

class $$CategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get module => $composableBuilder(
    column: $table.module,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortIndex => $composableBuilder(
    column: $table.sortIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rulesJson => $composableBuilder(
    column: $table.rulesJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get module => $composableBuilder(
    column: $table.module,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortIndex => $composableBuilder(
    column: $table.sortIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rulesJson => $composableBuilder(
    column: $table.rulesJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get module =>
      $composableBuilder(column: $table.module, builder: (column) => column);

  GeneratedColumn<int> get sortIndex =>
      $composableBuilder(column: $table.sortIndex, builder: (column) => column);

  GeneratedColumn<bool> get hidden =>
      $composableBuilder(column: $table.hidden, builder: (column) => column);

  GeneratedColumn<String> get rulesJson =>
      $composableBuilder(column: $table.rulesJson, builder: (column) => column);
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoriesTable,
          CategoryRow,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (
            CategoryRow,
            BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow>,
          ),
          CategoryRow,
          PrefetchHooks Function()
        > {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> module = const Value.absent(),
                Value<int> sortIndex = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                Value<String?> rulesJson = const Value.absent(),
              }) => CategoriesCompanion(
                id: id,
                name: name,
                module: module,
                sortIndex: sortIndex,
                hidden: hidden,
                rulesJson: rulesJson,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> module = const Value.absent(),
                Value<int> sortIndex = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                Value<String?> rulesJson = const Value.absent(),
              }) => CategoriesCompanion.insert(
                id: id,
                name: name,
                module: module,
                sortIndex: sortIndex,
                hidden: hidden,
                rulesJson: rulesJson,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoriesTable, CategoryRow>(table),
                  BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoriesTable,
      CategoryRow,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (
        CategoryRow,
        BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow>,
      ),
      CategoryRow,
      PrefetchHooks Function()
    >;
typedef $$LibraryCategoryLinksTableCreateCompanionBuilder =
    LibraryCategoryLinksCompanion Function({
      required String sourceId,
      required String remoteId,
      required int categoryId,
      Value<int> rowid,
    });
typedef $$LibraryCategoryLinksTableUpdateCompanionBuilder =
    LibraryCategoryLinksCompanion Function({
      Value<String> sourceId,
      Value<String> remoteId,
      Value<int> categoryId,
      Value<int> rowid,
    });

class $$LibraryCategoryLinksTableFilterComposer
    extends Composer<_$AppDatabase, $LibraryCategoryLinksTable> {
  $$LibraryCategoryLinksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LibraryCategoryLinksTableOrderingComposer
    extends Composer<_$AppDatabase, $LibraryCategoryLinksTable> {
  $$LibraryCategoryLinksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LibraryCategoryLinksTableAnnotationComposer
    extends Composer<_$AppDatabase, $LibraryCategoryLinksTable> {
  $$LibraryCategoryLinksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<int> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );
}

class $$LibraryCategoryLinksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LibraryCategoryLinksTable,
          LibraryCategoryLinkRow,
          $$LibraryCategoryLinksTableFilterComposer,
          $$LibraryCategoryLinksTableOrderingComposer,
          $$LibraryCategoryLinksTableAnnotationComposer,
          $$LibraryCategoryLinksTableCreateCompanionBuilder,
          $$LibraryCategoryLinksTableUpdateCompanionBuilder,
          (
            LibraryCategoryLinkRow,
            BaseReferences<
              _$AppDatabase,
              $LibraryCategoryLinksTable,
              LibraryCategoryLinkRow
            >,
          ),
          LibraryCategoryLinkRow,
          PrefetchHooks Function()
        > {
  $$LibraryCategoryLinksTableTableManager(
    _$AppDatabase db,
    $LibraryCategoryLinksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LibraryCategoryLinksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LibraryCategoryLinksTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LibraryCategoryLinksTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> remoteId = const Value.absent(),
                Value<int> categoryId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LibraryCategoryLinksCompanion(
                sourceId: sourceId,
                remoteId: remoteId,
                categoryId: categoryId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String remoteId,
                required int categoryId,
                Value<int> rowid = const Value.absent(),
              }) => LibraryCategoryLinksCompanion.insert(
                sourceId: sourceId,
                remoteId: remoteId,
                categoryId: categoryId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $LibraryCategoryLinksTable,
                    LibraryCategoryLinkRow
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LibraryCategoryLinksTable,
                    LibraryCategoryLinkRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LibraryCategoryLinksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LibraryCategoryLinksTable,
      LibraryCategoryLinkRow,
      $$LibraryCategoryLinksTableFilterComposer,
      $$LibraryCategoryLinksTableOrderingComposer,
      $$LibraryCategoryLinksTableAnnotationComposer,
      $$LibraryCategoryLinksTableCreateCompanionBuilder,
      $$LibraryCategoryLinksTableUpdateCompanionBuilder,
      (
        LibraryCategoryLinkRow,
        BaseReferences<
          _$AppDatabase,
          $LibraryCategoryLinksTable,
          LibraryCategoryLinkRow
        >,
      ),
      LibraryCategoryLinkRow,
      PrefetchHooks Function()
    >;
typedef $$HistoriesTableCreateCompanionBuilder = HistoriesCompanion Function({
  Value<int> id,
  required String sourceId,
  required String remoteId,
  required String chapterSourceId,
  required String chapterRemoteId,
  Value<double> position,
  Value<int> mangaPart,
  Value<bool> isComplete,
  Value<double?> totalUnits,
  Value<String?> device,
  required DateTime visitedAt,
  Value<bool> incognito,
});
typedef $$HistoriesTableUpdateCompanionBuilder = HistoriesCompanion Function({
  Value<int> id,
  Value<String> sourceId,
  Value<String> remoteId,
  Value<String> chapterSourceId,
  Value<String> chapterRemoteId,
  Value<double> position,
  Value<int> mangaPart,
  Value<bool> isComplete,
  Value<double?> totalUnits,
  Value<String?> device,
  Value<DateTime> visitedAt,
  Value<bool> incognito,
});

class $$HistoriesTableFilterComposer
    extends Composer<_$AppDatabase, $HistoriesTable> {
  $$HistoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapterSourceId => $composableBuilder(
    column: $table.chapterSourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapterRemoteId => $composableBuilder(
    column: $table.chapterRemoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get mangaPart => $composableBuilder(
    column: $table.mangaPart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isComplete => $composableBuilder(
    column: $table.isComplete,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get totalUnits => $composableBuilder(
    column: $table.totalUnits,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get device => $composableBuilder(
    column: $table.device,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get visitedAt => $composableBuilder(
    column: $table.visitedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get incognito => $composableBuilder(
    column: $table.incognito,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HistoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $HistoriesTable> {
  $$HistoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapterSourceId => $composableBuilder(
    column: $table.chapterSourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapterRemoteId => $composableBuilder(
    column: $table.chapterRemoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get mangaPart => $composableBuilder(
    column: $table.mangaPart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isComplete => $composableBuilder(
    column: $table.isComplete,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get totalUnits => $composableBuilder(
    column: $table.totalUnits,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get device => $composableBuilder(
    column: $table.device,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get visitedAt => $composableBuilder(
    column: $table.visitedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get incognito => $composableBuilder(
    column: $table.incognito,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HistoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $HistoriesTable> {
  $$HistoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get chapterSourceId => $composableBuilder(
    column: $table.chapterSourceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get chapterRemoteId => $composableBuilder(
    column: $table.chapterRemoteId,
    builder: (column) => column,
  );

  GeneratedColumn<double> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<int> get mangaPart =>
      $composableBuilder(column: $table.mangaPart, builder: (column) => column);

  GeneratedColumn<bool> get isComplete => $composableBuilder(
    column: $table.isComplete,
    builder: (column) => column,
  );

  GeneratedColumn<double> get totalUnits => $composableBuilder(
    column: $table.totalUnits,
    builder: (column) => column,
  );

  GeneratedColumn<String> get device =>
      $composableBuilder(column: $table.device, builder: (column) => column);

  GeneratedColumn<DateTime> get visitedAt =>
      $composableBuilder(column: $table.visitedAt, builder: (column) => column);

  GeneratedColumn<bool> get incognito =>
      $composableBuilder(column: $table.incognito, builder: (column) => column);
}

class $$HistoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HistoriesTable,
          HistoryRow,
          $$HistoriesTableFilterComposer,
          $$HistoriesTableOrderingComposer,
          $$HistoriesTableAnnotationComposer,
          $$HistoriesTableCreateCompanionBuilder,
          $$HistoriesTableUpdateCompanionBuilder,
          (
            HistoryRow,
            BaseReferences<_$AppDatabase, $HistoriesTable, HistoryRow>,
          ),
          HistoryRow,
          PrefetchHooks Function()
        > {
  $$HistoriesTableTableManager(_$AppDatabase db, $HistoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HistoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HistoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HistoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> sourceId = const Value.absent(),
                Value<String> remoteId = const Value.absent(),
                Value<String> chapterSourceId = const Value.absent(),
                Value<String> chapterRemoteId = const Value.absent(),
                Value<double> position = const Value.absent(),
                Value<int> mangaPart = const Value.absent(),
                Value<bool> isComplete = const Value.absent(),
                Value<double?> totalUnits = const Value.absent(),
                Value<String?> device = const Value.absent(),
                Value<DateTime> visitedAt = const Value.absent(),
                Value<bool> incognito = const Value.absent(),
              }) => HistoriesCompanion(
                id: id,
                sourceId: sourceId,
                remoteId: remoteId,
                chapterSourceId: chapterSourceId,
                chapterRemoteId: chapterRemoteId,
                position: position,
                mangaPart: mangaPart,
                isComplete: isComplete,
                totalUnits: totalUnits,
                device: device,
                visitedAt: visitedAt,
                incognito: incognito,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String sourceId,
                required String remoteId,
                required String chapterSourceId,
                required String chapterRemoteId,
                Value<double> position = const Value.absent(),
                Value<int> mangaPart = const Value.absent(),
                Value<bool> isComplete = const Value.absent(),
                Value<double?> totalUnits = const Value.absent(),
                Value<String?> device = const Value.absent(),
                required DateTime visitedAt,
                Value<bool> incognito = const Value.absent(),
              }) => HistoriesCompanion.insert(
                id: id,
                sourceId: sourceId,
                remoteId: remoteId,
                chapterSourceId: chapterSourceId,
                chapterRemoteId: chapterRemoteId,
                position: position,
                mangaPart: mangaPart,
                isComplete: isComplete,
                totalUnits: totalUnits,
                device: device,
                visitedAt: visitedAt,
                incognito: incognito,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$HistoriesTable, HistoryRow>(table),
                  BaseReferences<_$AppDatabase, $HistoriesTable, HistoryRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HistoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HistoriesTable,
      HistoryRow,
      $$HistoriesTableFilterComposer,
      $$HistoriesTableOrderingComposer,
      $$HistoriesTableAnnotationComposer,
      $$HistoriesTableCreateCompanionBuilder,
      $$HistoriesTableUpdateCompanionBuilder,
      (HistoryRow, BaseReferences<_$AppDatabase, $HistoriesTable, HistoryRow>),
      HistoryRow,
      PrefetchHooks Function()
    >;
typedef $$DownloadsTableCreateCompanionBuilder = DownloadsCompanion Function({
  Value<int> id,
  required String sourceId,
  required String remoteId,
  required String chapterSourceId,
  required String chapterRemoteId,
  required String status,
  Value<double> progress,
  Value<int> queuePosition,
  Value<int> retryCount,
  Value<DateTime?> retryAt,
  Value<int> receivedBytes,
  Value<int?> totalBytes,
  Value<int> completedPages,
  Value<int?> totalPages,
  Value<double> speedBytesPerSecond,
  Value<int?> preferredHeight,
  Value<int?> videoHeight,
  Value<String?> path,
  Value<String?> errorMessage,
  required DateTime createdAt,
  Value<DateTime?> finishedAt,
});
typedef $$DownloadsTableUpdateCompanionBuilder = DownloadsCompanion Function({
  Value<int> id,
  Value<String> sourceId,
  Value<String> remoteId,
  Value<String> chapterSourceId,
  Value<String> chapterRemoteId,
  Value<String> status,
  Value<double> progress,
  Value<int> queuePosition,
  Value<int> retryCount,
  Value<DateTime?> retryAt,
  Value<int> receivedBytes,
  Value<int?> totalBytes,
  Value<int> completedPages,
  Value<int?> totalPages,
  Value<double> speedBytesPerSecond,
  Value<int?> preferredHeight,
  Value<int?> videoHeight,
  Value<String?> path,
  Value<String?> errorMessage,
  Value<DateTime> createdAt,
  Value<DateTime?> finishedAt,
});

class $$DownloadsTableFilterComposer
    extends Composer<_$AppDatabase, $DownloadsTable> {
  $$DownloadsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapterSourceId => $composableBuilder(
    column: $table.chapterSourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapterRemoteId => $composableBuilder(
    column: $table.chapterRemoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get progress => $composableBuilder(
    column: $table.progress,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get queuePosition => $composableBuilder(
    column: $table.queuePosition,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get retryAt => $composableBuilder(
    column: $table.retryAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receivedBytes => $composableBuilder(
    column: $table.receivedBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get completedPages => $composableBuilder(
    column: $table.completedPages,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalPages => $composableBuilder(
    column: $table.totalPages,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get speedBytesPerSecond => $composableBuilder(
    column: $table.speedBytesPerSecond,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get preferredHeight => $composableBuilder(
    column: $table.preferredHeight,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get videoHeight => $composableBuilder(
    column: $table.videoHeight,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DownloadsTableOrderingComposer
    extends Composer<_$AppDatabase, $DownloadsTable> {
  $$DownloadsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapterSourceId => $composableBuilder(
    column: $table.chapterSourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapterRemoteId => $composableBuilder(
    column: $table.chapterRemoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get progress => $composableBuilder(
    column: $table.progress,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get queuePosition => $composableBuilder(
    column: $table.queuePosition,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get retryAt => $composableBuilder(
    column: $table.retryAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedBytes => $composableBuilder(
    column: $table.receivedBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get completedPages => $composableBuilder(
    column: $table.completedPages,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalPages => $composableBuilder(
    column: $table.totalPages,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get speedBytesPerSecond => $composableBuilder(
    column: $table.speedBytesPerSecond,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get preferredHeight => $composableBuilder(
    column: $table.preferredHeight,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get videoHeight => $composableBuilder(
    column: $table.videoHeight,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DownloadsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DownloadsTable> {
  $$DownloadsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get chapterSourceId => $composableBuilder(
    column: $table.chapterSourceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get chapterRemoteId => $composableBuilder(
    column: $table.chapterRemoteId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<double> get progress =>
      $composableBuilder(column: $table.progress, builder: (column) => column);

  GeneratedColumn<int> get queuePosition => $composableBuilder(
    column: $table.queuePosition,
    builder: (column) => column,
  );

  GeneratedColumn<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get retryAt =>
      $composableBuilder(column: $table.retryAt, builder: (column) => column);

  GeneratedColumn<int> get receivedBytes => $composableBuilder(
    column: $table.receivedBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get completedPages => $composableBuilder(
    column: $table.completedPages,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalPages => $composableBuilder(
    column: $table.totalPages,
    builder: (column) => column,
  );

  GeneratedColumn<double> get speedBytesPerSecond => $composableBuilder(
    column: $table.speedBytesPerSecond,
    builder: (column) => column,
  );

  GeneratedColumn<int> get preferredHeight => $composableBuilder(
    column: $table.preferredHeight,
    builder: (column) => column,
  );

  GeneratedColumn<int> get videoHeight => $composableBuilder(
    column: $table.videoHeight,
    builder: (column) => column,
  );

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => column,
  );
}

class $$DownloadsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DownloadsTable,
          DownloadRow,
          $$DownloadsTableFilterComposer,
          $$DownloadsTableOrderingComposer,
          $$DownloadsTableAnnotationComposer,
          $$DownloadsTableCreateCompanionBuilder,
          $$DownloadsTableUpdateCompanionBuilder,
          (
            DownloadRow,
            BaseReferences<_$AppDatabase, $DownloadsTable, DownloadRow>,
          ),
          DownloadRow,
          PrefetchHooks Function()
        > {
  $$DownloadsTableTableManager(_$AppDatabase db, $DownloadsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DownloadsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DownloadsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DownloadsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> sourceId = const Value.absent(),
                Value<String> remoteId = const Value.absent(),
                Value<String> chapterSourceId = const Value.absent(),
                Value<String> chapterRemoteId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<double> progress = const Value.absent(),
                Value<int> queuePosition = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<DateTime?> retryAt = const Value.absent(),
                Value<int> receivedBytes = const Value.absent(),
                Value<int?> totalBytes = const Value.absent(),
                Value<int> completedPages = const Value.absent(),
                Value<int?> totalPages = const Value.absent(),
                Value<double> speedBytesPerSecond = const Value.absent(),
                Value<int?> preferredHeight = const Value.absent(),
                Value<int?> videoHeight = const Value.absent(),
                Value<String?> path = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> finishedAt = const Value.absent(),
              }) => DownloadsCompanion(
                id: id,
                sourceId: sourceId,
                remoteId: remoteId,
                chapterSourceId: chapterSourceId,
                chapterRemoteId: chapterRemoteId,
                status: status,
                progress: progress,
                queuePosition: queuePosition,
                retryCount: retryCount,
                retryAt: retryAt,
                receivedBytes: receivedBytes,
                totalBytes: totalBytes,
                completedPages: completedPages,
                totalPages: totalPages,
                speedBytesPerSecond: speedBytesPerSecond,
                preferredHeight: preferredHeight,
                videoHeight: videoHeight,
                path: path,
                errorMessage: errorMessage,
                createdAt: createdAt,
                finishedAt: finishedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String sourceId,
                required String remoteId,
                required String chapterSourceId,
                required String chapterRemoteId,
                required String status,
                Value<double> progress = const Value.absent(),
                Value<int> queuePosition = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<DateTime?> retryAt = const Value.absent(),
                Value<int> receivedBytes = const Value.absent(),
                Value<int?> totalBytes = const Value.absent(),
                Value<int> completedPages = const Value.absent(),
                Value<int?> totalPages = const Value.absent(),
                Value<double> speedBytesPerSecond = const Value.absent(),
                Value<int?> preferredHeight = const Value.absent(),
                Value<int?> videoHeight = const Value.absent(),
                Value<String?> path = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                required DateTime createdAt,
                Value<DateTime?> finishedAt = const Value.absent(),
              }) => DownloadsCompanion.insert(
                id: id,
                sourceId: sourceId,
                remoteId: remoteId,
                chapterSourceId: chapterSourceId,
                chapterRemoteId: chapterRemoteId,
                status: status,
                progress: progress,
                queuePosition: queuePosition,
                retryCount: retryCount,
                retryAt: retryAt,
                receivedBytes: receivedBytes,
                totalBytes: totalBytes,
                completedPages: completedPages,
                totalPages: totalPages,
                speedBytesPerSecond: speedBytesPerSecond,
                preferredHeight: preferredHeight,
                videoHeight: videoHeight,
                path: path,
                errorMessage: errorMessage,
                createdAt: createdAt,
                finishedAt: finishedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DownloadsTable, DownloadRow>(table),
                  BaseReferences<_$AppDatabase, $DownloadsTable, DownloadRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DownloadsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DownloadsTable,
      DownloadRow,
      $$DownloadsTableFilterComposer,
      $$DownloadsTableOrderingComposer,
      $$DownloadsTableAnnotationComposer,
      $$DownloadsTableCreateCompanionBuilder,
      $$DownloadsTableUpdateCompanionBuilder,
      (
        DownloadRow,
        BaseReferences<_$AppDatabase, $DownloadsTable, DownloadRow>,
      ),
      DownloadRow,
      PrefetchHooks Function()
    >;
typedef $$TrackBindsTableCreateCompanionBuilder = TrackBindsCompanion Function({
  required String sourceId,
  required String remoteId,
  required String service,
  required String remoteTrackId,
  Value<DateTime?> syncedAt,
  Value<int> rowid,
});
typedef $$TrackBindsTableUpdateCompanionBuilder = TrackBindsCompanion Function({
  Value<String> sourceId,
  Value<String> remoteId,
  Value<String> service,
  Value<String> remoteTrackId,
  Value<DateTime?> syncedAt,
  Value<int> rowid,
});

class $$TrackBindsTableFilterComposer
    extends Composer<_$AppDatabase, $TrackBindsTable> {
  $$TrackBindsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get service => $composableBuilder(
    column: $table.service,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteTrackId => $composableBuilder(
    column: $table.remoteTrackId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TrackBindsTableOrderingComposer
    extends Composer<_$AppDatabase, $TrackBindsTable> {
  $$TrackBindsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get service => $composableBuilder(
    column: $table.service,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteTrackId => $composableBuilder(
    column: $table.remoteTrackId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TrackBindsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TrackBindsTable> {
  $$TrackBindsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get service =>
      $composableBuilder(column: $table.service, builder: (column) => column);

  GeneratedColumn<String> get remoteTrackId => $composableBuilder(
    column: $table.remoteTrackId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$TrackBindsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TrackBindsTable,
          TrackBindRow,
          $$TrackBindsTableFilterComposer,
          $$TrackBindsTableOrderingComposer,
          $$TrackBindsTableAnnotationComposer,
          $$TrackBindsTableCreateCompanionBuilder,
          $$TrackBindsTableUpdateCompanionBuilder,
          (
            TrackBindRow,
            BaseReferences<_$AppDatabase, $TrackBindsTable, TrackBindRow>,
          ),
          TrackBindRow,
          PrefetchHooks Function()
        > {
  $$TrackBindsTableTableManager(_$AppDatabase db, $TrackBindsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TrackBindsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TrackBindsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrackBindsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> remoteId = const Value.absent(),
                Value<String> service = const Value.absent(),
                Value<String> remoteTrackId = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TrackBindsCompanion(
                sourceId: sourceId,
                remoteId: remoteId,
                service: service,
                remoteTrackId: remoteTrackId,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String remoteId,
                required String service,
                required String remoteTrackId,
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TrackBindsCompanion.insert(
                sourceId: sourceId,
                remoteId: remoteId,
                service: service,
                remoteTrackId: remoteTrackId,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TrackBindsTable, TrackBindRow>(table),
                  BaseReferences<_$AppDatabase, $TrackBindsTable, TrackBindRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TrackBindsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TrackBindsTable,
      TrackBindRow,
      $$TrackBindsTableFilterComposer,
      $$TrackBindsTableOrderingComposer,
      $$TrackBindsTableAnnotationComposer,
      $$TrackBindsTableCreateCompanionBuilder,
      $$TrackBindsTableUpdateCompanionBuilder,
      (
        TrackBindRow,
        BaseReferences<_$AppDatabase, $TrackBindsTable, TrackBindRow>,
      ),
      TrackBindRow,
      PrefetchHooks Function()
    >;
typedef $$BackupImportJournalsTableCreateCompanionBuilder =
    BackupImportJournalsCompanion Function({
      Value<int> id,
      required String previousValuesJson,
      required String missingKeysJson,
    });
typedef $$BackupImportJournalsTableUpdateCompanionBuilder =
    BackupImportJournalsCompanion Function({
      Value<int> id,
      Value<String> previousValuesJson,
      Value<String> missingKeysJson,
    });

class $$BackupImportJournalsTableFilterComposer
    extends Composer<_$AppDatabase, $BackupImportJournalsTable> {
  $$BackupImportJournalsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get previousValuesJson => $composableBuilder(
    column: $table.previousValuesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get missingKeysJson => $composableBuilder(
    column: $table.missingKeysJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BackupImportJournalsTableOrderingComposer
    extends Composer<_$AppDatabase, $BackupImportJournalsTable> {
  $$BackupImportJournalsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get previousValuesJson => $composableBuilder(
    column: $table.previousValuesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get missingKeysJson => $composableBuilder(
    column: $table.missingKeysJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BackupImportJournalsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BackupImportJournalsTable> {
  $$BackupImportJournalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get previousValuesJson => $composableBuilder(
    column: $table.previousValuesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get missingKeysJson => $composableBuilder(
    column: $table.missingKeysJson,
    builder: (column) => column,
  );
}

class $$BackupImportJournalsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BackupImportJournalsTable,
          BackupImportJournal,
          $$BackupImportJournalsTableFilterComposer,
          $$BackupImportJournalsTableOrderingComposer,
          $$BackupImportJournalsTableAnnotationComposer,
          $$BackupImportJournalsTableCreateCompanionBuilder,
          $$BackupImportJournalsTableUpdateCompanionBuilder,
          (
            BackupImportJournal,
            BaseReferences<
              _$AppDatabase,
              $BackupImportJournalsTable,
              BackupImportJournal
            >,
          ),
          BackupImportJournal,
          PrefetchHooks Function()
        > {
  $$BackupImportJournalsTableTableManager(
    _$AppDatabase db,
    $BackupImportJournalsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BackupImportJournalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BackupImportJournalsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$BackupImportJournalsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> previousValuesJson = const Value.absent(),
                Value<String> missingKeysJson = const Value.absent(),
              }) => BackupImportJournalsCompanion(
                id: id,
                previousValuesJson: previousValuesJson,
                missingKeysJson: missingKeysJson,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String previousValuesJson,
                required String missingKeysJson,
              }) => BackupImportJournalsCompanion.insert(
                id: id,
                previousValuesJson: previousValuesJson,
                missingKeysJson: missingKeysJson,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BackupImportJournalsTable, BackupImportJournal>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $BackupImportJournalsTable,
                    BackupImportJournal
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BackupImportJournalsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BackupImportJournalsTable,
      BackupImportJournal,
      $$BackupImportJournalsTableFilterComposer,
      $$BackupImportJournalsTableOrderingComposer,
      $$BackupImportJournalsTableAnnotationComposer,
      $$BackupImportJournalsTableCreateCompanionBuilder,
      $$BackupImportJournalsTableUpdateCompanionBuilder,
      (
        BackupImportJournal,
        BaseReferences<
          _$AppDatabase,
          $BackupImportJournalsTable,
          BackupImportJournal
        >,
      ),
      BackupImportJournal,
      PrefetchHooks Function()
    >;
typedef $$AnimeSourceLinksTableCreateCompanionBuilder =
    AnimeSourceLinksCompanion Function({
      required String subjectSourceId,
      required String subjectRemoteId,
      required String sourceId,
      Value<String?> remoteId,
      Value<String> alias,
      Value<String?> lastChapterId,
      Value<DateTime?> selectedAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$AnimeSourceLinksTableUpdateCompanionBuilder =
    AnimeSourceLinksCompanion Function({
      Value<String> subjectSourceId,
      Value<String> subjectRemoteId,
      Value<String> sourceId,
      Value<String?> remoteId,
      Value<String> alias,
      Value<String?> lastChapterId,
      Value<DateTime?> selectedAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$AnimeSourceLinksTableFilterComposer
    extends Composer<_$AppDatabase, $AnimeSourceLinksTable> {
  $$AnimeSourceLinksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get subjectSourceId => $composableBuilder(
    column: $table.subjectSourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subjectRemoteId => $composableBuilder(
    column: $table.subjectRemoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get alias => $composableBuilder(
    column: $table.alias,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastChapterId => $composableBuilder(
    column: $table.lastChapterId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get selectedAt => $composableBuilder(
    column: $table.selectedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AnimeSourceLinksTableOrderingComposer
    extends Composer<_$AppDatabase, $AnimeSourceLinksTable> {
  $$AnimeSourceLinksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get subjectSourceId => $composableBuilder(
    column: $table.subjectSourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subjectRemoteId => $composableBuilder(
    column: $table.subjectRemoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get alias => $composableBuilder(
    column: $table.alias,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastChapterId => $composableBuilder(
    column: $table.lastChapterId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get selectedAt => $composableBuilder(
    column: $table.selectedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AnimeSourceLinksTableAnnotationComposer
    extends Composer<_$AppDatabase, $AnimeSourceLinksTable> {
  $$AnimeSourceLinksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get subjectSourceId => $composableBuilder(
    column: $table.subjectSourceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get subjectRemoteId => $composableBuilder(
    column: $table.subjectRemoteId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get alias =>
      $composableBuilder(column: $table.alias, builder: (column) => column);

  GeneratedColumn<String> get lastChapterId => $composableBuilder(
    column: $table.lastChapterId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get selectedAt => $composableBuilder(
    column: $table.selectedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AnimeSourceLinksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AnimeSourceLinksTable,
          AnimeSourceLinkRow,
          $$AnimeSourceLinksTableFilterComposer,
          $$AnimeSourceLinksTableOrderingComposer,
          $$AnimeSourceLinksTableAnnotationComposer,
          $$AnimeSourceLinksTableCreateCompanionBuilder,
          $$AnimeSourceLinksTableUpdateCompanionBuilder,
          (
            AnimeSourceLinkRow,
            BaseReferences<
              _$AppDatabase,
              $AnimeSourceLinksTable,
              AnimeSourceLinkRow
            >,
          ),
          AnimeSourceLinkRow,
          PrefetchHooks Function()
        > {
  $$AnimeSourceLinksTableTableManager(
    _$AppDatabase db,
    $AnimeSourceLinksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AnimeSourceLinksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AnimeSourceLinksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AnimeSourceLinksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> subjectSourceId = const Value.absent(),
                Value<String> subjectRemoteId = const Value.absent(),
                Value<String> sourceId = const Value.absent(),
                Value<String?> remoteId = const Value.absent(),
                Value<String> alias = const Value.absent(),
                Value<String?> lastChapterId = const Value.absent(),
                Value<DateTime?> selectedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AnimeSourceLinksCompanion(
                subjectSourceId: subjectSourceId,
                subjectRemoteId: subjectRemoteId,
                sourceId: sourceId,
                remoteId: remoteId,
                alias: alias,
                lastChapterId: lastChapterId,
                selectedAt: selectedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String subjectSourceId,
                required String subjectRemoteId,
                required String sourceId,
                Value<String?> remoteId = const Value.absent(),
                Value<String> alias = const Value.absent(),
                Value<String?> lastChapterId = const Value.absent(),
                Value<DateTime?> selectedAt = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => AnimeSourceLinksCompanion.insert(
                subjectSourceId: subjectSourceId,
                subjectRemoteId: subjectRemoteId,
                sourceId: sourceId,
                remoteId: remoteId,
                alias: alias,
                lastChapterId: lastChapterId,
                selectedAt: selectedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AnimeSourceLinksTable, AnimeSourceLinkRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $AnimeSourceLinksTable,
                    AnimeSourceLinkRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AnimeSourceLinksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AnimeSourceLinksTable,
      AnimeSourceLinkRow,
      $$AnimeSourceLinksTableFilterComposer,
      $$AnimeSourceLinksTableOrderingComposer,
      $$AnimeSourceLinksTableAnnotationComposer,
      $$AnimeSourceLinksTableCreateCompanionBuilder,
      $$AnimeSourceLinksTableUpdateCompanionBuilder,
      (
        AnimeSourceLinkRow,
        BaseReferences<
          _$AppDatabase,
          $AnimeSourceLinksTable,
          AnimeSourceLinkRow
        >,
      ),
      AnimeSourceLinkRow,
      PrefetchHooks Function()
    >;
typedef $$MangaFeedsTableCreateCompanionBuilder = MangaFeedsCompanion Function({
  required String id,
  required String sourceId,
  required String name,
  required String kind,
  Value<String> feedId,
  Value<String> query,
  Value<String> filtersJson,
  Value<bool> hidden,
  required int position,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$MangaFeedsTableUpdateCompanionBuilder = MangaFeedsCompanion Function({
  Value<String> id,
  Value<String> sourceId,
  Value<String> name,
  Value<String> kind,
  Value<String> feedId,
  Value<String> query,
  Value<String> filtersJson,
  Value<bool> hidden,
  Value<int> position,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$MangaFeedsTableFilterComposer
    extends Composer<_$AppDatabase, $MangaFeedsTable> {
  $$MangaFeedsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get feedId => $composableBuilder(
    column: $table.feedId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get query => $composableBuilder(
    column: $table.query,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filtersJson => $composableBuilder(
    column: $table.filtersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MangaFeedsTableOrderingComposer
    extends Composer<_$AppDatabase, $MangaFeedsTable> {
  $$MangaFeedsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get feedId => $composableBuilder(
    column: $table.feedId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get query => $composableBuilder(
    column: $table.query,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filtersJson => $composableBuilder(
    column: $table.filtersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MangaFeedsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MangaFeedsTable> {
  $$MangaFeedsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get feedId =>
      $composableBuilder(column: $table.feedId, builder: (column) => column);

  GeneratedColumn<String> get query =>
      $composableBuilder(column: $table.query, builder: (column) => column);

  GeneratedColumn<String> get filtersJson => $composableBuilder(
    column: $table.filtersJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hidden =>
      $composableBuilder(column: $table.hidden, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MangaFeedsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MangaFeedsTable,
          MangaFeedRow,
          $$MangaFeedsTableFilterComposer,
          $$MangaFeedsTableOrderingComposer,
          $$MangaFeedsTableAnnotationComposer,
          $$MangaFeedsTableCreateCompanionBuilder,
          $$MangaFeedsTableUpdateCompanionBuilder,
          (
            MangaFeedRow,
            BaseReferences<_$AppDatabase, $MangaFeedsTable, MangaFeedRow>,
          ),
          MangaFeedRow,
          PrefetchHooks Function()
        > {
  $$MangaFeedsTableTableManager(_$AppDatabase db, $MangaFeedsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MangaFeedsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MangaFeedsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MangaFeedsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sourceId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> feedId = const Value.absent(),
                Value<String> query = const Value.absent(),
                Value<String> filtersJson = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MangaFeedsCompanion(
                id: id,
                sourceId: sourceId,
                name: name,
                kind: kind,
                feedId: feedId,
                query: query,
                filtersJson: filtersJson,
                hidden: hidden,
                position: position,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sourceId,
                required String name,
                required String kind,
                Value<String> feedId = const Value.absent(),
                Value<String> query = const Value.absent(),
                Value<String> filtersJson = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                required int position,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MangaFeedsCompanion.insert(
                id: id,
                sourceId: sourceId,
                name: name,
                kind: kind,
                feedId: feedId,
                query: query,
                filtersJson: filtersJson,
                hidden: hidden,
                position: position,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MangaFeedsTable, MangaFeedRow>(table),
                  BaseReferences<_$AppDatabase, $MangaFeedsTable, MangaFeedRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MangaFeedsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MangaFeedsTable,
      MangaFeedRow,
      $$MangaFeedsTableFilterComposer,
      $$MangaFeedsTableOrderingComposer,
      $$MangaFeedsTableAnnotationComposer,
      $$MangaFeedsTableCreateCompanionBuilder,
      $$MangaFeedsTableUpdateCompanionBuilder,
      (
        MangaFeedRow,
        BaseReferences<_$AppDatabase, $MangaFeedsTable, MangaFeedRow>,
      ),
      MangaFeedRow,
      PrefetchHooks Function()
    >;
typedef $$MangaUpdatesTableCreateCompanionBuilder =
    MangaUpdatesCompanion Function({
      required String sourceId,
      required String remoteId,
      Value<String> status,
      Value<String?> error,
      Value<int> added,
      Value<int> generation,
      Value<int> notifiedGeneration,
      Value<DateTime?> checkedAt,
      Value<DateTime?> notifiedAt,
      Value<int> rowid,
    });
typedef $$MangaUpdatesTableUpdateCompanionBuilder =
    MangaUpdatesCompanion Function({
      Value<String> sourceId,
      Value<String> remoteId,
      Value<String> status,
      Value<String?> error,
      Value<int> added,
      Value<int> generation,
      Value<int> notifiedGeneration,
      Value<DateTime?> checkedAt,
      Value<DateTime?> notifiedAt,
      Value<int> rowid,
    });

class $$MangaUpdatesTableFilterComposer
    extends Composer<_$AppDatabase, $MangaUpdatesTable> {
  $$MangaUpdatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get added => $composableBuilder(
    column: $table.added,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get notifiedGeneration => $composableBuilder(
    column: $table.notifiedGeneration,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get checkedAt => $composableBuilder(
    column: $table.checkedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get notifiedAt => $composableBuilder(
    column: $table.notifiedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MangaUpdatesTableOrderingComposer
    extends Composer<_$AppDatabase, $MangaUpdatesTable> {
  $$MangaUpdatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get added => $composableBuilder(
    column: $table.added,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get notifiedGeneration => $composableBuilder(
    column: $table.notifiedGeneration,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get checkedAt => $composableBuilder(
    column: $table.checkedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get notifiedAt => $composableBuilder(
    column: $table.notifiedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MangaUpdatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MangaUpdatesTable> {
  $$MangaUpdatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => column);

  GeneratedColumn<int> get added =>
      $composableBuilder(column: $table.added, builder: (column) => column);

  GeneratedColumn<int> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => column,
  );

  GeneratedColumn<int> get notifiedGeneration => $composableBuilder(
    column: $table.notifiedGeneration,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get checkedAt =>
      $composableBuilder(column: $table.checkedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get notifiedAt => $composableBuilder(
    column: $table.notifiedAt,
    builder: (column) => column,
  );
}

class $$MangaUpdatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MangaUpdatesTable,
          MangaUpdateRow,
          $$MangaUpdatesTableFilterComposer,
          $$MangaUpdatesTableOrderingComposer,
          $$MangaUpdatesTableAnnotationComposer,
          $$MangaUpdatesTableCreateCompanionBuilder,
          $$MangaUpdatesTableUpdateCompanionBuilder,
          (
            MangaUpdateRow,
            BaseReferences<_$AppDatabase, $MangaUpdatesTable, MangaUpdateRow>,
          ),
          MangaUpdateRow,
          PrefetchHooks Function()
        > {
  $$MangaUpdatesTableTableManager(_$AppDatabase db, $MangaUpdatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MangaUpdatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MangaUpdatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MangaUpdatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> remoteId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<int> added = const Value.absent(),
                Value<int> generation = const Value.absent(),
                Value<int> notifiedGeneration = const Value.absent(),
                Value<DateTime?> checkedAt = const Value.absent(),
                Value<DateTime?> notifiedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MangaUpdatesCompanion(
                sourceId: sourceId,
                remoteId: remoteId,
                status: status,
                error: error,
                added: added,
                generation: generation,
                notifiedGeneration: notifiedGeneration,
                checkedAt: checkedAt,
                notifiedAt: notifiedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String remoteId,
                Value<String> status = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<int> added = const Value.absent(),
                Value<int> generation = const Value.absent(),
                Value<int> notifiedGeneration = const Value.absent(),
                Value<DateTime?> checkedAt = const Value.absent(),
                Value<DateTime?> notifiedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MangaUpdatesCompanion.insert(
                sourceId: sourceId,
                remoteId: remoteId,
                status: status,
                error: error,
                added: added,
                generation: generation,
                notifiedGeneration: notifiedGeneration,
                checkedAt: checkedAt,
                notifiedAt: notifiedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MangaUpdatesTable, MangaUpdateRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MangaUpdatesTable,
                    MangaUpdateRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MangaUpdatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MangaUpdatesTable,
      MangaUpdateRow,
      $$MangaUpdatesTableFilterComposer,
      $$MangaUpdatesTableOrderingComposer,
      $$MangaUpdatesTableAnnotationComposer,
      $$MangaUpdatesTableCreateCompanionBuilder,
      $$MangaUpdatesTableUpdateCompanionBuilder,
      (
        MangaUpdateRow,
        BaseReferences<_$AppDatabase, $MangaUpdatesTable, MangaUpdateRow>,
      ),
      MangaUpdateRow,
      PrefetchHooks Function()
    >;
typedef $$MangaUpdateChaptersTableCreateCompanionBuilder =
    MangaUpdateChaptersCompanion Function({
      required String sourceId,
      required String remoteId,
      required String chapterId,
      required DateTime discoveredAt,
      Value<int> rowid,
    });
typedef $$MangaUpdateChaptersTableUpdateCompanionBuilder =
    MangaUpdateChaptersCompanion Function({
      Value<String> sourceId,
      Value<String> remoteId,
      Value<String> chapterId,
      Value<DateTime> discoveredAt,
      Value<int> rowid,
    });

class $$MangaUpdateChaptersTableFilterComposer
    extends Composer<_$AppDatabase, $MangaUpdateChaptersTable> {
  $$MangaUpdateChaptersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapterId => $composableBuilder(
    column: $table.chapterId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get discoveredAt => $composableBuilder(
    column: $table.discoveredAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MangaUpdateChaptersTableOrderingComposer
    extends Composer<_$AppDatabase, $MangaUpdateChaptersTable> {
  $$MangaUpdateChaptersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapterId => $composableBuilder(
    column: $table.chapterId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get discoveredAt => $composableBuilder(
    column: $table.discoveredAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MangaUpdateChaptersTableAnnotationComposer
    extends Composer<_$AppDatabase, $MangaUpdateChaptersTable> {
  $$MangaUpdateChaptersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get chapterId =>
      $composableBuilder(column: $table.chapterId, builder: (column) => column);

  GeneratedColumn<DateTime> get discoveredAt => $composableBuilder(
    column: $table.discoveredAt,
    builder: (column) => column,
  );
}

class $$MangaUpdateChaptersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MangaUpdateChaptersTable,
          MangaUpdateChapterRow,
          $$MangaUpdateChaptersTableFilterComposer,
          $$MangaUpdateChaptersTableOrderingComposer,
          $$MangaUpdateChaptersTableAnnotationComposer,
          $$MangaUpdateChaptersTableCreateCompanionBuilder,
          $$MangaUpdateChaptersTableUpdateCompanionBuilder,
          (
            MangaUpdateChapterRow,
            BaseReferences<
              _$AppDatabase,
              $MangaUpdateChaptersTable,
              MangaUpdateChapterRow
            >,
          ),
          MangaUpdateChapterRow,
          PrefetchHooks Function()
        > {
  $$MangaUpdateChaptersTableTableManager(
    _$AppDatabase db,
    $MangaUpdateChaptersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MangaUpdateChaptersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MangaUpdateChaptersTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$MangaUpdateChaptersTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> remoteId = const Value.absent(),
                Value<String> chapterId = const Value.absent(),
                Value<DateTime> discoveredAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MangaUpdateChaptersCompanion(
                sourceId: sourceId,
                remoteId: remoteId,
                chapterId: chapterId,
                discoveredAt: discoveredAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String remoteId,
                required String chapterId,
                required DateTime discoveredAt,
                Value<int> rowid = const Value.absent(),
              }) => MangaUpdateChaptersCompanion.insert(
                sourceId: sourceId,
                remoteId: remoteId,
                chapterId: chapterId,
                discoveredAt: discoveredAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MangaUpdateChaptersTable, MangaUpdateChapterRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $MangaUpdateChaptersTable,
                    MangaUpdateChapterRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MangaUpdateChaptersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MangaUpdateChaptersTable,
      MangaUpdateChapterRow,
      $$MangaUpdateChaptersTableFilterComposer,
      $$MangaUpdateChaptersTableOrderingComposer,
      $$MangaUpdateChaptersTableAnnotationComposer,
      $$MangaUpdateChaptersTableCreateCompanionBuilder,
      $$MangaUpdateChaptersTableUpdateCompanionBuilder,
      (
        MangaUpdateChapterRow,
        BaseReferences<
          _$AppDatabase,
          $MangaUpdateChaptersTable,
          MangaUpdateChapterRow
        >,
      ),
      MangaUpdateChapterRow,
      PrefetchHooks Function()
    >;
typedef $$MangaAutoDownloadIntentsTableCreateCompanionBuilder =
    MangaAutoDownloadIntentsCompanion Function({
      required String sourceId,
      required String remoteId,
      required String chapterId,
      Value<int> rowid,
    });
typedef $$MangaAutoDownloadIntentsTableUpdateCompanionBuilder =
    MangaAutoDownloadIntentsCompanion Function({
      Value<String> sourceId,
      Value<String> remoteId,
      Value<String> chapterId,
      Value<int> rowid,
    });

class $$MangaAutoDownloadIntentsTableFilterComposer
    extends Composer<_$AppDatabase, $MangaAutoDownloadIntentsTable> {
  $$MangaAutoDownloadIntentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapterId => $composableBuilder(
    column: $table.chapterId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MangaAutoDownloadIntentsTableOrderingComposer
    extends Composer<_$AppDatabase, $MangaAutoDownloadIntentsTable> {
  $$MangaAutoDownloadIntentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapterId => $composableBuilder(
    column: $table.chapterId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MangaAutoDownloadIntentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MangaAutoDownloadIntentsTable> {
  $$MangaAutoDownloadIntentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get chapterId =>
      $composableBuilder(column: $table.chapterId, builder: (column) => column);
}

class $$MangaAutoDownloadIntentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MangaAutoDownloadIntentsTable,
          MangaAutoDownloadIntent,
          $$MangaAutoDownloadIntentsTableFilterComposer,
          $$MangaAutoDownloadIntentsTableOrderingComposer,
          $$MangaAutoDownloadIntentsTableAnnotationComposer,
          $$MangaAutoDownloadIntentsTableCreateCompanionBuilder,
          $$MangaAutoDownloadIntentsTableUpdateCompanionBuilder,
          (
            MangaAutoDownloadIntent,
            BaseReferences<
              _$AppDatabase,
              $MangaAutoDownloadIntentsTable,
              MangaAutoDownloadIntent
            >,
          ),
          MangaAutoDownloadIntent,
          PrefetchHooks Function()
        > {
  $$MangaAutoDownloadIntentsTableTableManager(
    _$AppDatabase db,
    $MangaAutoDownloadIntentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MangaAutoDownloadIntentsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$MangaAutoDownloadIntentsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$MangaAutoDownloadIntentsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> remoteId = const Value.absent(),
                Value<String> chapterId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MangaAutoDownloadIntentsCompanion(
                sourceId: sourceId,
                remoteId: remoteId,
                chapterId: chapterId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String remoteId,
                required String chapterId,
                Value<int> rowid = const Value.absent(),
              }) => MangaAutoDownloadIntentsCompanion.insert(
                sourceId: sourceId,
                remoteId: remoteId,
                chapterId: chapterId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $MangaAutoDownloadIntentsTable,
                    MangaAutoDownloadIntent
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MangaAutoDownloadIntentsTable,
                    MangaAutoDownloadIntent
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MangaAutoDownloadIntentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MangaAutoDownloadIntentsTable,
      MangaAutoDownloadIntent,
      $$MangaAutoDownloadIntentsTableFilterComposer,
      $$MangaAutoDownloadIntentsTableOrderingComposer,
      $$MangaAutoDownloadIntentsTableAnnotationComposer,
      $$MangaAutoDownloadIntentsTableCreateCompanionBuilder,
      $$MangaAutoDownloadIntentsTableUpdateCompanionBuilder,
      (
        MangaAutoDownloadIntent,
        BaseReferences<
          _$AppDatabase,
          $MangaAutoDownloadIntentsTable,
          MangaAutoDownloadIntent
        >,
      ),
      MangaAutoDownloadIntent,
      PrefetchHooks Function()
    >;
typedef $$MigrationPlansTableCreateCompanionBuilder =
    MigrationPlansCompanion Function({
      required String id,
      required String payload,
      Value<String> status,
      Value<String?> error,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$MigrationPlansTableUpdateCompanionBuilder =
    MigrationPlansCompanion Function({
      Value<String> id,
      Value<String> payload,
      Value<String> status,
      Value<String?> error,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$MigrationPlansTableFilterComposer
    extends Composer<_$AppDatabase, $MigrationPlansTable> {
  $$MigrationPlansTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MigrationPlansTableOrderingComposer
    extends Composer<_$AppDatabase, $MigrationPlansTable> {
  $$MigrationPlansTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MigrationPlansTableAnnotationComposer
    extends Composer<_$AppDatabase, $MigrationPlansTable> {
  $$MigrationPlansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$MigrationPlansTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MigrationPlansTable,
          MigrationPlanRow,
          $$MigrationPlansTableFilterComposer,
          $$MigrationPlansTableOrderingComposer,
          $$MigrationPlansTableAnnotationComposer,
          $$MigrationPlansTableCreateCompanionBuilder,
          $$MigrationPlansTableUpdateCompanionBuilder,
          (
            MigrationPlanRow,
            BaseReferences<
              _$AppDatabase,
              $MigrationPlansTable,
              MigrationPlanRow
            >,
          ),
          MigrationPlanRow,
          PrefetchHooks Function()
        > {
  $$MigrationPlansTableTableManager(
    _$AppDatabase db,
    $MigrationPlansTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MigrationPlansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MigrationPlansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MigrationPlansTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MigrationPlansCompanion(
                id: id,
                payload: payload,
                status: status,
                error: error,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String payload,
                Value<String> status = const Value.absent(),
                Value<String?> error = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => MigrationPlansCompanion.insert(
                id: id,
                payload: payload,
                status: status,
                error: error,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MigrationPlansTable, MigrationPlanRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MigrationPlansTable,
                    MigrationPlanRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MigrationPlansTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MigrationPlansTable,
      MigrationPlanRow,
      $$MigrationPlansTableFilterComposer,
      $$MigrationPlansTableOrderingComposer,
      $$MigrationPlansTableAnnotationComposer,
      $$MigrationPlansTableCreateCompanionBuilder,
      $$MigrationPlansTableUpdateCompanionBuilder,
      (
        MigrationPlanRow,
        BaseReferences<_$AppDatabase, $MigrationPlansTable, MigrationPlanRow>,
      ),
      MigrationPlanRow,
      PrefetchHooks Function()
    >;
typedef $$MergedMangaReferencesTableCreateCompanionBuilder =
    MergedMangaReferencesCompanion Function({
      required String sourceId,
      required String remoteId,
      required String membersJson,
      required String chapterGroupsJson,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$MergedMangaReferencesTableUpdateCompanionBuilder =
    MergedMangaReferencesCompanion Function({
      Value<String> sourceId,
      Value<String> remoteId,
      Value<String> membersJson,
      Value<String> chapterGroupsJson,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$MergedMangaReferencesTableFilterComposer
    extends Composer<_$AppDatabase, $MergedMangaReferencesTable> {
  $$MergedMangaReferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get membersJson => $composableBuilder(
    column: $table.membersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapterGroupsJson => $composableBuilder(
    column: $table.chapterGroupsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MergedMangaReferencesTableOrderingComposer
    extends Composer<_$AppDatabase, $MergedMangaReferencesTable> {
  $$MergedMangaReferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get membersJson => $composableBuilder(
    column: $table.membersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapterGroupsJson => $composableBuilder(
    column: $table.chapterGroupsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MergedMangaReferencesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MergedMangaReferencesTable> {
  $$MergedMangaReferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get membersJson => $composableBuilder(
    column: $table.membersJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get chapterGroupsJson => $composableBuilder(
    column: $table.chapterGroupsJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MergedMangaReferencesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MergedMangaReferencesTable,
          MergedMangaReferenceRow,
          $$MergedMangaReferencesTableFilterComposer,
          $$MergedMangaReferencesTableOrderingComposer,
          $$MergedMangaReferencesTableAnnotationComposer,
          $$MergedMangaReferencesTableCreateCompanionBuilder,
          $$MergedMangaReferencesTableUpdateCompanionBuilder,
          (
            MergedMangaReferenceRow,
            BaseReferences<
              _$AppDatabase,
              $MergedMangaReferencesTable,
              MergedMangaReferenceRow
            >,
          ),
          MergedMangaReferenceRow,
          PrefetchHooks Function()
        > {
  $$MergedMangaReferencesTableTableManager(
    _$AppDatabase db,
    $MergedMangaReferencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MergedMangaReferencesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$MergedMangaReferencesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$MergedMangaReferencesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> remoteId = const Value.absent(),
                Value<String> membersJson = const Value.absent(),
                Value<String> chapterGroupsJson = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MergedMangaReferencesCompanion(
                sourceId: sourceId,
                remoteId: remoteId,
                membersJson: membersJson,
                chapterGroupsJson: chapterGroupsJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String remoteId,
                required String membersJson,
                required String chapterGroupsJson,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MergedMangaReferencesCompanion.insert(
                sourceId: sourceId,
                remoteId: remoteId,
                membersJson: membersJson,
                chapterGroupsJson: chapterGroupsJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $MergedMangaReferencesTable,
                    MergedMangaReferenceRow
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MergedMangaReferencesTable,
                    MergedMangaReferenceRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MergedMangaReferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MergedMangaReferencesTable,
      MergedMangaReferenceRow,
      $$MergedMangaReferencesTableFilterComposer,
      $$MergedMangaReferencesTableOrderingComposer,
      $$MergedMangaReferencesTableAnnotationComposer,
      $$MergedMangaReferencesTableCreateCompanionBuilder,
      $$MergedMangaReferencesTableUpdateCompanionBuilder,
      (
        MergedMangaReferenceRow,
        BaseReferences<
          _$AppDatabase,
          $MergedMangaReferencesTable,
          MergedMangaReferenceRow
        >,
      ),
      MergedMangaReferenceRow,
      PrefetchHooks Function()
    >;
typedef $$AnimeFollowSyncStatesTableCreateCompanionBuilder =
    AnimeFollowSyncStatesCompanion Function({
      required String accountKey,
      required String sourceId,
      required String remoteId,
      required DateTime changedAt,
      Value<bool> deleted,
      Value<int> rowid,
    });
typedef $$AnimeFollowSyncStatesTableUpdateCompanionBuilder =
    AnimeFollowSyncStatesCompanion Function({
      Value<String> accountKey,
      Value<String> sourceId,
      Value<String> remoteId,
      Value<DateTime> changedAt,
      Value<bool> deleted,
      Value<int> rowid,
    });

class $$AnimeFollowSyncStatesTableFilterComposer
    extends Composer<_$AppDatabase, $AnimeFollowSyncStatesTable> {
  $$AnimeFollowSyncStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountKey => $composableBuilder(
    column: $table.accountKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get changedAt => $composableBuilder(
    column: $table.changedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AnimeFollowSyncStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $AnimeFollowSyncStatesTable> {
  $$AnimeFollowSyncStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountKey => $composableBuilder(
    column: $table.accountKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get changedAt => $composableBuilder(
    column: $table.changedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AnimeFollowSyncStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $AnimeFollowSyncStatesTable> {
  $$AnimeFollowSyncStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountKey => $composableBuilder(
    column: $table.accountKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<DateTime> get changedAt =>
      $composableBuilder(column: $table.changedAt, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);
}

class $$AnimeFollowSyncStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AnimeFollowSyncStatesTable,
          AnimeFollowSyncStateRow,
          $$AnimeFollowSyncStatesTableFilterComposer,
          $$AnimeFollowSyncStatesTableOrderingComposer,
          $$AnimeFollowSyncStatesTableAnnotationComposer,
          $$AnimeFollowSyncStatesTableCreateCompanionBuilder,
          $$AnimeFollowSyncStatesTableUpdateCompanionBuilder,
          (
            AnimeFollowSyncStateRow,
            BaseReferences<
              _$AppDatabase,
              $AnimeFollowSyncStatesTable,
              AnimeFollowSyncStateRow
            >,
          ),
          AnimeFollowSyncStateRow,
          PrefetchHooks Function()
        > {
  $$AnimeFollowSyncStatesTableTableManager(
    _$AppDatabase db,
    $AnimeFollowSyncStatesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AnimeFollowSyncStatesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$AnimeFollowSyncStatesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$AnimeFollowSyncStatesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> accountKey = const Value.absent(),
                Value<String> sourceId = const Value.absent(),
                Value<String> remoteId = const Value.absent(),
                Value<DateTime> changedAt = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AnimeFollowSyncStatesCompanion(
                accountKey: accountKey,
                sourceId: sourceId,
                remoteId: remoteId,
                changedAt: changedAt,
                deleted: deleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountKey,
                required String sourceId,
                required String remoteId,
                required DateTime changedAt,
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AnimeFollowSyncStatesCompanion.insert(
                accountKey: accountKey,
                sourceId: sourceId,
                remoteId: remoteId,
                changedAt: changedAt,
                deleted: deleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $AnimeFollowSyncStatesTable,
                    AnimeFollowSyncStateRow
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AnimeFollowSyncStatesTable,
                    AnimeFollowSyncStateRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AnimeFollowSyncStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AnimeFollowSyncStatesTable,
      AnimeFollowSyncStateRow,
      $$AnimeFollowSyncStatesTableFilterComposer,
      $$AnimeFollowSyncStatesTableOrderingComposer,
      $$AnimeFollowSyncStatesTableAnnotationComposer,
      $$AnimeFollowSyncStatesTableCreateCompanionBuilder,
      $$AnimeFollowSyncStatesTableUpdateCompanionBuilder,
      (
        AnimeFollowSyncStateRow,
        BaseReferences<
          _$AppDatabase,
          $AnimeFollowSyncStatesTable,
          AnimeFollowSyncStateRow
        >,
      ),
      AnimeFollowSyncStateRow,
      PrefetchHooks Function()
    >;
typedef $$MangaChapterStatesTableCreateCompanionBuilder =
    MangaChapterStatesCompanion Function({
      required String sourceId,
      required String remoteId,
      required String chapterSourceId,
      required String chapterRemoteId,
      Value<bool> isRead,
      Value<bool> bookmarked,
      Value<int?> totalPages,
      Value<DateTime?> historyResetAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$MangaChapterStatesTableUpdateCompanionBuilder =
    MangaChapterStatesCompanion Function({
      Value<String> sourceId,
      Value<String> remoteId,
      Value<String> chapterSourceId,
      Value<String> chapterRemoteId,
      Value<bool> isRead,
      Value<bool> bookmarked,
      Value<int?> totalPages,
      Value<DateTime?> historyResetAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$MangaChapterStatesTableFilterComposer
    extends Composer<_$AppDatabase, $MangaChapterStatesTable> {
  $$MangaChapterStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapterSourceId => $composableBuilder(
    column: $table.chapterSourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapterRemoteId => $composableBuilder(
    column: $table.chapterRemoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isRead => $composableBuilder(
    column: $table.isRead,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get bookmarked => $composableBuilder(
    column: $table.bookmarked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalPages => $composableBuilder(
    column: $table.totalPages,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get historyResetAt => $composableBuilder(
    column: $table.historyResetAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MangaChapterStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $MangaChapterStatesTable> {
  $$MangaChapterStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapterSourceId => $composableBuilder(
    column: $table.chapterSourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapterRemoteId => $composableBuilder(
    column: $table.chapterRemoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isRead => $composableBuilder(
    column: $table.isRead,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get bookmarked => $composableBuilder(
    column: $table.bookmarked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalPages => $composableBuilder(
    column: $table.totalPages,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get historyResetAt => $composableBuilder(
    column: $table.historyResetAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MangaChapterStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MangaChapterStatesTable> {
  $$MangaChapterStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get chapterSourceId => $composableBuilder(
    column: $table.chapterSourceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get chapterRemoteId => $composableBuilder(
    column: $table.chapterRemoteId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isRead =>
      $composableBuilder(column: $table.isRead, builder: (column) => column);

  GeneratedColumn<bool> get bookmarked => $composableBuilder(
    column: $table.bookmarked,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalPages => $composableBuilder(
    column: $table.totalPages,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get historyResetAt => $composableBuilder(
    column: $table.historyResetAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MangaChapterStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MangaChapterStatesTable,
          MangaChapterStateRow,
          $$MangaChapterStatesTableFilterComposer,
          $$MangaChapterStatesTableOrderingComposer,
          $$MangaChapterStatesTableAnnotationComposer,
          $$MangaChapterStatesTableCreateCompanionBuilder,
          $$MangaChapterStatesTableUpdateCompanionBuilder,
          (
            MangaChapterStateRow,
            BaseReferences<
              _$AppDatabase,
              $MangaChapterStatesTable,
              MangaChapterStateRow
            >,
          ),
          MangaChapterStateRow,
          PrefetchHooks Function()
        > {
  $$MangaChapterStatesTableTableManager(
    _$AppDatabase db,
    $MangaChapterStatesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MangaChapterStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MangaChapterStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MangaChapterStatesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> remoteId = const Value.absent(),
                Value<String> chapterSourceId = const Value.absent(),
                Value<String> chapterRemoteId = const Value.absent(),
                Value<bool> isRead = const Value.absent(),
                Value<bool> bookmarked = const Value.absent(),
                Value<int?> totalPages = const Value.absent(),
                Value<DateTime?> historyResetAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MangaChapterStatesCompanion(
                sourceId: sourceId,
                remoteId: remoteId,
                chapterSourceId: chapterSourceId,
                chapterRemoteId: chapterRemoteId,
                isRead: isRead,
                bookmarked: bookmarked,
                totalPages: totalPages,
                historyResetAt: historyResetAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String remoteId,
                required String chapterSourceId,
                required String chapterRemoteId,
                Value<bool> isRead = const Value.absent(),
                Value<bool> bookmarked = const Value.absent(),
                Value<int?> totalPages = const Value.absent(),
                Value<DateTime?> historyResetAt = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MangaChapterStatesCompanion.insert(
                sourceId: sourceId,
                remoteId: remoteId,
                chapterSourceId: chapterSourceId,
                chapterRemoteId: chapterRemoteId,
                isRead: isRead,
                bookmarked: bookmarked,
                totalPages: totalPages,
                historyResetAt: historyResetAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MangaChapterStatesTable, MangaChapterStateRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $MangaChapterStatesTable,
                    MangaChapterStateRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MangaChapterStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MangaChapterStatesTable,
      MangaChapterStateRow,
      $$MangaChapterStatesTableFilterComposer,
      $$MangaChapterStatesTableOrderingComposer,
      $$MangaChapterStatesTableAnnotationComposer,
      $$MangaChapterStatesTableCreateCompanionBuilder,
      $$MangaChapterStatesTableUpdateCompanionBuilder,
      (
        MangaChapterStateRow,
        BaseReferences<
          _$AppDatabase,
          $MangaChapterStatesTable,
          MangaChapterStateRow
        >,
      ),
      MangaChapterStateRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SourcesTableTableManager get sources =>
      $$SourcesTableTableManager(_db, _db.sources);
  $$MediaItemsTableTableManager get mediaItems =>
      $$MediaItemsTableTableManager(_db, _db.mediaItems);
  $$ChaptersTableTableManager get chapters =>
      $$ChaptersTableTableManager(_db, _db.chapters);
  $$LibraryEntriesTableTableManager get libraryEntries =>
      $$LibraryEntriesTableTableManager(_db, _db.libraryEntries);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$LibraryCategoryLinksTableTableManager get libraryCategoryLinks =>
      $$LibraryCategoryLinksTableTableManager(_db, _db.libraryCategoryLinks);
  $$HistoriesTableTableManager get histories =>
      $$HistoriesTableTableManager(_db, _db.histories);
  $$DownloadsTableTableManager get downloads =>
      $$DownloadsTableTableManager(_db, _db.downloads);
  $$TrackBindsTableTableManager get trackBinds =>
      $$TrackBindsTableTableManager(_db, _db.trackBinds);
  $$BackupImportJournalsTableTableManager get backupImportJournals =>
      $$BackupImportJournalsTableTableManager(_db, _db.backupImportJournals);
  $$AnimeSourceLinksTableTableManager get animeSourceLinks =>
      $$AnimeSourceLinksTableTableManager(_db, _db.animeSourceLinks);
  $$MangaFeedsTableTableManager get mangaFeeds =>
      $$MangaFeedsTableTableManager(_db, _db.mangaFeeds);
  $$MangaUpdatesTableTableManager get mangaUpdates =>
      $$MangaUpdatesTableTableManager(_db, _db.mangaUpdates);
  $$MangaUpdateChaptersTableTableManager get mangaUpdateChapters =>
      $$MangaUpdateChaptersTableTableManager(_db, _db.mangaUpdateChapters);
  $$MangaAutoDownloadIntentsTableTableManager get mangaAutoDownloadIntents =>
      $$MangaAutoDownloadIntentsTableTableManager(
        _db,
        _db.mangaAutoDownloadIntents,
      );
  $$MigrationPlansTableTableManager get migrationPlans =>
      $$MigrationPlansTableTableManager(_db, _db.migrationPlans);
  $$MergedMangaReferencesTableTableManager get mergedMangaReferences =>
      $$MergedMangaReferencesTableTableManager(_db, _db.mergedMangaReferences);
  $$AnimeFollowSyncStatesTableTableManager get animeFollowSyncStates =>
      $$AnimeFollowSyncStatesTableTableManager(_db, _db.animeFollowSyncStates);
  $$MangaChapterStatesTableTableManager get mangaChapterStates =>
      $$MangaChapterStatesTableTableManager(_db, _db.mangaChapterStates);
}
