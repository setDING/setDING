// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class SongsFts extends Table
    with TableInfo<SongsFts, SongsFt>, VirtualTableInfo<SongsFts, SongsFt> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  SongsFts(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _artistMeta = const VerificationMeta('artist');
  late final GeneratedColumn<String> artist = GeneratedColumn<String>(
    'artist',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _searchTextMeta = const VerificationMeta(
    'searchText',
  );
  late final GeneratedColumn<String> searchText = GeneratedColumn<String>(
    'search_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _versionLabelMeta = const VerificationMeta(
    'versionLabel',
  );
  late final GeneratedColumn<String> versionLabel = GeneratedColumn<String>(
    'version_label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _subtitleMeta = const VerificationMeta(
    'subtitle',
  );
  late final GeneratedColumn<String> subtitle = GeneratedColumn<String>(
    'subtitle',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    title,
    artist,
    searchText,
    versionLabel,
    subtitle,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'songs_fts';
  @override
  VerificationContext validateIntegrity(
    Insertable<SongsFt> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('artist')) {
      context.handle(
        _artistMeta,
        artist.isAcceptableOrUnknown(data['artist']!, _artistMeta),
      );
    } else if (isInserting) {
      context.missing(_artistMeta);
    }
    if (data.containsKey('search_text')) {
      context.handle(
        _searchTextMeta,
        searchText.isAcceptableOrUnknown(data['search_text']!, _searchTextMeta),
      );
    } else if (isInserting) {
      context.missing(_searchTextMeta);
    }
    if (data.containsKey('version_label')) {
      context.handle(
        _versionLabelMeta,
        versionLabel.isAcceptableOrUnknown(
          data['version_label']!,
          _versionLabelMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_versionLabelMeta);
    }
    if (data.containsKey('subtitle')) {
      context.handle(
        _subtitleMeta,
        subtitle.isAcceptableOrUnknown(data['subtitle']!, _subtitleMeta),
      );
    } else if (isInserting) {
      context.missing(_subtitleMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => const {};
  @override
  SongsFt map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongsFt(
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      artist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artist'],
      )!,
      searchText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}search_text'],
      )!,
      versionLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}version_label'],
      )!,
      subtitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtitle'],
      )!,
    );
  }

  @override
  SongsFts createAlias(String alias) {
    return SongsFts(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
  @override
  String get moduleAndArgs =>
      'fts5(title, artist, search_text, version_label, subtitle, content = \'songs\', content_rowid = \'rowid\', tokenize = \'unicode61 remove_diacritics 2\')';
}

class SongsFt extends DataClass implements Insertable<SongsFt> {
  final String title;
  final String artist;
  final String searchText;
  final String versionLabel;
  final String subtitle;
  const SongsFt({
    required this.title,
    required this.artist,
    required this.searchText,
    required this.versionLabel,
    required this.subtitle,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['title'] = Variable<String>(title);
    map['artist'] = Variable<String>(artist);
    map['search_text'] = Variable<String>(searchText);
    map['version_label'] = Variable<String>(versionLabel);
    map['subtitle'] = Variable<String>(subtitle);
    return map;
  }

  SongsFtsCompanion toCompanion(bool nullToAbsent) {
    return SongsFtsCompanion(
      title: Value(title),
      artist: Value(artist),
      searchText: Value(searchText),
      versionLabel: Value(versionLabel),
      subtitle: Value(subtitle),
    );
  }

  factory SongsFt.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongsFt(
      title: serializer.fromJson<String>(json['title']),
      artist: serializer.fromJson<String>(json['artist']),
      searchText: serializer.fromJson<String>(json['search_text']),
      versionLabel: serializer.fromJson<String>(json['version_label']),
      subtitle: serializer.fromJson<String>(json['subtitle']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'title': serializer.toJson<String>(title),
      'artist': serializer.toJson<String>(artist),
      'search_text': serializer.toJson<String>(searchText),
      'version_label': serializer.toJson<String>(versionLabel),
      'subtitle': serializer.toJson<String>(subtitle),
    };
  }

  SongsFt copyWith({
    String? title,
    String? artist,
    String? searchText,
    String? versionLabel,
    String? subtitle,
  }) => SongsFt(
    title: title ?? this.title,
    artist: artist ?? this.artist,
    searchText: searchText ?? this.searchText,
    versionLabel: versionLabel ?? this.versionLabel,
    subtitle: subtitle ?? this.subtitle,
  );
  SongsFt copyWithCompanion(SongsFtsCompanion data) {
    return SongsFt(
      title: data.title.present ? data.title.value : this.title,
      artist: data.artist.present ? data.artist.value : this.artist,
      searchText: data.searchText.present
          ? data.searchText.value
          : this.searchText,
      versionLabel: data.versionLabel.present
          ? data.versionLabel.value
          : this.versionLabel,
      subtitle: data.subtitle.present ? data.subtitle.value : this.subtitle,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongsFt(')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('searchText: $searchText, ')
          ..write('versionLabel: $versionLabel, ')
          ..write('subtitle: $subtitle')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(title, artist, searchText, versionLabel, subtitle);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongsFt &&
          other.title == this.title &&
          other.artist == this.artist &&
          other.searchText == this.searchText &&
          other.versionLabel == this.versionLabel &&
          other.subtitle == this.subtitle);
}

class SongsFtsCompanion extends UpdateCompanion<SongsFt> {
  final Value<String> title;
  final Value<String> artist;
  final Value<String> searchText;
  final Value<String> versionLabel;
  final Value<String> subtitle;
  final Value<int> rowid;
  const SongsFtsCompanion({
    this.title = const Value.absent(),
    this.artist = const Value.absent(),
    this.searchText = const Value.absent(),
    this.versionLabel = const Value.absent(),
    this.subtitle = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SongsFtsCompanion.insert({
    required String title,
    required String artist,
    required String searchText,
    required String versionLabel,
    required String subtitle,
    this.rowid = const Value.absent(),
  }) : title = Value(title),
       artist = Value(artist),
       searchText = Value(searchText),
       versionLabel = Value(versionLabel),
       subtitle = Value(subtitle);
  static Insertable<SongsFt> custom({
    Expression<String>? title,
    Expression<String>? artist,
    Expression<String>? searchText,
    Expression<String>? versionLabel,
    Expression<String>? subtitle,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (title != null) 'title': title,
      if (artist != null) 'artist': artist,
      if (searchText != null) 'search_text': searchText,
      if (versionLabel != null) 'version_label': versionLabel,
      if (subtitle != null) 'subtitle': subtitle,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SongsFtsCompanion copyWith({
    Value<String>? title,
    Value<String>? artist,
    Value<String>? searchText,
    Value<String>? versionLabel,
    Value<String>? subtitle,
    Value<int>? rowid,
  }) {
    return SongsFtsCompanion(
      title: title ?? this.title,
      artist: artist ?? this.artist,
      searchText: searchText ?? this.searchText,
      versionLabel: versionLabel ?? this.versionLabel,
      subtitle: subtitle ?? this.subtitle,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (artist.present) {
      map['artist'] = Variable<String>(artist.value);
    }
    if (searchText.present) {
      map['search_text'] = Variable<String>(searchText.value);
    }
    if (versionLabel.present) {
      map['version_label'] = Variable<String>(versionLabel.value);
    }
    if (subtitle.present) {
      map['subtitle'] = Variable<String>(subtitle.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongsFtsCompanion(')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('searchText: $searchText, ')
          ..write('versionLabel: $versionLabel, ')
          ..write('subtitle: $subtitle, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SongsTable extends Songs with TableInfo<$SongsTable, SongEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _libraryIdMeta = const VerificationMeta(
    'libraryId',
  );
  @override
  late final GeneratedColumn<String> libraryId = GeneratedColumn<String>(
    'library_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chordproSourceMeta = const VerificationMeta(
    'chordproSource',
  );
  @override
  late final GeneratedColumn<String> chordproSource = GeneratedColumn<String>(
    'chordpro_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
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
  static const VerificationMeta _artistMeta = const VerificationMeta('artist');
  @override
  late final GeneratedColumn<String> artist = GeneratedColumn<String>(
    'artist',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _subtitleMeta = const VerificationMeta(
    'subtitle',
  );
  @override
  late final GeneratedColumn<String> subtitle = GeneratedColumn<String>(
    'subtitle',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _songKeyMeta = const VerificationMeta(
    'songKey',
  );
  @override
  late final GeneratedColumn<String> songKey = GeneratedColumn<String>(
    'song_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tempoMeta = const VerificationMeta('tempo');
  @override
  late final GeneratedColumn<int> tempo = GeneratedColumn<int>(
    'tempo',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  @override
  late final GeneratedColumn<String> sequence = GeneratedColumn<String>(
    'sequence',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortTitleMeta = const VerificationMeta(
    'sortTitle',
  );
  @override
  late final GeneratedColumn<String> sortTitle = GeneratedColumn<String>(
    'sort_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortArtistMeta = const VerificationMeta(
    'sortArtist',
  );
  @override
  late final GeneratedColumn<String> sortArtist = GeneratedColumn<String>(
    'sort_artist',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _searchTextMeta = const VerificationMeta(
    'searchText',
  );
  @override
  late final GeneratedColumn<String> searchText = GeneratedColumn<String>(
    'search_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chordproProblemsMeta = const VerificationMeta(
    'chordproProblems',
  );
  @override
  late final GeneratedColumn<int> chordproProblems = GeneratedColumn<int>(
    'chordpro_problems',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _chordproConversionsMeta =
      const VerificationMeta('chordproConversions');
  @override
  late final GeneratedColumn<int> chordproConversions = GeneratedColumn<int>(
    'chordpro_conversions',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _tagsMeta = const VerificationMeta('tags');
  @override
  late final GeneratedColumn<String> tags = GeneratedColumn<String>(
    'tags',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedByMeta = const VerificationMeta(
    'updatedBy',
  );
  @override
  late final GeneratedColumn<String> updatedBy = GeneratedColumn<String>(
    'updated_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _purgedMeta = const VerificationMeta('purged');
  @override
  late final GeneratedColumn<bool> purged = GeneratedColumn<bool>(
    'purged',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("purged" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _workIdMeta = const VerificationMeta('workId');
  @override
  late final GeneratedColumn<String> workId = GeneratedColumn<String>(
    'work_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionLabelMeta = const VerificationMeta(
    'versionLabel',
  );
  @override
  late final GeneratedColumn<String> versionLabel = GeneratedColumn<String>(
    'version_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _detectedLanguageMeta = const VerificationMeta(
    'detectedLanguage',
  );
  @override
  late final GeneratedColumn<String> detectedLanguage = GeneratedColumn<String>(
    'detected_language',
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
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reviewStateMeta = const VerificationMeta(
    'reviewState',
  );
  @override
  late final GeneratedColumn<String> reviewState = GeneratedColumn<String>(
    'review_state',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reviewReasonMeta = const VerificationMeta(
    'reviewReason',
  );
  @override
  late final GeneratedColumn<String> reviewReason = GeneratedColumn<String>(
    'review_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reviewedByMeta = const VerificationMeta(
    'reviewedBy',
  );
  @override
  late final GeneratedColumn<String> reviewedBy = GeneratedColumn<String>(
    'reviewed_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reviewedAtMeta = const VerificationMeta(
    'reviewedAt',
  );
  @override
  late final GeneratedColumn<DateTime> reviewedAt = GeneratedColumn<DateTime>(
    'reviewed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    libraryId,
    chordproSource,
    title,
    artist,
    subtitle,
    songKey,
    tempo,
    sequence,
    sortTitle,
    sortArtist,
    searchText,
    chordproProblems,
    chordproConversions,
    tags,
    createdBy,
    updatedBy,
    revision,
    updatedAt,
    deleted,
    deletedAt,
    purged,
    workId,
    language,
    versionLabel,
    detectedLanguage,
    createdAt,
    reviewState,
    reviewReason,
    reviewedBy,
    reviewedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'songs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SongEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('library_id')) {
      context.handle(
        _libraryIdMeta,
        libraryId.isAcceptableOrUnknown(data['library_id']!, _libraryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_libraryIdMeta);
    }
    if (data.containsKey('chordpro_source')) {
      context.handle(
        _chordproSourceMeta,
        chordproSource.isAcceptableOrUnknown(
          data['chordpro_source']!,
          _chordproSourceMeta,
        ),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('artist')) {
      context.handle(
        _artistMeta,
        artist.isAcceptableOrUnknown(data['artist']!, _artistMeta),
      );
    }
    if (data.containsKey('subtitle')) {
      context.handle(
        _subtitleMeta,
        subtitle.isAcceptableOrUnknown(data['subtitle']!, _subtitleMeta),
      );
    }
    if (data.containsKey('song_key')) {
      context.handle(
        _songKeyMeta,
        songKey.isAcceptableOrUnknown(data['song_key']!, _songKeyMeta),
      );
    }
    if (data.containsKey('tempo')) {
      context.handle(
        _tempoMeta,
        tempo.isAcceptableOrUnknown(data['tempo']!, _tempoMeta),
      );
    }
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    }
    if (data.containsKey('sort_title')) {
      context.handle(
        _sortTitleMeta,
        sortTitle.isAcceptableOrUnknown(data['sort_title']!, _sortTitleMeta),
      );
    }
    if (data.containsKey('sort_artist')) {
      context.handle(
        _sortArtistMeta,
        sortArtist.isAcceptableOrUnknown(data['sort_artist']!, _sortArtistMeta),
      );
    }
    if (data.containsKey('search_text')) {
      context.handle(
        _searchTextMeta,
        searchText.isAcceptableOrUnknown(data['search_text']!, _searchTextMeta),
      );
    }
    if (data.containsKey('chordpro_problems')) {
      context.handle(
        _chordproProblemsMeta,
        chordproProblems.isAcceptableOrUnknown(
          data['chordpro_problems']!,
          _chordproProblemsMeta,
        ),
      );
    }
    if (data.containsKey('chordpro_conversions')) {
      context.handle(
        _chordproConversionsMeta,
        chordproConversions.isAcceptableOrUnknown(
          data['chordpro_conversions']!,
          _chordproConversionsMeta,
        ),
      );
    }
    if (data.containsKey('tags')) {
      context.handle(
        _tagsMeta,
        tags.isAcceptableOrUnknown(data['tags']!, _tagsMeta),
      );
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    }
    if (data.containsKey('updated_by')) {
      context.handle(
        _updatedByMeta,
        updatedBy.isAcceptableOrUnknown(data['updated_by']!, _updatedByMeta),
      );
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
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
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('purged')) {
      context.handle(
        _purgedMeta,
        purged.isAcceptableOrUnknown(data['purged']!, _purgedMeta),
      );
    }
    if (data.containsKey('work_id')) {
      context.handle(
        _workIdMeta,
        workId.isAcceptableOrUnknown(data['work_id']!, _workIdMeta),
      );
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    }
    if (data.containsKey('version_label')) {
      context.handle(
        _versionLabelMeta,
        versionLabel.isAcceptableOrUnknown(
          data['version_label']!,
          _versionLabelMeta,
        ),
      );
    }
    if (data.containsKey('detected_language')) {
      context.handle(
        _detectedLanguageMeta,
        detectedLanguage.isAcceptableOrUnknown(
          data['detected_language']!,
          _detectedLanguageMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('review_state')) {
      context.handle(
        _reviewStateMeta,
        reviewState.isAcceptableOrUnknown(
          data['review_state']!,
          _reviewStateMeta,
        ),
      );
    }
    if (data.containsKey('review_reason')) {
      context.handle(
        _reviewReasonMeta,
        reviewReason.isAcceptableOrUnknown(
          data['review_reason']!,
          _reviewReasonMeta,
        ),
      );
    }
    if (data.containsKey('reviewed_by')) {
      context.handle(
        _reviewedByMeta,
        reviewedBy.isAcceptableOrUnknown(data['reviewed_by']!, _reviewedByMeta),
      );
    }
    if (data.containsKey('reviewed_at')) {
      context.handle(
        _reviewedAtMeta,
        reviewedAt.isAcceptableOrUnknown(data['reviewed_at']!, _reviewedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SongEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      libraryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}library_id'],
      )!,
      chordproSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chordpro_source'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      artist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artist'],
      ),
      subtitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtitle'],
      ),
      songKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_key'],
      ),
      tempo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tempo'],
      ),
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sequence'],
      ),
      sortTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sort_title'],
      ),
      sortArtist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sort_artist'],
      ),
      searchText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}search_text'],
      ),
      chordproProblems: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}chordpro_problems'],
      )!,
      chordproConversions: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}chordpro_conversions'],
      )!,
      tags: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags'],
      ),
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      ),
      updatedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_by'],
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      purged: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}purged'],
      )!,
      workId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}work_id'],
      ),
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      ),
      versionLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}version_label'],
      ),
      detectedLanguage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detected_language'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      ),
      reviewState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}review_state'],
      ),
      reviewReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}review_reason'],
      ),
      reviewedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reviewed_by'],
      ),
      reviewedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}reviewed_at'],
      ),
    );
  }

  @override
  $SongsTable createAlias(String alias) {
    return $SongsTable(attachedDatabase, alias);
  }
}

class SongEntry extends DataClass implements Insertable<SongEntry> {
  final String id;

  /// Song library the song belongs to: an organization ID (ADR-0017), or
  /// [localBandId] for the local library. Until schema 3: `band_id`.
  final String libraryId;

  /// ChordPro text – the single source of truth (ADR-0003).
  final String chordproSource;

  /// Redundant metadata for search and sorting.
  final String title;
  final String? artist;

  /// `{subtitle}`, for the song list and the search (schema 70, #2202):
  /// derived on the device like [searchText].
  final String? subtitle;
  final String? songKey;
  final int? tempo;

  /// Raw `{x_sequence}` value, for the song list (schema 13).
  final String? sequence;

  /// `{sorttitle}` / `{sortartist}` for sorting (schema 2).
  final String? sortTitle;
  final String? sortArtist;

  /// Lyrics and comments without chords, for the full-text search
  /// (search.drift, schema 10).
  final String? searchText;

  /// Number of places where the ChordPro source probably does not do what
  /// the author meant (`validateChordPro`, schema 14, #314): derived on
  /// the device like [searchText], for the warning icons in lists.
  final int chordproProblems;

  /// Number of places the editor offers to convert, e.g. CCLI directives
  /// or short-form section labels (`countChordProConversions`, schema 30,
  /// #798): derived on the device like [chordproProblems].
  final int chordproConversions;

  /// `{tag}` values, each enclosed in newlines (`\nRock\nLive\n`) so a tag
  /// can be matched exactly with LIKE (schema 2).
  final String? tags;

  /// User who created the song and who changed it last, as the server
  /// reports them (ADR-0023, schema 11): band leaders may edit their own
  /// songs as long as nobody else has changed them. Null for the local
  /// library and for songs created before.
  final String? createdBy;
  final String? updatedBy;
  final int revision;
  final DateTime updatedAt;
  final bool deleted;

  /// When the record was deleted, for the trash (ADR-0043, schema 21).
  final DateTime? deletedAt;

  /// The server purged the deleted record's content after 30 days
  /// (ADR-0043, schema 21): it is no longer in the trash.
  final bool purged;

  /// Shared ID of all language versions of a work (ADR-0053, schema 31):
  /// translations and free adaptations of the song in the same library.
  /// Null if the song has no other versions.
  final String? workId;

  /// Language set by hand (ADR-0053, schema 31): a code of
  /// `songLanguages` (outbox.dart); null uses the language detected on the device.
  final String? language;

  /// Name of this version of the work in free text (ADR-0077, schema 49),
  /// e.g. "Acoustic"; at most [songVersionLabelMaxLength] characters on one
  /// line. Null if the version has no label.
  final String? versionLabel;

  /// Language detected from the lyrics (ADR-0053, schema 32, #805):
  /// derived on the device like [chordproProblems], never synced; null
  /// when it is unclear.
  final String? detectedLanguage;

  /// When the song was created, for *Newest songs* on the overview
  /// (ADR-0045, schema 33, #868): the server's `created` for synced songs,
  /// the time of creation on this device for the local library and for
  /// songs not pushed yet. Null until the sync has filled it.
  final DateTime? createdAt;

  /// Review status (ADR-0060, schema 37): `to_review` while the song waits
  /// for a check, null when approved. Synced on its own, last writer wins
  /// (outbox collection `song_review`).
  final String? reviewState;

  /// Why the song waits for a check, e.g. "After import"; null when
  /// approved.
  final String? reviewReason;

  /// Who set the current review state and when, as the server reports
  /// them; the person on this device until pushed.
  final String? reviewedBy;
  final DateTime? reviewedAt;
  const SongEntry({
    required this.id,
    required this.libraryId,
    required this.chordproSource,
    required this.title,
    this.artist,
    this.subtitle,
    this.songKey,
    this.tempo,
    this.sequence,
    this.sortTitle,
    this.sortArtist,
    this.searchText,
    required this.chordproProblems,
    required this.chordproConversions,
    this.tags,
    this.createdBy,
    this.updatedBy,
    required this.revision,
    required this.updatedAt,
    required this.deleted,
    this.deletedAt,
    required this.purged,
    this.workId,
    this.language,
    this.versionLabel,
    this.detectedLanguage,
    this.createdAt,
    this.reviewState,
    this.reviewReason,
    this.reviewedBy,
    this.reviewedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['library_id'] = Variable<String>(libraryId);
    map['chordpro_source'] = Variable<String>(chordproSource);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || artist != null) {
      map['artist'] = Variable<String>(artist);
    }
    if (!nullToAbsent || subtitle != null) {
      map['subtitle'] = Variable<String>(subtitle);
    }
    if (!nullToAbsent || songKey != null) {
      map['song_key'] = Variable<String>(songKey);
    }
    if (!nullToAbsent || tempo != null) {
      map['tempo'] = Variable<int>(tempo);
    }
    if (!nullToAbsent || sequence != null) {
      map['sequence'] = Variable<String>(sequence);
    }
    if (!nullToAbsent || sortTitle != null) {
      map['sort_title'] = Variable<String>(sortTitle);
    }
    if (!nullToAbsent || sortArtist != null) {
      map['sort_artist'] = Variable<String>(sortArtist);
    }
    if (!nullToAbsent || searchText != null) {
      map['search_text'] = Variable<String>(searchText);
    }
    map['chordpro_problems'] = Variable<int>(chordproProblems);
    map['chordpro_conversions'] = Variable<int>(chordproConversions);
    if (!nullToAbsent || tags != null) {
      map['tags'] = Variable<String>(tags);
    }
    if (!nullToAbsent || createdBy != null) {
      map['created_by'] = Variable<String>(createdBy);
    }
    if (!nullToAbsent || updatedBy != null) {
      map['updated_by'] = Variable<String>(updatedBy);
    }
    map['revision'] = Variable<int>(revision);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['deleted'] = Variable<bool>(deleted);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['purged'] = Variable<bool>(purged);
    if (!nullToAbsent || workId != null) {
      map['work_id'] = Variable<String>(workId);
    }
    if (!nullToAbsent || language != null) {
      map['language'] = Variable<String>(language);
    }
    if (!nullToAbsent || versionLabel != null) {
      map['version_label'] = Variable<String>(versionLabel);
    }
    if (!nullToAbsent || detectedLanguage != null) {
      map['detected_language'] = Variable<String>(detectedLanguage);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    if (!nullToAbsent || reviewState != null) {
      map['review_state'] = Variable<String>(reviewState);
    }
    if (!nullToAbsent || reviewReason != null) {
      map['review_reason'] = Variable<String>(reviewReason);
    }
    if (!nullToAbsent || reviewedBy != null) {
      map['reviewed_by'] = Variable<String>(reviewedBy);
    }
    if (!nullToAbsent || reviewedAt != null) {
      map['reviewed_at'] = Variable<DateTime>(reviewedAt);
    }
    return map;
  }

  SongsCompanion toCompanion(bool nullToAbsent) {
    return SongsCompanion(
      id: Value(id),
      libraryId: Value(libraryId),
      chordproSource: Value(chordproSource),
      title: Value(title),
      artist: artist == null && nullToAbsent
          ? const Value.absent()
          : Value(artist),
      subtitle: subtitle == null && nullToAbsent
          ? const Value.absent()
          : Value(subtitle),
      songKey: songKey == null && nullToAbsent
          ? const Value.absent()
          : Value(songKey),
      tempo: tempo == null && nullToAbsent
          ? const Value.absent()
          : Value(tempo),
      sequence: sequence == null && nullToAbsent
          ? const Value.absent()
          : Value(sequence),
      sortTitle: sortTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(sortTitle),
      sortArtist: sortArtist == null && nullToAbsent
          ? const Value.absent()
          : Value(sortArtist),
      searchText: searchText == null && nullToAbsent
          ? const Value.absent()
          : Value(searchText),
      chordproProblems: Value(chordproProblems),
      chordproConversions: Value(chordproConversions),
      tags: tags == null && nullToAbsent ? const Value.absent() : Value(tags),
      createdBy: createdBy == null && nullToAbsent
          ? const Value.absent()
          : Value(createdBy),
      updatedBy: updatedBy == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedBy),
      revision: Value(revision),
      updatedAt: Value(updatedAt),
      deleted: Value(deleted),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      purged: Value(purged),
      workId: workId == null && nullToAbsent
          ? const Value.absent()
          : Value(workId),
      language: language == null && nullToAbsent
          ? const Value.absent()
          : Value(language),
      versionLabel: versionLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(versionLabel),
      detectedLanguage: detectedLanguage == null && nullToAbsent
          ? const Value.absent()
          : Value(detectedLanguage),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      reviewState: reviewState == null && nullToAbsent
          ? const Value.absent()
          : Value(reviewState),
      reviewReason: reviewReason == null && nullToAbsent
          ? const Value.absent()
          : Value(reviewReason),
      reviewedBy: reviewedBy == null && nullToAbsent
          ? const Value.absent()
          : Value(reviewedBy),
      reviewedAt: reviewedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(reviewedAt),
    );
  }

  factory SongEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongEntry(
      id: serializer.fromJson<String>(json['id']),
      libraryId: serializer.fromJson<String>(json['libraryId']),
      chordproSource: serializer.fromJson<String>(json['chordproSource']),
      title: serializer.fromJson<String>(json['title']),
      artist: serializer.fromJson<String?>(json['artist']),
      subtitle: serializer.fromJson<String?>(json['subtitle']),
      songKey: serializer.fromJson<String?>(json['songKey']),
      tempo: serializer.fromJson<int?>(json['tempo']),
      sequence: serializer.fromJson<String?>(json['sequence']),
      sortTitle: serializer.fromJson<String?>(json['sortTitle']),
      sortArtist: serializer.fromJson<String?>(json['sortArtist']),
      searchText: serializer.fromJson<String?>(json['searchText']),
      chordproProblems: serializer.fromJson<int>(json['chordproProblems']),
      chordproConversions: serializer.fromJson<int>(
        json['chordproConversions'],
      ),
      tags: serializer.fromJson<String?>(json['tags']),
      createdBy: serializer.fromJson<String?>(json['createdBy']),
      updatedBy: serializer.fromJson<String?>(json['updatedBy']),
      revision: serializer.fromJson<int>(json['revision']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      purged: serializer.fromJson<bool>(json['purged']),
      workId: serializer.fromJson<String?>(json['workId']),
      language: serializer.fromJson<String?>(json['language']),
      versionLabel: serializer.fromJson<String?>(json['versionLabel']),
      detectedLanguage: serializer.fromJson<String?>(json['detectedLanguage']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
      reviewState: serializer.fromJson<String?>(json['reviewState']),
      reviewReason: serializer.fromJson<String?>(json['reviewReason']),
      reviewedBy: serializer.fromJson<String?>(json['reviewedBy']),
      reviewedAt: serializer.fromJson<DateTime?>(json['reviewedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'libraryId': serializer.toJson<String>(libraryId),
      'chordproSource': serializer.toJson<String>(chordproSource),
      'title': serializer.toJson<String>(title),
      'artist': serializer.toJson<String?>(artist),
      'subtitle': serializer.toJson<String?>(subtitle),
      'songKey': serializer.toJson<String?>(songKey),
      'tempo': serializer.toJson<int?>(tempo),
      'sequence': serializer.toJson<String?>(sequence),
      'sortTitle': serializer.toJson<String?>(sortTitle),
      'sortArtist': serializer.toJson<String?>(sortArtist),
      'searchText': serializer.toJson<String?>(searchText),
      'chordproProblems': serializer.toJson<int>(chordproProblems),
      'chordproConversions': serializer.toJson<int>(chordproConversions),
      'tags': serializer.toJson<String?>(tags),
      'createdBy': serializer.toJson<String?>(createdBy),
      'updatedBy': serializer.toJson<String?>(updatedBy),
      'revision': serializer.toJson<int>(revision),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deleted': serializer.toJson<bool>(deleted),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'purged': serializer.toJson<bool>(purged),
      'workId': serializer.toJson<String?>(workId),
      'language': serializer.toJson<String?>(language),
      'versionLabel': serializer.toJson<String?>(versionLabel),
      'detectedLanguage': serializer.toJson<String?>(detectedLanguage),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
      'reviewState': serializer.toJson<String?>(reviewState),
      'reviewReason': serializer.toJson<String?>(reviewReason),
      'reviewedBy': serializer.toJson<String?>(reviewedBy),
      'reviewedAt': serializer.toJson<DateTime?>(reviewedAt),
    };
  }

  SongEntry copyWith({
    String? id,
    String? libraryId,
    String? chordproSource,
    String? title,
    Value<String?> artist = const Value.absent(),
    Value<String?> subtitle = const Value.absent(),
    Value<String?> songKey = const Value.absent(),
    Value<int?> tempo = const Value.absent(),
    Value<String?> sequence = const Value.absent(),
    Value<String?> sortTitle = const Value.absent(),
    Value<String?> sortArtist = const Value.absent(),
    Value<String?> searchText = const Value.absent(),
    int? chordproProblems,
    int? chordproConversions,
    Value<String?> tags = const Value.absent(),
    Value<String?> createdBy = const Value.absent(),
    Value<String?> updatedBy = const Value.absent(),
    int? revision,
    DateTime? updatedAt,
    bool? deleted,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? purged,
    Value<String?> workId = const Value.absent(),
    Value<String?> language = const Value.absent(),
    Value<String?> versionLabel = const Value.absent(),
    Value<String?> detectedLanguage = const Value.absent(),
    Value<DateTime?> createdAt = const Value.absent(),
    Value<String?> reviewState = const Value.absent(),
    Value<String?> reviewReason = const Value.absent(),
    Value<String?> reviewedBy = const Value.absent(),
    Value<DateTime?> reviewedAt = const Value.absent(),
  }) => SongEntry(
    id: id ?? this.id,
    libraryId: libraryId ?? this.libraryId,
    chordproSource: chordproSource ?? this.chordproSource,
    title: title ?? this.title,
    artist: artist.present ? artist.value : this.artist,
    subtitle: subtitle.present ? subtitle.value : this.subtitle,
    songKey: songKey.present ? songKey.value : this.songKey,
    tempo: tempo.present ? tempo.value : this.tempo,
    sequence: sequence.present ? sequence.value : this.sequence,
    sortTitle: sortTitle.present ? sortTitle.value : this.sortTitle,
    sortArtist: sortArtist.present ? sortArtist.value : this.sortArtist,
    searchText: searchText.present ? searchText.value : this.searchText,
    chordproProblems: chordproProblems ?? this.chordproProblems,
    chordproConversions: chordproConversions ?? this.chordproConversions,
    tags: tags.present ? tags.value : this.tags,
    createdBy: createdBy.present ? createdBy.value : this.createdBy,
    updatedBy: updatedBy.present ? updatedBy.value : this.updatedBy,
    revision: revision ?? this.revision,
    updatedAt: updatedAt ?? this.updatedAt,
    deleted: deleted ?? this.deleted,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    purged: purged ?? this.purged,
    workId: workId.present ? workId.value : this.workId,
    language: language.present ? language.value : this.language,
    versionLabel: versionLabel.present ? versionLabel.value : this.versionLabel,
    detectedLanguage: detectedLanguage.present
        ? detectedLanguage.value
        : this.detectedLanguage,
    createdAt: createdAt.present ? createdAt.value : this.createdAt,
    reviewState: reviewState.present ? reviewState.value : this.reviewState,
    reviewReason: reviewReason.present ? reviewReason.value : this.reviewReason,
    reviewedBy: reviewedBy.present ? reviewedBy.value : this.reviewedBy,
    reviewedAt: reviewedAt.present ? reviewedAt.value : this.reviewedAt,
  );
  SongEntry copyWithCompanion(SongsCompanion data) {
    return SongEntry(
      id: data.id.present ? data.id.value : this.id,
      libraryId: data.libraryId.present ? data.libraryId.value : this.libraryId,
      chordproSource: data.chordproSource.present
          ? data.chordproSource.value
          : this.chordproSource,
      title: data.title.present ? data.title.value : this.title,
      artist: data.artist.present ? data.artist.value : this.artist,
      subtitle: data.subtitle.present ? data.subtitle.value : this.subtitle,
      songKey: data.songKey.present ? data.songKey.value : this.songKey,
      tempo: data.tempo.present ? data.tempo.value : this.tempo,
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      sortTitle: data.sortTitle.present ? data.sortTitle.value : this.sortTitle,
      sortArtist: data.sortArtist.present
          ? data.sortArtist.value
          : this.sortArtist,
      searchText: data.searchText.present
          ? data.searchText.value
          : this.searchText,
      chordproProblems: data.chordproProblems.present
          ? data.chordproProblems.value
          : this.chordproProblems,
      chordproConversions: data.chordproConversions.present
          ? data.chordproConversions.value
          : this.chordproConversions,
      tags: data.tags.present ? data.tags.value : this.tags,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      revision: data.revision.present ? data.revision.value : this.revision,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      purged: data.purged.present ? data.purged.value : this.purged,
      workId: data.workId.present ? data.workId.value : this.workId,
      language: data.language.present ? data.language.value : this.language,
      versionLabel: data.versionLabel.present
          ? data.versionLabel.value
          : this.versionLabel,
      detectedLanguage: data.detectedLanguage.present
          ? data.detectedLanguage.value
          : this.detectedLanguage,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      reviewState: data.reviewState.present
          ? data.reviewState.value
          : this.reviewState,
      reviewReason: data.reviewReason.present
          ? data.reviewReason.value
          : this.reviewReason,
      reviewedBy: data.reviewedBy.present
          ? data.reviewedBy.value
          : this.reviewedBy,
      reviewedAt: data.reviewedAt.present
          ? data.reviewedAt.value
          : this.reviewedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongEntry(')
          ..write('id: $id, ')
          ..write('libraryId: $libraryId, ')
          ..write('chordproSource: $chordproSource, ')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('subtitle: $subtitle, ')
          ..write('songKey: $songKey, ')
          ..write('tempo: $tempo, ')
          ..write('sequence: $sequence, ')
          ..write('sortTitle: $sortTitle, ')
          ..write('sortArtist: $sortArtist, ')
          ..write('searchText: $searchText, ')
          ..write('chordproProblems: $chordproProblems, ')
          ..write('chordproConversions: $chordproConversions, ')
          ..write('tags: $tags, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('revision: $revision, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deleted: $deleted, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('purged: $purged, ')
          ..write('workId: $workId, ')
          ..write('language: $language, ')
          ..write('versionLabel: $versionLabel, ')
          ..write('detectedLanguage: $detectedLanguage, ')
          ..write('createdAt: $createdAt, ')
          ..write('reviewState: $reviewState, ')
          ..write('reviewReason: $reviewReason, ')
          ..write('reviewedBy: $reviewedBy, ')
          ..write('reviewedAt: $reviewedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    libraryId,
    chordproSource,
    title,
    artist,
    subtitle,
    songKey,
    tempo,
    sequence,
    sortTitle,
    sortArtist,
    searchText,
    chordproProblems,
    chordproConversions,
    tags,
    createdBy,
    updatedBy,
    revision,
    updatedAt,
    deleted,
    deletedAt,
    purged,
    workId,
    language,
    versionLabel,
    detectedLanguage,
    createdAt,
    reviewState,
    reviewReason,
    reviewedBy,
    reviewedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongEntry &&
          other.id == this.id &&
          other.libraryId == this.libraryId &&
          other.chordproSource == this.chordproSource &&
          other.title == this.title &&
          other.artist == this.artist &&
          other.subtitle == this.subtitle &&
          other.songKey == this.songKey &&
          other.tempo == this.tempo &&
          other.sequence == this.sequence &&
          other.sortTitle == this.sortTitle &&
          other.sortArtist == this.sortArtist &&
          other.searchText == this.searchText &&
          other.chordproProblems == this.chordproProblems &&
          other.chordproConversions == this.chordproConversions &&
          other.tags == this.tags &&
          other.createdBy == this.createdBy &&
          other.updatedBy == this.updatedBy &&
          other.revision == this.revision &&
          other.updatedAt == this.updatedAt &&
          other.deleted == this.deleted &&
          other.deletedAt == this.deletedAt &&
          other.purged == this.purged &&
          other.workId == this.workId &&
          other.language == this.language &&
          other.versionLabel == this.versionLabel &&
          other.detectedLanguage == this.detectedLanguage &&
          other.createdAt == this.createdAt &&
          other.reviewState == this.reviewState &&
          other.reviewReason == this.reviewReason &&
          other.reviewedBy == this.reviewedBy &&
          other.reviewedAt == this.reviewedAt);
}

class SongsCompanion extends UpdateCompanion<SongEntry> {
  final Value<String> id;
  final Value<String> libraryId;
  final Value<String> chordproSource;
  final Value<String> title;
  final Value<String?> artist;
  final Value<String?> subtitle;
  final Value<String?> songKey;
  final Value<int?> tempo;
  final Value<String?> sequence;
  final Value<String?> sortTitle;
  final Value<String?> sortArtist;
  final Value<String?> searchText;
  final Value<int> chordproProblems;
  final Value<int> chordproConversions;
  final Value<String?> tags;
  final Value<String?> createdBy;
  final Value<String?> updatedBy;
  final Value<int> revision;
  final Value<DateTime> updatedAt;
  final Value<bool> deleted;
  final Value<DateTime?> deletedAt;
  final Value<bool> purged;
  final Value<String?> workId;
  final Value<String?> language;
  final Value<String?> versionLabel;
  final Value<String?> detectedLanguage;
  final Value<DateTime?> createdAt;
  final Value<String?> reviewState;
  final Value<String?> reviewReason;
  final Value<String?> reviewedBy;
  final Value<DateTime?> reviewedAt;
  final Value<int> rowid;
  const SongsCompanion({
    this.id = const Value.absent(),
    this.libraryId = const Value.absent(),
    this.chordproSource = const Value.absent(),
    this.title = const Value.absent(),
    this.artist = const Value.absent(),
    this.subtitle = const Value.absent(),
    this.songKey = const Value.absent(),
    this.tempo = const Value.absent(),
    this.sequence = const Value.absent(),
    this.sortTitle = const Value.absent(),
    this.sortArtist = const Value.absent(),
    this.searchText = const Value.absent(),
    this.chordproProblems = const Value.absent(),
    this.chordproConversions = const Value.absent(),
    this.tags = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.revision = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deleted = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.purged = const Value.absent(),
    this.workId = const Value.absent(),
    this.language = const Value.absent(),
    this.versionLabel = const Value.absent(),
    this.detectedLanguage = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.reviewState = const Value.absent(),
    this.reviewReason = const Value.absent(),
    this.reviewedBy = const Value.absent(),
    this.reviewedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SongsCompanion.insert({
    required String id,
    required String libraryId,
    this.chordproSource = const Value.absent(),
    required String title,
    this.artist = const Value.absent(),
    this.subtitle = const Value.absent(),
    this.songKey = const Value.absent(),
    this.tempo = const Value.absent(),
    this.sequence = const Value.absent(),
    this.sortTitle = const Value.absent(),
    this.sortArtist = const Value.absent(),
    this.searchText = const Value.absent(),
    this.chordproProblems = const Value.absent(),
    this.chordproConversions = const Value.absent(),
    this.tags = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.revision = const Value.absent(),
    required DateTime updatedAt,
    this.deleted = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.purged = const Value.absent(),
    this.workId = const Value.absent(),
    this.language = const Value.absent(),
    this.versionLabel = const Value.absent(),
    this.detectedLanguage = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.reviewState = const Value.absent(),
    this.reviewReason = const Value.absent(),
    this.reviewedBy = const Value.absent(),
    this.reviewedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       libraryId = Value(libraryId),
       title = Value(title),
       updatedAt = Value(updatedAt);
  static Insertable<SongEntry> custom({
    Expression<String>? id,
    Expression<String>? libraryId,
    Expression<String>? chordproSource,
    Expression<String>? title,
    Expression<String>? artist,
    Expression<String>? subtitle,
    Expression<String>? songKey,
    Expression<int>? tempo,
    Expression<String>? sequence,
    Expression<String>? sortTitle,
    Expression<String>? sortArtist,
    Expression<String>? searchText,
    Expression<int>? chordproProblems,
    Expression<int>? chordproConversions,
    Expression<String>? tags,
    Expression<String>? createdBy,
    Expression<String>? updatedBy,
    Expression<int>? revision,
    Expression<DateTime>? updatedAt,
    Expression<bool>? deleted,
    Expression<DateTime>? deletedAt,
    Expression<bool>? purged,
    Expression<String>? workId,
    Expression<String>? language,
    Expression<String>? versionLabel,
    Expression<String>? detectedLanguage,
    Expression<DateTime>? createdAt,
    Expression<String>? reviewState,
    Expression<String>? reviewReason,
    Expression<String>? reviewedBy,
    Expression<DateTime>? reviewedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (libraryId != null) 'library_id': libraryId,
      if (chordproSource != null) 'chordpro_source': chordproSource,
      if (title != null) 'title': title,
      if (artist != null) 'artist': artist,
      if (subtitle != null) 'subtitle': subtitle,
      if (songKey != null) 'song_key': songKey,
      if (tempo != null) 'tempo': tempo,
      if (sequence != null) 'sequence': sequence,
      if (sortTitle != null) 'sort_title': sortTitle,
      if (sortArtist != null) 'sort_artist': sortArtist,
      if (searchText != null) 'search_text': searchText,
      if (chordproProblems != null) 'chordpro_problems': chordproProblems,
      if (chordproConversions != null)
        'chordpro_conversions': chordproConversions,
      if (tags != null) 'tags': tags,
      if (createdBy != null) 'created_by': createdBy,
      if (updatedBy != null) 'updated_by': updatedBy,
      if (revision != null) 'revision': revision,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deleted != null) 'deleted': deleted,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (purged != null) 'purged': purged,
      if (workId != null) 'work_id': workId,
      if (language != null) 'language': language,
      if (versionLabel != null) 'version_label': versionLabel,
      if (detectedLanguage != null) 'detected_language': detectedLanguage,
      if (createdAt != null) 'created_at': createdAt,
      if (reviewState != null) 'review_state': reviewState,
      if (reviewReason != null) 'review_reason': reviewReason,
      if (reviewedBy != null) 'reviewed_by': reviewedBy,
      if (reviewedAt != null) 'reviewed_at': reviewedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SongsCompanion copyWith({
    Value<String>? id,
    Value<String>? libraryId,
    Value<String>? chordproSource,
    Value<String>? title,
    Value<String?>? artist,
    Value<String?>? subtitle,
    Value<String?>? songKey,
    Value<int?>? tempo,
    Value<String?>? sequence,
    Value<String?>? sortTitle,
    Value<String?>? sortArtist,
    Value<String?>? searchText,
    Value<int>? chordproProblems,
    Value<int>? chordproConversions,
    Value<String?>? tags,
    Value<String?>? createdBy,
    Value<String?>? updatedBy,
    Value<int>? revision,
    Value<DateTime>? updatedAt,
    Value<bool>? deleted,
    Value<DateTime?>? deletedAt,
    Value<bool>? purged,
    Value<String?>? workId,
    Value<String?>? language,
    Value<String?>? versionLabel,
    Value<String?>? detectedLanguage,
    Value<DateTime?>? createdAt,
    Value<String?>? reviewState,
    Value<String?>? reviewReason,
    Value<String?>? reviewedBy,
    Value<DateTime?>? reviewedAt,
    Value<int>? rowid,
  }) {
    return SongsCompanion(
      id: id ?? this.id,
      libraryId: libraryId ?? this.libraryId,
      chordproSource: chordproSource ?? this.chordproSource,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      subtitle: subtitle ?? this.subtitle,
      songKey: songKey ?? this.songKey,
      tempo: tempo ?? this.tempo,
      sequence: sequence ?? this.sequence,
      sortTitle: sortTitle ?? this.sortTitle,
      sortArtist: sortArtist ?? this.sortArtist,
      searchText: searchText ?? this.searchText,
      chordproProblems: chordproProblems ?? this.chordproProblems,
      chordproConversions: chordproConversions ?? this.chordproConversions,
      tags: tags ?? this.tags,
      createdBy: createdBy ?? this.createdBy,
      updatedBy: updatedBy ?? this.updatedBy,
      revision: revision ?? this.revision,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
      deletedAt: deletedAt ?? this.deletedAt,
      purged: purged ?? this.purged,
      workId: workId ?? this.workId,
      language: language ?? this.language,
      versionLabel: versionLabel ?? this.versionLabel,
      detectedLanguage: detectedLanguage ?? this.detectedLanguage,
      createdAt: createdAt ?? this.createdAt,
      reviewState: reviewState ?? this.reviewState,
      reviewReason: reviewReason ?? this.reviewReason,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (libraryId.present) {
      map['library_id'] = Variable<String>(libraryId.value);
    }
    if (chordproSource.present) {
      map['chordpro_source'] = Variable<String>(chordproSource.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (artist.present) {
      map['artist'] = Variable<String>(artist.value);
    }
    if (subtitle.present) {
      map['subtitle'] = Variable<String>(subtitle.value);
    }
    if (songKey.present) {
      map['song_key'] = Variable<String>(songKey.value);
    }
    if (tempo.present) {
      map['tempo'] = Variable<int>(tempo.value);
    }
    if (sequence.present) {
      map['sequence'] = Variable<String>(sequence.value);
    }
    if (sortTitle.present) {
      map['sort_title'] = Variable<String>(sortTitle.value);
    }
    if (sortArtist.present) {
      map['sort_artist'] = Variable<String>(sortArtist.value);
    }
    if (searchText.present) {
      map['search_text'] = Variable<String>(searchText.value);
    }
    if (chordproProblems.present) {
      map['chordpro_problems'] = Variable<int>(chordproProblems.value);
    }
    if (chordproConversions.present) {
      map['chordpro_conversions'] = Variable<int>(chordproConversions.value);
    }
    if (tags.present) {
      map['tags'] = Variable<String>(tags.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (updatedBy.present) {
      map['updated_by'] = Variable<String>(updatedBy.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (purged.present) {
      map['purged'] = Variable<bool>(purged.value);
    }
    if (workId.present) {
      map['work_id'] = Variable<String>(workId.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (versionLabel.present) {
      map['version_label'] = Variable<String>(versionLabel.value);
    }
    if (detectedLanguage.present) {
      map['detected_language'] = Variable<String>(detectedLanguage.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (reviewState.present) {
      map['review_state'] = Variable<String>(reviewState.value);
    }
    if (reviewReason.present) {
      map['review_reason'] = Variable<String>(reviewReason.value);
    }
    if (reviewedBy.present) {
      map['reviewed_by'] = Variable<String>(reviewedBy.value);
    }
    if (reviewedAt.present) {
      map['reviewed_at'] = Variable<DateTime>(reviewedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongsCompanion(')
          ..write('id: $id, ')
          ..write('libraryId: $libraryId, ')
          ..write('chordproSource: $chordproSource, ')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('subtitle: $subtitle, ')
          ..write('songKey: $songKey, ')
          ..write('tempo: $tempo, ')
          ..write('sequence: $sequence, ')
          ..write('sortTitle: $sortTitle, ')
          ..write('sortArtist: $sortArtist, ')
          ..write('searchText: $searchText, ')
          ..write('chordproProblems: $chordproProblems, ')
          ..write('chordproConversions: $chordproConversions, ')
          ..write('tags: $tags, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('revision: $revision, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deleted: $deleted, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('purged: $purged, ')
          ..write('workId: $workId, ')
          ..write('language: $language, ')
          ..write('versionLabel: $versionLabel, ')
          ..write('detectedLanguage: $detectedLanguage, ')
          ..write('createdAt: $createdAt, ')
          ..write('reviewState: $reviewState, ')
          ..write('reviewReason: $reviewReason, ')
          ..write('reviewedBy: $reviewedBy, ')
          ..write('reviewedAt: $reviewedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OrganizationsTable extends Organizations
    with TableInfo<$OrganizationsTable, OrganizationEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OrganizationsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  List<GeneratedColumn> get $columns => [id, name, revision, deleted];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'organizations';
  @override
  VerificationContext validateIntegrity(
    Insertable<OrganizationEntry> instance, {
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
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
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
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OrganizationEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OrganizationEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
    );
  }

  @override
  $OrganizationsTable createAlias(String alias) {
    return $OrganizationsTable(attachedDatabase, alias);
  }
}

class OrganizationEntry extends DataClass
    implements Insertable<OrganizationEntry> {
  final String id;
  final String name;
  final int revision;

  /// The organization is no longer available to this device.
  final bool deleted;
  const OrganizationEntry({
    required this.id,
    required this.name,
    required this.revision,
    required this.deleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['revision'] = Variable<int>(revision);
    map['deleted'] = Variable<bool>(deleted);
    return map;
  }

  OrganizationsCompanion toCompanion(bool nullToAbsent) {
    return OrganizationsCompanion(
      id: Value(id),
      name: Value(name),
      revision: Value(revision),
      deleted: Value(deleted),
    );
  }

  factory OrganizationEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OrganizationEntry(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      revision: serializer.fromJson<int>(json['revision']),
      deleted: serializer.fromJson<bool>(json['deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'revision': serializer.toJson<int>(revision),
      'deleted': serializer.toJson<bool>(deleted),
    };
  }

  OrganizationEntry copyWith({
    String? id,
    String? name,
    int? revision,
    bool? deleted,
  }) => OrganizationEntry(
    id: id ?? this.id,
    name: name ?? this.name,
    revision: revision ?? this.revision,
    deleted: deleted ?? this.deleted,
  );
  OrganizationEntry copyWithCompanion(OrganizationsCompanion data) {
    return OrganizationEntry(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      revision: data.revision.present ? data.revision.value : this.revision,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OrganizationEntry(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('revision: $revision, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, revision, deleted);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OrganizationEntry &&
          other.id == this.id &&
          other.name == this.name &&
          other.revision == this.revision &&
          other.deleted == this.deleted);
}

class OrganizationsCompanion extends UpdateCompanion<OrganizationEntry> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> revision;
  final Value<bool> deleted;
  final Value<int> rowid;
  const OrganizationsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.revision = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OrganizationsCompanion.insert({
    required String id,
    required String name,
    this.revision = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<OrganizationEntry> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? revision,
    Expression<bool>? deleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (revision != null) 'revision': revision,
      if (deleted != null) 'deleted': deleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OrganizationsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<int>? revision,
    Value<bool>? deleted,
    Value<int>? rowid,
  }) {
    return OrganizationsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      revision: revision ?? this.revision,
      deleted: deleted ?? this.deleted,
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
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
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
    return (StringBuffer('OrganizationsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('revision: $revision, ')
          ..write('deleted: $deleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OrgMembershipsTable extends OrgMemberships
    with TableInfo<$OrgMembershipsTable, OrgMembershipEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OrgMembershipsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _organizationIdMeta = const VerificationMeta(
    'organizationId',
  );
  @override
  late final GeneratedColumn<String> organizationId = GeneratedColumn<String>(
    'organization_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES organizations (id)',
    ),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userNameMeta = const VerificationMeta(
    'userName',
  );
  @override
  late final GeneratedColumn<String> userName = GeneratedColumn<String>(
    'user_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _userEmailMeta = const VerificationMeta(
    'userEmail',
  );
  @override
  late final GeneratedColumn<String> userEmail = GeneratedColumn<String>(
    'user_email',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userFirstNameMeta = const VerificationMeta(
    'userFirstName',
  );
  @override
  late final GeneratedColumn<String> userFirstName = GeneratedColumn<String>(
    'user_first_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _userLastNameMeta = const VerificationMeta(
    'userLastName',
  );
  @override
  late final GeneratedColumn<String> userLastName = GeneratedColumn<String>(
    'user_last_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _userNicknameMeta = const VerificationMeta(
    'userNickname',
  );
  @override
  late final GeneratedColumn<String> userNickname = GeneratedColumn<String>(
    'user_nickname',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  late final GeneratedColumnWithTypeConverter<OrgRole, String> role =
      GeneratedColumn<String>(
        'role',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<OrgRole>($OrgMembershipsTable.$converterrole);
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    organizationId,
    userId,
    userName,
    userEmail,
    userFirstName,
    userLastName,
    userNickname,
    role,
    revision,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'org_memberships';
  @override
  VerificationContext validateIntegrity(
    Insertable<OrgMembershipEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('organization_id')) {
      context.handle(
        _organizationIdMeta,
        organizationId.isAcceptableOrUnknown(
          data['organization_id']!,
          _organizationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_organizationIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('user_name')) {
      context.handle(
        _userNameMeta,
        userName.isAcceptableOrUnknown(data['user_name']!, _userNameMeta),
      );
    }
    if (data.containsKey('user_email')) {
      context.handle(
        _userEmailMeta,
        userEmail.isAcceptableOrUnknown(data['user_email']!, _userEmailMeta),
      );
    }
    if (data.containsKey('user_first_name')) {
      context.handle(
        _userFirstNameMeta,
        userFirstName.isAcceptableOrUnknown(
          data['user_first_name']!,
          _userFirstNameMeta,
        ),
      );
    }
    if (data.containsKey('user_last_name')) {
      context.handle(
        _userLastNameMeta,
        userLastName.isAcceptableOrUnknown(
          data['user_last_name']!,
          _userLastNameMeta,
        ),
      );
    }
    if (data.containsKey('user_nickname')) {
      context.handle(
        _userNicknameMeta,
        userNickname.isAcceptableOrUnknown(
          data['user_nickname']!,
          _userNicknameMeta,
        ),
      );
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OrgMembershipEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OrgMembershipEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      organizationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}organization_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      userName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_name'],
      )!,
      userEmail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_email'],
      ),
      userFirstName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_first_name'],
      )!,
      userLastName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_last_name'],
      )!,
      userNickname: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_nickname'],
      )!,
      role: $OrgMembershipsTable.$converterrole.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}role'],
        )!,
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
    );
  }

  @override
  $OrgMembershipsTable createAlias(String alias) {
    return $OrgMembershipsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<OrgRole, String, String> $converterrole =
      const EnumNameConverter<OrgRole>(OrgRole.values);
}

class OrgMembershipEntry extends DataClass
    implements Insertable<OrgMembershipEntry> {
  final String id;
  final String organizationId;
  final String userId;
  final String userName;
  final String? userEmail;

  /// First name, last name and nickname of the user (ADR-0062, schema 40);
  /// [userName] stays the single name of older servers.
  final String userFirstName;
  final String userLastName;
  final String userNickname;

  /// Stored by name, so schema 11 kept the values of [BandRole] it had
  /// before (`admin`, `member`) and added `librarian` (ADR-0023).
  final OrgRole role;
  final int revision;
  const OrgMembershipEntry({
    required this.id,
    required this.organizationId,
    required this.userId,
    required this.userName,
    this.userEmail,
    required this.userFirstName,
    required this.userLastName,
    required this.userNickname,
    required this.role,
    required this.revision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['organization_id'] = Variable<String>(organizationId);
    map['user_id'] = Variable<String>(userId);
    map['user_name'] = Variable<String>(userName);
    if (!nullToAbsent || userEmail != null) {
      map['user_email'] = Variable<String>(userEmail);
    }
    map['user_first_name'] = Variable<String>(userFirstName);
    map['user_last_name'] = Variable<String>(userLastName);
    map['user_nickname'] = Variable<String>(userNickname);
    {
      map['role'] = Variable<String>(
        $OrgMembershipsTable.$converterrole.toSql(role),
      );
    }
    map['revision'] = Variable<int>(revision);
    return map;
  }

  OrgMembershipsCompanion toCompanion(bool nullToAbsent) {
    return OrgMembershipsCompanion(
      id: Value(id),
      organizationId: Value(organizationId),
      userId: Value(userId),
      userName: Value(userName),
      userEmail: userEmail == null && nullToAbsent
          ? const Value.absent()
          : Value(userEmail),
      userFirstName: Value(userFirstName),
      userLastName: Value(userLastName),
      userNickname: Value(userNickname),
      role: Value(role),
      revision: Value(revision),
    );
  }

  factory OrgMembershipEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OrgMembershipEntry(
      id: serializer.fromJson<String>(json['id']),
      organizationId: serializer.fromJson<String>(json['organizationId']),
      userId: serializer.fromJson<String>(json['userId']),
      userName: serializer.fromJson<String>(json['userName']),
      userEmail: serializer.fromJson<String?>(json['userEmail']),
      userFirstName: serializer.fromJson<String>(json['userFirstName']),
      userLastName: serializer.fromJson<String>(json['userLastName']),
      userNickname: serializer.fromJson<String>(json['userNickname']),
      role: $OrgMembershipsTable.$converterrole.fromJson(
        serializer.fromJson<String>(json['role']),
      ),
      revision: serializer.fromJson<int>(json['revision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'organizationId': serializer.toJson<String>(organizationId),
      'userId': serializer.toJson<String>(userId),
      'userName': serializer.toJson<String>(userName),
      'userEmail': serializer.toJson<String?>(userEmail),
      'userFirstName': serializer.toJson<String>(userFirstName),
      'userLastName': serializer.toJson<String>(userLastName),
      'userNickname': serializer.toJson<String>(userNickname),
      'role': serializer.toJson<String>(
        $OrgMembershipsTable.$converterrole.toJson(role),
      ),
      'revision': serializer.toJson<int>(revision),
    };
  }

  OrgMembershipEntry copyWith({
    String? id,
    String? organizationId,
    String? userId,
    String? userName,
    Value<String?> userEmail = const Value.absent(),
    String? userFirstName,
    String? userLastName,
    String? userNickname,
    OrgRole? role,
    int? revision,
  }) => OrgMembershipEntry(
    id: id ?? this.id,
    organizationId: organizationId ?? this.organizationId,
    userId: userId ?? this.userId,
    userName: userName ?? this.userName,
    userEmail: userEmail.present ? userEmail.value : this.userEmail,
    userFirstName: userFirstName ?? this.userFirstName,
    userLastName: userLastName ?? this.userLastName,
    userNickname: userNickname ?? this.userNickname,
    role: role ?? this.role,
    revision: revision ?? this.revision,
  );
  OrgMembershipEntry copyWithCompanion(OrgMembershipsCompanion data) {
    return OrgMembershipEntry(
      id: data.id.present ? data.id.value : this.id,
      organizationId: data.organizationId.present
          ? data.organizationId.value
          : this.organizationId,
      userId: data.userId.present ? data.userId.value : this.userId,
      userName: data.userName.present ? data.userName.value : this.userName,
      userEmail: data.userEmail.present ? data.userEmail.value : this.userEmail,
      userFirstName: data.userFirstName.present
          ? data.userFirstName.value
          : this.userFirstName,
      userLastName: data.userLastName.present
          ? data.userLastName.value
          : this.userLastName,
      userNickname: data.userNickname.present
          ? data.userNickname.value
          : this.userNickname,
      role: data.role.present ? data.role.value : this.role,
      revision: data.revision.present ? data.revision.value : this.revision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OrgMembershipEntry(')
          ..write('id: $id, ')
          ..write('organizationId: $organizationId, ')
          ..write('userId: $userId, ')
          ..write('userName: $userName, ')
          ..write('userEmail: $userEmail, ')
          ..write('userFirstName: $userFirstName, ')
          ..write('userLastName: $userLastName, ')
          ..write('userNickname: $userNickname, ')
          ..write('role: $role, ')
          ..write('revision: $revision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    organizationId,
    userId,
    userName,
    userEmail,
    userFirstName,
    userLastName,
    userNickname,
    role,
    revision,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OrgMembershipEntry &&
          other.id == this.id &&
          other.organizationId == this.organizationId &&
          other.userId == this.userId &&
          other.userName == this.userName &&
          other.userEmail == this.userEmail &&
          other.userFirstName == this.userFirstName &&
          other.userLastName == this.userLastName &&
          other.userNickname == this.userNickname &&
          other.role == this.role &&
          other.revision == this.revision);
}

class OrgMembershipsCompanion extends UpdateCompanion<OrgMembershipEntry> {
  final Value<String> id;
  final Value<String> organizationId;
  final Value<String> userId;
  final Value<String> userName;
  final Value<String?> userEmail;
  final Value<String> userFirstName;
  final Value<String> userLastName;
  final Value<String> userNickname;
  final Value<OrgRole> role;
  final Value<int> revision;
  final Value<int> rowid;
  const OrgMembershipsCompanion({
    this.id = const Value.absent(),
    this.organizationId = const Value.absent(),
    this.userId = const Value.absent(),
    this.userName = const Value.absent(),
    this.userEmail = const Value.absent(),
    this.userFirstName = const Value.absent(),
    this.userLastName = const Value.absent(),
    this.userNickname = const Value.absent(),
    this.role = const Value.absent(),
    this.revision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OrgMembershipsCompanion.insert({
    required String id,
    required String organizationId,
    required String userId,
    this.userName = const Value.absent(),
    this.userEmail = const Value.absent(),
    this.userFirstName = const Value.absent(),
    this.userLastName = const Value.absent(),
    this.userNickname = const Value.absent(),
    required OrgRole role,
    this.revision = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       organizationId = Value(organizationId),
       userId = Value(userId),
       role = Value(role);
  static Insertable<OrgMembershipEntry> custom({
    Expression<String>? id,
    Expression<String>? organizationId,
    Expression<String>? userId,
    Expression<String>? userName,
    Expression<String>? userEmail,
    Expression<String>? userFirstName,
    Expression<String>? userLastName,
    Expression<String>? userNickname,
    Expression<String>? role,
    Expression<int>? revision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (organizationId != null) 'organization_id': organizationId,
      if (userId != null) 'user_id': userId,
      if (userName != null) 'user_name': userName,
      if (userEmail != null) 'user_email': userEmail,
      if (userFirstName != null) 'user_first_name': userFirstName,
      if (userLastName != null) 'user_last_name': userLastName,
      if (userNickname != null) 'user_nickname': userNickname,
      if (role != null) 'role': role,
      if (revision != null) 'revision': revision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OrgMembershipsCompanion copyWith({
    Value<String>? id,
    Value<String>? organizationId,
    Value<String>? userId,
    Value<String>? userName,
    Value<String?>? userEmail,
    Value<String>? userFirstName,
    Value<String>? userLastName,
    Value<String>? userNickname,
    Value<OrgRole>? role,
    Value<int>? revision,
    Value<int>? rowid,
  }) {
    return OrgMembershipsCompanion(
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      userFirstName: userFirstName ?? this.userFirstName,
      userLastName: userLastName ?? this.userLastName,
      userNickname: userNickname ?? this.userNickname,
      role: role ?? this.role,
      revision: revision ?? this.revision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (organizationId.present) {
      map['organization_id'] = Variable<String>(organizationId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (userName.present) {
      map['user_name'] = Variable<String>(userName.value);
    }
    if (userEmail.present) {
      map['user_email'] = Variable<String>(userEmail.value);
    }
    if (userFirstName.present) {
      map['user_first_name'] = Variable<String>(userFirstName.value);
    }
    if (userLastName.present) {
      map['user_last_name'] = Variable<String>(userLastName.value);
    }
    if (userNickname.present) {
      map['user_nickname'] = Variable<String>(userNickname.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(
        $OrgMembershipsTable.$converterrole.toSql(role.value),
      );
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OrgMembershipsCompanion(')
          ..write('id: $id, ')
          ..write('organizationId: $organizationId, ')
          ..write('userId: $userId, ')
          ..write('userName: $userName, ')
          ..write('userEmail: $userEmail, ')
          ..write('userFirstName: $userFirstName, ')
          ..write('userLastName: $userLastName, ')
          ..write('userNickname: $userNickname, ')
          ..write('role: $role, ')
          ..write('revision: $revision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BandsTable extends Bands with TableInfo<$BandsTable, BandEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BandsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _organizationIdMeta = const VerificationMeta(
    'organizationId',
  );
  @override
  late final GeneratedColumn<String> organizationId = GeneratedColumn<String>(
    'organization_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES organizations (id)',
    ),
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  static const VerificationMeta _staleAfterMonthsMeta = const VerificationMeta(
    'staleAfterMonths',
  );
  @override
  late final GeneratedColumn<int> staleAfterMonths = GeneratedColumn<int>(
    'stale_after_months',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _substituteMeta = const VerificationMeta(
    'substitute',
  );
  @override
  late final GeneratedColumn<bool> substitute = GeneratedColumn<bool>(
    'substitute',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("substitute" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    organizationId,
    revision,
    deleted,
    staleAfterMonths,
    substitute,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bands';
  @override
  VerificationContext validateIntegrity(
    Insertable<BandEntry> instance, {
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
    if (data.containsKey('organization_id')) {
      context.handle(
        _organizationIdMeta,
        organizationId.isAcceptableOrUnknown(
          data['organization_id']!,
          _organizationIdMeta,
        ),
      );
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('stale_after_months')) {
      context.handle(
        _staleAfterMonthsMeta,
        staleAfterMonths.isAcceptableOrUnknown(
          data['stale_after_months']!,
          _staleAfterMonthsMeta,
        ),
      );
    }
    if (data.containsKey('substitute')) {
      context.handle(
        _substituteMeta,
        substitute.isAcceptableOrUnknown(data['substitute']!, _substituteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BandEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BandEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      organizationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}organization_id'],
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      staleAfterMonths: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}stale_after_months'],
      )!,
      substitute: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}substitute'],
      )!,
    );
  }

  @override
  $BandsTable createAlias(String alias) {
    return $BandsTable(attachedDatabase, alias);
  }
}

class BandEntry extends DataClass implements Insertable<BandEntry> {
  final String id;
  final String name;

  /// Organization of the band; null for the local library (schema 4).
  final String? organizationId;

  /// Server revision (ADR-0015); 0 for the local library (schema 4).
  final int revision;

  /// The band is no longer available to this device (schema 4).
  final bool deleted;

  /// Months after which a song counts as not played for a while
  /// (ADR-0046); 0 = the default (schema 25).
  final int staleAfterMonths;

  /// This device has the band only through the lineups of some of its sets
  /// (ADR-0061, schema 38), for the accounts in [SubstituteBands]: no
  /// account of the device sees it as a member or organization admin. Its
  /// sets and arrangements come from the lineup route and are replaced at
  /// every sync; it has no member list.
  final bool substitute;
  const BandEntry({
    required this.id,
    required this.name,
    this.organizationId,
    required this.revision,
    required this.deleted,
    required this.staleAfterMonths,
    required this.substitute,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || organizationId != null) {
      map['organization_id'] = Variable<String>(organizationId);
    }
    map['revision'] = Variable<int>(revision);
    map['deleted'] = Variable<bool>(deleted);
    map['stale_after_months'] = Variable<int>(staleAfterMonths);
    map['substitute'] = Variable<bool>(substitute);
    return map;
  }

  BandsCompanion toCompanion(bool nullToAbsent) {
    return BandsCompanion(
      id: Value(id),
      name: Value(name),
      organizationId: organizationId == null && nullToAbsent
          ? const Value.absent()
          : Value(organizationId),
      revision: Value(revision),
      deleted: Value(deleted),
      staleAfterMonths: Value(staleAfterMonths),
      substitute: Value(substitute),
    );
  }

  factory BandEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BandEntry(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      organizationId: serializer.fromJson<String?>(json['organizationId']),
      revision: serializer.fromJson<int>(json['revision']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      staleAfterMonths: serializer.fromJson<int>(json['staleAfterMonths']),
      substitute: serializer.fromJson<bool>(json['substitute']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'organizationId': serializer.toJson<String?>(organizationId),
      'revision': serializer.toJson<int>(revision),
      'deleted': serializer.toJson<bool>(deleted),
      'staleAfterMonths': serializer.toJson<int>(staleAfterMonths),
      'substitute': serializer.toJson<bool>(substitute),
    };
  }

  BandEntry copyWith({
    String? id,
    String? name,
    Value<String?> organizationId = const Value.absent(),
    int? revision,
    bool? deleted,
    int? staleAfterMonths,
    bool? substitute,
  }) => BandEntry(
    id: id ?? this.id,
    name: name ?? this.name,
    organizationId: organizationId.present
        ? organizationId.value
        : this.organizationId,
    revision: revision ?? this.revision,
    deleted: deleted ?? this.deleted,
    staleAfterMonths: staleAfterMonths ?? this.staleAfterMonths,
    substitute: substitute ?? this.substitute,
  );
  BandEntry copyWithCompanion(BandsCompanion data) {
    return BandEntry(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      organizationId: data.organizationId.present
          ? data.organizationId.value
          : this.organizationId,
      revision: data.revision.present ? data.revision.value : this.revision,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      staleAfterMonths: data.staleAfterMonths.present
          ? data.staleAfterMonths.value
          : this.staleAfterMonths,
      substitute: data.substitute.present
          ? data.substitute.value
          : this.substitute,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BandEntry(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('organizationId: $organizationId, ')
          ..write('revision: $revision, ')
          ..write('deleted: $deleted, ')
          ..write('staleAfterMonths: $staleAfterMonths, ')
          ..write('substitute: $substitute')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    organizationId,
    revision,
    deleted,
    staleAfterMonths,
    substitute,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BandEntry &&
          other.id == this.id &&
          other.name == this.name &&
          other.organizationId == this.organizationId &&
          other.revision == this.revision &&
          other.deleted == this.deleted &&
          other.staleAfterMonths == this.staleAfterMonths &&
          other.substitute == this.substitute);
}

class BandsCompanion extends UpdateCompanion<BandEntry> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> organizationId;
  final Value<int> revision;
  final Value<bool> deleted;
  final Value<int> staleAfterMonths;
  final Value<bool> substitute;
  final Value<int> rowid;
  const BandsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.organizationId = const Value.absent(),
    this.revision = const Value.absent(),
    this.deleted = const Value.absent(),
    this.staleAfterMonths = const Value.absent(),
    this.substitute = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BandsCompanion.insert({
    required String id,
    required String name,
    this.organizationId = const Value.absent(),
    this.revision = const Value.absent(),
    this.deleted = const Value.absent(),
    this.staleAfterMonths = const Value.absent(),
    this.substitute = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<BandEntry> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? organizationId,
    Expression<int>? revision,
    Expression<bool>? deleted,
    Expression<int>? staleAfterMonths,
    Expression<bool>? substitute,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (organizationId != null) 'organization_id': organizationId,
      if (revision != null) 'revision': revision,
      if (deleted != null) 'deleted': deleted,
      if (staleAfterMonths != null) 'stale_after_months': staleAfterMonths,
      if (substitute != null) 'substitute': substitute,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BandsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? organizationId,
    Value<int>? revision,
    Value<bool>? deleted,
    Value<int>? staleAfterMonths,
    Value<bool>? substitute,
    Value<int>? rowid,
  }) {
    return BandsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      organizationId: organizationId ?? this.organizationId,
      revision: revision ?? this.revision,
      deleted: deleted ?? this.deleted,
      staleAfterMonths: staleAfterMonths ?? this.staleAfterMonths,
      substitute: substitute ?? this.substitute,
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
    if (organizationId.present) {
      map['organization_id'] = Variable<String>(organizationId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (staleAfterMonths.present) {
      map['stale_after_months'] = Variable<int>(staleAfterMonths.value);
    }
    if (substitute.present) {
      map['substitute'] = Variable<bool>(substitute.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BandsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('organizationId: $organizationId, ')
          ..write('revision: $revision, ')
          ..write('deleted: $deleted, ')
          ..write('staleAfterMonths: $staleAfterMonths, ')
          ..write('substitute: $substitute, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MembershipsTable extends Memberships
    with TableInfo<$MembershipsTable, MembershipEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MembershipsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bandIdMeta = const VerificationMeta('bandId');
  @override
  late final GeneratedColumn<String> bandId = GeneratedColumn<String>(
    'band_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES bands (id)',
    ),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userNameMeta = const VerificationMeta(
    'userName',
  );
  @override
  late final GeneratedColumn<String> userName = GeneratedColumn<String>(
    'user_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _userEmailMeta = const VerificationMeta(
    'userEmail',
  );
  @override
  late final GeneratedColumn<String> userEmail = GeneratedColumn<String>(
    'user_email',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userFirstNameMeta = const VerificationMeta(
    'userFirstName',
  );
  @override
  late final GeneratedColumn<String> userFirstName = GeneratedColumn<String>(
    'user_first_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _userLastNameMeta = const VerificationMeta(
    'userLastName',
  );
  @override
  late final GeneratedColumn<String> userLastName = GeneratedColumn<String>(
    'user_last_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _userNicknameMeta = const VerificationMeta(
    'userNickname',
  );
  @override
  late final GeneratedColumn<String> userNickname = GeneratedColumn<String>(
    'user_nickname',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  late final GeneratedColumnWithTypeConverter<BandRole, String> role =
      GeneratedColumn<String>(
        'role',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<BandRole>($MembershipsTable.$converterrole);
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bandId,
    userId,
    userName,
    userEmail,
    userFirstName,
    userLastName,
    userNickname,
    role,
    revision,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'memberships';
  @override
  VerificationContext validateIntegrity(
    Insertable<MembershipEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('band_id')) {
      context.handle(
        _bandIdMeta,
        bandId.isAcceptableOrUnknown(data['band_id']!, _bandIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bandIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('user_name')) {
      context.handle(
        _userNameMeta,
        userName.isAcceptableOrUnknown(data['user_name']!, _userNameMeta),
      );
    }
    if (data.containsKey('user_email')) {
      context.handle(
        _userEmailMeta,
        userEmail.isAcceptableOrUnknown(data['user_email']!, _userEmailMeta),
      );
    }
    if (data.containsKey('user_first_name')) {
      context.handle(
        _userFirstNameMeta,
        userFirstName.isAcceptableOrUnknown(
          data['user_first_name']!,
          _userFirstNameMeta,
        ),
      );
    }
    if (data.containsKey('user_last_name')) {
      context.handle(
        _userLastNameMeta,
        userLastName.isAcceptableOrUnknown(
          data['user_last_name']!,
          _userLastNameMeta,
        ),
      );
    }
    if (data.containsKey('user_nickname')) {
      context.handle(
        _userNicknameMeta,
        userNickname.isAcceptableOrUnknown(
          data['user_nickname']!,
          _userNicknameMeta,
        ),
      );
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MembershipEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MembershipEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      bandId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}band_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      userName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_name'],
      )!,
      userEmail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_email'],
      ),
      userFirstName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_first_name'],
      )!,
      userLastName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_last_name'],
      )!,
      userNickname: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_nickname'],
      )!,
      role: $MembershipsTable.$converterrole.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}role'],
        )!,
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
    );
  }

  @override
  $MembershipsTable createAlias(String alias) {
    return $MembershipsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<BandRole, String, String> $converterrole =
      const EnumNameConverter<BandRole>(BandRole.values);
}

class MembershipEntry extends DataClass implements Insertable<MembershipEntry> {
  final String id;
  final String bandId;
  final String userId;

  /// Name of the user at the time of the last refresh.
  final String userName;
  final String? userEmail;

  /// First name, last name and nickname of the user (ADR-0062, schema 40);
  /// [userName] stays the single name of older servers.
  final String userFirstName;
  final String userLastName;
  final String userNickname;
  final BandRole role;
  final int revision;
  const MembershipEntry({
    required this.id,
    required this.bandId,
    required this.userId,
    required this.userName,
    this.userEmail,
    required this.userFirstName,
    required this.userLastName,
    required this.userNickname,
    required this.role,
    required this.revision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['band_id'] = Variable<String>(bandId);
    map['user_id'] = Variable<String>(userId);
    map['user_name'] = Variable<String>(userName);
    if (!nullToAbsent || userEmail != null) {
      map['user_email'] = Variable<String>(userEmail);
    }
    map['user_first_name'] = Variable<String>(userFirstName);
    map['user_last_name'] = Variable<String>(userLastName);
    map['user_nickname'] = Variable<String>(userNickname);
    {
      map['role'] = Variable<String>(
        $MembershipsTable.$converterrole.toSql(role),
      );
    }
    map['revision'] = Variable<int>(revision);
    return map;
  }

  MembershipsCompanion toCompanion(bool nullToAbsent) {
    return MembershipsCompanion(
      id: Value(id),
      bandId: Value(bandId),
      userId: Value(userId),
      userName: Value(userName),
      userEmail: userEmail == null && nullToAbsent
          ? const Value.absent()
          : Value(userEmail),
      userFirstName: Value(userFirstName),
      userLastName: Value(userLastName),
      userNickname: Value(userNickname),
      role: Value(role),
      revision: Value(revision),
    );
  }

  factory MembershipEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MembershipEntry(
      id: serializer.fromJson<String>(json['id']),
      bandId: serializer.fromJson<String>(json['bandId']),
      userId: serializer.fromJson<String>(json['userId']),
      userName: serializer.fromJson<String>(json['userName']),
      userEmail: serializer.fromJson<String?>(json['userEmail']),
      userFirstName: serializer.fromJson<String>(json['userFirstName']),
      userLastName: serializer.fromJson<String>(json['userLastName']),
      userNickname: serializer.fromJson<String>(json['userNickname']),
      role: $MembershipsTable.$converterrole.fromJson(
        serializer.fromJson<String>(json['role']),
      ),
      revision: serializer.fromJson<int>(json['revision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bandId': serializer.toJson<String>(bandId),
      'userId': serializer.toJson<String>(userId),
      'userName': serializer.toJson<String>(userName),
      'userEmail': serializer.toJson<String?>(userEmail),
      'userFirstName': serializer.toJson<String>(userFirstName),
      'userLastName': serializer.toJson<String>(userLastName),
      'userNickname': serializer.toJson<String>(userNickname),
      'role': serializer.toJson<String>(
        $MembershipsTable.$converterrole.toJson(role),
      ),
      'revision': serializer.toJson<int>(revision),
    };
  }

  MembershipEntry copyWith({
    String? id,
    String? bandId,
    String? userId,
    String? userName,
    Value<String?> userEmail = const Value.absent(),
    String? userFirstName,
    String? userLastName,
    String? userNickname,
    BandRole? role,
    int? revision,
  }) => MembershipEntry(
    id: id ?? this.id,
    bandId: bandId ?? this.bandId,
    userId: userId ?? this.userId,
    userName: userName ?? this.userName,
    userEmail: userEmail.present ? userEmail.value : this.userEmail,
    userFirstName: userFirstName ?? this.userFirstName,
    userLastName: userLastName ?? this.userLastName,
    userNickname: userNickname ?? this.userNickname,
    role: role ?? this.role,
    revision: revision ?? this.revision,
  );
  MembershipEntry copyWithCompanion(MembershipsCompanion data) {
    return MembershipEntry(
      id: data.id.present ? data.id.value : this.id,
      bandId: data.bandId.present ? data.bandId.value : this.bandId,
      userId: data.userId.present ? data.userId.value : this.userId,
      userName: data.userName.present ? data.userName.value : this.userName,
      userEmail: data.userEmail.present ? data.userEmail.value : this.userEmail,
      userFirstName: data.userFirstName.present
          ? data.userFirstName.value
          : this.userFirstName,
      userLastName: data.userLastName.present
          ? data.userLastName.value
          : this.userLastName,
      userNickname: data.userNickname.present
          ? data.userNickname.value
          : this.userNickname,
      role: data.role.present ? data.role.value : this.role,
      revision: data.revision.present ? data.revision.value : this.revision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MembershipEntry(')
          ..write('id: $id, ')
          ..write('bandId: $bandId, ')
          ..write('userId: $userId, ')
          ..write('userName: $userName, ')
          ..write('userEmail: $userEmail, ')
          ..write('userFirstName: $userFirstName, ')
          ..write('userLastName: $userLastName, ')
          ..write('userNickname: $userNickname, ')
          ..write('role: $role, ')
          ..write('revision: $revision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bandId,
    userId,
    userName,
    userEmail,
    userFirstName,
    userLastName,
    userNickname,
    role,
    revision,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MembershipEntry &&
          other.id == this.id &&
          other.bandId == this.bandId &&
          other.userId == this.userId &&
          other.userName == this.userName &&
          other.userEmail == this.userEmail &&
          other.userFirstName == this.userFirstName &&
          other.userLastName == this.userLastName &&
          other.userNickname == this.userNickname &&
          other.role == this.role &&
          other.revision == this.revision);
}

class MembershipsCompanion extends UpdateCompanion<MembershipEntry> {
  final Value<String> id;
  final Value<String> bandId;
  final Value<String> userId;
  final Value<String> userName;
  final Value<String?> userEmail;
  final Value<String> userFirstName;
  final Value<String> userLastName;
  final Value<String> userNickname;
  final Value<BandRole> role;
  final Value<int> revision;
  final Value<int> rowid;
  const MembershipsCompanion({
    this.id = const Value.absent(),
    this.bandId = const Value.absent(),
    this.userId = const Value.absent(),
    this.userName = const Value.absent(),
    this.userEmail = const Value.absent(),
    this.userFirstName = const Value.absent(),
    this.userLastName = const Value.absent(),
    this.userNickname = const Value.absent(),
    this.role = const Value.absent(),
    this.revision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MembershipsCompanion.insert({
    required String id,
    required String bandId,
    required String userId,
    this.userName = const Value.absent(),
    this.userEmail = const Value.absent(),
    this.userFirstName = const Value.absent(),
    this.userLastName = const Value.absent(),
    this.userNickname = const Value.absent(),
    required BandRole role,
    this.revision = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       bandId = Value(bandId),
       userId = Value(userId),
       role = Value(role);
  static Insertable<MembershipEntry> custom({
    Expression<String>? id,
    Expression<String>? bandId,
    Expression<String>? userId,
    Expression<String>? userName,
    Expression<String>? userEmail,
    Expression<String>? userFirstName,
    Expression<String>? userLastName,
    Expression<String>? userNickname,
    Expression<String>? role,
    Expression<int>? revision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bandId != null) 'band_id': bandId,
      if (userId != null) 'user_id': userId,
      if (userName != null) 'user_name': userName,
      if (userEmail != null) 'user_email': userEmail,
      if (userFirstName != null) 'user_first_name': userFirstName,
      if (userLastName != null) 'user_last_name': userLastName,
      if (userNickname != null) 'user_nickname': userNickname,
      if (role != null) 'role': role,
      if (revision != null) 'revision': revision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MembershipsCompanion copyWith({
    Value<String>? id,
    Value<String>? bandId,
    Value<String>? userId,
    Value<String>? userName,
    Value<String?>? userEmail,
    Value<String>? userFirstName,
    Value<String>? userLastName,
    Value<String>? userNickname,
    Value<BandRole>? role,
    Value<int>? revision,
    Value<int>? rowid,
  }) {
    return MembershipsCompanion(
      id: id ?? this.id,
      bandId: bandId ?? this.bandId,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      userFirstName: userFirstName ?? this.userFirstName,
      userLastName: userLastName ?? this.userLastName,
      userNickname: userNickname ?? this.userNickname,
      role: role ?? this.role,
      revision: revision ?? this.revision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bandId.present) {
      map['band_id'] = Variable<String>(bandId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (userName.present) {
      map['user_name'] = Variable<String>(userName.value);
    }
    if (userEmail.present) {
      map['user_email'] = Variable<String>(userEmail.value);
    }
    if (userFirstName.present) {
      map['user_first_name'] = Variable<String>(userFirstName.value);
    }
    if (userLastName.present) {
      map['user_last_name'] = Variable<String>(userLastName.value);
    }
    if (userNickname.present) {
      map['user_nickname'] = Variable<String>(userNickname.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(
        $MembershipsTable.$converterrole.toSql(role.value),
      );
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MembershipsCompanion(')
          ..write('id: $id, ')
          ..write('bandId: $bandId, ')
          ..write('userId: $userId, ')
          ..write('userName: $userName, ')
          ..write('userEmail: $userEmail, ')
          ..write('userFirstName: $userFirstName, ')
          ..write('userLastName: $userLastName, ')
          ..write('userNickname: $userNickname, ')
          ..write('role: $role, ')
          ..write('revision: $revision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AttachmentsTable extends Attachments
    with TableInfo<$AttachmentsTable, AttachmentEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AttachmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<String> songId = GeneratedColumn<String>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id)',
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
  static const VerificationMeta _fileNameMeta = const VerificationMeta(
    'fileName',
  );
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'file_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteFileMeta = const VerificationMeta(
    'remoteFile',
  );
  @override
  late final GeneratedColumn<String> remoteFile = GeneratedColumn<String>(
    'remote_file',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pagesMeta = const VerificationMeta('pages');
  @override
  late final GeneratedColumn<int> pages = GeneratedColumn<int>(
    'pages',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _purgedMeta = const VerificationMeta('purged');
  @override
  late final GeneratedColumn<bool> purged = GeneratedColumn<bool>(
    'purged',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("purged" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<UploadRefusal?, String>
  uploadRefused = GeneratedColumn<String>(
    'upload_refused',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<UploadRefusal?>($AttachmentsTable.$converteruploadRefusedn);
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    songId,
    name,
    fileName,
    remoteFile,
    pages,
    sizeBytes,
    revision,
    updatedAt,
    deleted,
    deletedAt,
    purged,
    uploadRefused,
    ownerId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'attachments';
  @override
  VerificationContext validateIntegrity(
    Insertable<AttachmentEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    if (data.containsKey('remote_file')) {
      context.handle(
        _remoteFileMeta,
        remoteFile.isAcceptableOrUnknown(data['remote_file']!, _remoteFileMeta),
      );
    }
    if (data.containsKey('pages')) {
      context.handle(
        _pagesMeta,
        pages.isAcceptableOrUnknown(data['pages']!, _pagesMeta),
      );
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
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
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('purged')) {
      context.handle(
        _purgedMeta,
        purged.isAcceptableOrUnknown(data['purged']!, _purgedMeta),
      );
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AttachmentEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AttachmentEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
      remoteFile: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_file'],
      ),
      pages: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pages'],
      ),
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      purged: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}purged'],
      )!,
      uploadRefused: $AttachmentsTable.$converteruploadRefusedn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}upload_refused'],
        ),
      ),
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      ),
    );
  }

  @override
  $AttachmentsTable createAlias(String alias) {
    return $AttachmentsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<UploadRefusal, String, String>
  $converteruploadRefused = const EnumNameConverter<UploadRefusal>(
    UploadRefusal.values,
  );
  static JsonTypeConverter2<UploadRefusal?, String?, String?>
  $converteruploadRefusedn = JsonTypeConverter2.asNullable(
    $converteruploadRefused,
  );
}

class AttachmentEntry extends DataClass implements Insertable<AttachmentEntry> {
  final String id;
  final String songId;
  final String name;

  /// File name inside the attachment directory.
  final String fileName;

  /// Name of the file on the server, null until uploaded or for local-only
  /// attachments; a missing local file is downloaded with it (schema 6).
  final String? remoteFile;
  final int? pages;
  final int sizeBytes;
  final int revision;
  final DateTime updatedAt;
  final bool deleted;

  /// When the record was deleted, for the trash (ADR-0043, schema 21).
  final DateTime? deletedAt;

  /// The server purged the deleted record's content after 30 days
  /// (ADR-0043, schema 21): it is no longer in the trash.
  final bool purged;

  /// Why the server refused to take the new file (#1225, schema 43); null
  /// when it is on the server or not sent yet. A refused attachment stays
  /// on this device only and is not sent again until the person retries.
  final UploadRefusal? uploadRefused;

  /// The person whose personal PDF this is (ADR-0083, schema 57): their
  /// server user ID; null for an attachment of the song, which the band
  /// sees. Only the owner sees a personal PDF, also on a device with
  /// several accounts (ADR-0078).
  final String? ownerId;
  const AttachmentEntry({
    required this.id,
    required this.songId,
    required this.name,
    required this.fileName,
    this.remoteFile,
    this.pages,
    required this.sizeBytes,
    required this.revision,
    required this.updatedAt,
    required this.deleted,
    this.deletedAt,
    required this.purged,
    this.uploadRefused,
    this.ownerId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['song_id'] = Variable<String>(songId);
    map['name'] = Variable<String>(name);
    map['file_name'] = Variable<String>(fileName);
    if (!nullToAbsent || remoteFile != null) {
      map['remote_file'] = Variable<String>(remoteFile);
    }
    if (!nullToAbsent || pages != null) {
      map['pages'] = Variable<int>(pages);
    }
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['revision'] = Variable<int>(revision);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['deleted'] = Variable<bool>(deleted);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['purged'] = Variable<bool>(purged);
    if (!nullToAbsent || uploadRefused != null) {
      map['upload_refused'] = Variable<String>(
        $AttachmentsTable.$converteruploadRefusedn.toSql(uploadRefused),
      );
    }
    if (!nullToAbsent || ownerId != null) {
      map['owner_id'] = Variable<String>(ownerId);
    }
    return map;
  }

  AttachmentsCompanion toCompanion(bool nullToAbsent) {
    return AttachmentsCompanion(
      id: Value(id),
      songId: Value(songId),
      name: Value(name),
      fileName: Value(fileName),
      remoteFile: remoteFile == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteFile),
      pages: pages == null && nullToAbsent
          ? const Value.absent()
          : Value(pages),
      sizeBytes: Value(sizeBytes),
      revision: Value(revision),
      updatedAt: Value(updatedAt),
      deleted: Value(deleted),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      purged: Value(purged),
      uploadRefused: uploadRefused == null && nullToAbsent
          ? const Value.absent()
          : Value(uploadRefused),
      ownerId: ownerId == null && nullToAbsent
          ? const Value.absent()
          : Value(ownerId),
    );
  }

  factory AttachmentEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AttachmentEntry(
      id: serializer.fromJson<String>(json['id']),
      songId: serializer.fromJson<String>(json['songId']),
      name: serializer.fromJson<String>(json['name']),
      fileName: serializer.fromJson<String>(json['fileName']),
      remoteFile: serializer.fromJson<String?>(json['remoteFile']),
      pages: serializer.fromJson<int?>(json['pages']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      revision: serializer.fromJson<int>(json['revision']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      purged: serializer.fromJson<bool>(json['purged']),
      uploadRefused: $AttachmentsTable.$converteruploadRefusedn.fromJson(
        serializer.fromJson<String?>(json['uploadRefused']),
      ),
      ownerId: serializer.fromJson<String?>(json['ownerId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'songId': serializer.toJson<String>(songId),
      'name': serializer.toJson<String>(name),
      'fileName': serializer.toJson<String>(fileName),
      'remoteFile': serializer.toJson<String?>(remoteFile),
      'pages': serializer.toJson<int?>(pages),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'revision': serializer.toJson<int>(revision),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deleted': serializer.toJson<bool>(deleted),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'purged': serializer.toJson<bool>(purged),
      'uploadRefused': serializer.toJson<String?>(
        $AttachmentsTable.$converteruploadRefusedn.toJson(uploadRefused),
      ),
      'ownerId': serializer.toJson<String?>(ownerId),
    };
  }

  AttachmentEntry copyWith({
    String? id,
    String? songId,
    String? name,
    String? fileName,
    Value<String?> remoteFile = const Value.absent(),
    Value<int?> pages = const Value.absent(),
    int? sizeBytes,
    int? revision,
    DateTime? updatedAt,
    bool? deleted,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? purged,
    Value<UploadRefusal?> uploadRefused = const Value.absent(),
    Value<String?> ownerId = const Value.absent(),
  }) => AttachmentEntry(
    id: id ?? this.id,
    songId: songId ?? this.songId,
    name: name ?? this.name,
    fileName: fileName ?? this.fileName,
    remoteFile: remoteFile.present ? remoteFile.value : this.remoteFile,
    pages: pages.present ? pages.value : this.pages,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    revision: revision ?? this.revision,
    updatedAt: updatedAt ?? this.updatedAt,
    deleted: deleted ?? this.deleted,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    purged: purged ?? this.purged,
    uploadRefused: uploadRefused.present
        ? uploadRefused.value
        : this.uploadRefused,
    ownerId: ownerId.present ? ownerId.value : this.ownerId,
  );
  AttachmentEntry copyWithCompanion(AttachmentsCompanion data) {
    return AttachmentEntry(
      id: data.id.present ? data.id.value : this.id,
      songId: data.songId.present ? data.songId.value : this.songId,
      name: data.name.present ? data.name.value : this.name,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      remoteFile: data.remoteFile.present
          ? data.remoteFile.value
          : this.remoteFile,
      pages: data.pages.present ? data.pages.value : this.pages,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      revision: data.revision.present ? data.revision.value : this.revision,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      purged: data.purged.present ? data.purged.value : this.purged,
      uploadRefused: data.uploadRefused.present
          ? data.uploadRefused.value
          : this.uploadRefused,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AttachmentEntry(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('name: $name, ')
          ..write('fileName: $fileName, ')
          ..write('remoteFile: $remoteFile, ')
          ..write('pages: $pages, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('revision: $revision, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deleted: $deleted, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('purged: $purged, ')
          ..write('uploadRefused: $uploadRefused, ')
          ..write('ownerId: $ownerId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    songId,
    name,
    fileName,
    remoteFile,
    pages,
    sizeBytes,
    revision,
    updatedAt,
    deleted,
    deletedAt,
    purged,
    uploadRefused,
    ownerId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AttachmentEntry &&
          other.id == this.id &&
          other.songId == this.songId &&
          other.name == this.name &&
          other.fileName == this.fileName &&
          other.remoteFile == this.remoteFile &&
          other.pages == this.pages &&
          other.sizeBytes == this.sizeBytes &&
          other.revision == this.revision &&
          other.updatedAt == this.updatedAt &&
          other.deleted == this.deleted &&
          other.deletedAt == this.deletedAt &&
          other.purged == this.purged &&
          other.uploadRefused == this.uploadRefused &&
          other.ownerId == this.ownerId);
}

class AttachmentsCompanion extends UpdateCompanion<AttachmentEntry> {
  final Value<String> id;
  final Value<String> songId;
  final Value<String> name;
  final Value<String> fileName;
  final Value<String?> remoteFile;
  final Value<int?> pages;
  final Value<int> sizeBytes;
  final Value<int> revision;
  final Value<DateTime> updatedAt;
  final Value<bool> deleted;
  final Value<DateTime?> deletedAt;
  final Value<bool> purged;
  final Value<UploadRefusal?> uploadRefused;
  final Value<String?> ownerId;
  final Value<int> rowid;
  const AttachmentsCompanion({
    this.id = const Value.absent(),
    this.songId = const Value.absent(),
    this.name = const Value.absent(),
    this.fileName = const Value.absent(),
    this.remoteFile = const Value.absent(),
    this.pages = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.revision = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deleted = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.purged = const Value.absent(),
    this.uploadRefused = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AttachmentsCompanion.insert({
    required String id,
    required String songId,
    required String name,
    required String fileName,
    this.remoteFile = const Value.absent(),
    this.pages = const Value.absent(),
    required int sizeBytes,
    this.revision = const Value.absent(),
    required DateTime updatedAt,
    this.deleted = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.purged = const Value.absent(),
    this.uploadRefused = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       songId = Value(songId),
       name = Value(name),
       fileName = Value(fileName),
       sizeBytes = Value(sizeBytes),
       updatedAt = Value(updatedAt);
  static Insertable<AttachmentEntry> custom({
    Expression<String>? id,
    Expression<String>? songId,
    Expression<String>? name,
    Expression<String>? fileName,
    Expression<String>? remoteFile,
    Expression<int>? pages,
    Expression<int>? sizeBytes,
    Expression<int>? revision,
    Expression<DateTime>? updatedAt,
    Expression<bool>? deleted,
    Expression<DateTime>? deletedAt,
    Expression<bool>? purged,
    Expression<String>? uploadRefused,
    Expression<String>? ownerId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (songId != null) 'song_id': songId,
      if (name != null) 'name': name,
      if (fileName != null) 'file_name': fileName,
      if (remoteFile != null) 'remote_file': remoteFile,
      if (pages != null) 'pages': pages,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (revision != null) 'revision': revision,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deleted != null) 'deleted': deleted,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (purged != null) 'purged': purged,
      if (uploadRefused != null) 'upload_refused': uploadRefused,
      if (ownerId != null) 'owner_id': ownerId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AttachmentsCompanion copyWith({
    Value<String>? id,
    Value<String>? songId,
    Value<String>? name,
    Value<String>? fileName,
    Value<String?>? remoteFile,
    Value<int?>? pages,
    Value<int>? sizeBytes,
    Value<int>? revision,
    Value<DateTime>? updatedAt,
    Value<bool>? deleted,
    Value<DateTime?>? deletedAt,
    Value<bool>? purged,
    Value<UploadRefusal?>? uploadRefused,
    Value<String?>? ownerId,
    Value<int>? rowid,
  }) {
    return AttachmentsCompanion(
      id: id ?? this.id,
      songId: songId ?? this.songId,
      name: name ?? this.name,
      fileName: fileName ?? this.fileName,
      remoteFile: remoteFile ?? this.remoteFile,
      pages: pages ?? this.pages,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      revision: revision ?? this.revision,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
      deletedAt: deletedAt ?? this.deletedAt,
      purged: purged ?? this.purged,
      uploadRefused: uploadRefused ?? this.uploadRefused,
      ownerId: ownerId ?? this.ownerId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<String>(songId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (remoteFile.present) {
      map['remote_file'] = Variable<String>(remoteFile.value);
    }
    if (pages.present) {
      map['pages'] = Variable<int>(pages.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (purged.present) {
      map['purged'] = Variable<bool>(purged.value);
    }
    if (uploadRefused.present) {
      map['upload_refused'] = Variable<String>(
        $AttachmentsTable.$converteruploadRefusedn.toSql(uploadRefused.value),
      );
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AttachmentsCompanion(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('name: $name, ')
          ..write('fileName: $fileName, ')
          ..write('remoteFile: $remoteFile, ')
          ..write('pages: $pages, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('revision: $revision, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deleted: $deleted, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('purged: $purged, ')
          ..write('uploadRefused: $uploadRefused, ')
          ..write('ownerId: $ownerId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SetlistsTable extends Setlists
    with TableInfo<$SetlistsTable, SetlistEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SetlistsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bandIdMeta = const VerificationMeta('bandId');
  @override
  late final GeneratedColumn<String> bandId = GeneratedColumn<String>(
    'band_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES bands (id)',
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
  static const VerificationMeta _gigDateMeta = const VerificationMeta(
    'gigDate',
  );
  @override
  late final GeneratedColumn<DateTime> gigDate = GeneratedColumn<DateTime>(
    'gig_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _venueMeta = const VerificationMeta('venue');
  @override
  late final GeneratedColumn<String> venue = GeneratedColumn<String>(
    'venue',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _originMeta = const VerificationMeta('origin');
  @override
  late final GeneratedColumn<String> origin = GeneratedColumn<String>(
    'origin',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedByMeta = const VerificationMeta(
    'updatedBy',
  );
  @override
  late final GeneratedColumn<String> updatedBy = GeneratedColumn<String>(
    'updated_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _purgedMeta = const VerificationMeta('purged');
  @override
  late final GeneratedColumn<bool> purged = GeneratedColumn<bool>(
    'purged',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("purged" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> lineup =
      GeneratedColumn<String>(
        'lineup',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<List<String>>($SetlistsTable.$converterlineup);
  static const VerificationMeta _lineupCustomMeta = const VerificationMeta(
    'lineupCustom',
  );
  @override
  late final GeneratedColumn<bool> lineupCustom = GeneratedColumn<bool>(
    'lineup_custom',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("lineup_custom" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String>
  lineupContacts = GeneratedColumn<String>(
    'lineup_contacts',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  ).withConverter<List<String>>($SetlistsTable.$converterlineupContacts);
  @override
  late final GeneratedColumnWithTypeConverter<List<DateTime>, String>
  extraDates = GeneratedColumn<String>(
    'extra_dates',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  ).withConverter<List<DateTime>>($SetlistsTable.$converterextraDates);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bandId,
    name,
    gigDate,
    venue,
    origin,
    updatedBy,
    revision,
    updatedAt,
    deleted,
    deletedAt,
    purged,
    lineup,
    lineupCustom,
    lineupContacts,
    extraDates,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'setlists';
  @override
  VerificationContext validateIntegrity(
    Insertable<SetlistEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('band_id')) {
      context.handle(
        _bandIdMeta,
        bandId.isAcceptableOrUnknown(data['band_id']!, _bandIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bandIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('gig_date')) {
      context.handle(
        _gigDateMeta,
        gigDate.isAcceptableOrUnknown(data['gig_date']!, _gigDateMeta),
      );
    }
    if (data.containsKey('venue')) {
      context.handle(
        _venueMeta,
        venue.isAcceptableOrUnknown(data['venue']!, _venueMeta),
      );
    }
    if (data.containsKey('origin')) {
      context.handle(
        _originMeta,
        origin.isAcceptableOrUnknown(data['origin']!, _originMeta),
      );
    }
    if (data.containsKey('updated_by')) {
      context.handle(
        _updatedByMeta,
        updatedBy.isAcceptableOrUnknown(data['updated_by']!, _updatedByMeta),
      );
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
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
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('purged')) {
      context.handle(
        _purgedMeta,
        purged.isAcceptableOrUnknown(data['purged']!, _purgedMeta),
      );
    }
    if (data.containsKey('lineup_custom')) {
      context.handle(
        _lineupCustomMeta,
        lineupCustom.isAcceptableOrUnknown(
          data['lineup_custom']!,
          _lineupCustomMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SetlistEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SetlistEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      bandId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}band_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      gigDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}gig_date'],
      ),
      venue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}venue'],
      ),
      origin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin'],
      ),
      updatedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_by'],
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      purged: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}purged'],
      )!,
      lineup: $SetlistsTable.$converterlineup.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}lineup'],
        )!,
      ),
      lineupCustom: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}lineup_custom'],
      )!,
      lineupContacts: $SetlistsTable.$converterlineupContacts.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}lineup_contacts'],
        )!,
      ),
      extraDates: $SetlistsTable.$converterextraDates.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}extra_dates'],
        )!,
      ),
    );
  }

  @override
  $SetlistsTable createAlias(String alias) {
    return $SetlistsTable(attachedDatabase, alias);
  }

  static TypeConverter<List<String>, String> $converterlineup =
      const UserIdsConverter();
  static TypeConverter<List<String>, String> $converterlineupContacts =
      const UserIdsConverter();
  static TypeConverter<List<DateTime>, String> $converterextraDates =
      const GigDatesConverter();
}

class SetlistEntry extends DataClass implements Insertable<SetlistEntry> {
  final String id;
  final String bandId;
  final String name;
  final DateTime? gigDate;
  final String? venue;

  /// The set this one was imported from, for re-importing a set archive
  /// (ADR-0043 §1b, schema 28): the original ID of the exported set (or its
  /// own origin). Null for sets made in the app.
  final String? origin;

  /// User who changed the set last, as the server reports it (ADR-0045,
  /// schema 22): for the recent changes of the overview. Null for the
  /// local band and for sets synced before.
  final String? updatedBy;
  final int revision;
  final DateTime updatedAt;
  final bool deleted;

  /// When the record was deleted, for the trash (ADR-0043, schema 21).
  final DateTime? deletedAt;

  /// The server purged the deleted record's content after 30 days
  /// (ADR-0043, schema 21): it is no longer in the trash.
  final bool purged;

  /// The people who play the set when [lineupCustom] is set (ADR-0061,
  /// schema 38): user IDs; otherwise the lineup is the whole band and this
  /// is empty.
  final List<String> lineup;

  /// The set has a lineup of its own instead of the whole band (ADR-0061,
  /// schema 38).
  final bool lineupCustom;

  /// The people without an account in the lineup when [lineupCustom] is
  /// set (ADR-0064, schema 42): IDs of [Contacts].
  final List<String> lineupContacts;

  /// The further dates of the set after [gigDate], the first one (ADR-0088,
  /// #1840), sorted; empty for a set with one date or none.
  final List<DateTime> extraDates;
  const SetlistEntry({
    required this.id,
    required this.bandId,
    required this.name,
    this.gigDate,
    this.venue,
    this.origin,
    this.updatedBy,
    required this.revision,
    required this.updatedAt,
    required this.deleted,
    this.deletedAt,
    required this.purged,
    required this.lineup,
    required this.lineupCustom,
    required this.lineupContacts,
    required this.extraDates,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['band_id'] = Variable<String>(bandId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || gigDate != null) {
      map['gig_date'] = Variable<DateTime>(gigDate);
    }
    if (!nullToAbsent || venue != null) {
      map['venue'] = Variable<String>(venue);
    }
    if (!nullToAbsent || origin != null) {
      map['origin'] = Variable<String>(origin);
    }
    if (!nullToAbsent || updatedBy != null) {
      map['updated_by'] = Variable<String>(updatedBy);
    }
    map['revision'] = Variable<int>(revision);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['deleted'] = Variable<bool>(deleted);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['purged'] = Variable<bool>(purged);
    {
      map['lineup'] = Variable<String>(
        $SetlistsTable.$converterlineup.toSql(lineup),
      );
    }
    map['lineup_custom'] = Variable<bool>(lineupCustom);
    {
      map['lineup_contacts'] = Variable<String>(
        $SetlistsTable.$converterlineupContacts.toSql(lineupContacts),
      );
    }
    {
      map['extra_dates'] = Variable<String>(
        $SetlistsTable.$converterextraDates.toSql(extraDates),
      );
    }
    return map;
  }

  SetlistsCompanion toCompanion(bool nullToAbsent) {
    return SetlistsCompanion(
      id: Value(id),
      bandId: Value(bandId),
      name: Value(name),
      gigDate: gigDate == null && nullToAbsent
          ? const Value.absent()
          : Value(gigDate),
      venue: venue == null && nullToAbsent
          ? const Value.absent()
          : Value(venue),
      origin: origin == null && nullToAbsent
          ? const Value.absent()
          : Value(origin),
      updatedBy: updatedBy == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedBy),
      revision: Value(revision),
      updatedAt: Value(updatedAt),
      deleted: Value(deleted),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      purged: Value(purged),
      lineup: Value(lineup),
      lineupCustom: Value(lineupCustom),
      lineupContacts: Value(lineupContacts),
      extraDates: Value(extraDates),
    );
  }

  factory SetlistEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SetlistEntry(
      id: serializer.fromJson<String>(json['id']),
      bandId: serializer.fromJson<String>(json['bandId']),
      name: serializer.fromJson<String>(json['name']),
      gigDate: serializer.fromJson<DateTime?>(json['gigDate']),
      venue: serializer.fromJson<String?>(json['venue']),
      origin: serializer.fromJson<String?>(json['origin']),
      updatedBy: serializer.fromJson<String?>(json['updatedBy']),
      revision: serializer.fromJson<int>(json['revision']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      purged: serializer.fromJson<bool>(json['purged']),
      lineup: serializer.fromJson<List<String>>(json['lineup']),
      lineupCustom: serializer.fromJson<bool>(json['lineupCustom']),
      lineupContacts: serializer.fromJson<List<String>>(json['lineupContacts']),
      extraDates: serializer.fromJson<List<DateTime>>(json['extraDates']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bandId': serializer.toJson<String>(bandId),
      'name': serializer.toJson<String>(name),
      'gigDate': serializer.toJson<DateTime?>(gigDate),
      'venue': serializer.toJson<String?>(venue),
      'origin': serializer.toJson<String?>(origin),
      'updatedBy': serializer.toJson<String?>(updatedBy),
      'revision': serializer.toJson<int>(revision),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deleted': serializer.toJson<bool>(deleted),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'purged': serializer.toJson<bool>(purged),
      'lineup': serializer.toJson<List<String>>(lineup),
      'lineupCustom': serializer.toJson<bool>(lineupCustom),
      'lineupContacts': serializer.toJson<List<String>>(lineupContacts),
      'extraDates': serializer.toJson<List<DateTime>>(extraDates),
    };
  }

  SetlistEntry copyWith({
    String? id,
    String? bandId,
    String? name,
    Value<DateTime?> gigDate = const Value.absent(),
    Value<String?> venue = const Value.absent(),
    Value<String?> origin = const Value.absent(),
    Value<String?> updatedBy = const Value.absent(),
    int? revision,
    DateTime? updatedAt,
    bool? deleted,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? purged,
    List<String>? lineup,
    bool? lineupCustom,
    List<String>? lineupContacts,
    List<DateTime>? extraDates,
  }) => SetlistEntry(
    id: id ?? this.id,
    bandId: bandId ?? this.bandId,
    name: name ?? this.name,
    gigDate: gigDate.present ? gigDate.value : this.gigDate,
    venue: venue.present ? venue.value : this.venue,
    origin: origin.present ? origin.value : this.origin,
    updatedBy: updatedBy.present ? updatedBy.value : this.updatedBy,
    revision: revision ?? this.revision,
    updatedAt: updatedAt ?? this.updatedAt,
    deleted: deleted ?? this.deleted,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    purged: purged ?? this.purged,
    lineup: lineup ?? this.lineup,
    lineupCustom: lineupCustom ?? this.lineupCustom,
    lineupContacts: lineupContacts ?? this.lineupContacts,
    extraDates: extraDates ?? this.extraDates,
  );
  SetlistEntry copyWithCompanion(SetlistsCompanion data) {
    return SetlistEntry(
      id: data.id.present ? data.id.value : this.id,
      bandId: data.bandId.present ? data.bandId.value : this.bandId,
      name: data.name.present ? data.name.value : this.name,
      gigDate: data.gigDate.present ? data.gigDate.value : this.gigDate,
      venue: data.venue.present ? data.venue.value : this.venue,
      origin: data.origin.present ? data.origin.value : this.origin,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      revision: data.revision.present ? data.revision.value : this.revision,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      purged: data.purged.present ? data.purged.value : this.purged,
      lineup: data.lineup.present ? data.lineup.value : this.lineup,
      lineupCustom: data.lineupCustom.present
          ? data.lineupCustom.value
          : this.lineupCustom,
      lineupContacts: data.lineupContacts.present
          ? data.lineupContacts.value
          : this.lineupContacts,
      extraDates: data.extraDates.present
          ? data.extraDates.value
          : this.extraDates,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SetlistEntry(')
          ..write('id: $id, ')
          ..write('bandId: $bandId, ')
          ..write('name: $name, ')
          ..write('gigDate: $gigDate, ')
          ..write('venue: $venue, ')
          ..write('origin: $origin, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('revision: $revision, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deleted: $deleted, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('purged: $purged, ')
          ..write('lineup: $lineup, ')
          ..write('lineupCustom: $lineupCustom, ')
          ..write('lineupContacts: $lineupContacts, ')
          ..write('extraDates: $extraDates')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bandId,
    name,
    gigDate,
    venue,
    origin,
    updatedBy,
    revision,
    updatedAt,
    deleted,
    deletedAt,
    purged,
    lineup,
    lineupCustom,
    lineupContacts,
    extraDates,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SetlistEntry &&
          other.id == this.id &&
          other.bandId == this.bandId &&
          other.name == this.name &&
          other.gigDate == this.gigDate &&
          other.venue == this.venue &&
          other.origin == this.origin &&
          other.updatedBy == this.updatedBy &&
          other.revision == this.revision &&
          other.updatedAt == this.updatedAt &&
          other.deleted == this.deleted &&
          other.deletedAt == this.deletedAt &&
          other.purged == this.purged &&
          other.lineup == this.lineup &&
          other.lineupCustom == this.lineupCustom &&
          other.lineupContacts == this.lineupContacts &&
          other.extraDates == this.extraDates);
}

class SetlistsCompanion extends UpdateCompanion<SetlistEntry> {
  final Value<String> id;
  final Value<String> bandId;
  final Value<String> name;
  final Value<DateTime?> gigDate;
  final Value<String?> venue;
  final Value<String?> origin;
  final Value<String?> updatedBy;
  final Value<int> revision;
  final Value<DateTime> updatedAt;
  final Value<bool> deleted;
  final Value<DateTime?> deletedAt;
  final Value<bool> purged;
  final Value<List<String>> lineup;
  final Value<bool> lineupCustom;
  final Value<List<String>> lineupContacts;
  final Value<List<DateTime>> extraDates;
  final Value<int> rowid;
  const SetlistsCompanion({
    this.id = const Value.absent(),
    this.bandId = const Value.absent(),
    this.name = const Value.absent(),
    this.gigDate = const Value.absent(),
    this.venue = const Value.absent(),
    this.origin = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.revision = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deleted = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.purged = const Value.absent(),
    this.lineup = const Value.absent(),
    this.lineupCustom = const Value.absent(),
    this.lineupContacts = const Value.absent(),
    this.extraDates = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SetlistsCompanion.insert({
    required String id,
    required String bandId,
    required String name,
    this.gigDate = const Value.absent(),
    this.venue = const Value.absent(),
    this.origin = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.revision = const Value.absent(),
    required DateTime updatedAt,
    this.deleted = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.purged = const Value.absent(),
    this.lineup = const Value.absent(),
    this.lineupCustom = const Value.absent(),
    this.lineupContacts = const Value.absent(),
    this.extraDates = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       bandId = Value(bandId),
       name = Value(name),
       updatedAt = Value(updatedAt);
  static Insertable<SetlistEntry> custom({
    Expression<String>? id,
    Expression<String>? bandId,
    Expression<String>? name,
    Expression<DateTime>? gigDate,
    Expression<String>? venue,
    Expression<String>? origin,
    Expression<String>? updatedBy,
    Expression<int>? revision,
    Expression<DateTime>? updatedAt,
    Expression<bool>? deleted,
    Expression<DateTime>? deletedAt,
    Expression<bool>? purged,
    Expression<String>? lineup,
    Expression<bool>? lineupCustom,
    Expression<String>? lineupContacts,
    Expression<String>? extraDates,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bandId != null) 'band_id': bandId,
      if (name != null) 'name': name,
      if (gigDate != null) 'gig_date': gigDate,
      if (venue != null) 'venue': venue,
      if (origin != null) 'origin': origin,
      if (updatedBy != null) 'updated_by': updatedBy,
      if (revision != null) 'revision': revision,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deleted != null) 'deleted': deleted,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (purged != null) 'purged': purged,
      if (lineup != null) 'lineup': lineup,
      if (lineupCustom != null) 'lineup_custom': lineupCustom,
      if (lineupContacts != null) 'lineup_contacts': lineupContacts,
      if (extraDates != null) 'extra_dates': extraDates,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SetlistsCompanion copyWith({
    Value<String>? id,
    Value<String>? bandId,
    Value<String>? name,
    Value<DateTime?>? gigDate,
    Value<String?>? venue,
    Value<String?>? origin,
    Value<String?>? updatedBy,
    Value<int>? revision,
    Value<DateTime>? updatedAt,
    Value<bool>? deleted,
    Value<DateTime?>? deletedAt,
    Value<bool>? purged,
    Value<List<String>>? lineup,
    Value<bool>? lineupCustom,
    Value<List<String>>? lineupContacts,
    Value<List<DateTime>>? extraDates,
    Value<int>? rowid,
  }) {
    return SetlistsCompanion(
      id: id ?? this.id,
      bandId: bandId ?? this.bandId,
      name: name ?? this.name,
      gigDate: gigDate ?? this.gigDate,
      venue: venue ?? this.venue,
      origin: origin ?? this.origin,
      updatedBy: updatedBy ?? this.updatedBy,
      revision: revision ?? this.revision,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
      deletedAt: deletedAt ?? this.deletedAt,
      purged: purged ?? this.purged,
      lineup: lineup ?? this.lineup,
      lineupCustom: lineupCustom ?? this.lineupCustom,
      lineupContacts: lineupContacts ?? this.lineupContacts,
      extraDates: extraDates ?? this.extraDates,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bandId.present) {
      map['band_id'] = Variable<String>(bandId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (gigDate.present) {
      map['gig_date'] = Variable<DateTime>(gigDate.value);
    }
    if (venue.present) {
      map['venue'] = Variable<String>(venue.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(origin.value);
    }
    if (updatedBy.present) {
      map['updated_by'] = Variable<String>(updatedBy.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (purged.present) {
      map['purged'] = Variable<bool>(purged.value);
    }
    if (lineup.present) {
      map['lineup'] = Variable<String>(
        $SetlistsTable.$converterlineup.toSql(lineup.value),
      );
    }
    if (lineupCustom.present) {
      map['lineup_custom'] = Variable<bool>(lineupCustom.value);
    }
    if (lineupContacts.present) {
      map['lineup_contacts'] = Variable<String>(
        $SetlistsTable.$converterlineupContacts.toSql(lineupContacts.value),
      );
    }
    if (extraDates.present) {
      map['extra_dates'] = Variable<String>(
        $SetlistsTable.$converterextraDates.toSql(extraDates.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SetlistsCompanion(')
          ..write('id: $id, ')
          ..write('bandId: $bandId, ')
          ..write('name: $name, ')
          ..write('gigDate: $gigDate, ')
          ..write('venue: $venue, ')
          ..write('origin: $origin, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('revision: $revision, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deleted: $deleted, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('purged: $purged, ')
          ..write('lineup: $lineup, ')
          ..write('lineupCustom: $lineupCustom, ')
          ..write('lineupContacts: $lineupContacts, ')
          ..write('extraDates: $extraDates, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SetItemsTable extends SetItems
    with TableInfo<$SetItemsTable, SetItemEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SetItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _setIdMeta = const VerificationMeta('setId');
  @override
  late final GeneratedColumn<String> setId = GeneratedColumn<String>(
    'set_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES setlists (id)',
    ),
  );
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<String> songId = GeneratedColumn<String>(
    'song_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id)',
    ),
  );
  static const VerificationMeta _missingSongIdMeta = const VerificationMeta(
    'missingSongId',
  );
  @override
  late final GeneratedColumn<String> missingSongId = GeneratedColumn<String>(
    'missing_song_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _transposeMeta = const VerificationMeta(
    'transpose',
  );
  @override
  late final GeneratedColumn<int> transpose = GeneratedColumn<int>(
    'transpose',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  @override
  late final GeneratedColumn<String> sequence = GeneratedColumn<String>(
    'sequence',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SetItemType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SetItemType>($SetItemsTable.$convertertype);
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _detailsMeta = const VerificationMeta(
    'details',
  );
  @override
  late final GeneratedColumn<String> details = GeneratedColumn<String>(
    'details',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PlayedValues?, String> played =
      GeneratedColumn<String>(
        'played',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<PlayedValues?>($SetItemsTable.$converterplayed);
  static const VerificationMeta _extraMeta = const VerificationMeta('extra');
  @override
  late final GeneratedColumn<String> extra = GeneratedColumn<String>(
    'extra',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    setId,
    songId,
    missingSongId,
    position,
    transpose,
    sequence,
    note,
    type,
    icon,
    details,
    played,
    extra,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'set_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<SetItemEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('set_id')) {
      context.handle(
        _setIdMeta,
        setId.isAcceptableOrUnknown(data['set_id']!, _setIdMeta),
      );
    } else if (isInserting) {
      context.missing(_setIdMeta);
    }
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    }
    if (data.containsKey('missing_song_id')) {
      context.handle(
        _missingSongIdMeta,
        missingSongId.isAcceptableOrUnknown(
          data['missing_song_id']!,
          _missingSongIdMeta,
        ),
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
    if (data.containsKey('transpose')) {
      context.handle(
        _transposeMeta,
        transpose.isAcceptableOrUnknown(data['transpose']!, _transposeMeta),
      );
    }
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('details')) {
      context.handle(
        _detailsMeta,
        details.isAcceptableOrUnknown(data['details']!, _detailsMeta),
      );
    }
    if (data.containsKey('extra')) {
      context.handle(
        _extraMeta,
        extra.isAcceptableOrUnknown(data['extra']!, _extraMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SetItemEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SetItemEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      setId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}set_id'],
      )!,
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_id'],
      ),
      missingSongId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}missing_song_id'],
      ),
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      transpose: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}transpose'],
      )!,
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sequence'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      type: $SetItemsTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      details: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}details'],
      ),
      played: $SetItemsTable.$converterplayed.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}played'],
        ),
      ),
      extra: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}extra'],
      ),
    );
  }

  @override
  $SetItemsTable createAlias(String alias) {
    return $SetItemsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SetItemType, String, String> $convertertype =
      const EnumNameConverter<SetItemType>(SetItemType.values);
  static TypeConverter<PlayedValues?, String?> $converterplayed =
      const PlayedValuesConverter();
}

class SetItemEntry extends DataClass implements Insertable<SetItemEntry> {
  final String id;
  final String setId;
  final String? songId;

  /// The server's song ID of a song item whose song is not on this device
  /// (yet), shown as "song missing" ([songId] null; #1267): filled in as
  /// [songId] once the song arrives, and sent back when the set is pushed,
  /// so the server's item keeps naming its song.
  final String? missingSongId;
  final int position;

  /// Set-specific transposition in semitones (layer 2, ADR-0006).
  final int transpose;

  /// Set-specific song sequence (`{x_sequence}` syntax, layer 2,
  /// ADR-0006); null = as in the song.
  final String? sequence;

  /// Text of a marker; null or empty when it shows its icon's name.
  final String? note;
  final SetItemType type;

  /// Key of a marker's icon in the catalogue (`MarkerIcons`, ADR-0047);
  /// null for songs.
  final String? icon;

  /// Longer notes of a marker, e.g. a text to read out (ADR-0087); null
  /// when it has none, and for songs.
  final String? details;

  /// How the song was played, frozen once the gig date is reached
  /// (ADR-0046); null before, and for sets of older clients.
  final PlayedValues? played;

  /// Fields of the server's item JSON this version does not know, as a JSON
  /// object, so that saving the set keeps them for newer clients (ADR-0046).
  final String? extra;
  const SetItemEntry({
    required this.id,
    required this.setId,
    this.songId,
    this.missingSongId,
    required this.position,
    required this.transpose,
    this.sequence,
    this.note,
    required this.type,
    this.icon,
    this.details,
    this.played,
    this.extra,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['set_id'] = Variable<String>(setId);
    if (!nullToAbsent || songId != null) {
      map['song_id'] = Variable<String>(songId);
    }
    if (!nullToAbsent || missingSongId != null) {
      map['missing_song_id'] = Variable<String>(missingSongId);
    }
    map['position'] = Variable<int>(position);
    map['transpose'] = Variable<int>(transpose);
    if (!nullToAbsent || sequence != null) {
      map['sequence'] = Variable<String>(sequence);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    {
      map['type'] = Variable<String>($SetItemsTable.$convertertype.toSql(type));
    }
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || details != null) {
      map['details'] = Variable<String>(details);
    }
    if (!nullToAbsent || played != null) {
      map['played'] = Variable<String>(
        $SetItemsTable.$converterplayed.toSql(played),
      );
    }
    if (!nullToAbsent || extra != null) {
      map['extra'] = Variable<String>(extra);
    }
    return map;
  }

  SetItemsCompanion toCompanion(bool nullToAbsent) {
    return SetItemsCompanion(
      id: Value(id),
      setId: Value(setId),
      songId: songId == null && nullToAbsent
          ? const Value.absent()
          : Value(songId),
      missingSongId: missingSongId == null && nullToAbsent
          ? const Value.absent()
          : Value(missingSongId),
      position: Value(position),
      transpose: Value(transpose),
      sequence: sequence == null && nullToAbsent
          ? const Value.absent()
          : Value(sequence),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      type: Value(type),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      details: details == null && nullToAbsent
          ? const Value.absent()
          : Value(details),
      played: played == null && nullToAbsent
          ? const Value.absent()
          : Value(played),
      extra: extra == null && nullToAbsent
          ? const Value.absent()
          : Value(extra),
    );
  }

  factory SetItemEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SetItemEntry(
      id: serializer.fromJson<String>(json['id']),
      setId: serializer.fromJson<String>(json['setId']),
      songId: serializer.fromJson<String?>(json['songId']),
      missingSongId: serializer.fromJson<String?>(json['missingSongId']),
      position: serializer.fromJson<int>(json['position']),
      transpose: serializer.fromJson<int>(json['transpose']),
      sequence: serializer.fromJson<String?>(json['sequence']),
      note: serializer.fromJson<String?>(json['note']),
      type: $SetItemsTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      icon: serializer.fromJson<String?>(json['icon']),
      details: serializer.fromJson<String?>(json['details']),
      played: serializer.fromJson<PlayedValues?>(json['played']),
      extra: serializer.fromJson<String?>(json['extra']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'setId': serializer.toJson<String>(setId),
      'songId': serializer.toJson<String?>(songId),
      'missingSongId': serializer.toJson<String?>(missingSongId),
      'position': serializer.toJson<int>(position),
      'transpose': serializer.toJson<int>(transpose),
      'sequence': serializer.toJson<String?>(sequence),
      'note': serializer.toJson<String?>(note),
      'type': serializer.toJson<String>(
        $SetItemsTable.$convertertype.toJson(type),
      ),
      'icon': serializer.toJson<String?>(icon),
      'details': serializer.toJson<String?>(details),
      'played': serializer.toJson<PlayedValues?>(played),
      'extra': serializer.toJson<String?>(extra),
    };
  }

  SetItemEntry copyWith({
    String? id,
    String? setId,
    Value<String?> songId = const Value.absent(),
    Value<String?> missingSongId = const Value.absent(),
    int? position,
    int? transpose,
    Value<String?> sequence = const Value.absent(),
    Value<String?> note = const Value.absent(),
    SetItemType? type,
    Value<String?> icon = const Value.absent(),
    Value<String?> details = const Value.absent(),
    Value<PlayedValues?> played = const Value.absent(),
    Value<String?> extra = const Value.absent(),
  }) => SetItemEntry(
    id: id ?? this.id,
    setId: setId ?? this.setId,
    songId: songId.present ? songId.value : this.songId,
    missingSongId: missingSongId.present
        ? missingSongId.value
        : this.missingSongId,
    position: position ?? this.position,
    transpose: transpose ?? this.transpose,
    sequence: sequence.present ? sequence.value : this.sequence,
    note: note.present ? note.value : this.note,
    type: type ?? this.type,
    icon: icon.present ? icon.value : this.icon,
    details: details.present ? details.value : this.details,
    played: played.present ? played.value : this.played,
    extra: extra.present ? extra.value : this.extra,
  );
  SetItemEntry copyWithCompanion(SetItemsCompanion data) {
    return SetItemEntry(
      id: data.id.present ? data.id.value : this.id,
      setId: data.setId.present ? data.setId.value : this.setId,
      songId: data.songId.present ? data.songId.value : this.songId,
      missingSongId: data.missingSongId.present
          ? data.missingSongId.value
          : this.missingSongId,
      position: data.position.present ? data.position.value : this.position,
      transpose: data.transpose.present ? data.transpose.value : this.transpose,
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      note: data.note.present ? data.note.value : this.note,
      type: data.type.present ? data.type.value : this.type,
      icon: data.icon.present ? data.icon.value : this.icon,
      details: data.details.present ? data.details.value : this.details,
      played: data.played.present ? data.played.value : this.played,
      extra: data.extra.present ? data.extra.value : this.extra,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SetItemEntry(')
          ..write('id: $id, ')
          ..write('setId: $setId, ')
          ..write('songId: $songId, ')
          ..write('missingSongId: $missingSongId, ')
          ..write('position: $position, ')
          ..write('transpose: $transpose, ')
          ..write('sequence: $sequence, ')
          ..write('note: $note, ')
          ..write('type: $type, ')
          ..write('icon: $icon, ')
          ..write('details: $details, ')
          ..write('played: $played, ')
          ..write('extra: $extra')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    setId,
    songId,
    missingSongId,
    position,
    transpose,
    sequence,
    note,
    type,
    icon,
    details,
    played,
    extra,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SetItemEntry &&
          other.id == this.id &&
          other.setId == this.setId &&
          other.songId == this.songId &&
          other.missingSongId == this.missingSongId &&
          other.position == this.position &&
          other.transpose == this.transpose &&
          other.sequence == this.sequence &&
          other.note == this.note &&
          other.type == this.type &&
          other.icon == this.icon &&
          other.details == this.details &&
          other.played == this.played &&
          other.extra == this.extra);
}

class SetItemsCompanion extends UpdateCompanion<SetItemEntry> {
  final Value<String> id;
  final Value<String> setId;
  final Value<String?> songId;
  final Value<String?> missingSongId;
  final Value<int> position;
  final Value<int> transpose;
  final Value<String?> sequence;
  final Value<String?> note;
  final Value<SetItemType> type;
  final Value<String?> icon;
  final Value<String?> details;
  final Value<PlayedValues?> played;
  final Value<String?> extra;
  final Value<int> rowid;
  const SetItemsCompanion({
    this.id = const Value.absent(),
    this.setId = const Value.absent(),
    this.songId = const Value.absent(),
    this.missingSongId = const Value.absent(),
    this.position = const Value.absent(),
    this.transpose = const Value.absent(),
    this.sequence = const Value.absent(),
    this.note = const Value.absent(),
    this.type = const Value.absent(),
    this.icon = const Value.absent(),
    this.details = const Value.absent(),
    this.played = const Value.absent(),
    this.extra = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SetItemsCompanion.insert({
    required String id,
    required String setId,
    this.songId = const Value.absent(),
    this.missingSongId = const Value.absent(),
    required int position,
    this.transpose = const Value.absent(),
    this.sequence = const Value.absent(),
    this.note = const Value.absent(),
    required SetItemType type,
    this.icon = const Value.absent(),
    this.details = const Value.absent(),
    this.played = const Value.absent(),
    this.extra = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       setId = Value(setId),
       position = Value(position),
       type = Value(type);
  static Insertable<SetItemEntry> custom({
    Expression<String>? id,
    Expression<String>? setId,
    Expression<String>? songId,
    Expression<String>? missingSongId,
    Expression<int>? position,
    Expression<int>? transpose,
    Expression<String>? sequence,
    Expression<String>? note,
    Expression<String>? type,
    Expression<String>? icon,
    Expression<String>? details,
    Expression<String>? played,
    Expression<String>? extra,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (setId != null) 'set_id': setId,
      if (songId != null) 'song_id': songId,
      if (missingSongId != null) 'missing_song_id': missingSongId,
      if (position != null) 'position': position,
      if (transpose != null) 'transpose': transpose,
      if (sequence != null) 'sequence': sequence,
      if (note != null) 'note': note,
      if (type != null) 'type': type,
      if (icon != null) 'icon': icon,
      if (details != null) 'details': details,
      if (played != null) 'played': played,
      if (extra != null) 'extra': extra,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SetItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? setId,
    Value<String?>? songId,
    Value<String?>? missingSongId,
    Value<int>? position,
    Value<int>? transpose,
    Value<String?>? sequence,
    Value<String?>? note,
    Value<SetItemType>? type,
    Value<String?>? icon,
    Value<String?>? details,
    Value<PlayedValues?>? played,
    Value<String?>? extra,
    Value<int>? rowid,
  }) {
    return SetItemsCompanion(
      id: id ?? this.id,
      setId: setId ?? this.setId,
      songId: songId ?? this.songId,
      missingSongId: missingSongId ?? this.missingSongId,
      position: position ?? this.position,
      transpose: transpose ?? this.transpose,
      sequence: sequence ?? this.sequence,
      note: note ?? this.note,
      type: type ?? this.type,
      icon: icon ?? this.icon,
      details: details ?? this.details,
      played: played ?? this.played,
      extra: extra ?? this.extra,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (setId.present) {
      map['set_id'] = Variable<String>(setId.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<String>(songId.value);
    }
    if (missingSongId.present) {
      map['missing_song_id'] = Variable<String>(missingSongId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (transpose.present) {
      map['transpose'] = Variable<int>(transpose.value);
    }
    if (sequence.present) {
      map['sequence'] = Variable<String>(sequence.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $SetItemsTable.$convertertype.toSql(type.value),
      );
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (details.present) {
      map['details'] = Variable<String>(details.value);
    }
    if (played.present) {
      map['played'] = Variable<String>(
        $SetItemsTable.$converterplayed.toSql(played.value),
      );
    }
    if (extra.present) {
      map['extra'] = Variable<String>(extra.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SetItemsCompanion(')
          ..write('id: $id, ')
          ..write('setId: $setId, ')
          ..write('songId: $songId, ')
          ..write('missingSongId: $missingSongId, ')
          ..write('position: $position, ')
          ..write('transpose: $transpose, ')
          ..write('sequence: $sequence, ')
          ..write('note: $note, ')
          ..write('type: $type, ')
          ..write('icon: $icon, ')
          ..write('details: $details, ')
          ..write('played: $played, ')
          ..write('extra: $extra, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PersonalOverlaysTable extends PersonalOverlays
    with TableInfo<$PersonalOverlaysTable, SongOverlay> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PersonalOverlaysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(localOwnerId),
  );
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<String> songId = GeneratedColumn<String>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id)',
    ),
  );
  static const VerificationMeta _transposeMeta = const VerificationMeta(
    'transpose',
  );
  @override
  late final GeneratedColumn<int> transpose = GeneratedColumn<int>(
    'transpose',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _capoMeta = const VerificationMeta('capo');
  @override
  late final GeneratedColumn<int> capo = GeneratedColumn<int>(
    'capo',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _capoFretMeta = const VerificationMeta(
    'capoFret',
  );
  @override
  late final GeneratedColumn<int> capoFret = GeneratedColumn<int>(
    'capo_fret',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fontScaleMeta = const VerificationMeta(
    'fontScale',
  );
  @override
  late final GeneratedColumn<double> fontScale = GeneratedColumn<double>(
    'font_scale',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1.0),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ChordView?, String> chordView =
      GeneratedColumn<String>(
        'chord_view',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<ChordView?>($PersonalOverlaysTable.$converterchordViewn);
  static const VerificationMeta _liveViewMeta = const VerificationMeta(
    'liveView',
  );
  @override
  late final GeneratedColumn<String> liveView = GeneratedColumn<String>(
    'live_view',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hideAnnotationsMeta = const VerificationMeta(
    'hideAnnotations',
  );
  @override
  late final GeneratedColumn<bool> hideAnnotations = GeneratedColumn<bool>(
    'hide_annotations',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hide_annotations" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<VerseChords?, String>
  verseChords = GeneratedColumn<String>(
    'verse_chords',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<VerseChords?>($PersonalOverlaysTable.$converterverseChordsn);
  static const VerificationMeta _stackedChorusesMeta = const VerificationMeta(
    'stackedChoruses',
  );
  @override
  late final GeneratedColumn<bool> stackedChoruses = GeneratedColumn<bool>(
    'stacked_choruses',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("stacked_choruses" IN (0, 1))',
    ),
  );
  static const VerificationMeta _diagramsMeta = const VerificationMeta(
    'diagrams',
  );
  @override
  late final GeneratedColumn<bool> diagrams = GeneratedColumn<bool>(
    'diagrams',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("diagrams" IN (0, 1))',
    ),
  );
  static const VerificationMeta _cropPdfMeta = const VerificationMeta(
    'cropPdf',
  );
  @override
  late final GeneratedColumn<bool> cropPdf = GeneratedColumn<bool>(
    'crop_pdf',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("crop_pdf" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<MidiProgram?, String> midi =
      GeneratedColumn<String>(
        'midi',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<MidiProgram?>($PersonalOverlaysTable.$convertermidi);
  @override
  late final GeneratedColumnWithTypeConverter<MidiPrograms?, String>
  midiPrograms = GeneratedColumn<String>(
    'midi_programs',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<MidiPrograms?>($PersonalOverlaysTable.$convertermidiPrograms);
  static const VerificationMeta _clickGroupingMeta = const VerificationMeta(
    'clickGrouping',
  );
  @override
  late final GeneratedColumn<String> clickGrouping = GeneratedColumn<String>(
    'click_grouping',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Subdivision?, String>
  clickSubdivision =
      GeneratedColumn<String>(
        'click_subdivision',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Subdivision?>(
        $PersonalOverlaysTable.$converterclickSubdivisionn,
      );
  static const VerificationMeta _clickAccentMeta = const VerificationMeta(
    'clickAccent',
  );
  @override
  late final GeneratedColumn<bool> clickAccent = GeneratedColumn<bool>(
    'click_accent',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("click_accent" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<NoteSpace?, String> noteSpace =
      GeneratedColumn<String>(
        'note_space',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<NoteSpace?>($PersonalOverlaysTable.$converternoteSpacen);
  @override
  late final GeneratedColumnWithTypeConverter<PartNotes?, String> partNotes =
      GeneratedColumn<String>(
        'part_notes',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<PartNotes?>($PersonalOverlaysTable.$converterpartNotes);
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _syncedDataMeta = const VerificationMeta(
    'syncedData',
  );
  @override
  late final GeneratedColumn<String> syncedData = GeneratedColumn<String>(
    'synced_data',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerId,
    songId,
    transpose,
    capo,
    capoFret,
    fontScale,
    notes,
    chordView,
    liveView,
    hideAnnotations,
    verseChords,
    stackedChoruses,
    diagrams,
    cropPdf,
    midi,
    midiPrograms,
    clickGrouping,
    clickSubdivision,
    clickAccent,
    noteSpace,
    partNotes,
    revision,
    syncedData,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'personal_overlays';
  @override
  VerificationContext validateIntegrity(
    Insertable<SongOverlay> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    }
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('transpose')) {
      context.handle(
        _transposeMeta,
        transpose.isAcceptableOrUnknown(data['transpose']!, _transposeMeta),
      );
    }
    if (data.containsKey('capo')) {
      context.handle(
        _capoMeta,
        capo.isAcceptableOrUnknown(data['capo']!, _capoMeta),
      );
    }
    if (data.containsKey('capo_fret')) {
      context.handle(
        _capoFretMeta,
        capoFret.isAcceptableOrUnknown(data['capo_fret']!, _capoFretMeta),
      );
    }
    if (data.containsKey('font_scale')) {
      context.handle(
        _fontScaleMeta,
        fontScale.isAcceptableOrUnknown(data['font_scale']!, _fontScaleMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('live_view')) {
      context.handle(
        _liveViewMeta,
        liveView.isAcceptableOrUnknown(data['live_view']!, _liveViewMeta),
      );
    }
    if (data.containsKey('hide_annotations')) {
      context.handle(
        _hideAnnotationsMeta,
        hideAnnotations.isAcceptableOrUnknown(
          data['hide_annotations']!,
          _hideAnnotationsMeta,
        ),
      );
    }
    if (data.containsKey('stacked_choruses')) {
      context.handle(
        _stackedChorusesMeta,
        stackedChoruses.isAcceptableOrUnknown(
          data['stacked_choruses']!,
          _stackedChorusesMeta,
        ),
      );
    }
    if (data.containsKey('diagrams')) {
      context.handle(
        _diagramsMeta,
        diagrams.isAcceptableOrUnknown(data['diagrams']!, _diagramsMeta),
      );
    }
    if (data.containsKey('crop_pdf')) {
      context.handle(
        _cropPdfMeta,
        cropPdf.isAcceptableOrUnknown(data['crop_pdf']!, _cropPdfMeta),
      );
    }
    if (data.containsKey('click_grouping')) {
      context.handle(
        _clickGroupingMeta,
        clickGrouping.isAcceptableOrUnknown(
          data['click_grouping']!,
          _clickGroupingMeta,
        ),
      );
    }
    if (data.containsKey('click_accent')) {
      context.handle(
        _clickAccentMeta,
        clickAccent.isAcceptableOrUnknown(
          data['click_accent']!,
          _clickAccentMeta,
        ),
      );
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    if (data.containsKey('synced_data')) {
      context.handle(
        _syncedDataMeta,
        syncedData.isAcceptableOrUnknown(data['synced_data']!, _syncedDataMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerId, songId};
  @override
  SongOverlay map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongOverlay(
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_id'],
      )!,
      transpose: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}transpose'],
      )!,
      capo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}capo'],
      )!,
      capoFret: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}capo_fret'],
      ),
      fontScale: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}font_scale'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      chordView: $PersonalOverlaysTable.$converterchordViewn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}chord_view'],
        ),
      ),
      liveView: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}live_view'],
      ),
      hideAnnotations: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hide_annotations'],
      )!,
      verseChords: $PersonalOverlaysTable.$converterverseChordsn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}verse_chords'],
        ),
      ),
      stackedChoruses: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}stacked_choruses'],
      ),
      diagrams: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}diagrams'],
      ),
      cropPdf: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}crop_pdf'],
      ),
      midi: $PersonalOverlaysTable.$convertermidi.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}midi'],
        ),
      ),
      midiPrograms: $PersonalOverlaysTable.$convertermidiPrograms.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}midi_programs'],
        ),
      ),
      clickGrouping: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}click_grouping'],
      ),
      clickSubdivision: $PersonalOverlaysTable.$converterclickSubdivisionn
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.string,
              data['${effectivePrefix}click_subdivision'],
            ),
          ),
      clickAccent: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}click_accent'],
      ),
      noteSpace: $PersonalOverlaysTable.$converternoteSpacen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}note_space'],
        ),
      ),
      partNotes: $PersonalOverlaysTable.$converterpartNotes.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}part_notes'],
        ),
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      syncedData: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}synced_data'],
      ),
    );
  }

  @override
  $PersonalOverlaysTable createAlias(String alias) {
    return $PersonalOverlaysTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ChordView, String, String> $converterchordView =
      const EnumNameConverter<ChordView>(ChordView.values);
  static JsonTypeConverter2<ChordView?, String?, String?> $converterchordViewn =
      JsonTypeConverter2.asNullable($converterchordView);
  static JsonTypeConverter2<VerseChords, String, String> $converterverseChords =
      const EnumNameConverter<VerseChords>(VerseChords.values);
  static JsonTypeConverter2<VerseChords?, String?, String?>
  $converterverseChordsn = JsonTypeConverter2.asNullable($converterverseChords);
  static TypeConverter<MidiProgram?, String?> $convertermidi =
      const MidiProgramConverter();
  static TypeConverter<MidiPrograms?, String?> $convertermidiPrograms =
      const MidiProgramsConverter();
  static JsonTypeConverter2<Subdivision, String, String>
  $converterclickSubdivision = const EnumNameConverter<Subdivision>(
    Subdivision.values,
  );
  static JsonTypeConverter2<Subdivision?, String?, String?>
  $converterclickSubdivisionn = JsonTypeConverter2.asNullable(
    $converterclickSubdivision,
  );
  static JsonTypeConverter2<NoteSpace, String, String> $converternoteSpace =
      const EnumNameConverter<NoteSpace>(NoteSpace.values);
  static JsonTypeConverter2<NoteSpace?, String?, String?> $converternoteSpacen =
      JsonTypeConverter2.asNullable($converternoteSpace);
  static TypeConverter<PartNotes?, String?> $converterpartNotes =
      const PartNotesConverter();
}

class SongOverlay extends DataClass implements Insertable<SongOverlay> {
  /// Server user ID, or [localOwnerId] (schema 8).
  final String ownerId;
  final String songId;
  final int transpose;

  /// Legacy capo (schema 1, 0 = none); replaced by [capoFret].
  final int capo;

  /// Personal capo; null = as written in the song (`{capo}`), 0 = no capo
  /// (schema 2).
  final int? capoFret;
  final double fontScale;
  final String? notes;

  /// Per-song chord view (names, Nashville numbers or Roman numerals,
  /// ADR-0055, schema 34; a Nashville flag before); null = use the device
  /// setting.
  final ChordView? chordView;

  /// What live mode shows: null = ChordPro, otherwise an attachment ID.
  final String? liveView;

  /// Freehand annotations of this song hidden (ADR-0032, schema 16).
  final bool hideAnnotations;

  /// How verses show their chords: all, in the first verse only (#518) or
  /// stacked line by line (#521) (schema 18; a boolean in schema 17); null =
  /// use the device setting (#1493, schema 47; never null before).
  final VerseChords? verseChords;

  /// Choruses whose words change stacked line by line like verses (#953,
  /// schema 36); null = use the device setting (#1493, schema 47; never
  /// null before).
  final bool? stackedChoruses;

  /// Chord diagrams of this song shown or hidden (#1501, schema 48); null =
  /// as the device setting and the song's `{diagrams}` say.
  final bool? diagrams;

  /// Whether live mode cuts off the white margin of this song's PDFs
  /// (#1578, schema 51); null = yes, the default.
  final bool? cropPdf;

  /// Keyboard program sent in live mode (ADR-0039, schema 19); null =
  /// none, the keyboard keeps its program.
  final MidiProgram? midi;

  /// Keyboard programs per device profile (ADR-0042, schema 20). Null =
  /// never written: [midi] (v0.16.0) counts for the device's profile; once
  /// written, even empty, [midi] is ignored.
  final MidiPrograms? midiPrograms;

  /// Grouping of an odd meter for the click and the beat display (#698,
  /// schema 27): `3+2+2`, or the numerator alone for no groups; null = as
  /// in the song (`{x_time_grouping}`).
  final String? clickGrouping;

  /// Subdivisions of the click for this song (#698, schema 27); null = the
  /// personal setting.
  final Subdivision? clickSubdivision;

  /// Accent on the 1 of the click for this song (#1666, schema 54); null =
  /// the personal setting.
  final bool? clickAccent;

  /// Space for notes below the sequence in live mode (ADR-0082, #1714,
  /// schema 56); null = the personal setting.
  final NoteSpace? noteSpace;

  /// Notes on the parts of the song in the song map (ADR-0091, schema 69);
  /// null = none.
  final PartNotes? partNotes;

  /// Server revision; 0 = not on the server (schema 9, ADR-0020).
  final int revision;

  /// The fields as this device last got them from the server or sent them
  /// (JSON, schema 67): what differs from them changed here, and only that
  /// is sent (#2028). Null = not known. Written by the sync only.
  final String? syncedData;
  const SongOverlay({
    required this.ownerId,
    required this.songId,
    required this.transpose,
    required this.capo,
    this.capoFret,
    required this.fontScale,
    this.notes,
    this.chordView,
    this.liveView,
    required this.hideAnnotations,
    this.verseChords,
    this.stackedChoruses,
    this.diagrams,
    this.cropPdf,
    this.midi,
    this.midiPrograms,
    this.clickGrouping,
    this.clickSubdivision,
    this.clickAccent,
    this.noteSpace,
    this.partNotes,
    required this.revision,
    this.syncedData,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_id'] = Variable<String>(ownerId);
    map['song_id'] = Variable<String>(songId);
    map['transpose'] = Variable<int>(transpose);
    map['capo'] = Variable<int>(capo);
    if (!nullToAbsent || capoFret != null) {
      map['capo_fret'] = Variable<int>(capoFret);
    }
    map['font_scale'] = Variable<double>(fontScale);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || chordView != null) {
      map['chord_view'] = Variable<String>(
        $PersonalOverlaysTable.$converterchordViewn.toSql(chordView),
      );
    }
    if (!nullToAbsent || liveView != null) {
      map['live_view'] = Variable<String>(liveView);
    }
    map['hide_annotations'] = Variable<bool>(hideAnnotations);
    if (!nullToAbsent || verseChords != null) {
      map['verse_chords'] = Variable<String>(
        $PersonalOverlaysTable.$converterverseChordsn.toSql(verseChords),
      );
    }
    if (!nullToAbsent || stackedChoruses != null) {
      map['stacked_choruses'] = Variable<bool>(stackedChoruses);
    }
    if (!nullToAbsent || diagrams != null) {
      map['diagrams'] = Variable<bool>(diagrams);
    }
    if (!nullToAbsent || cropPdf != null) {
      map['crop_pdf'] = Variable<bool>(cropPdf);
    }
    if (!nullToAbsent || midi != null) {
      map['midi'] = Variable<String>(
        $PersonalOverlaysTable.$convertermidi.toSql(midi),
      );
    }
    if (!nullToAbsent || midiPrograms != null) {
      map['midi_programs'] = Variable<String>(
        $PersonalOverlaysTable.$convertermidiPrograms.toSql(midiPrograms),
      );
    }
    if (!nullToAbsent || clickGrouping != null) {
      map['click_grouping'] = Variable<String>(clickGrouping);
    }
    if (!nullToAbsent || clickSubdivision != null) {
      map['click_subdivision'] = Variable<String>(
        $PersonalOverlaysTable.$converterclickSubdivisionn.toSql(
          clickSubdivision,
        ),
      );
    }
    if (!nullToAbsent || clickAccent != null) {
      map['click_accent'] = Variable<bool>(clickAccent);
    }
    if (!nullToAbsent || noteSpace != null) {
      map['note_space'] = Variable<String>(
        $PersonalOverlaysTable.$converternoteSpacen.toSql(noteSpace),
      );
    }
    if (!nullToAbsent || partNotes != null) {
      map['part_notes'] = Variable<String>(
        $PersonalOverlaysTable.$converterpartNotes.toSql(partNotes),
      );
    }
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || syncedData != null) {
      map['synced_data'] = Variable<String>(syncedData);
    }
    return map;
  }

  PersonalOverlaysCompanion toCompanion(bool nullToAbsent) {
    return PersonalOverlaysCompanion(
      ownerId: Value(ownerId),
      songId: Value(songId),
      transpose: Value(transpose),
      capo: Value(capo),
      capoFret: capoFret == null && nullToAbsent
          ? const Value.absent()
          : Value(capoFret),
      fontScale: Value(fontScale),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      chordView: chordView == null && nullToAbsent
          ? const Value.absent()
          : Value(chordView),
      liveView: liveView == null && nullToAbsent
          ? const Value.absent()
          : Value(liveView),
      hideAnnotations: Value(hideAnnotations),
      verseChords: verseChords == null && nullToAbsent
          ? const Value.absent()
          : Value(verseChords),
      stackedChoruses: stackedChoruses == null && nullToAbsent
          ? const Value.absent()
          : Value(stackedChoruses),
      diagrams: diagrams == null && nullToAbsent
          ? const Value.absent()
          : Value(diagrams),
      cropPdf: cropPdf == null && nullToAbsent
          ? const Value.absent()
          : Value(cropPdf),
      midi: midi == null && nullToAbsent ? const Value.absent() : Value(midi),
      midiPrograms: midiPrograms == null && nullToAbsent
          ? const Value.absent()
          : Value(midiPrograms),
      clickGrouping: clickGrouping == null && nullToAbsent
          ? const Value.absent()
          : Value(clickGrouping),
      clickSubdivision: clickSubdivision == null && nullToAbsent
          ? const Value.absent()
          : Value(clickSubdivision),
      clickAccent: clickAccent == null && nullToAbsent
          ? const Value.absent()
          : Value(clickAccent),
      noteSpace: noteSpace == null && nullToAbsent
          ? const Value.absent()
          : Value(noteSpace),
      partNotes: partNotes == null && nullToAbsent
          ? const Value.absent()
          : Value(partNotes),
      revision: Value(revision),
      syncedData: syncedData == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedData),
    );
  }

  factory SongOverlay.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongOverlay(
      ownerId: serializer.fromJson<String>(json['ownerId']),
      songId: serializer.fromJson<String>(json['songId']),
      transpose: serializer.fromJson<int>(json['transpose']),
      capo: serializer.fromJson<int>(json['capo']),
      capoFret: serializer.fromJson<int?>(json['capoFret']),
      fontScale: serializer.fromJson<double>(json['fontScale']),
      notes: serializer.fromJson<String?>(json['notes']),
      chordView: $PersonalOverlaysTable.$converterchordViewn.fromJson(
        serializer.fromJson<String?>(json['chordView']),
      ),
      liveView: serializer.fromJson<String?>(json['liveView']),
      hideAnnotations: serializer.fromJson<bool>(json['hideAnnotations']),
      verseChords: $PersonalOverlaysTable.$converterverseChordsn.fromJson(
        serializer.fromJson<String?>(json['verseChords']),
      ),
      stackedChoruses: serializer.fromJson<bool?>(json['stackedChoruses']),
      diagrams: serializer.fromJson<bool?>(json['diagrams']),
      cropPdf: serializer.fromJson<bool?>(json['cropPdf']),
      midi: serializer.fromJson<MidiProgram?>(json['midi']),
      midiPrograms: serializer.fromJson<MidiPrograms?>(json['midiPrograms']),
      clickGrouping: serializer.fromJson<String?>(json['clickGrouping']),
      clickSubdivision: $PersonalOverlaysTable.$converterclickSubdivisionn
          .fromJson(serializer.fromJson<String?>(json['clickSubdivision'])),
      clickAccent: serializer.fromJson<bool?>(json['clickAccent']),
      noteSpace: $PersonalOverlaysTable.$converternoteSpacen.fromJson(
        serializer.fromJson<String?>(json['noteSpace']),
      ),
      partNotes: serializer.fromJson<PartNotes?>(json['partNotes']),
      revision: serializer.fromJson<int>(json['revision']),
      syncedData: serializer.fromJson<String?>(json['syncedData']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerId': serializer.toJson<String>(ownerId),
      'songId': serializer.toJson<String>(songId),
      'transpose': serializer.toJson<int>(transpose),
      'capo': serializer.toJson<int>(capo),
      'capoFret': serializer.toJson<int?>(capoFret),
      'fontScale': serializer.toJson<double>(fontScale),
      'notes': serializer.toJson<String?>(notes),
      'chordView': serializer.toJson<String?>(
        $PersonalOverlaysTable.$converterchordViewn.toJson(chordView),
      ),
      'liveView': serializer.toJson<String?>(liveView),
      'hideAnnotations': serializer.toJson<bool>(hideAnnotations),
      'verseChords': serializer.toJson<String?>(
        $PersonalOverlaysTable.$converterverseChordsn.toJson(verseChords),
      ),
      'stackedChoruses': serializer.toJson<bool?>(stackedChoruses),
      'diagrams': serializer.toJson<bool?>(diagrams),
      'cropPdf': serializer.toJson<bool?>(cropPdf),
      'midi': serializer.toJson<MidiProgram?>(midi),
      'midiPrograms': serializer.toJson<MidiPrograms?>(midiPrograms),
      'clickGrouping': serializer.toJson<String?>(clickGrouping),
      'clickSubdivision': serializer.toJson<String?>(
        $PersonalOverlaysTable.$converterclickSubdivisionn.toJson(
          clickSubdivision,
        ),
      ),
      'clickAccent': serializer.toJson<bool?>(clickAccent),
      'noteSpace': serializer.toJson<String?>(
        $PersonalOverlaysTable.$converternoteSpacen.toJson(noteSpace),
      ),
      'partNotes': serializer.toJson<PartNotes?>(partNotes),
      'revision': serializer.toJson<int>(revision),
      'syncedData': serializer.toJson<String?>(syncedData),
    };
  }

  SongOverlay copyWith({
    String? ownerId,
    String? songId,
    int? transpose,
    int? capo,
    Value<int?> capoFret = const Value.absent(),
    double? fontScale,
    Value<String?> notes = const Value.absent(),
    Value<ChordView?> chordView = const Value.absent(),
    Value<String?> liveView = const Value.absent(),
    bool? hideAnnotations,
    Value<VerseChords?> verseChords = const Value.absent(),
    Value<bool?> stackedChoruses = const Value.absent(),
    Value<bool?> diagrams = const Value.absent(),
    Value<bool?> cropPdf = const Value.absent(),
    Value<MidiProgram?> midi = const Value.absent(),
    Value<MidiPrograms?> midiPrograms = const Value.absent(),
    Value<String?> clickGrouping = const Value.absent(),
    Value<Subdivision?> clickSubdivision = const Value.absent(),
    Value<bool?> clickAccent = const Value.absent(),
    Value<NoteSpace?> noteSpace = const Value.absent(),
    Value<PartNotes?> partNotes = const Value.absent(),
    int? revision,
    Value<String?> syncedData = const Value.absent(),
  }) => SongOverlay(
    ownerId: ownerId ?? this.ownerId,
    songId: songId ?? this.songId,
    transpose: transpose ?? this.transpose,
    capo: capo ?? this.capo,
    capoFret: capoFret.present ? capoFret.value : this.capoFret,
    fontScale: fontScale ?? this.fontScale,
    notes: notes.present ? notes.value : this.notes,
    chordView: chordView.present ? chordView.value : this.chordView,
    liveView: liveView.present ? liveView.value : this.liveView,
    hideAnnotations: hideAnnotations ?? this.hideAnnotations,
    verseChords: verseChords.present ? verseChords.value : this.verseChords,
    stackedChoruses: stackedChoruses.present
        ? stackedChoruses.value
        : this.stackedChoruses,
    diagrams: diagrams.present ? diagrams.value : this.diagrams,
    cropPdf: cropPdf.present ? cropPdf.value : this.cropPdf,
    midi: midi.present ? midi.value : this.midi,
    midiPrograms: midiPrograms.present ? midiPrograms.value : this.midiPrograms,
    clickGrouping: clickGrouping.present
        ? clickGrouping.value
        : this.clickGrouping,
    clickSubdivision: clickSubdivision.present
        ? clickSubdivision.value
        : this.clickSubdivision,
    clickAccent: clickAccent.present ? clickAccent.value : this.clickAccent,
    noteSpace: noteSpace.present ? noteSpace.value : this.noteSpace,
    partNotes: partNotes.present ? partNotes.value : this.partNotes,
    revision: revision ?? this.revision,
    syncedData: syncedData.present ? syncedData.value : this.syncedData,
  );
  SongOverlay copyWithCompanion(PersonalOverlaysCompanion data) {
    return SongOverlay(
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      songId: data.songId.present ? data.songId.value : this.songId,
      transpose: data.transpose.present ? data.transpose.value : this.transpose,
      capo: data.capo.present ? data.capo.value : this.capo,
      capoFret: data.capoFret.present ? data.capoFret.value : this.capoFret,
      fontScale: data.fontScale.present ? data.fontScale.value : this.fontScale,
      notes: data.notes.present ? data.notes.value : this.notes,
      chordView: data.chordView.present ? data.chordView.value : this.chordView,
      liveView: data.liveView.present ? data.liveView.value : this.liveView,
      hideAnnotations: data.hideAnnotations.present
          ? data.hideAnnotations.value
          : this.hideAnnotations,
      verseChords: data.verseChords.present
          ? data.verseChords.value
          : this.verseChords,
      stackedChoruses: data.stackedChoruses.present
          ? data.stackedChoruses.value
          : this.stackedChoruses,
      diagrams: data.diagrams.present ? data.diagrams.value : this.diagrams,
      cropPdf: data.cropPdf.present ? data.cropPdf.value : this.cropPdf,
      midi: data.midi.present ? data.midi.value : this.midi,
      midiPrograms: data.midiPrograms.present
          ? data.midiPrograms.value
          : this.midiPrograms,
      clickGrouping: data.clickGrouping.present
          ? data.clickGrouping.value
          : this.clickGrouping,
      clickSubdivision: data.clickSubdivision.present
          ? data.clickSubdivision.value
          : this.clickSubdivision,
      clickAccent: data.clickAccent.present
          ? data.clickAccent.value
          : this.clickAccent,
      noteSpace: data.noteSpace.present ? data.noteSpace.value : this.noteSpace,
      partNotes: data.partNotes.present ? data.partNotes.value : this.partNotes,
      revision: data.revision.present ? data.revision.value : this.revision,
      syncedData: data.syncedData.present
          ? data.syncedData.value
          : this.syncedData,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongOverlay(')
          ..write('ownerId: $ownerId, ')
          ..write('songId: $songId, ')
          ..write('transpose: $transpose, ')
          ..write('capo: $capo, ')
          ..write('capoFret: $capoFret, ')
          ..write('fontScale: $fontScale, ')
          ..write('notes: $notes, ')
          ..write('chordView: $chordView, ')
          ..write('liveView: $liveView, ')
          ..write('hideAnnotations: $hideAnnotations, ')
          ..write('verseChords: $verseChords, ')
          ..write('stackedChoruses: $stackedChoruses, ')
          ..write('diagrams: $diagrams, ')
          ..write('cropPdf: $cropPdf, ')
          ..write('midi: $midi, ')
          ..write('midiPrograms: $midiPrograms, ')
          ..write('clickGrouping: $clickGrouping, ')
          ..write('clickSubdivision: $clickSubdivision, ')
          ..write('clickAccent: $clickAccent, ')
          ..write('noteSpace: $noteSpace, ')
          ..write('partNotes: $partNotes, ')
          ..write('revision: $revision, ')
          ..write('syncedData: $syncedData')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    ownerId,
    songId,
    transpose,
    capo,
    capoFret,
    fontScale,
    notes,
    chordView,
    liveView,
    hideAnnotations,
    verseChords,
    stackedChoruses,
    diagrams,
    cropPdf,
    midi,
    midiPrograms,
    clickGrouping,
    clickSubdivision,
    clickAccent,
    noteSpace,
    partNotes,
    revision,
    syncedData,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongOverlay &&
          other.ownerId == this.ownerId &&
          other.songId == this.songId &&
          other.transpose == this.transpose &&
          other.capo == this.capo &&
          other.capoFret == this.capoFret &&
          other.fontScale == this.fontScale &&
          other.notes == this.notes &&
          other.chordView == this.chordView &&
          other.liveView == this.liveView &&
          other.hideAnnotations == this.hideAnnotations &&
          other.verseChords == this.verseChords &&
          other.stackedChoruses == this.stackedChoruses &&
          other.diagrams == this.diagrams &&
          other.cropPdf == this.cropPdf &&
          other.midi == this.midi &&
          other.midiPrograms == this.midiPrograms &&
          other.clickGrouping == this.clickGrouping &&
          other.clickSubdivision == this.clickSubdivision &&
          other.clickAccent == this.clickAccent &&
          other.noteSpace == this.noteSpace &&
          other.partNotes == this.partNotes &&
          other.revision == this.revision &&
          other.syncedData == this.syncedData);
}

class PersonalOverlaysCompanion extends UpdateCompanion<SongOverlay> {
  final Value<String> ownerId;
  final Value<String> songId;
  final Value<int> transpose;
  final Value<int> capo;
  final Value<int?> capoFret;
  final Value<double> fontScale;
  final Value<String?> notes;
  final Value<ChordView?> chordView;
  final Value<String?> liveView;
  final Value<bool> hideAnnotations;
  final Value<VerseChords?> verseChords;
  final Value<bool?> stackedChoruses;
  final Value<bool?> diagrams;
  final Value<bool?> cropPdf;
  final Value<MidiProgram?> midi;
  final Value<MidiPrograms?> midiPrograms;
  final Value<String?> clickGrouping;
  final Value<Subdivision?> clickSubdivision;
  final Value<bool?> clickAccent;
  final Value<NoteSpace?> noteSpace;
  final Value<PartNotes?> partNotes;
  final Value<int> revision;
  final Value<String?> syncedData;
  final Value<int> rowid;
  const PersonalOverlaysCompanion({
    this.ownerId = const Value.absent(),
    this.songId = const Value.absent(),
    this.transpose = const Value.absent(),
    this.capo = const Value.absent(),
    this.capoFret = const Value.absent(),
    this.fontScale = const Value.absent(),
    this.notes = const Value.absent(),
    this.chordView = const Value.absent(),
    this.liveView = const Value.absent(),
    this.hideAnnotations = const Value.absent(),
    this.verseChords = const Value.absent(),
    this.stackedChoruses = const Value.absent(),
    this.diagrams = const Value.absent(),
    this.cropPdf = const Value.absent(),
    this.midi = const Value.absent(),
    this.midiPrograms = const Value.absent(),
    this.clickGrouping = const Value.absent(),
    this.clickSubdivision = const Value.absent(),
    this.clickAccent = const Value.absent(),
    this.noteSpace = const Value.absent(),
    this.partNotes = const Value.absent(),
    this.revision = const Value.absent(),
    this.syncedData = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PersonalOverlaysCompanion.insert({
    this.ownerId = const Value.absent(),
    required String songId,
    this.transpose = const Value.absent(),
    this.capo = const Value.absent(),
    this.capoFret = const Value.absent(),
    this.fontScale = const Value.absent(),
    this.notes = const Value.absent(),
    this.chordView = const Value.absent(),
    this.liveView = const Value.absent(),
    this.hideAnnotations = const Value.absent(),
    this.verseChords = const Value.absent(),
    this.stackedChoruses = const Value.absent(),
    this.diagrams = const Value.absent(),
    this.cropPdf = const Value.absent(),
    this.midi = const Value.absent(),
    this.midiPrograms = const Value.absent(),
    this.clickGrouping = const Value.absent(),
    this.clickSubdivision = const Value.absent(),
    this.clickAccent = const Value.absent(),
    this.noteSpace = const Value.absent(),
    this.partNotes = const Value.absent(),
    this.revision = const Value.absent(),
    this.syncedData = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : songId = Value(songId);
  static Insertable<SongOverlay> custom({
    Expression<String>? ownerId,
    Expression<String>? songId,
    Expression<int>? transpose,
    Expression<int>? capo,
    Expression<int>? capoFret,
    Expression<double>? fontScale,
    Expression<String>? notes,
    Expression<String>? chordView,
    Expression<String>? liveView,
    Expression<bool>? hideAnnotations,
    Expression<String>? verseChords,
    Expression<bool>? stackedChoruses,
    Expression<bool>? diagrams,
    Expression<bool>? cropPdf,
    Expression<String>? midi,
    Expression<String>? midiPrograms,
    Expression<String>? clickGrouping,
    Expression<String>? clickSubdivision,
    Expression<bool>? clickAccent,
    Expression<String>? noteSpace,
    Expression<String>? partNotes,
    Expression<int>? revision,
    Expression<String>? syncedData,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerId != null) 'owner_id': ownerId,
      if (songId != null) 'song_id': songId,
      if (transpose != null) 'transpose': transpose,
      if (capo != null) 'capo': capo,
      if (capoFret != null) 'capo_fret': capoFret,
      if (fontScale != null) 'font_scale': fontScale,
      if (notes != null) 'notes': notes,
      if (chordView != null) 'chord_view': chordView,
      if (liveView != null) 'live_view': liveView,
      if (hideAnnotations != null) 'hide_annotations': hideAnnotations,
      if (verseChords != null) 'verse_chords': verseChords,
      if (stackedChoruses != null) 'stacked_choruses': stackedChoruses,
      if (diagrams != null) 'diagrams': diagrams,
      if (cropPdf != null) 'crop_pdf': cropPdf,
      if (midi != null) 'midi': midi,
      if (midiPrograms != null) 'midi_programs': midiPrograms,
      if (clickGrouping != null) 'click_grouping': clickGrouping,
      if (clickSubdivision != null) 'click_subdivision': clickSubdivision,
      if (clickAccent != null) 'click_accent': clickAccent,
      if (noteSpace != null) 'note_space': noteSpace,
      if (partNotes != null) 'part_notes': partNotes,
      if (revision != null) 'revision': revision,
      if (syncedData != null) 'synced_data': syncedData,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PersonalOverlaysCompanion copyWith({
    Value<String>? ownerId,
    Value<String>? songId,
    Value<int>? transpose,
    Value<int>? capo,
    Value<int?>? capoFret,
    Value<double>? fontScale,
    Value<String?>? notes,
    Value<ChordView?>? chordView,
    Value<String?>? liveView,
    Value<bool>? hideAnnotations,
    Value<VerseChords?>? verseChords,
    Value<bool?>? stackedChoruses,
    Value<bool?>? diagrams,
    Value<bool?>? cropPdf,
    Value<MidiProgram?>? midi,
    Value<MidiPrograms?>? midiPrograms,
    Value<String?>? clickGrouping,
    Value<Subdivision?>? clickSubdivision,
    Value<bool?>? clickAccent,
    Value<NoteSpace?>? noteSpace,
    Value<PartNotes?>? partNotes,
    Value<int>? revision,
    Value<String?>? syncedData,
    Value<int>? rowid,
  }) {
    return PersonalOverlaysCompanion(
      ownerId: ownerId ?? this.ownerId,
      songId: songId ?? this.songId,
      transpose: transpose ?? this.transpose,
      capo: capo ?? this.capo,
      capoFret: capoFret ?? this.capoFret,
      fontScale: fontScale ?? this.fontScale,
      notes: notes ?? this.notes,
      chordView: chordView ?? this.chordView,
      liveView: liveView ?? this.liveView,
      hideAnnotations: hideAnnotations ?? this.hideAnnotations,
      verseChords: verseChords ?? this.verseChords,
      stackedChoruses: stackedChoruses ?? this.stackedChoruses,
      diagrams: diagrams ?? this.diagrams,
      cropPdf: cropPdf ?? this.cropPdf,
      midi: midi ?? this.midi,
      midiPrograms: midiPrograms ?? this.midiPrograms,
      clickGrouping: clickGrouping ?? this.clickGrouping,
      clickSubdivision: clickSubdivision ?? this.clickSubdivision,
      clickAccent: clickAccent ?? this.clickAccent,
      noteSpace: noteSpace ?? this.noteSpace,
      partNotes: partNotes ?? this.partNotes,
      revision: revision ?? this.revision,
      syncedData: syncedData ?? this.syncedData,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<String>(songId.value);
    }
    if (transpose.present) {
      map['transpose'] = Variable<int>(transpose.value);
    }
    if (capo.present) {
      map['capo'] = Variable<int>(capo.value);
    }
    if (capoFret.present) {
      map['capo_fret'] = Variable<int>(capoFret.value);
    }
    if (fontScale.present) {
      map['font_scale'] = Variable<double>(fontScale.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (chordView.present) {
      map['chord_view'] = Variable<String>(
        $PersonalOverlaysTable.$converterchordViewn.toSql(chordView.value),
      );
    }
    if (liveView.present) {
      map['live_view'] = Variable<String>(liveView.value);
    }
    if (hideAnnotations.present) {
      map['hide_annotations'] = Variable<bool>(hideAnnotations.value);
    }
    if (verseChords.present) {
      map['verse_chords'] = Variable<String>(
        $PersonalOverlaysTable.$converterverseChordsn.toSql(verseChords.value),
      );
    }
    if (stackedChoruses.present) {
      map['stacked_choruses'] = Variable<bool>(stackedChoruses.value);
    }
    if (diagrams.present) {
      map['diagrams'] = Variable<bool>(diagrams.value);
    }
    if (cropPdf.present) {
      map['crop_pdf'] = Variable<bool>(cropPdf.value);
    }
    if (midi.present) {
      map['midi'] = Variable<String>(
        $PersonalOverlaysTable.$convertermidi.toSql(midi.value),
      );
    }
    if (midiPrograms.present) {
      map['midi_programs'] = Variable<String>(
        $PersonalOverlaysTable.$convertermidiPrograms.toSql(midiPrograms.value),
      );
    }
    if (clickGrouping.present) {
      map['click_grouping'] = Variable<String>(clickGrouping.value);
    }
    if (clickSubdivision.present) {
      map['click_subdivision'] = Variable<String>(
        $PersonalOverlaysTable.$converterclickSubdivisionn.toSql(
          clickSubdivision.value,
        ),
      );
    }
    if (clickAccent.present) {
      map['click_accent'] = Variable<bool>(clickAccent.value);
    }
    if (noteSpace.present) {
      map['note_space'] = Variable<String>(
        $PersonalOverlaysTable.$converternoteSpacen.toSql(noteSpace.value),
      );
    }
    if (partNotes.present) {
      map['part_notes'] = Variable<String>(
        $PersonalOverlaysTable.$converterpartNotes.toSql(partNotes.value),
      );
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (syncedData.present) {
      map['synced_data'] = Variable<String>(syncedData.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PersonalOverlaysCompanion(')
          ..write('ownerId: $ownerId, ')
          ..write('songId: $songId, ')
          ..write('transpose: $transpose, ')
          ..write('capo: $capo, ')
          ..write('capoFret: $capoFret, ')
          ..write('fontScale: $fontScale, ')
          ..write('notes: $notes, ')
          ..write('chordView: $chordView, ')
          ..write('liveView: $liveView, ')
          ..write('hideAnnotations: $hideAnnotations, ')
          ..write('verseChords: $verseChords, ')
          ..write('stackedChoruses: $stackedChoruses, ')
          ..write('diagrams: $diagrams, ')
          ..write('cropPdf: $cropPdf, ')
          ..write('midi: $midi, ')
          ..write('midiPrograms: $midiPrograms, ')
          ..write('clickGrouping: $clickGrouping, ')
          ..write('clickSubdivision: $clickSubdivision, ')
          ..write('clickAccent: $clickAccent, ')
          ..write('noteSpace: $noteSpace, ')
          ..write('partNotes: $partNotes, ')
          ..write('revision: $revision, ')
          ..write('syncedData: $syncedData, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BandArrangementsTable extends BandArrangements
    with TableInfo<$BandArrangementsTable, BandArrangement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BandArrangementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _bandIdMeta = const VerificationMeta('bandId');
  @override
  late final GeneratedColumn<String> bandId = GeneratedColumn<String>(
    'band_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<String> songId = GeneratedColumn<String>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id)',
    ),
  );
  static const VerificationMeta _transposeMeta = const VerificationMeta(
    'transpose',
  );
  @override
  late final GeneratedColumn<int> transpose = GeneratedColumn<int>(
    'transpose',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  @override
  late final GeneratedColumn<String> sequence = GeneratedColumn<String>(
    'sequence',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tempoMeta = const VerificationMeta('tempo');
  @override
  late final GeneratedColumn<int> tempo = GeneratedColumn<int>(
    'tempo',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedByMeta = const VerificationMeta(
    'updatedBy',
  );
  @override
  late final GeneratedColumn<String> updatedBy = GeneratedColumn<String>(
    'updated_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
    bandId,
    songId,
    transpose,
    sequence,
    tempo,
    updatedBy,
    revision,
    deleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'band_arrangements';
  @override
  VerificationContext validateIntegrity(
    Insertable<BandArrangement> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('band_id')) {
      context.handle(
        _bandIdMeta,
        bandId.isAcceptableOrUnknown(data['band_id']!, _bandIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bandIdMeta);
    }
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('transpose')) {
      context.handle(
        _transposeMeta,
        transpose.isAcceptableOrUnknown(data['transpose']!, _transposeMeta),
      );
    }
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    }
    if (data.containsKey('tempo')) {
      context.handle(
        _tempoMeta,
        tempo.isAcceptableOrUnknown(data['tempo']!, _tempoMeta),
      );
    }
    if (data.containsKey('updated_by')) {
      context.handle(
        _updatedByMeta,
        updatedBy.isAcceptableOrUnknown(data['updated_by']!, _updatedByMeta),
      );
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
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
  Set<GeneratedColumn> get $primaryKey => {bandId, songId};
  @override
  BandArrangement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BandArrangement(
      bandId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}band_id'],
      )!,
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_id'],
      )!,
      transpose: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}transpose'],
      )!,
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sequence'],
      ),
      tempo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tempo'],
      ),
      updatedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_by'],
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
    );
  }

  @override
  $BandArrangementsTable createAlias(String alias) {
    return $BandArrangementsTable(attachedDatabase, alias);
  }
}

class BandArrangement extends DataClass implements Insertable<BandArrangement> {
  final String bandId;
  final String songId;

  /// Semitones relative to the song's key.
  final int transpose;

  /// Song sequence (`{x_sequence}` syntax); null = as in the song.
  final String? sequence;

  /// Tempo in BPM; null = as in the song (`{tempo}`).
  final int? tempo;

  /// User who changed the arrangement last, as the server reports it
  /// (ADR-0045, schema 22). Null for the local band and for arrangements
  /// synced before.
  final String? updatedBy;

  /// Server revision; 0 = not on the server.
  final int revision;

  /// Removed ("as in the song"); kept until the removal reached the server.
  final bool deleted;
  const BandArrangement({
    required this.bandId,
    required this.songId,
    required this.transpose,
    this.sequence,
    this.tempo,
    this.updatedBy,
    required this.revision,
    required this.deleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['band_id'] = Variable<String>(bandId);
    map['song_id'] = Variable<String>(songId);
    map['transpose'] = Variable<int>(transpose);
    if (!nullToAbsent || sequence != null) {
      map['sequence'] = Variable<String>(sequence);
    }
    if (!nullToAbsent || tempo != null) {
      map['tempo'] = Variable<int>(tempo);
    }
    if (!nullToAbsent || updatedBy != null) {
      map['updated_by'] = Variable<String>(updatedBy);
    }
    map['revision'] = Variable<int>(revision);
    map['deleted'] = Variable<bool>(deleted);
    return map;
  }

  BandArrangementsCompanion toCompanion(bool nullToAbsent) {
    return BandArrangementsCompanion(
      bandId: Value(bandId),
      songId: Value(songId),
      transpose: Value(transpose),
      sequence: sequence == null && nullToAbsent
          ? const Value.absent()
          : Value(sequence),
      tempo: tempo == null && nullToAbsent
          ? const Value.absent()
          : Value(tempo),
      updatedBy: updatedBy == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedBy),
      revision: Value(revision),
      deleted: Value(deleted),
    );
  }

  factory BandArrangement.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BandArrangement(
      bandId: serializer.fromJson<String>(json['bandId']),
      songId: serializer.fromJson<String>(json['songId']),
      transpose: serializer.fromJson<int>(json['transpose']),
      sequence: serializer.fromJson<String?>(json['sequence']),
      tempo: serializer.fromJson<int?>(json['tempo']),
      updatedBy: serializer.fromJson<String?>(json['updatedBy']),
      revision: serializer.fromJson<int>(json['revision']),
      deleted: serializer.fromJson<bool>(json['deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'bandId': serializer.toJson<String>(bandId),
      'songId': serializer.toJson<String>(songId),
      'transpose': serializer.toJson<int>(transpose),
      'sequence': serializer.toJson<String?>(sequence),
      'tempo': serializer.toJson<int?>(tempo),
      'updatedBy': serializer.toJson<String?>(updatedBy),
      'revision': serializer.toJson<int>(revision),
      'deleted': serializer.toJson<bool>(deleted),
    };
  }

  BandArrangement copyWith({
    String? bandId,
    String? songId,
    int? transpose,
    Value<String?> sequence = const Value.absent(),
    Value<int?> tempo = const Value.absent(),
    Value<String?> updatedBy = const Value.absent(),
    int? revision,
    bool? deleted,
  }) => BandArrangement(
    bandId: bandId ?? this.bandId,
    songId: songId ?? this.songId,
    transpose: transpose ?? this.transpose,
    sequence: sequence.present ? sequence.value : this.sequence,
    tempo: tempo.present ? tempo.value : this.tempo,
    updatedBy: updatedBy.present ? updatedBy.value : this.updatedBy,
    revision: revision ?? this.revision,
    deleted: deleted ?? this.deleted,
  );
  BandArrangement copyWithCompanion(BandArrangementsCompanion data) {
    return BandArrangement(
      bandId: data.bandId.present ? data.bandId.value : this.bandId,
      songId: data.songId.present ? data.songId.value : this.songId,
      transpose: data.transpose.present ? data.transpose.value : this.transpose,
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      tempo: data.tempo.present ? data.tempo.value : this.tempo,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      revision: data.revision.present ? data.revision.value : this.revision,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BandArrangement(')
          ..write('bandId: $bandId, ')
          ..write('songId: $songId, ')
          ..write('transpose: $transpose, ')
          ..write('sequence: $sequence, ')
          ..write('tempo: $tempo, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('revision: $revision, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    bandId,
    songId,
    transpose,
    sequence,
    tempo,
    updatedBy,
    revision,
    deleted,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BandArrangement &&
          other.bandId == this.bandId &&
          other.songId == this.songId &&
          other.transpose == this.transpose &&
          other.sequence == this.sequence &&
          other.tempo == this.tempo &&
          other.updatedBy == this.updatedBy &&
          other.revision == this.revision &&
          other.deleted == this.deleted);
}

class BandArrangementsCompanion extends UpdateCompanion<BandArrangement> {
  final Value<String> bandId;
  final Value<String> songId;
  final Value<int> transpose;
  final Value<String?> sequence;
  final Value<int?> tempo;
  final Value<String?> updatedBy;
  final Value<int> revision;
  final Value<bool> deleted;
  final Value<int> rowid;
  const BandArrangementsCompanion({
    this.bandId = const Value.absent(),
    this.songId = const Value.absent(),
    this.transpose = const Value.absent(),
    this.sequence = const Value.absent(),
    this.tempo = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.revision = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BandArrangementsCompanion.insert({
    required String bandId,
    required String songId,
    this.transpose = const Value.absent(),
    this.sequence = const Value.absent(),
    this.tempo = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.revision = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : bandId = Value(bandId),
       songId = Value(songId);
  static Insertable<BandArrangement> custom({
    Expression<String>? bandId,
    Expression<String>? songId,
    Expression<int>? transpose,
    Expression<String>? sequence,
    Expression<int>? tempo,
    Expression<String>? updatedBy,
    Expression<int>? revision,
    Expression<bool>? deleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (bandId != null) 'band_id': bandId,
      if (songId != null) 'song_id': songId,
      if (transpose != null) 'transpose': transpose,
      if (sequence != null) 'sequence': sequence,
      if (tempo != null) 'tempo': tempo,
      if (updatedBy != null) 'updated_by': updatedBy,
      if (revision != null) 'revision': revision,
      if (deleted != null) 'deleted': deleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BandArrangementsCompanion copyWith({
    Value<String>? bandId,
    Value<String>? songId,
    Value<int>? transpose,
    Value<String?>? sequence,
    Value<int?>? tempo,
    Value<String?>? updatedBy,
    Value<int>? revision,
    Value<bool>? deleted,
    Value<int>? rowid,
  }) {
    return BandArrangementsCompanion(
      bandId: bandId ?? this.bandId,
      songId: songId ?? this.songId,
      transpose: transpose ?? this.transpose,
      sequence: sequence ?? this.sequence,
      tempo: tempo ?? this.tempo,
      updatedBy: updatedBy ?? this.updatedBy,
      revision: revision ?? this.revision,
      deleted: deleted ?? this.deleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (bandId.present) {
      map['band_id'] = Variable<String>(bandId.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<String>(songId.value);
    }
    if (transpose.present) {
      map['transpose'] = Variable<int>(transpose.value);
    }
    if (sequence.present) {
      map['sequence'] = Variable<String>(sequence.value);
    }
    if (tempo.present) {
      map['tempo'] = Variable<int>(tempo.value);
    }
    if (updatedBy.present) {
      map['updated_by'] = Variable<String>(updatedBy.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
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
    return (StringBuffer('BandArrangementsCompanion(')
          ..write('bandId: $bandId, ')
          ..write('songId: $songId, ')
          ..write('transpose: $transpose, ')
          ..write('sequence: $sequence, ')
          ..write('tempo: $tempo, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('revision: $revision, ')
          ..write('deleted: $deleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserSettingsTable extends UserSettings
    with TableInfo<$UserSettingsTable, UserSettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  @override
  late final GeneratedColumn<String> data = GeneratedColumn<String>(
    'data',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _dirtyKeysMeta = const VerificationMeta(
    'dirtyKeys',
  );
  @override
  late final GeneratedColumn<String> dirtyKeys = GeneratedColumn<String>(
    'dirty_keys',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _adoptingMeta = const VerificationMeta(
    'adopting',
  );
  @override
  late final GeneratedColumn<bool> adopting = GeneratedColumn<bool>(
    'adopting',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("adopting" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerId,
    data,
    dirtyKeys,
    revision,
    adopting,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserSettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('data')) {
      context.handle(
        _dataMeta,
        this.data.isAcceptableOrUnknown(data['data']!, _dataMeta),
      );
    }
    if (data.containsKey('dirty_keys')) {
      context.handle(
        _dirtyKeysMeta,
        dirtyKeys.isAcceptableOrUnknown(data['dirty_keys']!, _dirtyKeysMeta),
      );
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    if (data.containsKey('adopting')) {
      context.handle(
        _adoptingMeta,
        adopting.isAcceptableOrUnknown(data['adopting']!, _adoptingMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerId};
  @override
  UserSettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserSettingsRow(
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      data: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}data'],
      )!,
      dirtyKeys: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dirty_keys'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      adopting: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}adopting'],
      )!,
    );
  }

  @override
  $UserSettingsTable createAlias(String alias) {
    return $UserSettingsTable(attachedDatabase, alias);
  }
}

class UserSettingsRow extends DataClass implements Insertable<UserSettingsRow> {
  /// Server user ID, or [localOwnerId] while signed out.
  final String ownerId;

  /// The settings as a JSON object; keys this app version does not know
  /// (from a newer version on another device) are kept.
  final String data;

  /// JSON list of the keys changed here and not yet on the server.
  final String dirtyKeys;

  /// Server revision; 0 = not on the server, -1 = load again from the
  /// server (`PersonalSettings.reload`, #1803).
  final int revision;

  /// Copied from the signed-out settings at the first sign-in on this
  /// device: replaced by the person's settings from the server, or
  /// uploaded if the server has none yet (ADR-0027).
  final bool adopting;
  const UserSettingsRow({
    required this.ownerId,
    required this.data,
    required this.dirtyKeys,
    required this.revision,
    required this.adopting,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_id'] = Variable<String>(ownerId);
    map['data'] = Variable<String>(data);
    map['dirty_keys'] = Variable<String>(dirtyKeys);
    map['revision'] = Variable<int>(revision);
    map['adopting'] = Variable<bool>(adopting);
    return map;
  }

  UserSettingsCompanion toCompanion(bool nullToAbsent) {
    return UserSettingsCompanion(
      ownerId: Value(ownerId),
      data: Value(data),
      dirtyKeys: Value(dirtyKeys),
      revision: Value(revision),
      adopting: Value(adopting),
    );
  }

  factory UserSettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserSettingsRow(
      ownerId: serializer.fromJson<String>(json['ownerId']),
      data: serializer.fromJson<String>(json['data']),
      dirtyKeys: serializer.fromJson<String>(json['dirtyKeys']),
      revision: serializer.fromJson<int>(json['revision']),
      adopting: serializer.fromJson<bool>(json['adopting']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerId': serializer.toJson<String>(ownerId),
      'data': serializer.toJson<String>(data),
      'dirtyKeys': serializer.toJson<String>(dirtyKeys),
      'revision': serializer.toJson<int>(revision),
      'adopting': serializer.toJson<bool>(adopting),
    };
  }

  UserSettingsRow copyWith({
    String? ownerId,
    String? data,
    String? dirtyKeys,
    int? revision,
    bool? adopting,
  }) => UserSettingsRow(
    ownerId: ownerId ?? this.ownerId,
    data: data ?? this.data,
    dirtyKeys: dirtyKeys ?? this.dirtyKeys,
    revision: revision ?? this.revision,
    adopting: adopting ?? this.adopting,
  );
  UserSettingsRow copyWithCompanion(UserSettingsCompanion data) {
    return UserSettingsRow(
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      data: data.data.present ? data.data.value : this.data,
      dirtyKeys: data.dirtyKeys.present ? data.dirtyKeys.value : this.dirtyKeys,
      revision: data.revision.present ? data.revision.value : this.revision,
      adopting: data.adopting.present ? data.adopting.value : this.adopting,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserSettingsRow(')
          ..write('ownerId: $ownerId, ')
          ..write('data: $data, ')
          ..write('dirtyKeys: $dirtyKeys, ')
          ..write('revision: $revision, ')
          ..write('adopting: $adopting')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(ownerId, data, dirtyKeys, revision, adopting);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserSettingsRow &&
          other.ownerId == this.ownerId &&
          other.data == this.data &&
          other.dirtyKeys == this.dirtyKeys &&
          other.revision == this.revision &&
          other.adopting == this.adopting);
}

class UserSettingsCompanion extends UpdateCompanion<UserSettingsRow> {
  final Value<String> ownerId;
  final Value<String> data;
  final Value<String> dirtyKeys;
  final Value<int> revision;
  final Value<bool> adopting;
  final Value<int> rowid;
  const UserSettingsCompanion({
    this.ownerId = const Value.absent(),
    this.data = const Value.absent(),
    this.dirtyKeys = const Value.absent(),
    this.revision = const Value.absent(),
    this.adopting = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserSettingsCompanion.insert({
    required String ownerId,
    this.data = const Value.absent(),
    this.dirtyKeys = const Value.absent(),
    this.revision = const Value.absent(),
    this.adopting = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : ownerId = Value(ownerId);
  static Insertable<UserSettingsRow> custom({
    Expression<String>? ownerId,
    Expression<String>? data,
    Expression<String>? dirtyKeys,
    Expression<int>? revision,
    Expression<bool>? adopting,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerId != null) 'owner_id': ownerId,
      if (data != null) 'data': data,
      if (dirtyKeys != null) 'dirty_keys': dirtyKeys,
      if (revision != null) 'revision': revision,
      if (adopting != null) 'adopting': adopting,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserSettingsCompanion copyWith({
    Value<String>? ownerId,
    Value<String>? data,
    Value<String>? dirtyKeys,
    Value<int>? revision,
    Value<bool>? adopting,
    Value<int>? rowid,
  }) {
    return UserSettingsCompanion(
      ownerId: ownerId ?? this.ownerId,
      data: data ?? this.data,
      dirtyKeys: dirtyKeys ?? this.dirtyKeys,
      revision: revision ?? this.revision,
      adopting: adopting ?? this.adopting,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (data.present) {
      map['data'] = Variable<String>(data.value);
    }
    if (dirtyKeys.present) {
      map['dirty_keys'] = Variable<String>(dirtyKeys.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (adopting.present) {
      map['adopting'] = Variable<bool>(adopting.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserSettingsCompanion(')
          ..write('ownerId: $ownerId, ')
          ..write('data: $data, ')
          ..write('dirtyKeys: $dirtyKeys, ')
          ..write('revision: $revision, ')
          ..write('adopting: $adopting, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AnnotationsTable extends Annotations
    with TableInfo<$AnnotationsTable, AnnotationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AnnotationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<String> songId = GeneratedColumn<String>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id)',
    ),
  );
  static const VerificationMeta _targetMeta = const VerificationMeta('target');
  @override
  late final GeneratedColumn<String> target = GeneratedColumn<String>(
    'target',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _strokeMeta = const VerificationMeta('stroke');
  @override
  late final GeneratedColumn<String> stroke = GeneratedColumn<String>(
    'stroke',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pendingMeta = const VerificationMeta(
    'pending',
  );
  @override
  late final GeneratedColumn<int> pending = GeneratedColumn<int>(
    'pending',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    songId,
    target,
    stroke,
    updatedAt,
    pending,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'annotations';
  @override
  VerificationContext validateIntegrity(
    Insertable<AnnotationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('target')) {
      context.handle(
        _targetMeta,
        target.isAcceptableOrUnknown(data['target']!, _targetMeta),
      );
    }
    if (data.containsKey('stroke')) {
      context.handle(
        _strokeMeta,
        stroke.isAcceptableOrUnknown(data['stroke']!, _strokeMeta),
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
    if (data.containsKey('pending')) {
      context.handle(
        _pendingMeta,
        pending.isAcceptableOrUnknown(data['pending']!, _pendingMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AnnotationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AnnotationRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_id'],
      )!,
      target: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target'],
      )!,
      stroke: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stroke'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      pending: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pending'],
      )!,
    );
  }

  @override
  $AnnotationsTable createAlias(String alias) {
    return $AnnotationsTable(attachedDatabase, alias);
  }
}

class AnnotationRow extends DataClass implements Insertable<AnnotationRow> {
  /// UUID of the stroke.
  final String id;

  /// Server user ID, or [localOwnerId] (as for personal overlays).
  final String ownerId;
  final String songId;

  /// What is annotated: empty for the ChordPro text, otherwise the ID of a
  /// PDF attachment.
  final String target;

  /// The stroke as JSON (`AnnotationStroke.toJson`); null for an erased
  /// stroke whose erase is not on the server yet (tombstone).
  final String? stroke;

  /// Last change in milliseconds since the epoch; also the drawing order.
  final int updatedAt;

  /// Grows with every local change not yet pushed; 0 = as on the server.
  final int pending;
  const AnnotationRow({
    required this.id,
    required this.ownerId,
    required this.songId,
    required this.target,
    this.stroke,
    required this.updatedAt,
    required this.pending,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['song_id'] = Variable<String>(songId);
    map['target'] = Variable<String>(target);
    if (!nullToAbsent || stroke != null) {
      map['stroke'] = Variable<String>(stroke);
    }
    map['updated_at'] = Variable<int>(updatedAt);
    map['pending'] = Variable<int>(pending);
    return map;
  }

  AnnotationsCompanion toCompanion(bool nullToAbsent) {
    return AnnotationsCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      songId: Value(songId),
      target: Value(target),
      stroke: stroke == null && nullToAbsent
          ? const Value.absent()
          : Value(stroke),
      updatedAt: Value(updatedAt),
      pending: Value(pending),
    );
  }

  factory AnnotationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AnnotationRow(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['ownerId']),
      songId: serializer.fromJson<String>(json['songId']),
      target: serializer.fromJson<String>(json['target']),
      stroke: serializer.fromJson<String?>(json['stroke']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      pending: serializer.fromJson<int>(json['pending']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'ownerId': serializer.toJson<String>(ownerId),
      'songId': serializer.toJson<String>(songId),
      'target': serializer.toJson<String>(target),
      'stroke': serializer.toJson<String?>(stroke),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'pending': serializer.toJson<int>(pending),
    };
  }

  AnnotationRow copyWith({
    String? id,
    String? ownerId,
    String? songId,
    String? target,
    Value<String?> stroke = const Value.absent(),
    int? updatedAt,
    int? pending,
  }) => AnnotationRow(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    songId: songId ?? this.songId,
    target: target ?? this.target,
    stroke: stroke.present ? stroke.value : this.stroke,
    updatedAt: updatedAt ?? this.updatedAt,
    pending: pending ?? this.pending,
  );
  AnnotationRow copyWithCompanion(AnnotationsCompanion data) {
    return AnnotationRow(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      songId: data.songId.present ? data.songId.value : this.songId,
      target: data.target.present ? data.target.value : this.target,
      stroke: data.stroke.present ? data.stroke.value : this.stroke,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      pending: data.pending.present ? data.pending.value : this.pending,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AnnotationRow(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('songId: $songId, ')
          ..write('target: $target, ')
          ..write('stroke: $stroke, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('pending: $pending')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, ownerId, songId, target, stroke, updatedAt, pending);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AnnotationRow &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.songId == this.songId &&
          other.target == this.target &&
          other.stroke == this.stroke &&
          other.updatedAt == this.updatedAt &&
          other.pending == this.pending);
}

class AnnotationsCompanion extends UpdateCompanion<AnnotationRow> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> songId;
  final Value<String> target;
  final Value<String?> stroke;
  final Value<int> updatedAt;
  final Value<int> pending;
  final Value<int> rowid;
  const AnnotationsCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.songId = const Value.absent(),
    this.target = const Value.absent(),
    this.stroke = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.pending = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AnnotationsCompanion.insert({
    required String id,
    required String ownerId,
    required String songId,
    this.target = const Value.absent(),
    this.stroke = const Value.absent(),
    required int updatedAt,
    this.pending = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       songId = Value(songId),
       updatedAt = Value(updatedAt);
  static Insertable<AnnotationRow> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? songId,
    Expression<String>? target,
    Expression<String>? stroke,
    Expression<int>? updatedAt,
    Expression<int>? pending,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (songId != null) 'song_id': songId,
      if (target != null) 'target': target,
      if (stroke != null) 'stroke': stroke,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (pending != null) 'pending': pending,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AnnotationsCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? songId,
    Value<String>? target,
    Value<String?>? stroke,
    Value<int>? updatedAt,
    Value<int>? pending,
    Value<int>? rowid,
  }) {
    return AnnotationsCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      songId: songId ?? this.songId,
      target: target ?? this.target,
      stroke: stroke ?? this.stroke,
      updatedAt: updatedAt ?? this.updatedAt,
      pending: pending ?? this.pending,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<String>(songId.value);
    }
    if (target.present) {
      map['target'] = Variable<String>(target.value);
    }
    if (stroke.present) {
      map['stroke'] = Variable<String>(stroke.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (pending.present) {
      map['pending'] = Variable<int>(pending.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AnnotationsCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('songId: $songId, ')
          ..write('target: $target, ')
          ..write('stroke: $stroke, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('pending: $pending, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncOutboxTable extends SyncOutbox
    with TableInfo<$SyncOutboxTable, OutboxEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncOutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _collectionMeta = const VerificationMeta(
    'collection',
  );
  @override
  late final GeneratedColumn<String> collection = GeneratedColumn<String>(
    'collection',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordIdMeta = const VerificationMeta(
    'recordId',
  );
  @override
  late final GeneratedColumn<String> recordId = GeneratedColumn<String>(
    'record_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _automaticMeta = const VerificationMeta(
    'automatic',
  );
  @override
  late final GeneratedColumn<bool> automatic = GeneratedColumn<bool>(
    'automatic',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("automatic" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sentMeta = const VerificationMeta('sent');
  @override
  late final GeneratedColumn<String> sent = GeneratedColumn<String>(
    'sent',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _failuresMeta = const VerificationMeta(
    'failures',
  );
  @override
  late final GeneratedColumn<int> failures = GeneratedColumn<int>(
    'failures',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _discardMeta = const VerificationMeta(
    'discard',
  );
  @override
  late final GeneratedColumn<bool> discard = GeneratedColumn<bool>(
    'discard',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("discard" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    collection,
    recordId,
    version,
    userId,
    automatic,
    sent,
    failures,
    lastError,
    discard,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('collection')) {
      context.handle(
        _collectionMeta,
        collection.isAcceptableOrUnknown(data['collection']!, _collectionMeta),
      );
    } else if (isInserting) {
      context.missing(_collectionMeta);
    }
    if (data.containsKey('record_id')) {
      context.handle(
        _recordIdMeta,
        recordId.isAcceptableOrUnknown(data['record_id']!, _recordIdMeta),
      );
    } else if (isInserting) {
      context.missing(_recordIdMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('automatic')) {
      context.handle(
        _automaticMeta,
        automatic.isAcceptableOrUnknown(data['automatic']!, _automaticMeta),
      );
    }
    if (data.containsKey('sent')) {
      context.handle(
        _sentMeta,
        sent.isAcceptableOrUnknown(data['sent']!, _sentMeta),
      );
    }
    if (data.containsKey('failures')) {
      context.handle(
        _failuresMeta,
        failures.isAcceptableOrUnknown(data['failures']!, _failuresMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('discard')) {
      context.handle(
        _discardMeta,
        discard.isAcceptableOrUnknown(data['discard']!, _discardMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {collection, recordId, userId};
  @override
  OutboxEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxEntry(
      collection: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection'],
      )!,
      recordId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}record_id'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      automatic: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}automatic'],
      )!,
      sent: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sent'],
      ),
      failures: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}failures'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      discard: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}discard'],
      )!,
    );
  }

  @override
  $SyncOutboxTable createAlias(String alias) {
    return $SyncOutboxTable(attachedDatabase, alias);
  }
}

class OutboxEntry extends DataClass implements Insertable<OutboxEntry> {
  /// Server collection: `songs`, `setlists` or `attachments`.
  final String collection;
  final String recordId;
  final int version;

  /// The account that made the change (ADR-0078, schema 52): only that
  /// account pushes it. Empty for a change made while nobody was signed in
  /// and for entries of older schemas, which the next account that syncs
  /// pushes.
  final String userId;

  /// Every pending change of the record was made by the app itself, not by
  /// a person: the plays frozen on the gig day (ADR-0046, schema 66). Such
  /// a change gives way to a newer version of the server (#2029).
  final bool automatic;

  /// What was last sent of the record, as a fingerprint (schema 66): when
  /// the answer got lost, the pull tells the own change from one of
  /// another device (#2029). Sets only.
  final String? sent;

  /// How often in a row the server failed on this record, and the last
  /// error (the name of a `BackendErrorKind`; schema 68, #2060).
  final int failures;
  final String? lastError;

  /// The person discarded the change (#2060): the next sync undoes it
  /// instead of sending it. A new change of the record takes it back.
  final bool discard;
  const OutboxEntry({
    required this.collection,
    required this.recordId,
    required this.version,
    required this.userId,
    required this.automatic,
    this.sent,
    required this.failures,
    this.lastError,
    required this.discard,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['collection'] = Variable<String>(collection);
    map['record_id'] = Variable<String>(recordId);
    map['version'] = Variable<int>(version);
    map['user_id'] = Variable<String>(userId);
    map['automatic'] = Variable<bool>(automatic);
    if (!nullToAbsent || sent != null) {
      map['sent'] = Variable<String>(sent);
    }
    map['failures'] = Variable<int>(failures);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['discard'] = Variable<bool>(discard);
    return map;
  }

  SyncOutboxCompanion toCompanion(bool nullToAbsent) {
    return SyncOutboxCompanion(
      collection: Value(collection),
      recordId: Value(recordId),
      version: Value(version),
      userId: Value(userId),
      automatic: Value(automatic),
      sent: sent == null && nullToAbsent ? const Value.absent() : Value(sent),
      failures: Value(failures),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      discard: Value(discard),
    );
  }

  factory OutboxEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxEntry(
      collection: serializer.fromJson<String>(json['collection']),
      recordId: serializer.fromJson<String>(json['recordId']),
      version: serializer.fromJson<int>(json['version']),
      userId: serializer.fromJson<String>(json['userId']),
      automatic: serializer.fromJson<bool>(json['automatic']),
      sent: serializer.fromJson<String?>(json['sent']),
      failures: serializer.fromJson<int>(json['failures']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      discard: serializer.fromJson<bool>(json['discard']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'collection': serializer.toJson<String>(collection),
      'recordId': serializer.toJson<String>(recordId),
      'version': serializer.toJson<int>(version),
      'userId': serializer.toJson<String>(userId),
      'automatic': serializer.toJson<bool>(automatic),
      'sent': serializer.toJson<String?>(sent),
      'failures': serializer.toJson<int>(failures),
      'lastError': serializer.toJson<String?>(lastError),
      'discard': serializer.toJson<bool>(discard),
    };
  }

  OutboxEntry copyWith({
    String? collection,
    String? recordId,
    int? version,
    String? userId,
    bool? automatic,
    Value<String?> sent = const Value.absent(),
    int? failures,
    Value<String?> lastError = const Value.absent(),
    bool? discard,
  }) => OutboxEntry(
    collection: collection ?? this.collection,
    recordId: recordId ?? this.recordId,
    version: version ?? this.version,
    userId: userId ?? this.userId,
    automatic: automatic ?? this.automatic,
    sent: sent.present ? sent.value : this.sent,
    failures: failures ?? this.failures,
    lastError: lastError.present ? lastError.value : this.lastError,
    discard: discard ?? this.discard,
  );
  OutboxEntry copyWithCompanion(SyncOutboxCompanion data) {
    return OutboxEntry(
      collection: data.collection.present
          ? data.collection.value
          : this.collection,
      recordId: data.recordId.present ? data.recordId.value : this.recordId,
      version: data.version.present ? data.version.value : this.version,
      userId: data.userId.present ? data.userId.value : this.userId,
      automatic: data.automatic.present ? data.automatic.value : this.automatic,
      sent: data.sent.present ? data.sent.value : this.sent,
      failures: data.failures.present ? data.failures.value : this.failures,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      discard: data.discard.present ? data.discard.value : this.discard,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxEntry(')
          ..write('collection: $collection, ')
          ..write('recordId: $recordId, ')
          ..write('version: $version, ')
          ..write('userId: $userId, ')
          ..write('automatic: $automatic, ')
          ..write('sent: $sent, ')
          ..write('failures: $failures, ')
          ..write('lastError: $lastError, ')
          ..write('discard: $discard')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    collection,
    recordId,
    version,
    userId,
    automatic,
    sent,
    failures,
    lastError,
    discard,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxEntry &&
          other.collection == this.collection &&
          other.recordId == this.recordId &&
          other.version == this.version &&
          other.userId == this.userId &&
          other.automatic == this.automatic &&
          other.sent == this.sent &&
          other.failures == this.failures &&
          other.lastError == this.lastError &&
          other.discard == this.discard);
}

class SyncOutboxCompanion extends UpdateCompanion<OutboxEntry> {
  final Value<String> collection;
  final Value<String> recordId;
  final Value<int> version;
  final Value<String> userId;
  final Value<bool> automatic;
  final Value<String?> sent;
  final Value<int> failures;
  final Value<String?> lastError;
  final Value<bool> discard;
  final Value<int> rowid;
  const SyncOutboxCompanion({
    this.collection = const Value.absent(),
    this.recordId = const Value.absent(),
    this.version = const Value.absent(),
    this.userId = const Value.absent(),
    this.automatic = const Value.absent(),
    this.sent = const Value.absent(),
    this.failures = const Value.absent(),
    this.lastError = const Value.absent(),
    this.discard = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncOutboxCompanion.insert({
    required String collection,
    required String recordId,
    this.version = const Value.absent(),
    this.userId = const Value.absent(),
    this.automatic = const Value.absent(),
    this.sent = const Value.absent(),
    this.failures = const Value.absent(),
    this.lastError = const Value.absent(),
    this.discard = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : collection = Value(collection),
       recordId = Value(recordId);
  static Insertable<OutboxEntry> custom({
    Expression<String>? collection,
    Expression<String>? recordId,
    Expression<int>? version,
    Expression<String>? userId,
    Expression<bool>? automatic,
    Expression<String>? sent,
    Expression<int>? failures,
    Expression<String>? lastError,
    Expression<bool>? discard,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (collection != null) 'collection': collection,
      if (recordId != null) 'record_id': recordId,
      if (version != null) 'version': version,
      if (userId != null) 'user_id': userId,
      if (automatic != null) 'automatic': automatic,
      if (sent != null) 'sent': sent,
      if (failures != null) 'failures': failures,
      if (lastError != null) 'last_error': lastError,
      if (discard != null) 'discard': discard,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncOutboxCompanion copyWith({
    Value<String>? collection,
    Value<String>? recordId,
    Value<int>? version,
    Value<String>? userId,
    Value<bool>? automatic,
    Value<String?>? sent,
    Value<int>? failures,
    Value<String?>? lastError,
    Value<bool>? discard,
    Value<int>? rowid,
  }) {
    return SyncOutboxCompanion(
      collection: collection ?? this.collection,
      recordId: recordId ?? this.recordId,
      version: version ?? this.version,
      userId: userId ?? this.userId,
      automatic: automatic ?? this.automatic,
      sent: sent ?? this.sent,
      failures: failures ?? this.failures,
      lastError: lastError ?? this.lastError,
      discard: discard ?? this.discard,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (collection.present) {
      map['collection'] = Variable<String>(collection.value);
    }
    if (recordId.present) {
      map['record_id'] = Variable<String>(recordId.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (automatic.present) {
      map['automatic'] = Variable<bool>(automatic.value);
    }
    if (sent.present) {
      map['sent'] = Variable<String>(sent.value);
    }
    if (failures.present) {
      map['failures'] = Variable<int>(failures.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (discard.present) {
      map['discard'] = Variable<bool>(discard.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxCompanion(')
          ..write('collection: $collection, ')
          ..write('recordId: $recordId, ')
          ..write('version: $version, ')
          ..write('userId: $userId, ')
          ..write('automatic: $automatic, ')
          ..write('sent: $sent, ')
          ..write('failures: $failures, ')
          ..write('lastError: $lastError, ')
          ..write('discard: $discard, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncCursorsTable extends SyncCursors
    with TableInfo<$SyncCursorsTable, SyncCursor> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncCursorsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _collectionMeta = const VerificationMeta(
    'collection',
  );
  @override
  late final GeneratedColumn<String> collection = GeneratedColumn<String>(
    'collection',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [scope, collection, revision];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_cursors';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncCursor> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('collection')) {
      context.handle(
        _collectionMeta,
        collection.isAcceptableOrUnknown(data['collection']!, _collectionMeta),
      );
    } else if (isInserting) {
      context.missing(_collectionMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scope, collection};
  @override
  SyncCursor map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncCursor(
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      collection: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
    );
  }

  @override
  $SyncCursorsTable createAlias(String alias) {
    return $SyncCursorsTable(attachedDatabase, alias);
  }
}

class SyncCursor extends DataClass implements Insertable<SyncCursor> {
  final String scope;
  final String collection;
  final int revision;
  const SyncCursor({
    required this.scope,
    required this.collection,
    required this.revision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['scope'] = Variable<String>(scope);
    map['collection'] = Variable<String>(collection);
    map['revision'] = Variable<int>(revision);
    return map;
  }

  SyncCursorsCompanion toCompanion(bool nullToAbsent) {
    return SyncCursorsCompanion(
      scope: Value(scope),
      collection: Value(collection),
      revision: Value(revision),
    );
  }

  factory SyncCursor.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncCursor(
      scope: serializer.fromJson<String>(json['scope']),
      collection: serializer.fromJson<String>(json['collection']),
      revision: serializer.fromJson<int>(json['revision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'scope': serializer.toJson<String>(scope),
      'collection': serializer.toJson<String>(collection),
      'revision': serializer.toJson<int>(revision),
    };
  }

  SyncCursor copyWith({String? scope, String? collection, int? revision}) =>
      SyncCursor(
        scope: scope ?? this.scope,
        collection: collection ?? this.collection,
        revision: revision ?? this.revision,
      );
  SyncCursor copyWithCompanion(SyncCursorsCompanion data) {
    return SyncCursor(
      scope: data.scope.present ? data.scope.value : this.scope,
      collection: data.collection.present
          ? data.collection.value
          : this.collection,
      revision: data.revision.present ? data.revision.value : this.revision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncCursor(')
          ..write('scope: $scope, ')
          ..write('collection: $collection, ')
          ..write('revision: $revision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(scope, collection, revision);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncCursor &&
          other.scope == this.scope &&
          other.collection == this.collection &&
          other.revision == this.revision);
}

class SyncCursorsCompanion extends UpdateCompanion<SyncCursor> {
  final Value<String> scope;
  final Value<String> collection;
  final Value<int> revision;
  final Value<int> rowid;
  const SyncCursorsCompanion({
    this.scope = const Value.absent(),
    this.collection = const Value.absent(),
    this.revision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncCursorsCompanion.insert({
    required String scope,
    required String collection,
    this.revision = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : scope = Value(scope),
       collection = Value(collection);
  static Insertable<SyncCursor> custom({
    Expression<String>? scope,
    Expression<String>? collection,
    Expression<int>? revision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scope != null) 'scope': scope,
      if (collection != null) 'collection': collection,
      if (revision != null) 'revision': revision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncCursorsCompanion copyWith({
    Value<String>? scope,
    Value<String>? collection,
    Value<int>? revision,
    Value<int>? rowid,
  }) {
    return SyncCursorsCompanion(
      scope: scope ?? this.scope,
      collection: collection ?? this.collection,
      revision: revision ?? this.revision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (collection.present) {
      map['collection'] = Variable<String>(collection.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncCursorsCompanion(')
          ..write('scope: $scope, ')
          ..write('collection: $collection, ')
          ..write('revision: $revision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SongConflictsTable extends SongConflicts
    with TableInfo<$SongConflictsTable, SongConflict> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongConflictsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<String> songId = GeneratedColumn<String>(
    'song_id',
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
  static const VerificationMeta _chordproSourceMeta = const VerificationMeta(
    'chordproSource',
  );
  @override
  late final GeneratedColumn<String> chordproSource = GeneratedColumn<String>(
    'chordpro_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  static const VerificationMeta _detectedAtMeta = const VerificationMeta(
    'detectedAt',
  );
  @override
  late final GeneratedColumn<DateTime> detectedAt = GeneratedColumn<DateTime>(
    'detected_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedByMeta = const VerificationMeta(
    'updatedBy',
  );
  @override
  late final GeneratedColumn<String> updatedBy = GeneratedColumn<String>(
    'updated_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    songId,
    title,
    chordproSource,
    revision,
    deleted,
    detectedAt,
    updatedBy,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'song_conflicts';
  @override
  VerificationContext validateIntegrity(
    Insertable<SongConflict> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('chordpro_source')) {
      context.handle(
        _chordproSourceMeta,
        chordproSource.isAcceptableOrUnknown(
          data['chordpro_source']!,
          _chordproSourceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_chordproSourceMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('detected_at')) {
      context.handle(
        _detectedAtMeta,
        detectedAt.isAcceptableOrUnknown(data['detected_at']!, _detectedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_detectedAtMeta);
    }
    if (data.containsKey('updated_by')) {
      context.handle(
        _updatedByMeta,
        updatedBy.isAcceptableOrUnknown(data['updated_by']!, _updatedByMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {songId};
  @override
  SongConflict map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongConflict(
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      chordproSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chordpro_source'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      detectedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}detected_at'],
      )!,
      updatedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_by'],
      ),
    );
  }

  @override
  $SongConflictsTable createAlias(String alias) {
    return $SongConflictsTable(attachedDatabase, alias);
  }
}

class SongConflict extends DataClass implements Insertable<SongConflict> {
  final String songId;
  final String title;
  final String chordproSource;
  final int revision;

  /// The song was deleted on the server.
  final bool deleted;
  final DateTime detectedAt;

  /// Who changed the song on the server last, as the server reports it
  /// (schema 65, #1895); null for a conflict found before and where unknown.
  final String? updatedBy;
  const SongConflict({
    required this.songId,
    required this.title,
    required this.chordproSource,
    required this.revision,
    required this.deleted,
    required this.detectedAt,
    this.updatedBy,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['song_id'] = Variable<String>(songId);
    map['title'] = Variable<String>(title);
    map['chordpro_source'] = Variable<String>(chordproSource);
    map['revision'] = Variable<int>(revision);
    map['deleted'] = Variable<bool>(deleted);
    map['detected_at'] = Variable<DateTime>(detectedAt);
    if (!nullToAbsent || updatedBy != null) {
      map['updated_by'] = Variable<String>(updatedBy);
    }
    return map;
  }

  SongConflictsCompanion toCompanion(bool nullToAbsent) {
    return SongConflictsCompanion(
      songId: Value(songId),
      title: Value(title),
      chordproSource: Value(chordproSource),
      revision: Value(revision),
      deleted: Value(deleted),
      detectedAt: Value(detectedAt),
      updatedBy: updatedBy == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedBy),
    );
  }

  factory SongConflict.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongConflict(
      songId: serializer.fromJson<String>(json['songId']),
      title: serializer.fromJson<String>(json['title']),
      chordproSource: serializer.fromJson<String>(json['chordproSource']),
      revision: serializer.fromJson<int>(json['revision']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      detectedAt: serializer.fromJson<DateTime>(json['detectedAt']),
      updatedBy: serializer.fromJson<String?>(json['updatedBy']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'songId': serializer.toJson<String>(songId),
      'title': serializer.toJson<String>(title),
      'chordproSource': serializer.toJson<String>(chordproSource),
      'revision': serializer.toJson<int>(revision),
      'deleted': serializer.toJson<bool>(deleted),
      'detectedAt': serializer.toJson<DateTime>(detectedAt),
      'updatedBy': serializer.toJson<String?>(updatedBy),
    };
  }

  SongConflict copyWith({
    String? songId,
    String? title,
    String? chordproSource,
    int? revision,
    bool? deleted,
    DateTime? detectedAt,
    Value<String?> updatedBy = const Value.absent(),
  }) => SongConflict(
    songId: songId ?? this.songId,
    title: title ?? this.title,
    chordproSource: chordproSource ?? this.chordproSource,
    revision: revision ?? this.revision,
    deleted: deleted ?? this.deleted,
    detectedAt: detectedAt ?? this.detectedAt,
    updatedBy: updatedBy.present ? updatedBy.value : this.updatedBy,
  );
  SongConflict copyWithCompanion(SongConflictsCompanion data) {
    return SongConflict(
      songId: data.songId.present ? data.songId.value : this.songId,
      title: data.title.present ? data.title.value : this.title,
      chordproSource: data.chordproSource.present
          ? data.chordproSource.value
          : this.chordproSource,
      revision: data.revision.present ? data.revision.value : this.revision,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      detectedAt: data.detectedAt.present
          ? data.detectedAt.value
          : this.detectedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongConflict(')
          ..write('songId: $songId, ')
          ..write('title: $title, ')
          ..write('chordproSource: $chordproSource, ')
          ..write('revision: $revision, ')
          ..write('deleted: $deleted, ')
          ..write('detectedAt: $detectedAt, ')
          ..write('updatedBy: $updatedBy')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    songId,
    title,
    chordproSource,
    revision,
    deleted,
    detectedAt,
    updatedBy,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongConflict &&
          other.songId == this.songId &&
          other.title == this.title &&
          other.chordproSource == this.chordproSource &&
          other.revision == this.revision &&
          other.deleted == this.deleted &&
          other.detectedAt == this.detectedAt &&
          other.updatedBy == this.updatedBy);
}

class SongConflictsCompanion extends UpdateCompanion<SongConflict> {
  final Value<String> songId;
  final Value<String> title;
  final Value<String> chordproSource;
  final Value<int> revision;
  final Value<bool> deleted;
  final Value<DateTime> detectedAt;
  final Value<String?> updatedBy;
  final Value<int> rowid;
  const SongConflictsCompanion({
    this.songId = const Value.absent(),
    this.title = const Value.absent(),
    this.chordproSource = const Value.absent(),
    this.revision = const Value.absent(),
    this.deleted = const Value.absent(),
    this.detectedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SongConflictsCompanion.insert({
    required String songId,
    required String title,
    required String chordproSource,
    required int revision,
    this.deleted = const Value.absent(),
    required DateTime detectedAt,
    this.updatedBy = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : songId = Value(songId),
       title = Value(title),
       chordproSource = Value(chordproSource),
       revision = Value(revision),
       detectedAt = Value(detectedAt);
  static Insertable<SongConflict> custom({
    Expression<String>? songId,
    Expression<String>? title,
    Expression<String>? chordproSource,
    Expression<int>? revision,
    Expression<bool>? deleted,
    Expression<DateTime>? detectedAt,
    Expression<String>? updatedBy,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (songId != null) 'song_id': songId,
      if (title != null) 'title': title,
      if (chordproSource != null) 'chordpro_source': chordproSource,
      if (revision != null) 'revision': revision,
      if (deleted != null) 'deleted': deleted,
      if (detectedAt != null) 'detected_at': detectedAt,
      if (updatedBy != null) 'updated_by': updatedBy,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SongConflictsCompanion copyWith({
    Value<String>? songId,
    Value<String>? title,
    Value<String>? chordproSource,
    Value<int>? revision,
    Value<bool>? deleted,
    Value<DateTime>? detectedAt,
    Value<String?>? updatedBy,
    Value<int>? rowid,
  }) {
    return SongConflictsCompanion(
      songId: songId ?? this.songId,
      title: title ?? this.title,
      chordproSource: chordproSource ?? this.chordproSource,
      revision: revision ?? this.revision,
      deleted: deleted ?? this.deleted,
      detectedAt: detectedAt ?? this.detectedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (songId.present) {
      map['song_id'] = Variable<String>(songId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (chordproSource.present) {
      map['chordpro_source'] = Variable<String>(chordproSource.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (detectedAt.present) {
      map['detected_at'] = Variable<DateTime>(detectedAt.value);
    }
    if (updatedBy.present) {
      map['updated_by'] = Variable<String>(updatedBy.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongConflictsCompanion(')
          ..write('songId: $songId, ')
          ..write('title: $title, ')
          ..write('chordproSource: $chordproSource, ')
          ..write('revision: $revision, ')
          ..write('deleted: $deleted, ')
          ..write('detectedAt: $detectedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChangeLogTable extends ChangeLog
    with TableInfo<$ChangeLogTable, ChangeLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChangeLogTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ChangeKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ChangeKind>($ChangeLogTable.$converterkind);
  static const VerificationMeta _scopeIdMeta = const VerificationMeta(
    'scopeId',
  );
  @override
  late final GeneratedColumn<String> scopeId = GeneratedColumn<String>(
    'scope_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordIdMeta = const VerificationMeta(
    'recordId',
  );
  @override
  late final GeneratedColumn<String> recordId = GeneratedColumn<String>(
    'record_id',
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
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _detailsMeta = const VerificationMeta(
    'details',
  );
  @override
  late final GeneratedColumn<String> details = GeneratedColumn<String>(
    'details',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    at,
    kind,
    scopeId,
    recordId,
    title,
    userId,
    details,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'change_log';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChangeLogRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('scope_id')) {
      context.handle(
        _scopeIdMeta,
        scopeId.isAcceptableOrUnknown(data['scope_id']!, _scopeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeIdMeta);
    }
    if (data.containsKey('record_id')) {
      context.handle(
        _recordIdMeta,
        recordId.isAcceptableOrUnknown(data['record_id']!, _recordIdMeta),
      );
    } else if (isInserting) {
      context.missing(_recordIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('details')) {
      context.handle(
        _detailsMeta,
        details.isAcceptableOrUnknown(data['details']!, _detailsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ChangeLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChangeLogRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}at'],
      )!,
      kind: $ChangeLogTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      scopeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope_id'],
      )!,
      recordId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}record_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      details: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}details'],
      )!,
    );
  }

  @override
  $ChangeLogTable createAlias(String alias) {
    return $ChangeLogTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ChangeKind, String, String> $converterkind =
      const EnumNameConverter<ChangeKind>(ChangeKind.values);
}

class ChangeLogRow extends DataClass implements Insertable<ChangeLogRow> {
  final int id;

  /// When the sync applied the change on this device (compared with the
  /// overview's "last shown", also a time on this device).
  final DateTime at;
  final ChangeKind kind;

  /// The organization of a song, the band of a set.
  final String scopeId;

  /// The song or set.
  final String recordId;

  /// Title of the song or name of the set at the time of the change.
  final String title;

  /// Who made the change (`created_by` of a new song, otherwise
  /// `updated_by`).
  final String? userId;

  /// What changed, as the JSON of `ChangeDetails`.
  final String details;
  const ChangeLogRow({
    required this.id,
    required this.at,
    required this.kind,
    required this.scopeId,
    required this.recordId,
    required this.title,
    this.userId,
    required this.details,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['at'] = Variable<DateTime>(at);
    {
      map['kind'] = Variable<String>(
        $ChangeLogTable.$converterkind.toSql(kind),
      );
    }
    map['scope_id'] = Variable<String>(scopeId);
    map['record_id'] = Variable<String>(recordId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['details'] = Variable<String>(details);
    return map;
  }

  ChangeLogCompanion toCompanion(bool nullToAbsent) {
    return ChangeLogCompanion(
      id: Value(id),
      at: Value(at),
      kind: Value(kind),
      scopeId: Value(scopeId),
      recordId: Value(recordId),
      title: Value(title),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      details: Value(details),
    );
  }

  factory ChangeLogRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChangeLogRow(
      id: serializer.fromJson<int>(json['id']),
      at: serializer.fromJson<DateTime>(json['at']),
      kind: $ChangeLogTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      scopeId: serializer.fromJson<String>(json['scopeId']),
      recordId: serializer.fromJson<String>(json['recordId']),
      title: serializer.fromJson<String>(json['title']),
      userId: serializer.fromJson<String?>(json['userId']),
      details: serializer.fromJson<String>(json['details']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'at': serializer.toJson<DateTime>(at),
      'kind': serializer.toJson<String>(
        $ChangeLogTable.$converterkind.toJson(kind),
      ),
      'scopeId': serializer.toJson<String>(scopeId),
      'recordId': serializer.toJson<String>(recordId),
      'title': serializer.toJson<String>(title),
      'userId': serializer.toJson<String?>(userId),
      'details': serializer.toJson<String>(details),
    };
  }

  ChangeLogRow copyWith({
    int? id,
    DateTime? at,
    ChangeKind? kind,
    String? scopeId,
    String? recordId,
    String? title,
    Value<String?> userId = const Value.absent(),
    String? details,
  }) => ChangeLogRow(
    id: id ?? this.id,
    at: at ?? this.at,
    kind: kind ?? this.kind,
    scopeId: scopeId ?? this.scopeId,
    recordId: recordId ?? this.recordId,
    title: title ?? this.title,
    userId: userId.present ? userId.value : this.userId,
    details: details ?? this.details,
  );
  ChangeLogRow copyWithCompanion(ChangeLogCompanion data) {
    return ChangeLogRow(
      id: data.id.present ? data.id.value : this.id,
      at: data.at.present ? data.at.value : this.at,
      kind: data.kind.present ? data.kind.value : this.kind,
      scopeId: data.scopeId.present ? data.scopeId.value : this.scopeId,
      recordId: data.recordId.present ? data.recordId.value : this.recordId,
      title: data.title.present ? data.title.value : this.title,
      userId: data.userId.present ? data.userId.value : this.userId,
      details: data.details.present ? data.details.value : this.details,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChangeLogRow(')
          ..write('id: $id, ')
          ..write('at: $at, ')
          ..write('kind: $kind, ')
          ..write('scopeId: $scopeId, ')
          ..write('recordId: $recordId, ')
          ..write('title: $title, ')
          ..write('userId: $userId, ')
          ..write('details: $details')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, at, kind, scopeId, recordId, title, userId, details);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChangeLogRow &&
          other.id == this.id &&
          other.at == this.at &&
          other.kind == this.kind &&
          other.scopeId == this.scopeId &&
          other.recordId == this.recordId &&
          other.title == this.title &&
          other.userId == this.userId &&
          other.details == this.details);
}

class ChangeLogCompanion extends UpdateCompanion<ChangeLogRow> {
  final Value<int> id;
  final Value<DateTime> at;
  final Value<ChangeKind> kind;
  final Value<String> scopeId;
  final Value<String> recordId;
  final Value<String> title;
  final Value<String?> userId;
  final Value<String> details;
  const ChangeLogCompanion({
    this.id = const Value.absent(),
    this.at = const Value.absent(),
    this.kind = const Value.absent(),
    this.scopeId = const Value.absent(),
    this.recordId = const Value.absent(),
    this.title = const Value.absent(),
    this.userId = const Value.absent(),
    this.details = const Value.absent(),
  });
  ChangeLogCompanion.insert({
    this.id = const Value.absent(),
    required DateTime at,
    required ChangeKind kind,
    required String scopeId,
    required String recordId,
    required String title,
    this.userId = const Value.absent(),
    this.details = const Value.absent(),
  }) : at = Value(at),
       kind = Value(kind),
       scopeId = Value(scopeId),
       recordId = Value(recordId),
       title = Value(title);
  static Insertable<ChangeLogRow> custom({
    Expression<int>? id,
    Expression<DateTime>? at,
    Expression<String>? kind,
    Expression<String>? scopeId,
    Expression<String>? recordId,
    Expression<String>? title,
    Expression<String>? userId,
    Expression<String>? details,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (at != null) 'at': at,
      if (kind != null) 'kind': kind,
      if (scopeId != null) 'scope_id': scopeId,
      if (recordId != null) 'record_id': recordId,
      if (title != null) 'title': title,
      if (userId != null) 'user_id': userId,
      if (details != null) 'details': details,
    });
  }

  ChangeLogCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? at,
    Value<ChangeKind>? kind,
    Value<String>? scopeId,
    Value<String>? recordId,
    Value<String>? title,
    Value<String?>? userId,
    Value<String>? details,
  }) {
    return ChangeLogCompanion(
      id: id ?? this.id,
      at: at ?? this.at,
      kind: kind ?? this.kind,
      scopeId: scopeId ?? this.scopeId,
      recordId: recordId ?? this.recordId,
      title: title ?? this.title,
      userId: userId ?? this.userId,
      details: details ?? this.details,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $ChangeLogTable.$converterkind.toSql(kind.value),
      );
    }
    if (scopeId.present) {
      map['scope_id'] = Variable<String>(scopeId.value);
    }
    if (recordId.present) {
      map['record_id'] = Variable<String>(recordId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (details.present) {
      map['details'] = Variable<String>(details.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChangeLogCompanion(')
          ..write('id: $id, ')
          ..write('at: $at, ')
          ..write('kind: $kind, ')
          ..write('scopeId: $scopeId, ')
          ..write('recordId: $recordId, ')
          ..write('title: $title, ')
          ..write('userId: $userId, ')
          ..write('details: $details')
          ..write(')'))
        .toString();
  }
}

class $SongDraftsTable extends SongDrafts
    with TableInfo<$SongDraftsTable, SongDraft> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongDraftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _draftKeyMeta = const VerificationMeta(
    'draftKey',
  );
  @override
  late final GeneratedColumn<String> draftKey = GeneratedColumn<String>(
    'draft_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseSourceMeta = const VerificationMeta(
    'baseSource',
  );
  @override
  late final GeneratedColumn<String> baseSource = GeneratedColumn<String>(
    'base_source',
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
    ownerId,
    draftKey,
    source,
    baseSource,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'song_drafts';
  @override
  VerificationContext validateIntegrity(
    Insertable<SongDraft> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('draft_key')) {
      context.handle(
        _draftKeyMeta,
        draftKey.isAcceptableOrUnknown(data['draft_key']!, _draftKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_draftKeyMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('base_source')) {
      context.handle(
        _baseSourceMeta,
        baseSource.isAcceptableOrUnknown(data['base_source']!, _baseSourceMeta),
      );
    } else if (isInserting) {
      context.missing(_baseSourceMeta);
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
  Set<GeneratedColumn> get $primaryKey => {ownerId, draftKey};
  @override
  SongDraft map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongDraft(
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      draftKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draft_key'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      baseSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_source'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SongDraftsTable createAlias(String alias) {
    return $SongDraftsTable(attachedDatabase, alias);
  }
}

class SongDraft extends DataClass implements Insertable<SongDraft> {
  /// The person, or [localOwnerId] without an account.
  final String ownerId;

  /// The song, or `new:<library>` for a song that does not exist yet.
  final String draftKey;
  final String source;

  /// The saved text the draft started from, to tell that the song changed
  /// in the meantime.
  final String baseSource;
  final DateTime updatedAt;
  const SongDraft({
    required this.ownerId,
    required this.draftKey,
    required this.source,
    required this.baseSource,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_id'] = Variable<String>(ownerId);
    map['draft_key'] = Variable<String>(draftKey);
    map['source'] = Variable<String>(source);
    map['base_source'] = Variable<String>(baseSource);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  SongDraftsCompanion toCompanion(bool nullToAbsent) {
    return SongDraftsCompanion(
      ownerId: Value(ownerId),
      draftKey: Value(draftKey),
      source: Value(source),
      baseSource: Value(baseSource),
      updatedAt: Value(updatedAt),
    );
  }

  factory SongDraft.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongDraft(
      ownerId: serializer.fromJson<String>(json['ownerId']),
      draftKey: serializer.fromJson<String>(json['draftKey']),
      source: serializer.fromJson<String>(json['source']),
      baseSource: serializer.fromJson<String>(json['baseSource']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerId': serializer.toJson<String>(ownerId),
      'draftKey': serializer.toJson<String>(draftKey),
      'source': serializer.toJson<String>(source),
      'baseSource': serializer.toJson<String>(baseSource),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SongDraft copyWith({
    String? ownerId,
    String? draftKey,
    String? source,
    String? baseSource,
    DateTime? updatedAt,
  }) => SongDraft(
    ownerId: ownerId ?? this.ownerId,
    draftKey: draftKey ?? this.draftKey,
    source: source ?? this.source,
    baseSource: baseSource ?? this.baseSource,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SongDraft copyWithCompanion(SongDraftsCompanion data) {
    return SongDraft(
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      draftKey: data.draftKey.present ? data.draftKey.value : this.draftKey,
      source: data.source.present ? data.source.value : this.source,
      baseSource: data.baseSource.present
          ? data.baseSource.value
          : this.baseSource,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongDraft(')
          ..write('ownerId: $ownerId, ')
          ..write('draftKey: $draftKey, ')
          ..write('source: $source, ')
          ..write('baseSource: $baseSource, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(ownerId, draftKey, source, baseSource, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongDraft &&
          other.ownerId == this.ownerId &&
          other.draftKey == this.draftKey &&
          other.source == this.source &&
          other.baseSource == this.baseSource &&
          other.updatedAt == this.updatedAt);
}

class SongDraftsCompanion extends UpdateCompanion<SongDraft> {
  final Value<String> ownerId;
  final Value<String> draftKey;
  final Value<String> source;
  final Value<String> baseSource;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SongDraftsCompanion({
    this.ownerId = const Value.absent(),
    this.draftKey = const Value.absent(),
    this.source = const Value.absent(),
    this.baseSource = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SongDraftsCompanion.insert({
    required String ownerId,
    required String draftKey,
    required String source,
    required String baseSource,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : ownerId = Value(ownerId),
       draftKey = Value(draftKey),
       source = Value(source),
       baseSource = Value(baseSource),
       updatedAt = Value(updatedAt);
  static Insertable<SongDraft> custom({
    Expression<String>? ownerId,
    Expression<String>? draftKey,
    Expression<String>? source,
    Expression<String>? baseSource,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerId != null) 'owner_id': ownerId,
      if (draftKey != null) 'draft_key': draftKey,
      if (source != null) 'source': source,
      if (baseSource != null) 'base_source': baseSource,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SongDraftsCompanion copyWith({
    Value<String>? ownerId,
    Value<String>? draftKey,
    Value<String>? source,
    Value<String>? baseSource,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return SongDraftsCompanion(
      ownerId: ownerId ?? this.ownerId,
      draftKey: draftKey ?? this.draftKey,
      source: source ?? this.source,
      baseSource: baseSource ?? this.baseSource,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (draftKey.present) {
      map['draft_key'] = Variable<String>(draftKey.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (baseSource.present) {
      map['base_source'] = Variable<String>(baseSource.value);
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
    return (StringBuffer('SongDraftsCompanion(')
          ..write('ownerId: $ownerId, ')
          ..write('draftKey: $draftKey, ')
          ..write('source: $source, ')
          ..write('baseSource: $baseSource, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OrgPlaysTable extends OrgPlays with TableInfo<$OrgPlaysTable, OrgPlay> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OrgPlaysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _organizationIdMeta = const VerificationMeta(
    'organizationId',
  );
  @override
  late final GeneratedColumn<String> organizationId = GeneratedColumn<String>(
    'organization_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<String> songId = GeneratedColumn<String>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bandIdMeta = const VerificationMeta('bandId');
  @override
  late final GeneratedColumn<String> bandId = GeneratedColumn<String>(
    'band_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bandNameMeta = const VerificationMeta(
    'bandName',
  );
  @override
  late final GeneratedColumn<String> bandName = GeneratedColumn<String>(
    'band_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _playCountMeta = const VerificationMeta(
    'playCount',
  );
  @override
  late final GeneratedColumn<int> playCount = GeneratedColumn<int>(
    'play_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastPlayedMeta = const VerificationMeta(
    'lastPlayed',
  );
  @override
  late final GeneratedColumn<DateTime> lastPlayed = GeneratedColumn<DateTime>(
    'last_played',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _playedKeyMeta = const VerificationMeta(
    'playedKey',
  );
  @override
  late final GeneratedColumn<String> playedKey = GeneratedColumn<String>(
    'played_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<DateTime>?, String>
  playDates = GeneratedColumn<String>(
    'play_dates',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<List<DateTime>?>($OrgPlaysTable.$converterplayDatesn);
  @override
  List<GeneratedColumn> get $columns => [
    organizationId,
    songId,
    bandId,
    bandName,
    playCount,
    lastPlayed,
    playedKey,
    playDates,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'org_plays';
  @override
  VerificationContext validateIntegrity(
    Insertable<OrgPlay> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('organization_id')) {
      context.handle(
        _organizationIdMeta,
        organizationId.isAcceptableOrUnknown(
          data['organization_id']!,
          _organizationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_organizationIdMeta);
    }
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('band_id')) {
      context.handle(
        _bandIdMeta,
        bandId.isAcceptableOrUnknown(data['band_id']!, _bandIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bandIdMeta);
    }
    if (data.containsKey('band_name')) {
      context.handle(
        _bandNameMeta,
        bandName.isAcceptableOrUnknown(data['band_name']!, _bandNameMeta),
      );
    } else if (isInserting) {
      context.missing(_bandNameMeta);
    }
    if (data.containsKey('play_count')) {
      context.handle(
        _playCountMeta,
        playCount.isAcceptableOrUnknown(data['play_count']!, _playCountMeta),
      );
    } else if (isInserting) {
      context.missing(_playCountMeta);
    }
    if (data.containsKey('last_played')) {
      context.handle(
        _lastPlayedMeta,
        lastPlayed.isAcceptableOrUnknown(data['last_played']!, _lastPlayedMeta),
      );
    } else if (isInserting) {
      context.missing(_lastPlayedMeta);
    }
    if (data.containsKey('played_key')) {
      context.handle(
        _playedKeyMeta,
        playedKey.isAcceptableOrUnknown(data['played_key']!, _playedKeyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {songId, bandId};
  @override
  OrgPlay map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OrgPlay(
      organizationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}organization_id'],
      )!,
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_id'],
      )!,
      bandId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}band_id'],
      )!,
      bandName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}band_name'],
      )!,
      playCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}play_count'],
      )!,
      lastPlayed: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_played'],
      )!,
      playedKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}played_key'],
      ),
      playDates: $OrgPlaysTable.$converterplayDatesn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}play_dates'],
        ),
      ),
    );
  }

  @override
  $OrgPlaysTable createAlias(String alias) {
    return $OrgPlaysTable(attachedDatabase, alias);
  }

  static TypeConverter<List<DateTime>, String> $converterplayDates =
      const DatesConverter();
  static TypeConverter<List<DateTime>?, String?> $converterplayDatesn =
      NullAwareTypeConverter.wrap($converterplayDates);
}

class OrgPlay extends DataClass implements Insertable<OrgPlay> {
  final String organizationId;
  final String songId;
  final String bandId;
  final String bandName;

  /// Past sets of the band with the song.
  final int playCount;
  final DateTime lastPlayed;

  /// The key of the most recent play with frozen values, if any.
  final String? playedKey;

  /// The gig dates of the plays, one per set (schema 61, #1802); null when
  /// the last sync was with a server that does not send them.
  final List<DateTime>? playDates;
  const OrgPlay({
    required this.organizationId,
    required this.songId,
    required this.bandId,
    required this.bandName,
    required this.playCount,
    required this.lastPlayed,
    this.playedKey,
    this.playDates,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['organization_id'] = Variable<String>(organizationId);
    map['song_id'] = Variable<String>(songId);
    map['band_id'] = Variable<String>(bandId);
    map['band_name'] = Variable<String>(bandName);
    map['play_count'] = Variable<int>(playCount);
    map['last_played'] = Variable<DateTime>(lastPlayed);
    if (!nullToAbsent || playedKey != null) {
      map['played_key'] = Variable<String>(playedKey);
    }
    if (!nullToAbsent || playDates != null) {
      map['play_dates'] = Variable<String>(
        $OrgPlaysTable.$converterplayDatesn.toSql(playDates),
      );
    }
    return map;
  }

  OrgPlaysCompanion toCompanion(bool nullToAbsent) {
    return OrgPlaysCompanion(
      organizationId: Value(organizationId),
      songId: Value(songId),
      bandId: Value(bandId),
      bandName: Value(bandName),
      playCount: Value(playCount),
      lastPlayed: Value(lastPlayed),
      playedKey: playedKey == null && nullToAbsent
          ? const Value.absent()
          : Value(playedKey),
      playDates: playDates == null && nullToAbsent
          ? const Value.absent()
          : Value(playDates),
    );
  }

  factory OrgPlay.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OrgPlay(
      organizationId: serializer.fromJson<String>(json['organizationId']),
      songId: serializer.fromJson<String>(json['songId']),
      bandId: serializer.fromJson<String>(json['bandId']),
      bandName: serializer.fromJson<String>(json['bandName']),
      playCount: serializer.fromJson<int>(json['playCount']),
      lastPlayed: serializer.fromJson<DateTime>(json['lastPlayed']),
      playedKey: serializer.fromJson<String?>(json['playedKey']),
      playDates: serializer.fromJson<List<DateTime>?>(json['playDates']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'organizationId': serializer.toJson<String>(organizationId),
      'songId': serializer.toJson<String>(songId),
      'bandId': serializer.toJson<String>(bandId),
      'bandName': serializer.toJson<String>(bandName),
      'playCount': serializer.toJson<int>(playCount),
      'lastPlayed': serializer.toJson<DateTime>(lastPlayed),
      'playedKey': serializer.toJson<String?>(playedKey),
      'playDates': serializer.toJson<List<DateTime>?>(playDates),
    };
  }

  OrgPlay copyWith({
    String? organizationId,
    String? songId,
    String? bandId,
    String? bandName,
    int? playCount,
    DateTime? lastPlayed,
    Value<String?> playedKey = const Value.absent(),
    Value<List<DateTime>?> playDates = const Value.absent(),
  }) => OrgPlay(
    organizationId: organizationId ?? this.organizationId,
    songId: songId ?? this.songId,
    bandId: bandId ?? this.bandId,
    bandName: bandName ?? this.bandName,
    playCount: playCount ?? this.playCount,
    lastPlayed: lastPlayed ?? this.lastPlayed,
    playedKey: playedKey.present ? playedKey.value : this.playedKey,
    playDates: playDates.present ? playDates.value : this.playDates,
  );
  OrgPlay copyWithCompanion(OrgPlaysCompanion data) {
    return OrgPlay(
      organizationId: data.organizationId.present
          ? data.organizationId.value
          : this.organizationId,
      songId: data.songId.present ? data.songId.value : this.songId,
      bandId: data.bandId.present ? data.bandId.value : this.bandId,
      bandName: data.bandName.present ? data.bandName.value : this.bandName,
      playCount: data.playCount.present ? data.playCount.value : this.playCount,
      lastPlayed: data.lastPlayed.present
          ? data.lastPlayed.value
          : this.lastPlayed,
      playedKey: data.playedKey.present ? data.playedKey.value : this.playedKey,
      playDates: data.playDates.present ? data.playDates.value : this.playDates,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OrgPlay(')
          ..write('organizationId: $organizationId, ')
          ..write('songId: $songId, ')
          ..write('bandId: $bandId, ')
          ..write('bandName: $bandName, ')
          ..write('playCount: $playCount, ')
          ..write('lastPlayed: $lastPlayed, ')
          ..write('playedKey: $playedKey, ')
          ..write('playDates: $playDates')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    organizationId,
    songId,
    bandId,
    bandName,
    playCount,
    lastPlayed,
    playedKey,
    playDates,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OrgPlay &&
          other.organizationId == this.organizationId &&
          other.songId == this.songId &&
          other.bandId == this.bandId &&
          other.bandName == this.bandName &&
          other.playCount == this.playCount &&
          other.lastPlayed == this.lastPlayed &&
          other.playedKey == this.playedKey &&
          other.playDates == this.playDates);
}

class OrgPlaysCompanion extends UpdateCompanion<OrgPlay> {
  final Value<String> organizationId;
  final Value<String> songId;
  final Value<String> bandId;
  final Value<String> bandName;
  final Value<int> playCount;
  final Value<DateTime> lastPlayed;
  final Value<String?> playedKey;
  final Value<List<DateTime>?> playDates;
  final Value<int> rowid;
  const OrgPlaysCompanion({
    this.organizationId = const Value.absent(),
    this.songId = const Value.absent(),
    this.bandId = const Value.absent(),
    this.bandName = const Value.absent(),
    this.playCount = const Value.absent(),
    this.lastPlayed = const Value.absent(),
    this.playedKey = const Value.absent(),
    this.playDates = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OrgPlaysCompanion.insert({
    required String organizationId,
    required String songId,
    required String bandId,
    required String bandName,
    required int playCount,
    required DateTime lastPlayed,
    this.playedKey = const Value.absent(),
    this.playDates = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : organizationId = Value(organizationId),
       songId = Value(songId),
       bandId = Value(bandId),
       bandName = Value(bandName),
       playCount = Value(playCount),
       lastPlayed = Value(lastPlayed);
  static Insertable<OrgPlay> custom({
    Expression<String>? organizationId,
    Expression<String>? songId,
    Expression<String>? bandId,
    Expression<String>? bandName,
    Expression<int>? playCount,
    Expression<DateTime>? lastPlayed,
    Expression<String>? playedKey,
    Expression<String>? playDates,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (organizationId != null) 'organization_id': organizationId,
      if (songId != null) 'song_id': songId,
      if (bandId != null) 'band_id': bandId,
      if (bandName != null) 'band_name': bandName,
      if (playCount != null) 'play_count': playCount,
      if (lastPlayed != null) 'last_played': lastPlayed,
      if (playedKey != null) 'played_key': playedKey,
      if (playDates != null) 'play_dates': playDates,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OrgPlaysCompanion copyWith({
    Value<String>? organizationId,
    Value<String>? songId,
    Value<String>? bandId,
    Value<String>? bandName,
    Value<int>? playCount,
    Value<DateTime>? lastPlayed,
    Value<String?>? playedKey,
    Value<List<DateTime>?>? playDates,
    Value<int>? rowid,
  }) {
    return OrgPlaysCompanion(
      organizationId: organizationId ?? this.organizationId,
      songId: songId ?? this.songId,
      bandId: bandId ?? this.bandId,
      bandName: bandName ?? this.bandName,
      playCount: playCount ?? this.playCount,
      lastPlayed: lastPlayed ?? this.lastPlayed,
      playedKey: playedKey ?? this.playedKey,
      playDates: playDates ?? this.playDates,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (organizationId.present) {
      map['organization_id'] = Variable<String>(organizationId.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<String>(songId.value);
    }
    if (bandId.present) {
      map['band_id'] = Variable<String>(bandId.value);
    }
    if (bandName.present) {
      map['band_name'] = Variable<String>(bandName.value);
    }
    if (playCount.present) {
      map['play_count'] = Variable<int>(playCount.value);
    }
    if (lastPlayed.present) {
      map['last_played'] = Variable<DateTime>(lastPlayed.value);
    }
    if (playedKey.present) {
      map['played_key'] = Variable<String>(playedKey.value);
    }
    if (playDates.present) {
      map['play_dates'] = Variable<String>(
        $OrgPlaysTable.$converterplayDatesn.toSql(playDates.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OrgPlaysCompanion(')
          ..write('organizationId: $organizationId, ')
          ..write('songId: $songId, ')
          ..write('bandId: $bandId, ')
          ..write('bandName: $bandName, ')
          ..write('playCount: $playCount, ')
          ..write('lastPlayed: $lastPlayed, ')
          ..write('playedKey: $playedKey, ')
          ..write('playDates: $playDates, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SongReportsTable extends SongReports
    with TableInfo<$SongReportsTable, SongReportRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongReportsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<String> songId = GeneratedColumn<String>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _libraryIdMeta = const VerificationMeta(
    'libraryId',
  );
  @override
  late final GeneratedColumn<String> libraryId = GeneratedColumn<String>(
    'library_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorIdMeta = const VerificationMeta(
    'authorId',
  );
  @override
  late final GeneratedColumn<String> authorId = GeneratedColumn<String>(
    'author_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commentMeta = const VerificationMeta(
    'comment',
  );
  @override
  late final GeneratedColumn<String> comment = GeneratedColumn<String>(
    'comment',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _locationMeta = const VerificationMeta(
    'location',
  );
  @override
  late final GeneratedColumn<String> location = GeneratedColumn<String>(
    'location',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _screenshotFileMeta = const VerificationMeta(
    'screenshotFile',
  );
  @override
  late final GeneratedColumn<String> screenshotFile = GeneratedColumn<String>(
    'screenshot_file',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _remoteScreenshotMeta = const VerificationMeta(
    'remoteScreenshot',
  );
  @override
  late final GeneratedColumn<String> remoteScreenshot = GeneratedColumn<String>(
    'remote_screenshot',
    aliasedName,
    true,
    type: DriftSqlType.string,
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
    defaultValue: const Constant('open'),
  );
  static const VerificationMeta _resolutionMeta = const VerificationMeta(
    'resolution',
  );
  @override
  late final GeneratedColumn<String> resolution = GeneratedColumn<String>(
    'resolution',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _resolvedByMeta = const VerificationMeta(
    'resolvedBy',
  );
  @override
  late final GeneratedColumn<String> resolvedBy = GeneratedColumn<String>(
    'resolved_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _resolvedAtMeta = const VerificationMeta(
    'resolvedAt',
  );
  @override
  late final GeneratedColumn<DateTime> resolvedAt = GeneratedColumn<DateTime>(
    'resolved_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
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
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  static const VerificationMeta _purgedMeta = const VerificationMeta('purged');
  @override
  late final GeneratedColumn<bool> purged = GeneratedColumn<bool>(
    'purged',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("purged" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<UploadRefusal?, String>
  uploadRefused = GeneratedColumn<String>(
    'upload_refused',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<UploadRefusal?>($SongReportsTable.$converteruploadRefusedn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    songId,
    libraryId,
    authorId,
    category,
    comment,
    location,
    screenshotFile,
    remoteScreenshot,
    status,
    resolution,
    resolvedBy,
    resolvedAt,
    createdAt,
    revision,
    deleted,
    purged,
    uploadRefused,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'song_reports';
  @override
  VerificationContext validateIntegrity(
    Insertable<SongReportRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('library_id')) {
      context.handle(
        _libraryIdMeta,
        libraryId.isAcceptableOrUnknown(data['library_id']!, _libraryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_libraryIdMeta);
    }
    if (data.containsKey('author_id')) {
      context.handle(
        _authorIdMeta,
        authorId.isAcceptableOrUnknown(data['author_id']!, _authorIdMeta),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('comment')) {
      context.handle(
        _commentMeta,
        comment.isAcceptableOrUnknown(data['comment']!, _commentMeta),
      );
    }
    if (data.containsKey('location')) {
      context.handle(
        _locationMeta,
        location.isAcceptableOrUnknown(data['location']!, _locationMeta),
      );
    }
    if (data.containsKey('screenshot_file')) {
      context.handle(
        _screenshotFileMeta,
        screenshotFile.isAcceptableOrUnknown(
          data['screenshot_file']!,
          _screenshotFileMeta,
        ),
      );
    }
    if (data.containsKey('remote_screenshot')) {
      context.handle(
        _remoteScreenshotMeta,
        remoteScreenshot.isAcceptableOrUnknown(
          data['remote_screenshot']!,
          _remoteScreenshotMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('resolution')) {
      context.handle(
        _resolutionMeta,
        resolution.isAcceptableOrUnknown(data['resolution']!, _resolutionMeta),
      );
    }
    if (data.containsKey('resolved_by')) {
      context.handle(
        _resolvedByMeta,
        resolvedBy.isAcceptableOrUnknown(data['resolved_by']!, _resolvedByMeta),
      );
    }
    if (data.containsKey('resolved_at')) {
      context.handle(
        _resolvedAtMeta,
        resolvedAt.isAcceptableOrUnknown(data['resolved_at']!, _resolvedAtMeta),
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
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('purged')) {
      context.handle(
        _purgedMeta,
        purged.isAcceptableOrUnknown(data['purged']!, _purgedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SongReportRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongReportRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_id'],
      )!,
      libraryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}library_id'],
      )!,
      authorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_id'],
      ),
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      comment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}comment'],
      )!,
      location: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location'],
      ),
      screenshotFile: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}screenshot_file'],
      ),
      remoteScreenshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_screenshot'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      resolution: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resolution'],
      ),
      resolvedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resolved_by'],
      ),
      resolvedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}resolved_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      purged: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}purged'],
      )!,
      uploadRefused: $SongReportsTable.$converteruploadRefusedn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}upload_refused'],
        ),
      ),
    );
  }

  @override
  $SongReportsTable createAlias(String alias) {
    return $SongReportsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<UploadRefusal, String, String>
  $converteruploadRefused = const EnumNameConverter<UploadRefusal>(
    UploadRefusal.values,
  );
  static JsonTypeConverter2<UploadRefusal?, String?, String?>
  $converteruploadRefusedn = JsonTypeConverter2.asNullable(
    $converteruploadRefused,
  );
}

class SongReportRow extends DataClass implements Insertable<SongReportRow> {
  /// UUID created on the device.
  final String id;
  final String songId;

  /// The song's library: an organization or [localBandId].
  final String libraryId;

  /// Server user ID of the reporter, [localOwnerId] in the local library;
  /// null once the reporter deleted their account (ADR-0052).
  final String? authorId;

  /// `chords`, `lyrics`, `key`, `sequence`, `tempo`, `formatting`,
  /// `sheet_music` or `other` (`SongReportCategory`).
  final String category;
  final String comment;

  /// Where in the song, as JSON (`SongReportLocation`).
  final String? location;

  /// Screenshot file in the attachment storage, null if none or not
  /// downloaded yet.
  final String? screenshotFile;

  /// Name of the screenshot file on the server, null until uploaded or
  /// without a screenshot.
  final String? remoteScreenshot;

  /// `open`, `resolved` or `withdrawn` (`SongReportStatus`).
  final String status;
  final String? resolution;
  final String? resolvedBy;
  final DateTime? resolvedAt;
  final DateTime createdAt;
  final int revision;
  final bool deleted;

  /// Purged with its song (ADR-0043): no text, location or screenshot.
  final bool purged;

  /// Why the server refused to take the new report (#1269, schema 44);
  /// null when it is on the server or not sent yet. Like a refused
  /// attachment upload (#1225), a refused report stays on this device only
  /// and is not sent again until the person sends it again.
  final UploadRefusal? uploadRefused;
  const SongReportRow({
    required this.id,
    required this.songId,
    required this.libraryId,
    this.authorId,
    required this.category,
    required this.comment,
    this.location,
    this.screenshotFile,
    this.remoteScreenshot,
    required this.status,
    this.resolution,
    this.resolvedBy,
    this.resolvedAt,
    required this.createdAt,
    required this.revision,
    required this.deleted,
    required this.purged,
    this.uploadRefused,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['song_id'] = Variable<String>(songId);
    map['library_id'] = Variable<String>(libraryId);
    if (!nullToAbsent || authorId != null) {
      map['author_id'] = Variable<String>(authorId);
    }
    map['category'] = Variable<String>(category);
    map['comment'] = Variable<String>(comment);
    if (!nullToAbsent || location != null) {
      map['location'] = Variable<String>(location);
    }
    if (!nullToAbsent || screenshotFile != null) {
      map['screenshot_file'] = Variable<String>(screenshotFile);
    }
    if (!nullToAbsent || remoteScreenshot != null) {
      map['remote_screenshot'] = Variable<String>(remoteScreenshot);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || resolution != null) {
      map['resolution'] = Variable<String>(resolution);
    }
    if (!nullToAbsent || resolvedBy != null) {
      map['resolved_by'] = Variable<String>(resolvedBy);
    }
    if (!nullToAbsent || resolvedAt != null) {
      map['resolved_at'] = Variable<DateTime>(resolvedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['revision'] = Variable<int>(revision);
    map['deleted'] = Variable<bool>(deleted);
    map['purged'] = Variable<bool>(purged);
    if (!nullToAbsent || uploadRefused != null) {
      map['upload_refused'] = Variable<String>(
        $SongReportsTable.$converteruploadRefusedn.toSql(uploadRefused),
      );
    }
    return map;
  }

  SongReportsCompanion toCompanion(bool nullToAbsent) {
    return SongReportsCompanion(
      id: Value(id),
      songId: Value(songId),
      libraryId: Value(libraryId),
      authorId: authorId == null && nullToAbsent
          ? const Value.absent()
          : Value(authorId),
      category: Value(category),
      comment: Value(comment),
      location: location == null && nullToAbsent
          ? const Value.absent()
          : Value(location),
      screenshotFile: screenshotFile == null && nullToAbsent
          ? const Value.absent()
          : Value(screenshotFile),
      remoteScreenshot: remoteScreenshot == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteScreenshot),
      status: Value(status),
      resolution: resolution == null && nullToAbsent
          ? const Value.absent()
          : Value(resolution),
      resolvedBy: resolvedBy == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedBy),
      resolvedAt: resolvedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedAt),
      createdAt: Value(createdAt),
      revision: Value(revision),
      deleted: Value(deleted),
      purged: Value(purged),
      uploadRefused: uploadRefused == null && nullToAbsent
          ? const Value.absent()
          : Value(uploadRefused),
    );
  }

  factory SongReportRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongReportRow(
      id: serializer.fromJson<String>(json['id']),
      songId: serializer.fromJson<String>(json['songId']),
      libraryId: serializer.fromJson<String>(json['libraryId']),
      authorId: serializer.fromJson<String?>(json['authorId']),
      category: serializer.fromJson<String>(json['category']),
      comment: serializer.fromJson<String>(json['comment']),
      location: serializer.fromJson<String?>(json['location']),
      screenshotFile: serializer.fromJson<String?>(json['screenshotFile']),
      remoteScreenshot: serializer.fromJson<String?>(json['remoteScreenshot']),
      status: serializer.fromJson<String>(json['status']),
      resolution: serializer.fromJson<String?>(json['resolution']),
      resolvedBy: serializer.fromJson<String?>(json['resolvedBy']),
      resolvedAt: serializer.fromJson<DateTime?>(json['resolvedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      revision: serializer.fromJson<int>(json['revision']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      purged: serializer.fromJson<bool>(json['purged']),
      uploadRefused: $SongReportsTable.$converteruploadRefusedn.fromJson(
        serializer.fromJson<String?>(json['uploadRefused']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'songId': serializer.toJson<String>(songId),
      'libraryId': serializer.toJson<String>(libraryId),
      'authorId': serializer.toJson<String?>(authorId),
      'category': serializer.toJson<String>(category),
      'comment': serializer.toJson<String>(comment),
      'location': serializer.toJson<String?>(location),
      'screenshotFile': serializer.toJson<String?>(screenshotFile),
      'remoteScreenshot': serializer.toJson<String?>(remoteScreenshot),
      'status': serializer.toJson<String>(status),
      'resolution': serializer.toJson<String?>(resolution),
      'resolvedBy': serializer.toJson<String?>(resolvedBy),
      'resolvedAt': serializer.toJson<DateTime?>(resolvedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'revision': serializer.toJson<int>(revision),
      'deleted': serializer.toJson<bool>(deleted),
      'purged': serializer.toJson<bool>(purged),
      'uploadRefused': serializer.toJson<String?>(
        $SongReportsTable.$converteruploadRefusedn.toJson(uploadRefused),
      ),
    };
  }

  SongReportRow copyWith({
    String? id,
    String? songId,
    String? libraryId,
    Value<String?> authorId = const Value.absent(),
    String? category,
    String? comment,
    Value<String?> location = const Value.absent(),
    Value<String?> screenshotFile = const Value.absent(),
    Value<String?> remoteScreenshot = const Value.absent(),
    String? status,
    Value<String?> resolution = const Value.absent(),
    Value<String?> resolvedBy = const Value.absent(),
    Value<DateTime?> resolvedAt = const Value.absent(),
    DateTime? createdAt,
    int? revision,
    bool? deleted,
    bool? purged,
    Value<UploadRefusal?> uploadRefused = const Value.absent(),
  }) => SongReportRow(
    id: id ?? this.id,
    songId: songId ?? this.songId,
    libraryId: libraryId ?? this.libraryId,
    authorId: authorId.present ? authorId.value : this.authorId,
    category: category ?? this.category,
    comment: comment ?? this.comment,
    location: location.present ? location.value : this.location,
    screenshotFile: screenshotFile.present
        ? screenshotFile.value
        : this.screenshotFile,
    remoteScreenshot: remoteScreenshot.present
        ? remoteScreenshot.value
        : this.remoteScreenshot,
    status: status ?? this.status,
    resolution: resolution.present ? resolution.value : this.resolution,
    resolvedBy: resolvedBy.present ? resolvedBy.value : this.resolvedBy,
    resolvedAt: resolvedAt.present ? resolvedAt.value : this.resolvedAt,
    createdAt: createdAt ?? this.createdAt,
    revision: revision ?? this.revision,
    deleted: deleted ?? this.deleted,
    purged: purged ?? this.purged,
    uploadRefused: uploadRefused.present
        ? uploadRefused.value
        : this.uploadRefused,
  );
  SongReportRow copyWithCompanion(SongReportsCompanion data) {
    return SongReportRow(
      id: data.id.present ? data.id.value : this.id,
      songId: data.songId.present ? data.songId.value : this.songId,
      libraryId: data.libraryId.present ? data.libraryId.value : this.libraryId,
      authorId: data.authorId.present ? data.authorId.value : this.authorId,
      category: data.category.present ? data.category.value : this.category,
      comment: data.comment.present ? data.comment.value : this.comment,
      location: data.location.present ? data.location.value : this.location,
      screenshotFile: data.screenshotFile.present
          ? data.screenshotFile.value
          : this.screenshotFile,
      remoteScreenshot: data.remoteScreenshot.present
          ? data.remoteScreenshot.value
          : this.remoteScreenshot,
      status: data.status.present ? data.status.value : this.status,
      resolution: data.resolution.present
          ? data.resolution.value
          : this.resolution,
      resolvedBy: data.resolvedBy.present
          ? data.resolvedBy.value
          : this.resolvedBy,
      resolvedAt: data.resolvedAt.present
          ? data.resolvedAt.value
          : this.resolvedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      revision: data.revision.present ? data.revision.value : this.revision,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      purged: data.purged.present ? data.purged.value : this.purged,
      uploadRefused: data.uploadRefused.present
          ? data.uploadRefused.value
          : this.uploadRefused,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongReportRow(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('libraryId: $libraryId, ')
          ..write('authorId: $authorId, ')
          ..write('category: $category, ')
          ..write('comment: $comment, ')
          ..write('location: $location, ')
          ..write('screenshotFile: $screenshotFile, ')
          ..write('remoteScreenshot: $remoteScreenshot, ')
          ..write('status: $status, ')
          ..write('resolution: $resolution, ')
          ..write('resolvedBy: $resolvedBy, ')
          ..write('resolvedAt: $resolvedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('revision: $revision, ')
          ..write('deleted: $deleted, ')
          ..write('purged: $purged, ')
          ..write('uploadRefused: $uploadRefused')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    songId,
    libraryId,
    authorId,
    category,
    comment,
    location,
    screenshotFile,
    remoteScreenshot,
    status,
    resolution,
    resolvedBy,
    resolvedAt,
    createdAt,
    revision,
    deleted,
    purged,
    uploadRefused,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongReportRow &&
          other.id == this.id &&
          other.songId == this.songId &&
          other.libraryId == this.libraryId &&
          other.authorId == this.authorId &&
          other.category == this.category &&
          other.comment == this.comment &&
          other.location == this.location &&
          other.screenshotFile == this.screenshotFile &&
          other.remoteScreenshot == this.remoteScreenshot &&
          other.status == this.status &&
          other.resolution == this.resolution &&
          other.resolvedBy == this.resolvedBy &&
          other.resolvedAt == this.resolvedAt &&
          other.createdAt == this.createdAt &&
          other.revision == this.revision &&
          other.deleted == this.deleted &&
          other.purged == this.purged &&
          other.uploadRefused == this.uploadRefused);
}

class SongReportsCompanion extends UpdateCompanion<SongReportRow> {
  final Value<String> id;
  final Value<String> songId;
  final Value<String> libraryId;
  final Value<String?> authorId;
  final Value<String> category;
  final Value<String> comment;
  final Value<String?> location;
  final Value<String?> screenshotFile;
  final Value<String?> remoteScreenshot;
  final Value<String> status;
  final Value<String?> resolution;
  final Value<String?> resolvedBy;
  final Value<DateTime?> resolvedAt;
  final Value<DateTime> createdAt;
  final Value<int> revision;
  final Value<bool> deleted;
  final Value<bool> purged;
  final Value<UploadRefusal?> uploadRefused;
  final Value<int> rowid;
  const SongReportsCompanion({
    this.id = const Value.absent(),
    this.songId = const Value.absent(),
    this.libraryId = const Value.absent(),
    this.authorId = const Value.absent(),
    this.category = const Value.absent(),
    this.comment = const Value.absent(),
    this.location = const Value.absent(),
    this.screenshotFile = const Value.absent(),
    this.remoteScreenshot = const Value.absent(),
    this.status = const Value.absent(),
    this.resolution = const Value.absent(),
    this.resolvedBy = const Value.absent(),
    this.resolvedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.revision = const Value.absent(),
    this.deleted = const Value.absent(),
    this.purged = const Value.absent(),
    this.uploadRefused = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SongReportsCompanion.insert({
    required String id,
    required String songId,
    required String libraryId,
    this.authorId = const Value.absent(),
    required String category,
    this.comment = const Value.absent(),
    this.location = const Value.absent(),
    this.screenshotFile = const Value.absent(),
    this.remoteScreenshot = const Value.absent(),
    this.status = const Value.absent(),
    this.resolution = const Value.absent(),
    this.resolvedBy = const Value.absent(),
    this.resolvedAt = const Value.absent(),
    required DateTime createdAt,
    this.revision = const Value.absent(),
    this.deleted = const Value.absent(),
    this.purged = const Value.absent(),
    this.uploadRefused = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       songId = Value(songId),
       libraryId = Value(libraryId),
       category = Value(category),
       createdAt = Value(createdAt);
  static Insertable<SongReportRow> custom({
    Expression<String>? id,
    Expression<String>? songId,
    Expression<String>? libraryId,
    Expression<String>? authorId,
    Expression<String>? category,
    Expression<String>? comment,
    Expression<String>? location,
    Expression<String>? screenshotFile,
    Expression<String>? remoteScreenshot,
    Expression<String>? status,
    Expression<String>? resolution,
    Expression<String>? resolvedBy,
    Expression<DateTime>? resolvedAt,
    Expression<DateTime>? createdAt,
    Expression<int>? revision,
    Expression<bool>? deleted,
    Expression<bool>? purged,
    Expression<String>? uploadRefused,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (songId != null) 'song_id': songId,
      if (libraryId != null) 'library_id': libraryId,
      if (authorId != null) 'author_id': authorId,
      if (category != null) 'category': category,
      if (comment != null) 'comment': comment,
      if (location != null) 'location': location,
      if (screenshotFile != null) 'screenshot_file': screenshotFile,
      if (remoteScreenshot != null) 'remote_screenshot': remoteScreenshot,
      if (status != null) 'status': status,
      if (resolution != null) 'resolution': resolution,
      if (resolvedBy != null) 'resolved_by': resolvedBy,
      if (resolvedAt != null) 'resolved_at': resolvedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (revision != null) 'revision': revision,
      if (deleted != null) 'deleted': deleted,
      if (purged != null) 'purged': purged,
      if (uploadRefused != null) 'upload_refused': uploadRefused,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SongReportsCompanion copyWith({
    Value<String>? id,
    Value<String>? songId,
    Value<String>? libraryId,
    Value<String?>? authorId,
    Value<String>? category,
    Value<String>? comment,
    Value<String?>? location,
    Value<String?>? screenshotFile,
    Value<String?>? remoteScreenshot,
    Value<String>? status,
    Value<String?>? resolution,
    Value<String?>? resolvedBy,
    Value<DateTime?>? resolvedAt,
    Value<DateTime>? createdAt,
    Value<int>? revision,
    Value<bool>? deleted,
    Value<bool>? purged,
    Value<UploadRefusal?>? uploadRefused,
    Value<int>? rowid,
  }) {
    return SongReportsCompanion(
      id: id ?? this.id,
      songId: songId ?? this.songId,
      libraryId: libraryId ?? this.libraryId,
      authorId: authorId ?? this.authorId,
      category: category ?? this.category,
      comment: comment ?? this.comment,
      location: location ?? this.location,
      screenshotFile: screenshotFile ?? this.screenshotFile,
      remoteScreenshot: remoteScreenshot ?? this.remoteScreenshot,
      status: status ?? this.status,
      resolution: resolution ?? this.resolution,
      resolvedBy: resolvedBy ?? this.resolvedBy,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      createdAt: createdAt ?? this.createdAt,
      revision: revision ?? this.revision,
      deleted: deleted ?? this.deleted,
      purged: purged ?? this.purged,
      uploadRefused: uploadRefused ?? this.uploadRefused,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<String>(songId.value);
    }
    if (libraryId.present) {
      map['library_id'] = Variable<String>(libraryId.value);
    }
    if (authorId.present) {
      map['author_id'] = Variable<String>(authorId.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (comment.present) {
      map['comment'] = Variable<String>(comment.value);
    }
    if (location.present) {
      map['location'] = Variable<String>(location.value);
    }
    if (screenshotFile.present) {
      map['screenshot_file'] = Variable<String>(screenshotFile.value);
    }
    if (remoteScreenshot.present) {
      map['remote_screenshot'] = Variable<String>(remoteScreenshot.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (resolution.present) {
      map['resolution'] = Variable<String>(resolution.value);
    }
    if (resolvedBy.present) {
      map['resolved_by'] = Variable<String>(resolvedBy.value);
    }
    if (resolvedAt.present) {
      map['resolved_at'] = Variable<DateTime>(resolvedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (purged.present) {
      map['purged'] = Variable<bool>(purged.value);
    }
    if (uploadRefused.present) {
      map['upload_refused'] = Variable<String>(
        $SongReportsTable.$converteruploadRefusedn.toSql(uploadRefused.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongReportsCompanion(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('libraryId: $libraryId, ')
          ..write('authorId: $authorId, ')
          ..write('category: $category, ')
          ..write('comment: $comment, ')
          ..write('location: $location, ')
          ..write('screenshotFile: $screenshotFile, ')
          ..write('remoteScreenshot: $remoteScreenshot, ')
          ..write('status: $status, ')
          ..write('resolution: $resolution, ')
          ..write('resolvedBy: $resolvedBy, ')
          ..write('resolvedAt: $resolvedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('revision: $revision, ')
          ..write('deleted: $deleted, ')
          ..write('purged: $purged, ')
          ..write('uploadRefused: $uploadRefused, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ContactsTable extends Contacts
    with TableInfo<$ContactsTable, ContactEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ContactsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _organizationIdMeta = const VerificationMeta(
    'organizationId',
  );
  @override
  late final GeneratedColumn<String> organizationId = GeneratedColumn<String>(
    'organization_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _firstNameMeta = const VerificationMeta(
    'firstName',
  );
  @override
  late final GeneratedColumn<String> firstName = GeneratedColumn<String>(
    'first_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastNameMeta = const VerificationMeta(
    'lastName',
  );
  @override
  late final GeneratedColumn<String> lastName = GeneratedColumn<String>(
    'last_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _nicknameMeta = const VerificationMeta(
    'nickname',
  );
  @override
  late final GeneratedColumn<String> nickname = GeneratedColumn<String>(
    'nickname',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _linkedUserIdMeta = const VerificationMeta(
    'linkedUserId',
  );
  @override
  late final GeneratedColumn<String> linkedUserId = GeneratedColumn<String>(
    'linked_user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
    id,
    organizationId,
    firstName,
    lastName,
    nickname,
    email,
    linkedUserId,
    createdBy,
    revision,
    updatedAt,
    deleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'contacts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ContactEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('organization_id')) {
      context.handle(
        _organizationIdMeta,
        organizationId.isAcceptableOrUnknown(
          data['organization_id']!,
          _organizationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_organizationIdMeta);
    }
    if (data.containsKey('first_name')) {
      context.handle(
        _firstNameMeta,
        firstName.isAcceptableOrUnknown(data['first_name']!, _firstNameMeta),
      );
    } else if (isInserting) {
      context.missing(_firstNameMeta);
    }
    if (data.containsKey('last_name')) {
      context.handle(
        _lastNameMeta,
        lastName.isAcceptableOrUnknown(data['last_name']!, _lastNameMeta),
      );
    }
    if (data.containsKey('nickname')) {
      context.handle(
        _nicknameMeta,
        nickname.isAcceptableOrUnknown(data['nickname']!, _nicknameMeta),
      );
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    }
    if (data.containsKey('linked_user_id')) {
      context.handle(
        _linkedUserIdMeta,
        linkedUserId.isAcceptableOrUnknown(
          data['linked_user_id']!,
          _linkedUserIdMeta,
        ),
      );
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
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
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ContactEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ContactEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      organizationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}organization_id'],
      )!,
      firstName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}first_name'],
      )!,
      lastName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_name'],
      )!,
      nickname: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nickname'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      ),
      linkedUserId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}linked_user_id'],
      ),
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
    );
  }

  @override
  $ContactsTable createAlias(String alias) {
    return $ContactsTable(attachedDatabase, alias);
  }
}

class ContactEntry extends DataClass implements Insertable<ContactEntry> {
  /// UUID created on the device.
  final String id;
  final String organizationId;
  final String firstName;
  final String lastName;
  final String nickname;
  final String? email;

  /// The account the contact became through its personal invitation; it is
  /// deleted then.
  final String? linkedUserId;

  /// Server user ID of who created it, as the server reports it.
  final String? createdBy;
  final int revision;
  final DateTime updatedAt;

  /// Deleted by an organization admin: no longer offered, but sets that
  /// name it keep showing its name.
  final bool deleted;
  const ContactEntry({
    required this.id,
    required this.organizationId,
    required this.firstName,
    required this.lastName,
    required this.nickname,
    this.email,
    this.linkedUserId,
    this.createdBy,
    required this.revision,
    required this.updatedAt,
    required this.deleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['organization_id'] = Variable<String>(organizationId);
    map['first_name'] = Variable<String>(firstName);
    map['last_name'] = Variable<String>(lastName);
    map['nickname'] = Variable<String>(nickname);
    if (!nullToAbsent || email != null) {
      map['email'] = Variable<String>(email);
    }
    if (!nullToAbsent || linkedUserId != null) {
      map['linked_user_id'] = Variable<String>(linkedUserId);
    }
    if (!nullToAbsent || createdBy != null) {
      map['created_by'] = Variable<String>(createdBy);
    }
    map['revision'] = Variable<int>(revision);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['deleted'] = Variable<bool>(deleted);
    return map;
  }

  ContactsCompanion toCompanion(bool nullToAbsent) {
    return ContactsCompanion(
      id: Value(id),
      organizationId: Value(organizationId),
      firstName: Value(firstName),
      lastName: Value(lastName),
      nickname: Value(nickname),
      email: email == null && nullToAbsent
          ? const Value.absent()
          : Value(email),
      linkedUserId: linkedUserId == null && nullToAbsent
          ? const Value.absent()
          : Value(linkedUserId),
      createdBy: createdBy == null && nullToAbsent
          ? const Value.absent()
          : Value(createdBy),
      revision: Value(revision),
      updatedAt: Value(updatedAt),
      deleted: Value(deleted),
    );
  }

  factory ContactEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ContactEntry(
      id: serializer.fromJson<String>(json['id']),
      organizationId: serializer.fromJson<String>(json['organizationId']),
      firstName: serializer.fromJson<String>(json['firstName']),
      lastName: serializer.fromJson<String>(json['lastName']),
      nickname: serializer.fromJson<String>(json['nickname']),
      email: serializer.fromJson<String?>(json['email']),
      linkedUserId: serializer.fromJson<String?>(json['linkedUserId']),
      createdBy: serializer.fromJson<String?>(json['createdBy']),
      revision: serializer.fromJson<int>(json['revision']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deleted: serializer.fromJson<bool>(json['deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'organizationId': serializer.toJson<String>(organizationId),
      'firstName': serializer.toJson<String>(firstName),
      'lastName': serializer.toJson<String>(lastName),
      'nickname': serializer.toJson<String>(nickname),
      'email': serializer.toJson<String?>(email),
      'linkedUserId': serializer.toJson<String?>(linkedUserId),
      'createdBy': serializer.toJson<String?>(createdBy),
      'revision': serializer.toJson<int>(revision),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deleted': serializer.toJson<bool>(deleted),
    };
  }

  ContactEntry copyWith({
    String? id,
    String? organizationId,
    String? firstName,
    String? lastName,
    String? nickname,
    Value<String?> email = const Value.absent(),
    Value<String?> linkedUserId = const Value.absent(),
    Value<String?> createdBy = const Value.absent(),
    int? revision,
    DateTime? updatedAt,
    bool? deleted,
  }) => ContactEntry(
    id: id ?? this.id,
    organizationId: organizationId ?? this.organizationId,
    firstName: firstName ?? this.firstName,
    lastName: lastName ?? this.lastName,
    nickname: nickname ?? this.nickname,
    email: email.present ? email.value : this.email,
    linkedUserId: linkedUserId.present ? linkedUserId.value : this.linkedUserId,
    createdBy: createdBy.present ? createdBy.value : this.createdBy,
    revision: revision ?? this.revision,
    updatedAt: updatedAt ?? this.updatedAt,
    deleted: deleted ?? this.deleted,
  );
  ContactEntry copyWithCompanion(ContactsCompanion data) {
    return ContactEntry(
      id: data.id.present ? data.id.value : this.id,
      organizationId: data.organizationId.present
          ? data.organizationId.value
          : this.organizationId,
      firstName: data.firstName.present ? data.firstName.value : this.firstName,
      lastName: data.lastName.present ? data.lastName.value : this.lastName,
      nickname: data.nickname.present ? data.nickname.value : this.nickname,
      email: data.email.present ? data.email.value : this.email,
      linkedUserId: data.linkedUserId.present
          ? data.linkedUserId.value
          : this.linkedUserId,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      revision: data.revision.present ? data.revision.value : this.revision,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ContactEntry(')
          ..write('id: $id, ')
          ..write('organizationId: $organizationId, ')
          ..write('firstName: $firstName, ')
          ..write('lastName: $lastName, ')
          ..write('nickname: $nickname, ')
          ..write('email: $email, ')
          ..write('linkedUserId: $linkedUserId, ')
          ..write('createdBy: $createdBy, ')
          ..write('revision: $revision, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    organizationId,
    firstName,
    lastName,
    nickname,
    email,
    linkedUserId,
    createdBy,
    revision,
    updatedAt,
    deleted,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ContactEntry &&
          other.id == this.id &&
          other.organizationId == this.organizationId &&
          other.firstName == this.firstName &&
          other.lastName == this.lastName &&
          other.nickname == this.nickname &&
          other.email == this.email &&
          other.linkedUserId == this.linkedUserId &&
          other.createdBy == this.createdBy &&
          other.revision == this.revision &&
          other.updatedAt == this.updatedAt &&
          other.deleted == this.deleted);
}

class ContactsCompanion extends UpdateCompanion<ContactEntry> {
  final Value<String> id;
  final Value<String> organizationId;
  final Value<String> firstName;
  final Value<String> lastName;
  final Value<String> nickname;
  final Value<String?> email;
  final Value<String?> linkedUserId;
  final Value<String?> createdBy;
  final Value<int> revision;
  final Value<DateTime> updatedAt;
  final Value<bool> deleted;
  final Value<int> rowid;
  const ContactsCompanion({
    this.id = const Value.absent(),
    this.organizationId = const Value.absent(),
    this.firstName = const Value.absent(),
    this.lastName = const Value.absent(),
    this.nickname = const Value.absent(),
    this.email = const Value.absent(),
    this.linkedUserId = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.revision = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ContactsCompanion.insert({
    required String id,
    required String organizationId,
    required String firstName,
    this.lastName = const Value.absent(),
    this.nickname = const Value.absent(),
    this.email = const Value.absent(),
    this.linkedUserId = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.revision = const Value.absent(),
    required DateTime updatedAt,
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       organizationId = Value(organizationId),
       firstName = Value(firstName),
       updatedAt = Value(updatedAt);
  static Insertable<ContactEntry> custom({
    Expression<String>? id,
    Expression<String>? organizationId,
    Expression<String>? firstName,
    Expression<String>? lastName,
    Expression<String>? nickname,
    Expression<String>? email,
    Expression<String>? linkedUserId,
    Expression<String>? createdBy,
    Expression<int>? revision,
    Expression<DateTime>? updatedAt,
    Expression<bool>? deleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (organizationId != null) 'organization_id': organizationId,
      if (firstName != null) 'first_name': firstName,
      if (lastName != null) 'last_name': lastName,
      if (nickname != null) 'nickname': nickname,
      if (email != null) 'email': email,
      if (linkedUserId != null) 'linked_user_id': linkedUserId,
      if (createdBy != null) 'created_by': createdBy,
      if (revision != null) 'revision': revision,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deleted != null) 'deleted': deleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ContactsCompanion copyWith({
    Value<String>? id,
    Value<String>? organizationId,
    Value<String>? firstName,
    Value<String>? lastName,
    Value<String>? nickname,
    Value<String?>? email,
    Value<String?>? linkedUserId,
    Value<String?>? createdBy,
    Value<int>? revision,
    Value<DateTime>? updatedAt,
    Value<bool>? deleted,
    Value<int>? rowid,
  }) {
    return ContactsCompanion(
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      nickname: nickname ?? this.nickname,
      email: email ?? this.email,
      linkedUserId: linkedUserId ?? this.linkedUserId,
      createdBy: createdBy ?? this.createdBy,
      revision: revision ?? this.revision,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (organizationId.present) {
      map['organization_id'] = Variable<String>(organizationId.value);
    }
    if (firstName.present) {
      map['first_name'] = Variable<String>(firstName.value);
    }
    if (lastName.present) {
      map['last_name'] = Variable<String>(lastName.value);
    }
    if (nickname.present) {
      map['nickname'] = Variable<String>(nickname.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (linkedUserId.present) {
      map['linked_user_id'] = Variable<String>(linkedUserId.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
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
    return (StringBuffer('ContactsCompanion(')
          ..write('id: $id, ')
          ..write('organizationId: $organizationId, ')
          ..write('firstName: $firstName, ')
          ..write('lastName: $lastName, ')
          ..write('nickname: $nickname, ')
          ..write('email: $email, ')
          ..write('linkedUserId: $linkedUserId, ')
          ..write('createdBy: $createdBy, ')
          ..write('revision: $revision, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deleted: $deleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SubstituteBandsTable extends SubstituteBands
    with TableInfo<$SubstituteBandsTable, SubstituteBand> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SubstituteBandsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bandIdMeta = const VerificationMeta('bandId');
  @override
  late final GeneratedColumn<String> bandId = GeneratedColumn<String>(
    'band_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [userId, bandId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'substitute_bands';
  @override
  VerificationContext validateIntegrity(
    Insertable<SubstituteBand> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('band_id')) {
      context.handle(
        _bandIdMeta,
        bandId.isAcceptableOrUnknown(data['band_id']!, _bandIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bandIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId, bandId};
  @override
  SubstituteBand map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SubstituteBand(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      bandId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}band_id'],
      )!,
    );
  }

  @override
  $SubstituteBandsTable createAlias(String alias) {
    return $SubstituteBandsTable(attachedDatabase, alias);
  }
}

class SubstituteBand extends DataClass implements Insertable<SubstituteBand> {
  final String userId;
  final String bandId;
  const SubstituteBand({required this.userId, required this.bandId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<String>(userId);
    map['band_id'] = Variable<String>(bandId);
    return map;
  }

  SubstituteBandsCompanion toCompanion(bool nullToAbsent) {
    return SubstituteBandsCompanion(
      userId: Value(userId),
      bandId: Value(bandId),
    );
  }

  factory SubstituteBand.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SubstituteBand(
      userId: serializer.fromJson<String>(json['userId']),
      bandId: serializer.fromJson<String>(json['bandId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<String>(userId),
      'bandId': serializer.toJson<String>(bandId),
    };
  }

  SubstituteBand copyWith({String? userId, String? bandId}) => SubstituteBand(
    userId: userId ?? this.userId,
    bandId: bandId ?? this.bandId,
  );
  SubstituteBand copyWithCompanion(SubstituteBandsCompanion data) {
    return SubstituteBand(
      userId: data.userId.present ? data.userId.value : this.userId,
      bandId: data.bandId.present ? data.bandId.value : this.bandId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SubstituteBand(')
          ..write('userId: $userId, ')
          ..write('bandId: $bandId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(userId, bandId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SubstituteBand &&
          other.userId == this.userId &&
          other.bandId == this.bandId);
}

class SubstituteBandsCompanion extends UpdateCompanion<SubstituteBand> {
  final Value<String> userId;
  final Value<String> bandId;
  final Value<int> rowid;
  const SubstituteBandsCompanion({
    this.userId = const Value.absent(),
    this.bandId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SubstituteBandsCompanion.insert({
    required String userId,
    required String bandId,
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       bandId = Value(bandId);
  static Insertable<SubstituteBand> custom({
    Expression<String>? userId,
    Expression<String>? bandId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (bandId != null) 'band_id': bandId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SubstituteBandsCompanion copyWith({
    Value<String>? userId,
    Value<String>? bandId,
    Value<int>? rowid,
  }) {
    return SubstituteBandsCompanion(
      userId: userId ?? this.userId,
      bandId: bandId ?? this.bandId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (bandId.present) {
      map['band_id'] = Variable<String>(bandId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SubstituteBandsCompanion(')
          ..write('userId: $userId, ')
          ..write('bandId: $bandId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OtherBandSetsCacheTable extends OtherBandSetsCache
    with TableInfo<$OtherBandSetsCacheTable, OtherBandSetsEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OtherBandSetsCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  @override
  late final GeneratedColumn<String> data = GeneratedColumn<String>(
    'data',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [userId, data, fetchedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'other_band_sets_cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<OtherBandSetsEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('data')) {
      context.handle(
        _dataMeta,
        this.data.isAcceptableOrUnknown(data['data']!, _dataMeta),
      );
    } else if (isInserting) {
      context.missing(_dataMeta);
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId};
  @override
  OtherBandSetsEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OtherBandSetsEntry(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      data: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}data'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
    );
  }

  @override
  $OtherBandSetsCacheTable createAlias(String alias) {
    return $OtherBandSetsCacheTable(attachedDatabase, alias);
  }
}

class OtherBandSetsEntry extends DataClass
    implements Insertable<OtherBandSetsEntry> {
  final String userId;
  final String data;
  final DateTime fetchedAt;
  const OtherBandSetsEntry({
    required this.userId,
    required this.data,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<String>(userId);
    map['data'] = Variable<String>(data);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    return map;
  }

  OtherBandSetsCacheCompanion toCompanion(bool nullToAbsent) {
    return OtherBandSetsCacheCompanion(
      userId: Value(userId),
      data: Value(data),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory OtherBandSetsEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OtherBandSetsEntry(
      userId: serializer.fromJson<String>(json['userId']),
      data: serializer.fromJson<String>(json['data']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<String>(userId),
      'data': serializer.toJson<String>(data),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
    };
  }

  OtherBandSetsEntry copyWith({
    String? userId,
    String? data,
    DateTime? fetchedAt,
  }) => OtherBandSetsEntry(
    userId: userId ?? this.userId,
    data: data ?? this.data,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  OtherBandSetsEntry copyWithCompanion(OtherBandSetsCacheCompanion data) {
    return OtherBandSetsEntry(
      userId: data.userId.present ? data.userId.value : this.userId,
      data: data.data.present ? data.data.value : this.data,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OtherBandSetsEntry(')
          ..write('userId: $userId, ')
          ..write('data: $data, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(userId, data, fetchedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OtherBandSetsEntry &&
          other.userId == this.userId &&
          other.data == this.data &&
          other.fetchedAt == this.fetchedAt);
}

class OtherBandSetsCacheCompanion extends UpdateCompanion<OtherBandSetsEntry> {
  final Value<String> userId;
  final Value<String> data;
  final Value<DateTime> fetchedAt;
  final Value<int> rowid;
  const OtherBandSetsCacheCompanion({
    this.userId = const Value.absent(),
    this.data = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OtherBandSetsCacheCompanion.insert({
    required String userId,
    required String data,
    required DateTime fetchedAt,
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       data = Value(data),
       fetchedAt = Value(fetchedAt);
  static Insertable<OtherBandSetsEntry> custom({
    Expression<String>? userId,
    Expression<String>? data,
    Expression<DateTime>? fetchedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (data != null) 'data': data,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OtherBandSetsCacheCompanion copyWith({
    Value<String>? userId,
    Value<String>? data,
    Value<DateTime>? fetchedAt,
    Value<int>? rowid,
  }) {
    return OtherBandSetsCacheCompanion(
      userId: userId ?? this.userId,
      data: data ?? this.data,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (data.present) {
      map['data'] = Variable<String>(data.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OtherBandSetsCacheCompanion(')
          ..write('userId: $userId, ')
          ..write('data: $data, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final SongsFts songsFts = SongsFts(this);
  late final $SongsTable songs = $SongsTable(this);
  late final Trigger songsFtsInsert = Trigger(
    'CREATE TRIGGER songs_fts_insert AFTER INSERT ON songs BEGIN INSERT INTO songs_fts ("rowid", title, artist, search_text, version_label, subtitle) VALUES (new."rowid", new.title, new.artist, new.search_text, new.version_label, new.subtitle); END',
    'songs_fts_insert',
  );
  late final Trigger songsFtsDelete = Trigger(
    'CREATE TRIGGER songs_fts_delete AFTER DELETE ON songs BEGIN INSERT INTO songs_fts (songs_fts, "rowid", title, artist, search_text, version_label, subtitle) VALUES (\'delete\', old."rowid", old.title, old.artist, old.search_text, old.version_label, old.subtitle); END',
    'songs_fts_delete',
  );
  late final Trigger songsFtsUpdate = Trigger(
    'CREATE TRIGGER songs_fts_update AFTER UPDATE ON songs BEGIN INSERT INTO songs_fts (songs_fts, "rowid", title, artist, search_text, version_label, subtitle) VALUES (\'delete\', old."rowid", old.title, old.artist, old.search_text, old.version_label, old.subtitle); INSERT INTO songs_fts ("rowid", title, artist, search_text, version_label, subtitle) VALUES (new."rowid", new.title, new.artist, new.search_text, new.version_label, new.subtitle); END',
    'songs_fts_update',
  );
  late final $OrganizationsTable organizations = $OrganizationsTable(this);
  late final $OrgMembershipsTable orgMemberships = $OrgMembershipsTable(this);
  late final $BandsTable bands = $BandsTable(this);
  late final $MembershipsTable memberships = $MembershipsTable(this);
  late final $AttachmentsTable attachments = $AttachmentsTable(this);
  late final $SetlistsTable setlists = $SetlistsTable(this);
  late final $SetItemsTable setItems = $SetItemsTable(this);
  late final $PersonalOverlaysTable personalOverlays = $PersonalOverlaysTable(
    this,
  );
  late final $BandArrangementsTable bandArrangements = $BandArrangementsTable(
    this,
  );
  late final $UserSettingsTable userSettings = $UserSettingsTable(this);
  late final $AnnotationsTable annotations = $AnnotationsTable(this);
  late final $SyncOutboxTable syncOutbox = $SyncOutboxTable(this);
  late final $SyncCursorsTable syncCursors = $SyncCursorsTable(this);
  late final $SongConflictsTable songConflicts = $SongConflictsTable(this);
  late final $ChangeLogTable changeLog = $ChangeLogTable(this);
  late final $SongDraftsTable songDrafts = $SongDraftsTable(this);
  late final $OrgPlaysTable orgPlays = $OrgPlaysTable(this);
  late final $SongReportsTable songReports = $SongReportsTable(this);
  late final $ContactsTable contacts = $ContactsTable(this);
  late final $SubstituteBandsTable substituteBands = $SubstituteBandsTable(
    this,
  );
  late final $OtherBandSetsCacheTable otherBandSetsCache =
      $OtherBandSetsCacheTable(this);
  late final Index orgMembershipsUser = Index(
    'org_memberships_user',
    'CREATE INDEX org_memberships_user ON org_memberships (user_id)',
  );
  late final Index membershipsBand = Index(
    'memberships_band',
    'CREATE INDEX memberships_band ON memberships (band_id)',
  );
  late final Index membershipsUser = Index(
    'memberships_user',
    'CREATE INDEX memberships_user ON memberships (user_id)',
  );
  late final Index songsLibrary = Index(
    'songs_library',
    'CREATE INDEX songs_library ON songs (library_id, deleted)',
  );
  late final Index songReportsSong = Index(
    'song_reports_song',
    'CREATE INDEX song_reports_song ON song_reports (song_id)',
  );
  late final Index contactsOrganization = Index(
    'contacts_organization',
    'CREATE INDEX contacts_organization ON contacts (organization_id)',
  );
  late final Index attachmentsSong = Index(
    'attachments_song',
    'CREATE INDEX attachments_song ON attachments (song_id)',
  );
  late final Index setlistsBand = Index(
    'setlists_band',
    'CREATE INDEX setlists_band ON setlists (band_id, deleted)',
  );
  late final Index setItemsSet = Index(
    'set_items_set',
    'CREATE INDEX set_items_set ON set_items (set_id, position)',
  );
  late final Index setItemsSong = Index(
    'set_items_song',
    'CREATE INDEX set_items_song ON set_items (song_id)',
  );
  late final Index annotationsOwnerSong = Index(
    'annotations_owner_song',
    'CREATE INDEX annotations_owner_song ON annotations (owner_id, song_id)',
  );
  late final Index changeLogScope = Index(
    'change_log_scope',
    'CREATE INDEX change_log_scope ON change_log (scope_id, at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    songsFts,
    songs,
    songsFtsInsert,
    songsFtsDelete,
    songsFtsUpdate,
    organizations,
    orgMemberships,
    bands,
    memberships,
    attachments,
    setlists,
    setItems,
    personalOverlays,
    bandArrangements,
    userSettings,
    annotations,
    syncOutbox,
    syncCursors,
    songConflicts,
    changeLog,
    songDrafts,
    orgPlays,
    songReports,
    contacts,
    substituteBands,
    otherBandSetsCache,
    orgMembershipsUser,
    membershipsBand,
    membershipsUser,
    songsLibrary,
    songReportsSong,
    contactsOrganization,
    attachmentsSong,
    setlistsBand,
    setItemsSet,
    setItemsSong,
    annotationsOwnerSong,
    changeLogScope,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [TableUpdate('songs_fts', kind: UpdateKind.insert)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('songs_fts', kind: UpdateKind.insert)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [TableUpdate('songs_fts', kind: UpdateKind.insert)],
    ),
  ]);
}

typedef $SongsFtsCreateCompanionBuilder = SongsFtsCompanion Function({
  required String title,
  required String artist,
  required String searchText,
  required String versionLabel,
  required String subtitle,
  Value<int> rowid,
});
typedef $SongsFtsUpdateCompanionBuilder = SongsFtsCompanion Function({
  Value<String> title,
  Value<String> artist,
  Value<String> searchText,
  Value<String> versionLabel,
  Value<String> subtitle,
  Value<int> rowid,
});

class $SongsFtsFilterComposer extends Composer<_$AppDatabase, SongsFts> {
  $SongsFtsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get versionLabel => $composableBuilder(
    column: $table.versionLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnFilters(column),
  );
}

class $SongsFtsOrderingComposer extends Composer<_$AppDatabase, SongsFts> {
  $SongsFtsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get versionLabel => $composableBuilder(
    column: $table.versionLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnOrderings(column),
  );
}

class $SongsFtsAnnotationComposer extends Composer<_$AppDatabase, SongsFts> {
  $SongsFtsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get artist =>
      $composableBuilder(column: $table.artist, builder: (column) => column);

  GeneratedColumn<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get versionLabel => $composableBuilder(
    column: $table.versionLabel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get subtitle =>
      $composableBuilder(column: $table.subtitle, builder: (column) => column);
}

class $SongsFtsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          SongsFts,
          SongsFt,
          $SongsFtsFilterComposer,
          $SongsFtsOrderingComposer,
          $SongsFtsAnnotationComposer,
          $SongsFtsCreateCompanionBuilder,
          $SongsFtsUpdateCompanionBuilder,
          (SongsFt, BaseReferences<_$AppDatabase, SongsFts, SongsFt>),
          SongsFt,
          PrefetchHooks Function()
        > {
  $SongsFtsTableManager(_$AppDatabase db, SongsFts table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SongsFtsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SongsFtsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SongsFtsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> title = const Value.absent(),
                Value<String> artist = const Value.absent(),
                Value<String> searchText = const Value.absent(),
                Value<String> versionLabel = const Value.absent(),
                Value<String> subtitle = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SongsFtsCompanion(
                title: title,
                artist: artist,
                searchText: searchText,
                versionLabel: versionLabel,
                subtitle: subtitle,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String title,
                required String artist,
                required String searchText,
                required String versionLabel,
                required String subtitle,
                Value<int> rowid = const Value.absent(),
              }) => SongsFtsCompanion.insert(
                title: title,
                artist: artist,
                searchText: searchText,
                versionLabel: versionLabel,
                subtitle: subtitle,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<SongsFts, SongsFt>(table),
                  BaseReferences<_$AppDatabase, SongsFts, SongsFt>(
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

typedef $SongsFtsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      SongsFts,
      SongsFt,
      $SongsFtsFilterComposer,
      $SongsFtsOrderingComposer,
      $SongsFtsAnnotationComposer,
      $SongsFtsCreateCompanionBuilder,
      $SongsFtsUpdateCompanionBuilder,
      (SongsFt, BaseReferences<_$AppDatabase, SongsFts, SongsFt>),
      SongsFt,
      PrefetchHooks Function()
    >;
typedef $$SongsTableCreateCompanionBuilder = SongsCompanion Function({
  required String id,
  required String libraryId,
  Value<String> chordproSource,
  required String title,
  Value<String?> artist,
  Value<String?> subtitle,
  Value<String?> songKey,
  Value<int?> tempo,
  Value<String?> sequence,
  Value<String?> sortTitle,
  Value<String?> sortArtist,
  Value<String?> searchText,
  Value<int> chordproProblems,
  Value<int> chordproConversions,
  Value<String?> tags,
  Value<String?> createdBy,
  Value<String?> updatedBy,
  Value<int> revision,
  required DateTime updatedAt,
  Value<bool> deleted,
  Value<DateTime?> deletedAt,
  Value<bool> purged,
  Value<String?> workId,
  Value<String?> language,
  Value<String?> versionLabel,
  Value<String?> detectedLanguage,
  Value<DateTime?> createdAt,
  Value<String?> reviewState,
  Value<String?> reviewReason,
  Value<String?> reviewedBy,
  Value<DateTime?> reviewedAt,
  Value<int> rowid,
});
typedef $$SongsTableUpdateCompanionBuilder = SongsCompanion Function({
  Value<String> id,
  Value<String> libraryId,
  Value<String> chordproSource,
  Value<String> title,
  Value<String?> artist,
  Value<String?> subtitle,
  Value<String?> songKey,
  Value<int?> tempo,
  Value<String?> sequence,
  Value<String?> sortTitle,
  Value<String?> sortArtist,
  Value<String?> searchText,
  Value<int> chordproProblems,
  Value<int> chordproConversions,
  Value<String?> tags,
  Value<String?> createdBy,
  Value<String?> updatedBy,
  Value<int> revision,
  Value<DateTime> updatedAt,
  Value<bool> deleted,
  Value<DateTime?> deletedAt,
  Value<bool> purged,
  Value<String?> workId,
  Value<String?> language,
  Value<String?> versionLabel,
  Value<String?> detectedLanguage,
  Value<DateTime?> createdAt,
  Value<String?> reviewState,
  Value<String?> reviewReason,
  Value<String?> reviewedBy,
  Value<DateTime?> reviewedAt,
  Value<int> rowid,
});

final class $$SongsTableReferences
    extends BaseReferences<_$AppDatabase, $SongsTable, SongEntry> {
  $$SongsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$AttachmentsTable, List<AttachmentEntry>>
  _attachmentsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.attachments,
    aliasName: 'songs__id__attachments__song_id',
  );

  $$AttachmentsTableProcessedTableManager get attachmentsRefs {
    final manager = $$AttachmentsTableTableManager(
      $_db,
      $_db.attachments,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_attachmentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SetItemsTable, List<SetItemEntry>>
  _setItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.setItems,
    aliasName: 'songs__id__set_items__song_id',
  );

  $$SetItemsTableProcessedTableManager get setItemsRefs {
    final manager = $$SetItemsTableTableManager(
      $_db,
      $_db.setItems,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_setItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PersonalOverlaysTable, List<SongOverlay>>
  _personalOverlaysRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.personalOverlays,
    aliasName: 'songs__id__personal_overlays__song_id',
  );

  $$PersonalOverlaysTableProcessedTableManager get personalOverlaysRefs {
    final manager = $$PersonalOverlaysTableTableManager(
      $_db,
      $_db.personalOverlays,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _personalOverlaysRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$BandArrangementsTable, List<BandArrangement>>
  _bandArrangementsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.bandArrangements,
    aliasName: 'songs__id__band_arrangements__song_id',
  );

  $$BandArrangementsTableProcessedTableManager get bandArrangementsRefs {
    final manager = $$BandArrangementsTableTableManager(
      $_db,
      $_db.bandArrangements,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _bandArrangementsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AnnotationsTable, List<AnnotationRow>>
  _annotationsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.annotations,
    aliasName: 'songs__id__annotations__song_id',
  );

  $$AnnotationsTableProcessedTableManager get annotationsRefs {
    final manager = $$AnnotationsTableTableManager(
      $_db,
      $_db.annotations,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_annotationsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SongsTableFilterComposer extends Composer<_$AppDatabase, $SongsTable> {
  $$SongsTableFilterComposer({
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

  ColumnFilters<String> get libraryId => $composableBuilder(
    column: $table.libraryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chordproSource => $composableBuilder(
    column: $table.chordproSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get songKey => $composableBuilder(
    column: $table.songKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tempo => $composableBuilder(
    column: $table.tempo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sortTitle => $composableBuilder(
    column: $table.sortTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sortArtist => $composableBuilder(
    column: $table.sortArtist,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get chordproProblems => $composableBuilder(
    column: $table.chordproProblems,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get chordproConversions => $composableBuilder(
    column: $table.chordproConversions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedBy => $composableBuilder(
    column: $table.updatedBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get purged => $composableBuilder(
    column: $table.purged,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get workId => $composableBuilder(
    column: $table.workId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get versionLabel => $composableBuilder(
    column: $table.versionLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detectedLanguage => $composableBuilder(
    column: $table.detectedLanguage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reviewState => $composableBuilder(
    column: $table.reviewState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reviewReason => $composableBuilder(
    column: $table.reviewReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reviewedBy => $composableBuilder(
    column: $table.reviewedBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> attachmentsRefs(
    Expression<bool> Function($$AttachmentsTableFilterComposer f) f,
  ) {
    final $$AttachmentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.attachments,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttachmentsTableFilterComposer(
            $db: $db,
            $table: $db.attachments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> setItemsRefs(
    Expression<bool> Function($$SetItemsTableFilterComposer f) f,
  ) {
    final $$SetItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.setItems,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SetItemsTableFilterComposer(
            $db: $db,
            $table: $db.setItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> personalOverlaysRefs(
    Expression<bool> Function($$PersonalOverlaysTableFilterComposer f) f,
  ) {
    final $$PersonalOverlaysTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.personalOverlays,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PersonalOverlaysTableFilterComposer(
            $db: $db,
            $table: $db.personalOverlays,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> bandArrangementsRefs(
    Expression<bool> Function($$BandArrangementsTableFilterComposer f) f,
  ) {
    final $$BandArrangementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.bandArrangements,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BandArrangementsTableFilterComposer(
            $db: $db,
            $table: $db.bandArrangements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> annotationsRefs(
    Expression<bool> Function($$AnnotationsTableFilterComposer f) f,
  ) {
    final $$AnnotationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.annotations,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AnnotationsTableFilterComposer(
            $db: $db,
            $table: $db.annotations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SongsTableOrderingComposer
    extends Composer<_$AppDatabase, $SongsTable> {
  $$SongsTableOrderingComposer({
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

  ColumnOrderings<String> get libraryId => $composableBuilder(
    column: $table.libraryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chordproSource => $composableBuilder(
    column: $table.chordproSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get songKey => $composableBuilder(
    column: $table.songKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tempo => $composableBuilder(
    column: $table.tempo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sortTitle => $composableBuilder(
    column: $table.sortTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sortArtist => $composableBuilder(
    column: $table.sortArtist,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get chordproProblems => $composableBuilder(
    column: $table.chordproProblems,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get chordproConversions => $composableBuilder(
    column: $table.chordproConversions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedBy => $composableBuilder(
    column: $table.updatedBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get purged => $composableBuilder(
    column: $table.purged,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get workId => $composableBuilder(
    column: $table.workId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get versionLabel => $composableBuilder(
    column: $table.versionLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detectedLanguage => $composableBuilder(
    column: $table.detectedLanguage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reviewState => $composableBuilder(
    column: $table.reviewState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reviewReason => $composableBuilder(
    column: $table.reviewReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reviewedBy => $composableBuilder(
    column: $table.reviewedBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SongsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SongsTable> {
  $$SongsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get libraryId =>
      $composableBuilder(column: $table.libraryId, builder: (column) => column);

  GeneratedColumn<String> get chordproSource => $composableBuilder(
    column: $table.chordproSource,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get artist =>
      $composableBuilder(column: $table.artist, builder: (column) => column);

  GeneratedColumn<String> get subtitle =>
      $composableBuilder(column: $table.subtitle, builder: (column) => column);

  GeneratedColumn<String> get songKey =>
      $composableBuilder(column: $table.songKey, builder: (column) => column);

  GeneratedColumn<int> get tempo =>
      $composableBuilder(column: $table.tempo, builder: (column) => column);

  GeneratedColumn<String> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);

  GeneratedColumn<String> get sortTitle =>
      $composableBuilder(column: $table.sortTitle, builder: (column) => column);

  GeneratedColumn<String> get sortArtist => $composableBuilder(
    column: $table.sortArtist,
    builder: (column) => column,
  );

  GeneratedColumn<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => column,
  );

  GeneratedColumn<int> get chordproProblems => $composableBuilder(
    column: $table.chordproProblems,
    builder: (column) => column,
  );

  GeneratedColumn<int> get chordproConversions => $composableBuilder(
    column: $table.chordproConversions,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tags =>
      $composableBuilder(column: $table.tags, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<String> get updatedBy =>
      $composableBuilder(column: $table.updatedBy, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get purged =>
      $composableBuilder(column: $table.purged, builder: (column) => column);

  GeneratedColumn<String> get workId =>
      $composableBuilder(column: $table.workId, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get versionLabel => $composableBuilder(
    column: $table.versionLabel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get detectedLanguage => $composableBuilder(
    column: $table.detectedLanguage,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get reviewState => $composableBuilder(
    column: $table.reviewState,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reviewReason => $composableBuilder(
    column: $table.reviewReason,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reviewedBy => $composableBuilder(
    column: $table.reviewedBy,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => column,
  );

  Expression<T> attachmentsRefs<T extends Object>(
    Expression<T> Function($$AttachmentsTableAnnotationComposer a) f,
  ) {
    final $$AttachmentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.attachments,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttachmentsTableAnnotationComposer(
            $db: $db,
            $table: $db.attachments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> setItemsRefs<T extends Object>(
    Expression<T> Function($$SetItemsTableAnnotationComposer a) f,
  ) {
    final $$SetItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.setItems,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SetItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.setItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> personalOverlaysRefs<T extends Object>(
    Expression<T> Function($$PersonalOverlaysTableAnnotationComposer a) f,
  ) {
    final $$PersonalOverlaysTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.personalOverlays,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PersonalOverlaysTableAnnotationComposer(
            $db: $db,
            $table: $db.personalOverlays,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> bandArrangementsRefs<T extends Object>(
    Expression<T> Function($$BandArrangementsTableAnnotationComposer a) f,
  ) {
    final $$BandArrangementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.bandArrangements,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BandArrangementsTableAnnotationComposer(
            $db: $db,
            $table: $db.bandArrangements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> annotationsRefs<T extends Object>(
    Expression<T> Function($$AnnotationsTableAnnotationComposer a) f,
  ) {
    final $$AnnotationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.annotations,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AnnotationsTableAnnotationComposer(
            $db: $db,
            $table: $db.annotations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SongsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SongsTable,
          SongEntry,
          $$SongsTableFilterComposer,
          $$SongsTableOrderingComposer,
          $$SongsTableAnnotationComposer,
          $$SongsTableCreateCompanionBuilder,
          $$SongsTableUpdateCompanionBuilder,
          (SongEntry, $$SongsTableReferences),
          SongEntry,
          PrefetchHooks Function({
            bool attachmentsRefs,
            bool setItemsRefs,
            bool personalOverlaysRefs,
            bool bandArrangementsRefs,
            bool annotationsRefs,
          })
        > {
  $$SongsTableTableManager(_$AppDatabase db, $SongsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SongsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SongsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SongsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> libraryId = const Value.absent(),
                Value<String> chordproSource = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> artist = const Value.absent(),
                Value<String?> subtitle = const Value.absent(),
                Value<String?> songKey = const Value.absent(),
                Value<int?> tempo = const Value.absent(),
                Value<String?> sequence = const Value.absent(),
                Value<String?> sortTitle = const Value.absent(),
                Value<String?> sortArtist = const Value.absent(),
                Value<String?> searchText = const Value.absent(),
                Value<int> chordproProblems = const Value.absent(),
                Value<int> chordproConversions = const Value.absent(),
                Value<String?> tags = const Value.absent(),
                Value<String?> createdBy = const Value.absent(),
                Value<String?> updatedBy = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> purged = const Value.absent(),
                Value<String?> workId = const Value.absent(),
                Value<String?> language = const Value.absent(),
                Value<String?> versionLabel = const Value.absent(),
                Value<String?> detectedLanguage = const Value.absent(),
                Value<DateTime?> createdAt = const Value.absent(),
                Value<String?> reviewState = const Value.absent(),
                Value<String?> reviewReason = const Value.absent(),
                Value<String?> reviewedBy = const Value.absent(),
                Value<DateTime?> reviewedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SongsCompanion(
                id: id,
                libraryId: libraryId,
                chordproSource: chordproSource,
                title: title,
                artist: artist,
                subtitle: subtitle,
                songKey: songKey,
                tempo: tempo,
                sequence: sequence,
                sortTitle: sortTitle,
                sortArtist: sortArtist,
                searchText: searchText,
                chordproProblems: chordproProblems,
                chordproConversions: chordproConversions,
                tags: tags,
                createdBy: createdBy,
                updatedBy: updatedBy,
                revision: revision,
                updatedAt: updatedAt,
                deleted: deleted,
                deletedAt: deletedAt,
                purged: purged,
                workId: workId,
                language: language,
                versionLabel: versionLabel,
                detectedLanguage: detectedLanguage,
                createdAt: createdAt,
                reviewState: reviewState,
                reviewReason: reviewReason,
                reviewedBy: reviewedBy,
                reviewedAt: reviewedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String libraryId,
                Value<String> chordproSource = const Value.absent(),
                required String title,
                Value<String?> artist = const Value.absent(),
                Value<String?> subtitle = const Value.absent(),
                Value<String?> songKey = const Value.absent(),
                Value<int?> tempo = const Value.absent(),
                Value<String?> sequence = const Value.absent(),
                Value<String?> sortTitle = const Value.absent(),
                Value<String?> sortArtist = const Value.absent(),
                Value<String?> searchText = const Value.absent(),
                Value<int> chordproProblems = const Value.absent(),
                Value<int> chordproConversions = const Value.absent(),
                Value<String?> tags = const Value.absent(),
                Value<String?> createdBy = const Value.absent(),
                Value<String?> updatedBy = const Value.absent(),
                Value<int> revision = const Value.absent(),
                required DateTime updatedAt,
                Value<bool> deleted = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> purged = const Value.absent(),
                Value<String?> workId = const Value.absent(),
                Value<String?> language = const Value.absent(),
                Value<String?> versionLabel = const Value.absent(),
                Value<String?> detectedLanguage = const Value.absent(),
                Value<DateTime?> createdAt = const Value.absent(),
                Value<String?> reviewState = const Value.absent(),
                Value<String?> reviewReason = const Value.absent(),
                Value<String?> reviewedBy = const Value.absent(),
                Value<DateTime?> reviewedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SongsCompanion.insert(
                id: id,
                libraryId: libraryId,
                chordproSource: chordproSource,
                title: title,
                artist: artist,
                subtitle: subtitle,
                songKey: songKey,
                tempo: tempo,
                sequence: sequence,
                sortTitle: sortTitle,
                sortArtist: sortArtist,
                searchText: searchText,
                chordproProblems: chordproProblems,
                chordproConversions: chordproConversions,
                tags: tags,
                createdBy: createdBy,
                updatedBy: updatedBy,
                revision: revision,
                updatedAt: updatedAt,
                deleted: deleted,
                deletedAt: deletedAt,
                purged: purged,
                workId: workId,
                language: language,
                versionLabel: versionLabel,
                detectedLanguage: detectedLanguage,
                createdAt: createdAt,
                reviewState: reviewState,
                reviewReason: reviewReason,
                reviewedBy: reviewedBy,
                reviewedAt: reviewedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SongsTable, SongEntry>(table),
                  $$SongsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                attachmentsRefs = false,
                setItemsRefs = false,
                personalOverlaysRefs = false,
                bandArrangementsRefs = false,
                annotationsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (attachmentsRefs) db.attachments,
                    if (setItemsRefs) db.setItems,
                    if (personalOverlaysRefs) db.personalOverlays,
                    if (bandArrangementsRefs) db.bandArrangements,
                    if (annotationsRefs) db.annotations,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (attachmentsRefs)
                        await $_getPrefetchedDataByColumns<
                          SongEntry,
                          $SongsTable,
                          AttachmentEntry,
                          $AttachmentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._attachmentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).attachmentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                      if (setItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          SongEntry,
                          $SongsTable,
                          SetItemEntry,
                          $SetItemsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._setItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).setItemsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                      if (personalOverlaysRefs)
                        await $_getPrefetchedDataByColumns<
                          SongEntry,
                          $SongsTable,
                          SongOverlay,
                          $PersonalOverlaysTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._personalOverlaysRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).personalOverlaysRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                      if (bandArrangementsRefs)
                        await $_getPrefetchedDataByColumns<
                          SongEntry,
                          $SongsTable,
                          BandArrangement,
                          $BandArrangementsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._bandArrangementsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).bandArrangementsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                      if (annotationsRefs)
                        await $_getPrefetchedDataByColumns<
                          SongEntry,
                          $SongsTable,
                          AnnotationRow,
                          $AnnotationsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._annotationsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).annotationsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SongsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SongsTable,
      SongEntry,
      $$SongsTableFilterComposer,
      $$SongsTableOrderingComposer,
      $$SongsTableAnnotationComposer,
      $$SongsTableCreateCompanionBuilder,
      $$SongsTableUpdateCompanionBuilder,
      (SongEntry, $$SongsTableReferences),
      SongEntry,
      PrefetchHooks Function({
        bool attachmentsRefs,
        bool setItemsRefs,
        bool personalOverlaysRefs,
        bool bandArrangementsRefs,
        bool annotationsRefs,
      })
    >;
typedef $$OrganizationsTableCreateCompanionBuilder =
    OrganizationsCompanion Function({
      required String id,
      required String name,
      Value<int> revision,
      Value<bool> deleted,
      Value<int> rowid,
    });
typedef $$OrganizationsTableUpdateCompanionBuilder =
    OrganizationsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<int> revision,
      Value<bool> deleted,
      Value<int> rowid,
    });

final class $$OrganizationsTableReferences
    extends
        BaseReferences<_$AppDatabase, $OrganizationsTable, OrganizationEntry> {
  $$OrganizationsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$OrgMembershipsTable, List<OrgMembershipEntry>>
  _orgMembershipsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.orgMemberships,
    aliasName: 'organizations__id__org_memberships__organization_id',
  );

  $$OrgMembershipsTableProcessedTableManager get orgMembershipsRefs {
    final manager = $$OrgMembershipsTableTableManager(
      $_db,
      $_db.orgMemberships,
    ).filter((f) => f.organizationId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_orgMembershipsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$BandsTable, List<BandEntry>> _bandsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.bands,
    aliasName: 'organizations__id__bands__organization_id',
  );

  $$BandsTableProcessedTableManager get bandsRefs {
    final manager = $$BandsTableTableManager(
      $_db,
      $_db.bands,
    ).filter((f) => f.organizationId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_bandsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$OrganizationsTableFilterComposer
    extends Composer<_$AppDatabase, $OrganizationsTable> {
  $$OrganizationsTableFilterComposer({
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

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> orgMembershipsRefs(
    Expression<bool> Function($$OrgMembershipsTableFilterComposer f) f,
  ) {
    final $$OrgMembershipsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orgMemberships,
      getReferencedColumn: (t) => t.organizationId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrgMembershipsTableFilterComposer(
            $db: $db,
            $table: $db.orgMemberships,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> bandsRefs(
    Expression<bool> Function($$BandsTableFilterComposer f) f,
  ) {
    final $$BandsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.bands,
      getReferencedColumn: (t) => t.organizationId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BandsTableFilterComposer(
            $db: $db,
            $table: $db.bands,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$OrganizationsTableOrderingComposer
    extends Composer<_$AppDatabase, $OrganizationsTable> {
  $$OrganizationsTableOrderingComposer({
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

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OrganizationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $OrganizationsTable> {
  $$OrganizationsTableAnnotationComposer({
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

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  Expression<T> orgMembershipsRefs<T extends Object>(
    Expression<T> Function($$OrgMembershipsTableAnnotationComposer a) f,
  ) {
    final $$OrgMembershipsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orgMemberships,
      getReferencedColumn: (t) => t.organizationId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrgMembershipsTableAnnotationComposer(
            $db: $db,
            $table: $db.orgMemberships,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> bandsRefs<T extends Object>(
    Expression<T> Function($$BandsTableAnnotationComposer a) f,
  ) {
    final $$BandsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.bands,
      getReferencedColumn: (t) => t.organizationId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BandsTableAnnotationComposer(
            $db: $db,
            $table: $db.bands,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$OrganizationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OrganizationsTable,
          OrganizationEntry,
          $$OrganizationsTableFilterComposer,
          $$OrganizationsTableOrderingComposer,
          $$OrganizationsTableAnnotationComposer,
          $$OrganizationsTableCreateCompanionBuilder,
          $$OrganizationsTableUpdateCompanionBuilder,
          (OrganizationEntry, $$OrganizationsTableReferences),
          OrganizationEntry,
          PrefetchHooks Function({bool orgMembershipsRefs, bool bandsRefs})
        > {
  $$OrganizationsTableTableManager(_$AppDatabase db, $OrganizationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OrganizationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OrganizationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OrganizationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OrganizationsCompanion(
                id: id,
                name: name,
                revision: revision,
                deleted: deleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<int> revision = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OrganizationsCompanion.insert(
                id: id,
                name: name,
                revision: revision,
                deleted: deleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OrganizationsTable, OrganizationEntry>(table),
                  $$OrganizationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({orgMembershipsRefs = false, bandsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (orgMembershipsRefs) db.orgMemberships,
                    if (bandsRefs) db.bands,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (orgMembershipsRefs)
                        await $_getPrefetchedDataByColumns<
                          OrganizationEntry,
                          $OrganizationsTable,
                          OrgMembershipEntry,
                          $OrgMembershipsTable
                        >(
                          currentTable: table,
                          referencedTable: $$OrganizationsTableReferences
                              ._orgMembershipsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$OrganizationsTableReferences(
                                db,
                                table,
                                p0,
                              ).orgMembershipsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'organization_id',
                          typedResults: items,
                        ),
                      if (bandsRefs)
                        await $_getPrefetchedDataByColumns<
                          OrganizationEntry,
                          $OrganizationsTable,
                          BandEntry,
                          $BandsTable
                        >(
                          currentTable: table,
                          referencedTable: $$OrganizationsTableReferences
                              ._bandsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$OrganizationsTableReferences(
                                db,
                                table,
                                p0,
                              ).bandsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'organization_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$OrganizationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OrganizationsTable,
      OrganizationEntry,
      $$OrganizationsTableFilterComposer,
      $$OrganizationsTableOrderingComposer,
      $$OrganizationsTableAnnotationComposer,
      $$OrganizationsTableCreateCompanionBuilder,
      $$OrganizationsTableUpdateCompanionBuilder,
      (OrganizationEntry, $$OrganizationsTableReferences),
      OrganizationEntry,
      PrefetchHooks Function({bool orgMembershipsRefs, bool bandsRefs})
    >;
typedef $$OrgMembershipsTableCreateCompanionBuilder =
    OrgMembershipsCompanion Function({
      required String id,
      required String organizationId,
      required String userId,
      Value<String> userName,
      Value<String?> userEmail,
      Value<String> userFirstName,
      Value<String> userLastName,
      Value<String> userNickname,
      required OrgRole role,
      Value<int> revision,
      Value<int> rowid,
    });
typedef $$OrgMembershipsTableUpdateCompanionBuilder =
    OrgMembershipsCompanion Function({
      Value<String> id,
      Value<String> organizationId,
      Value<String> userId,
      Value<String> userName,
      Value<String?> userEmail,
      Value<String> userFirstName,
      Value<String> userLastName,
      Value<String> userNickname,
      Value<OrgRole> role,
      Value<int> revision,
      Value<int> rowid,
    });

final class $$OrgMembershipsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $OrgMembershipsTable,
          OrgMembershipEntry
        > {
  $$OrgMembershipsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $OrganizationsTable _organizationIdTable(_$AppDatabase db) => db
      .organizations
      .createAlias('org_memberships__organization_id__organizations__id');

  $$OrganizationsTableProcessedTableManager get organizationId {
    final $_column = $_itemColumn<String>('organization_id')!;

    final manager = $$OrganizationsTableTableManager(
      $_db,
      $_db.organizations,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_organizationIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$OrgMembershipsTableFilterComposer
    extends Composer<_$AppDatabase, $OrgMembershipsTable> {
  $$OrgMembershipsTableFilterComposer({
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

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userName => $composableBuilder(
    column: $table.userName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userEmail => $composableBuilder(
    column: $table.userEmail,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userFirstName => $composableBuilder(
    column: $table.userFirstName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userLastName => $composableBuilder(
    column: $table.userLastName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userNickname => $composableBuilder(
    column: $table.userNickname,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<OrgRole, OrgRole, String> get role =>
      $composableBuilder(
        column: $table.role,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  $$OrganizationsTableFilterComposer get organizationId {
    final $$OrganizationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.organizationId,
      referencedTable: $db.organizations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrganizationsTableFilterComposer(
            $db: $db,
            $table: $db.organizations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OrgMembershipsTableOrderingComposer
    extends Composer<_$AppDatabase, $OrgMembershipsTable> {
  $$OrgMembershipsTableOrderingComposer({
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

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userName => $composableBuilder(
    column: $table.userName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userEmail => $composableBuilder(
    column: $table.userEmail,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userFirstName => $composableBuilder(
    column: $table.userFirstName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userLastName => $composableBuilder(
    column: $table.userLastName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userNickname => $composableBuilder(
    column: $table.userNickname,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  $$OrganizationsTableOrderingComposer get organizationId {
    final $$OrganizationsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.organizationId,
      referencedTable: $db.organizations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrganizationsTableOrderingComposer(
            $db: $db,
            $table: $db.organizations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OrgMembershipsTableAnnotationComposer
    extends Composer<_$AppDatabase, $OrgMembershipsTable> {
  $$OrgMembershipsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get userName =>
      $composableBuilder(column: $table.userName, builder: (column) => column);

  GeneratedColumn<String> get userEmail =>
      $composableBuilder(column: $table.userEmail, builder: (column) => column);

  GeneratedColumn<String> get userFirstName => $composableBuilder(
    column: $table.userFirstName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userLastName => $composableBuilder(
    column: $table.userLastName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userNickname => $composableBuilder(
    column: $table.userNickname,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<OrgRole, String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  $$OrganizationsTableAnnotationComposer get organizationId {
    final $$OrganizationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.organizationId,
      referencedTable: $db.organizations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrganizationsTableAnnotationComposer(
            $db: $db,
            $table: $db.organizations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OrgMembershipsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OrgMembershipsTable,
          OrgMembershipEntry,
          $$OrgMembershipsTableFilterComposer,
          $$OrgMembershipsTableOrderingComposer,
          $$OrgMembershipsTableAnnotationComposer,
          $$OrgMembershipsTableCreateCompanionBuilder,
          $$OrgMembershipsTableUpdateCompanionBuilder,
          (OrgMembershipEntry, $$OrgMembershipsTableReferences),
          OrgMembershipEntry,
          PrefetchHooks Function({bool organizationId})
        > {
  $$OrgMembershipsTableTableManager(
    _$AppDatabase db,
    $OrgMembershipsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OrgMembershipsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OrgMembershipsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OrgMembershipsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> organizationId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> userName = const Value.absent(),
                Value<String?> userEmail = const Value.absent(),
                Value<String> userFirstName = const Value.absent(),
                Value<String> userLastName = const Value.absent(),
                Value<String> userNickname = const Value.absent(),
                Value<OrgRole> role = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OrgMembershipsCompanion(
                id: id,
                organizationId: organizationId,
                userId: userId,
                userName: userName,
                userEmail: userEmail,
                userFirstName: userFirstName,
                userLastName: userLastName,
                userNickname: userNickname,
                role: role,
                revision: revision,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String organizationId,
                required String userId,
                Value<String> userName = const Value.absent(),
                Value<String?> userEmail = const Value.absent(),
                Value<String> userFirstName = const Value.absent(),
                Value<String> userLastName = const Value.absent(),
                Value<String> userNickname = const Value.absent(),
                required OrgRole role,
                Value<int> revision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OrgMembershipsCompanion.insert(
                id: id,
                organizationId: organizationId,
                userId: userId,
                userName: userName,
                userEmail: userEmail,
                userFirstName: userFirstName,
                userLastName: userLastName,
                userNickname: userNickname,
                role: role,
                revision: revision,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OrgMembershipsTable, OrgMembershipEntry>(table),
                  $$OrgMembershipsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({organizationId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (organizationId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.organizationId,
                        referencedTable: $$OrgMembershipsTableReferences
                            ._organizationIdTable(db),
                        referencedColumn: $$OrgMembershipsTableReferences
                            ._organizationIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$OrgMembershipsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OrgMembershipsTable,
      OrgMembershipEntry,
      $$OrgMembershipsTableFilterComposer,
      $$OrgMembershipsTableOrderingComposer,
      $$OrgMembershipsTableAnnotationComposer,
      $$OrgMembershipsTableCreateCompanionBuilder,
      $$OrgMembershipsTableUpdateCompanionBuilder,
      (OrgMembershipEntry, $$OrgMembershipsTableReferences),
      OrgMembershipEntry,
      PrefetchHooks Function({bool organizationId})
    >;
typedef $$BandsTableCreateCompanionBuilder = BandsCompanion Function({
  required String id,
  required String name,
  Value<String?> organizationId,
  Value<int> revision,
  Value<bool> deleted,
  Value<int> staleAfterMonths,
  Value<bool> substitute,
  Value<int> rowid,
});
typedef $$BandsTableUpdateCompanionBuilder = BandsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String?> organizationId,
  Value<int> revision,
  Value<bool> deleted,
  Value<int> staleAfterMonths,
  Value<bool> substitute,
  Value<int> rowid,
});

final class $$BandsTableReferences
    extends BaseReferences<_$AppDatabase, $BandsTable, BandEntry> {
  $$BandsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $OrganizationsTable _organizationIdTable(_$AppDatabase db) =>
      db.organizations.createAlias('bands__organization_id__organizations__id');

  $$OrganizationsTableProcessedTableManager? get organizationId {
    final $_column = $_itemColumn<String>('organization_id');
    if ($_column == null) return null;
    final manager = $$OrganizationsTableTableManager(
      $_db,
      $_db.organizations,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_organizationIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$MembershipsTable, List<MembershipEntry>>
  _membershipsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.memberships,
    aliasName: 'bands__id__memberships__band_id',
  );

  $$MembershipsTableProcessedTableManager get membershipsRefs {
    final manager = $$MembershipsTableTableManager(
      $_db,
      $_db.memberships,
    ).filter((f) => f.bandId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_membershipsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SetlistsTable, List<SetlistEntry>>
  _setlistsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.setlists,
    aliasName: 'bands__id__setlists__band_id',
  );

  $$SetlistsTableProcessedTableManager get setlistsRefs {
    final manager = $$SetlistsTableTableManager(
      $_db,
      $_db.setlists,
    ).filter((f) => f.bandId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_setlistsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$BandsTableFilterComposer extends Composer<_$AppDatabase, $BandsTable> {
  $$BandsTableFilterComposer({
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

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get staleAfterMonths => $composableBuilder(
    column: $table.staleAfterMonths,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get substitute => $composableBuilder(
    column: $table.substitute,
    builder: (column) => ColumnFilters(column),
  );

  $$OrganizationsTableFilterComposer get organizationId {
    final $$OrganizationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.organizationId,
      referencedTable: $db.organizations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrganizationsTableFilterComposer(
            $db: $db,
            $table: $db.organizations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> membershipsRefs(
    Expression<bool> Function($$MembershipsTableFilterComposer f) f,
  ) {
    final $$MembershipsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.memberships,
      getReferencedColumn: (t) => t.bandId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MembershipsTableFilterComposer(
            $db: $db,
            $table: $db.memberships,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> setlistsRefs(
    Expression<bool> Function($$SetlistsTableFilterComposer f) f,
  ) {
    final $$SetlistsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.setlists,
      getReferencedColumn: (t) => t.bandId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SetlistsTableFilterComposer(
            $db: $db,
            $table: $db.setlists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BandsTableOrderingComposer
    extends Composer<_$AppDatabase, $BandsTable> {
  $$BandsTableOrderingComposer({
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

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get staleAfterMonths => $composableBuilder(
    column: $table.staleAfterMonths,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get substitute => $composableBuilder(
    column: $table.substitute,
    builder: (column) => ColumnOrderings(column),
  );

  $$OrganizationsTableOrderingComposer get organizationId {
    final $$OrganizationsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.organizationId,
      referencedTable: $db.organizations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrganizationsTableOrderingComposer(
            $db: $db,
            $table: $db.organizations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BandsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BandsTable> {
  $$BandsTableAnnotationComposer({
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

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<int> get staleAfterMonths => $composableBuilder(
    column: $table.staleAfterMonths,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get substitute => $composableBuilder(
    column: $table.substitute,
    builder: (column) => column,
  );

  $$OrganizationsTableAnnotationComposer get organizationId {
    final $$OrganizationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.organizationId,
      referencedTable: $db.organizations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrganizationsTableAnnotationComposer(
            $db: $db,
            $table: $db.organizations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> membershipsRefs<T extends Object>(
    Expression<T> Function($$MembershipsTableAnnotationComposer a) f,
  ) {
    final $$MembershipsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.memberships,
      getReferencedColumn: (t) => t.bandId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MembershipsTableAnnotationComposer(
            $db: $db,
            $table: $db.memberships,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> setlistsRefs<T extends Object>(
    Expression<T> Function($$SetlistsTableAnnotationComposer a) f,
  ) {
    final $$SetlistsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.setlists,
      getReferencedColumn: (t) => t.bandId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SetlistsTableAnnotationComposer(
            $db: $db,
            $table: $db.setlists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BandsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BandsTable,
          BandEntry,
          $$BandsTableFilterComposer,
          $$BandsTableOrderingComposer,
          $$BandsTableAnnotationComposer,
          $$BandsTableCreateCompanionBuilder,
          $$BandsTableUpdateCompanionBuilder,
          (BandEntry, $$BandsTableReferences),
          BandEntry,
          PrefetchHooks Function({
            bool organizationId,
            bool membershipsRefs,
            bool setlistsRefs,
          })
        > {
  $$BandsTableTableManager(_$AppDatabase db, $BandsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BandsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BandsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BandsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> organizationId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> staleAfterMonths = const Value.absent(),
                Value<bool> substitute = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BandsCompanion(
                id: id,
                name: name,
                organizationId: organizationId,
                revision: revision,
                deleted: deleted,
                staleAfterMonths: staleAfterMonths,
                substitute: substitute,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> organizationId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> staleAfterMonths = const Value.absent(),
                Value<bool> substitute = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BandsCompanion.insert(
                id: id,
                name: name,
                organizationId: organizationId,
                revision: revision,
                deleted: deleted,
                staleAfterMonths: staleAfterMonths,
                substitute: substitute,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BandsTable, BandEntry>(table),
                  $$BandsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                organizationId = false,
                membershipsRefs = false,
                setlistsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (membershipsRefs) db.memberships,
                    if (setlistsRefs) db.setlists,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (organizationId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.organizationId,
                            referencedTable: $$BandsTableReferences
                                ._organizationIdTable(db),
                            referencedColumn: $$BandsTableReferences
                                ._organizationIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (membershipsRefs)
                        await $_getPrefetchedDataByColumns<
                          BandEntry,
                          $BandsTable,
                          MembershipEntry,
                          $MembershipsTable
                        >(
                          currentTable: table,
                          referencedTable: $$BandsTableReferences
                              ._membershipsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BandsTableReferences(
                                db,
                                table,
                                p0,
                              ).membershipsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'band_id',
                          typedResults: items,
                        ),
                      if (setlistsRefs)
                        await $_getPrefetchedDataByColumns<
                          BandEntry,
                          $BandsTable,
                          SetlistEntry,
                          $SetlistsTable
                        >(
                          currentTable: table,
                          referencedTable: $$BandsTableReferences
                              ._setlistsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BandsTableReferences(
                                db,
                                table,
                                p0,
                              ).setlistsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'band_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$BandsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BandsTable,
      BandEntry,
      $$BandsTableFilterComposer,
      $$BandsTableOrderingComposer,
      $$BandsTableAnnotationComposer,
      $$BandsTableCreateCompanionBuilder,
      $$BandsTableUpdateCompanionBuilder,
      (BandEntry, $$BandsTableReferences),
      BandEntry,
      PrefetchHooks Function({
        bool organizationId,
        bool membershipsRefs,
        bool setlistsRefs,
      })
    >;
typedef $$MembershipsTableCreateCompanionBuilder =
    MembershipsCompanion Function({
      required String id,
      required String bandId,
      required String userId,
      Value<String> userName,
      Value<String?> userEmail,
      Value<String> userFirstName,
      Value<String> userLastName,
      Value<String> userNickname,
      required BandRole role,
      Value<int> revision,
      Value<int> rowid,
    });
typedef $$MembershipsTableUpdateCompanionBuilder =
    MembershipsCompanion Function({
      Value<String> id,
      Value<String> bandId,
      Value<String> userId,
      Value<String> userName,
      Value<String?> userEmail,
      Value<String> userFirstName,
      Value<String> userLastName,
      Value<String> userNickname,
      Value<BandRole> role,
      Value<int> revision,
      Value<int> rowid,
    });

final class $$MembershipsTableReferences
    extends BaseReferences<_$AppDatabase, $MembershipsTable, MembershipEntry> {
  $$MembershipsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BandsTable _bandIdTable(_$AppDatabase db) =>
      db.bands.createAlias('memberships__band_id__bands__id');

  $$BandsTableProcessedTableManager get bandId {
    final $_column = $_itemColumn<String>('band_id')!;

    final manager = $$BandsTableTableManager(
      $_db,
      $_db.bands,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bandIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MembershipsTableFilterComposer
    extends Composer<_$AppDatabase, $MembershipsTable> {
  $$MembershipsTableFilterComposer({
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

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userName => $composableBuilder(
    column: $table.userName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userEmail => $composableBuilder(
    column: $table.userEmail,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userFirstName => $composableBuilder(
    column: $table.userFirstName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userLastName => $composableBuilder(
    column: $table.userLastName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userNickname => $composableBuilder(
    column: $table.userNickname,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<BandRole, BandRole, String> get role =>
      $composableBuilder(
        column: $table.role,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  $$BandsTableFilterComposer get bandId {
    final $$BandsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bandId,
      referencedTable: $db.bands,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BandsTableFilterComposer(
            $db: $db,
            $table: $db.bands,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MembershipsTableOrderingComposer
    extends Composer<_$AppDatabase, $MembershipsTable> {
  $$MembershipsTableOrderingComposer({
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

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userName => $composableBuilder(
    column: $table.userName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userEmail => $composableBuilder(
    column: $table.userEmail,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userFirstName => $composableBuilder(
    column: $table.userFirstName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userLastName => $composableBuilder(
    column: $table.userLastName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userNickname => $composableBuilder(
    column: $table.userNickname,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  $$BandsTableOrderingComposer get bandId {
    final $$BandsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bandId,
      referencedTable: $db.bands,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BandsTableOrderingComposer(
            $db: $db,
            $table: $db.bands,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MembershipsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MembershipsTable> {
  $$MembershipsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get userName =>
      $composableBuilder(column: $table.userName, builder: (column) => column);

  GeneratedColumn<String> get userEmail =>
      $composableBuilder(column: $table.userEmail, builder: (column) => column);

  GeneratedColumn<String> get userFirstName => $composableBuilder(
    column: $table.userFirstName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userLastName => $composableBuilder(
    column: $table.userLastName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userNickname => $composableBuilder(
    column: $table.userNickname,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<BandRole, String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  $$BandsTableAnnotationComposer get bandId {
    final $$BandsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bandId,
      referencedTable: $db.bands,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BandsTableAnnotationComposer(
            $db: $db,
            $table: $db.bands,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MembershipsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MembershipsTable,
          MembershipEntry,
          $$MembershipsTableFilterComposer,
          $$MembershipsTableOrderingComposer,
          $$MembershipsTableAnnotationComposer,
          $$MembershipsTableCreateCompanionBuilder,
          $$MembershipsTableUpdateCompanionBuilder,
          (MembershipEntry, $$MembershipsTableReferences),
          MembershipEntry,
          PrefetchHooks Function({bool bandId})
        > {
  $$MembershipsTableTableManager(_$AppDatabase db, $MembershipsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MembershipsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MembershipsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MembershipsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> bandId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> userName = const Value.absent(),
                Value<String?> userEmail = const Value.absent(),
                Value<String> userFirstName = const Value.absent(),
                Value<String> userLastName = const Value.absent(),
                Value<String> userNickname = const Value.absent(),
                Value<BandRole> role = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MembershipsCompanion(
                id: id,
                bandId: bandId,
                userId: userId,
                userName: userName,
                userEmail: userEmail,
                userFirstName: userFirstName,
                userLastName: userLastName,
                userNickname: userNickname,
                role: role,
                revision: revision,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String bandId,
                required String userId,
                Value<String> userName = const Value.absent(),
                Value<String?> userEmail = const Value.absent(),
                Value<String> userFirstName = const Value.absent(),
                Value<String> userLastName = const Value.absent(),
                Value<String> userNickname = const Value.absent(),
                required BandRole role,
                Value<int> revision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MembershipsCompanion.insert(
                id: id,
                bandId: bandId,
                userId: userId,
                userName: userName,
                userEmail: userEmail,
                userFirstName: userFirstName,
                userLastName: userLastName,
                userNickname: userNickname,
                role: role,
                revision: revision,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MembershipsTable, MembershipEntry>(table),
                  $$MembershipsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bandId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bandId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.bandId,
                        referencedTable: $$MembershipsTableReferences
                            ._bandIdTable(db),
                        referencedColumn: $$MembershipsTableReferences
                            ._bandIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MembershipsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MembershipsTable,
      MembershipEntry,
      $$MembershipsTableFilterComposer,
      $$MembershipsTableOrderingComposer,
      $$MembershipsTableAnnotationComposer,
      $$MembershipsTableCreateCompanionBuilder,
      $$MembershipsTableUpdateCompanionBuilder,
      (MembershipEntry, $$MembershipsTableReferences),
      MembershipEntry,
      PrefetchHooks Function({bool bandId})
    >;
typedef $$AttachmentsTableCreateCompanionBuilder =
    AttachmentsCompanion Function({
      required String id,
      required String songId,
      required String name,
      required String fileName,
      Value<String?> remoteFile,
      Value<int?> pages,
      required int sizeBytes,
      Value<int> revision,
      required DateTime updatedAt,
      Value<bool> deleted,
      Value<DateTime?> deletedAt,
      Value<bool> purged,
      Value<UploadRefusal?> uploadRefused,
      Value<String?> ownerId,
      Value<int> rowid,
    });
typedef $$AttachmentsTableUpdateCompanionBuilder =
    AttachmentsCompanion Function({
      Value<String> id,
      Value<String> songId,
      Value<String> name,
      Value<String> fileName,
      Value<String?> remoteFile,
      Value<int?> pages,
      Value<int> sizeBytes,
      Value<int> revision,
      Value<DateTime> updatedAt,
      Value<bool> deleted,
      Value<DateTime?> deletedAt,
      Value<bool> purged,
      Value<UploadRefusal?> uploadRefused,
      Value<String?> ownerId,
      Value<int> rowid,
    });

final class $$AttachmentsTableReferences
    extends BaseReferences<_$AppDatabase, $AttachmentsTable, AttachmentEntry> {
  $$AttachmentsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('attachments__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<String>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$AttachmentsTableFilterComposer
    extends Composer<_$AppDatabase, $AttachmentsTable> {
  $$AttachmentsTableFilterComposer({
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

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteFile => $composableBuilder(
    column: $table.remoteFile,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pages => $composableBuilder(
    column: $table.pages,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get purged => $composableBuilder(
    column: $table.purged,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<UploadRefusal?, UploadRefusal, String>
  get uploadRefused => $composableBuilder(
    column: $table.uploadRefused,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AttachmentsTableOrderingComposer
    extends Composer<_$AppDatabase, $AttachmentsTable> {
  $$AttachmentsTableOrderingComposer({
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

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteFile => $composableBuilder(
    column: $table.remoteFile,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pages => $composableBuilder(
    column: $table.pages,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get purged => $composableBuilder(
    column: $table.purged,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uploadRefused => $composableBuilder(
    column: $table.uploadRefused,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AttachmentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AttachmentsTable> {
  $$AttachmentsTableAnnotationComposer({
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

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);

  GeneratedColumn<String> get remoteFile => $composableBuilder(
    column: $table.remoteFile,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pages =>
      $composableBuilder(column: $table.pages, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get purged =>
      $composableBuilder(column: $table.purged, builder: (column) => column);

  GeneratedColumnWithTypeConverter<UploadRefusal?, String> get uploadRefused =>
      $composableBuilder(
        column: $table.uploadRefused,
        builder: (column) => column,
      );

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AttachmentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AttachmentsTable,
          AttachmentEntry,
          $$AttachmentsTableFilterComposer,
          $$AttachmentsTableOrderingComposer,
          $$AttachmentsTableAnnotationComposer,
          $$AttachmentsTableCreateCompanionBuilder,
          $$AttachmentsTableUpdateCompanionBuilder,
          (AttachmentEntry, $$AttachmentsTableReferences),
          AttachmentEntry,
          PrefetchHooks Function({bool songId})
        > {
  $$AttachmentsTableTableManager(_$AppDatabase db, $AttachmentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AttachmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AttachmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AttachmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> songId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<String?> remoteFile = const Value.absent(),
                Value<int?> pages = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> purged = const Value.absent(),
                Value<UploadRefusal?> uploadRefused = const Value.absent(),
                Value<String?> ownerId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AttachmentsCompanion(
                id: id,
                songId: songId,
                name: name,
                fileName: fileName,
                remoteFile: remoteFile,
                pages: pages,
                sizeBytes: sizeBytes,
                revision: revision,
                updatedAt: updatedAt,
                deleted: deleted,
                deletedAt: deletedAt,
                purged: purged,
                uploadRefused: uploadRefused,
                ownerId: ownerId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String songId,
                required String name,
                required String fileName,
                Value<String?> remoteFile = const Value.absent(),
                Value<int?> pages = const Value.absent(),
                required int sizeBytes,
                Value<int> revision = const Value.absent(),
                required DateTime updatedAt,
                Value<bool> deleted = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> purged = const Value.absent(),
                Value<UploadRefusal?> uploadRefused = const Value.absent(),
                Value<String?> ownerId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AttachmentsCompanion.insert(
                id: id,
                songId: songId,
                name: name,
                fileName: fileName,
                remoteFile: remoteFile,
                pages: pages,
                sizeBytes: sizeBytes,
                revision: revision,
                updatedAt: updatedAt,
                deleted: deleted,
                deletedAt: deletedAt,
                purged: purged,
                uploadRefused: uploadRefused,
                ownerId: ownerId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AttachmentsTable, AttachmentEntry>(table),
                  $$AttachmentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (songId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.songId,
                        referencedTable: $$AttachmentsTableReferences
                            ._songIdTable(db),
                        referencedColumn: $$AttachmentsTableReferences
                            ._songIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$AttachmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AttachmentsTable,
      AttachmentEntry,
      $$AttachmentsTableFilterComposer,
      $$AttachmentsTableOrderingComposer,
      $$AttachmentsTableAnnotationComposer,
      $$AttachmentsTableCreateCompanionBuilder,
      $$AttachmentsTableUpdateCompanionBuilder,
      (AttachmentEntry, $$AttachmentsTableReferences),
      AttachmentEntry,
      PrefetchHooks Function({bool songId})
    >;
typedef $$SetlistsTableCreateCompanionBuilder = SetlistsCompanion Function({
  required String id,
  required String bandId,
  required String name,
  Value<DateTime?> gigDate,
  Value<String?> venue,
  Value<String?> origin,
  Value<String?> updatedBy,
  Value<int> revision,
  required DateTime updatedAt,
  Value<bool> deleted,
  Value<DateTime?> deletedAt,
  Value<bool> purged,
  Value<List<String>> lineup,
  Value<bool> lineupCustom,
  Value<List<String>> lineupContacts,
  Value<List<DateTime>> extraDates,
  Value<int> rowid,
});
typedef $$SetlistsTableUpdateCompanionBuilder = SetlistsCompanion Function({
  Value<String> id,
  Value<String> bandId,
  Value<String> name,
  Value<DateTime?> gigDate,
  Value<String?> venue,
  Value<String?> origin,
  Value<String?> updatedBy,
  Value<int> revision,
  Value<DateTime> updatedAt,
  Value<bool> deleted,
  Value<DateTime?> deletedAt,
  Value<bool> purged,
  Value<List<String>> lineup,
  Value<bool> lineupCustom,
  Value<List<String>> lineupContacts,
  Value<List<DateTime>> extraDates,
  Value<int> rowid,
});

final class $$SetlistsTableReferences
    extends BaseReferences<_$AppDatabase, $SetlistsTable, SetlistEntry> {
  $$SetlistsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BandsTable _bandIdTable(_$AppDatabase db) =>
      db.bands.createAlias('setlists__band_id__bands__id');

  $$BandsTableProcessedTableManager get bandId {
    final $_column = $_itemColumn<String>('band_id')!;

    final manager = $$BandsTableTableManager(
      $_db,
      $_db.bands,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bandIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SetItemsTable, List<SetItemEntry>>
  _setItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.setItems,
    aliasName: 'setlists__id__set_items__set_id',
  );

  $$SetItemsTableProcessedTableManager get setItemsRefs {
    final manager = $$SetItemsTableTableManager(
      $_db,
      $_db.setItems,
    ).filter((f) => f.setId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_setItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SetlistsTableFilterComposer
    extends Composer<_$AppDatabase, $SetlistsTable> {
  $$SetlistsTableFilterComposer({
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

  ColumnFilters<DateTime> get gigDate => $composableBuilder(
    column: $table.gigDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get venue => $composableBuilder(
    column: $table.venue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedBy => $composableBuilder(
    column: $table.updatedBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get purged => $composableBuilder(
    column: $table.purged,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
  get lineup => $composableBuilder(
    column: $table.lineup,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get lineupCustom => $composableBuilder(
    column: $table.lineupCustom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
  get lineupContacts => $composableBuilder(
    column: $table.lineupContacts,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<List<DateTime>, List<DateTime>, String>
  get extraDates => $composableBuilder(
    column: $table.extraDates,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  $$BandsTableFilterComposer get bandId {
    final $$BandsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bandId,
      referencedTable: $db.bands,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BandsTableFilterComposer(
            $db: $db,
            $table: $db.bands,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> setItemsRefs(
    Expression<bool> Function($$SetItemsTableFilterComposer f) f,
  ) {
    final $$SetItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.setItems,
      getReferencedColumn: (t) => t.setId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SetItemsTableFilterComposer(
            $db: $db,
            $table: $db.setItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SetlistsTableOrderingComposer
    extends Composer<_$AppDatabase, $SetlistsTable> {
  $$SetlistsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get gigDate => $composableBuilder(
    column: $table.gigDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get venue => $composableBuilder(
    column: $table.venue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedBy => $composableBuilder(
    column: $table.updatedBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get purged => $composableBuilder(
    column: $table.purged,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lineup => $composableBuilder(
    column: $table.lineup,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get lineupCustom => $composableBuilder(
    column: $table.lineupCustom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lineupContacts => $composableBuilder(
    column: $table.lineupContacts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get extraDates => $composableBuilder(
    column: $table.extraDates,
    builder: (column) => ColumnOrderings(column),
  );

  $$BandsTableOrderingComposer get bandId {
    final $$BandsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bandId,
      referencedTable: $db.bands,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BandsTableOrderingComposer(
            $db: $db,
            $table: $db.bands,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SetlistsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SetlistsTable> {
  $$SetlistsTableAnnotationComposer({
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

  GeneratedColumn<DateTime> get gigDate =>
      $composableBuilder(column: $table.gigDate, builder: (column) => column);

  GeneratedColumn<String> get venue =>
      $composableBuilder(column: $table.venue, builder: (column) => column);

  GeneratedColumn<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumn<String> get updatedBy =>
      $composableBuilder(column: $table.updatedBy, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get purged =>
      $composableBuilder(column: $table.purged, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get lineup =>
      $composableBuilder(column: $table.lineup, builder: (column) => column);

  GeneratedColumn<bool> get lineupCustom => $composableBuilder(
    column: $table.lineupCustom,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<List<String>, String> get lineupContacts =>
      $composableBuilder(
        column: $table.lineupContacts,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<List<DateTime>, String> get extraDates =>
      $composableBuilder(
        column: $table.extraDates,
        builder: (column) => column,
      );

  $$BandsTableAnnotationComposer get bandId {
    final $$BandsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bandId,
      referencedTable: $db.bands,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BandsTableAnnotationComposer(
            $db: $db,
            $table: $db.bands,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> setItemsRefs<T extends Object>(
    Expression<T> Function($$SetItemsTableAnnotationComposer a) f,
  ) {
    final $$SetItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.setItems,
      getReferencedColumn: (t) => t.setId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SetItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.setItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SetlistsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SetlistsTable,
          SetlistEntry,
          $$SetlistsTableFilterComposer,
          $$SetlistsTableOrderingComposer,
          $$SetlistsTableAnnotationComposer,
          $$SetlistsTableCreateCompanionBuilder,
          $$SetlistsTableUpdateCompanionBuilder,
          (SetlistEntry, $$SetlistsTableReferences),
          SetlistEntry,
          PrefetchHooks Function({bool bandId, bool setItemsRefs})
        > {
  $$SetlistsTableTableManager(_$AppDatabase db, $SetlistsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SetlistsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SetlistsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SetlistsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> bandId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<DateTime?> gigDate = const Value.absent(),
                Value<String?> venue = const Value.absent(),
                Value<String?> origin = const Value.absent(),
                Value<String?> updatedBy = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> purged = const Value.absent(),
                Value<List<String>> lineup = const Value.absent(),
                Value<bool> lineupCustom = const Value.absent(),
                Value<List<String>> lineupContacts = const Value.absent(),
                Value<List<DateTime>> extraDates = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SetlistsCompanion(
                id: id,
                bandId: bandId,
                name: name,
                gigDate: gigDate,
                venue: venue,
                origin: origin,
                updatedBy: updatedBy,
                revision: revision,
                updatedAt: updatedAt,
                deleted: deleted,
                deletedAt: deletedAt,
                purged: purged,
                lineup: lineup,
                lineupCustom: lineupCustom,
                lineupContacts: lineupContacts,
                extraDates: extraDates,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String bandId,
                required String name,
                Value<DateTime?> gigDate = const Value.absent(),
                Value<String?> venue = const Value.absent(),
                Value<String?> origin = const Value.absent(),
                Value<String?> updatedBy = const Value.absent(),
                Value<int> revision = const Value.absent(),
                required DateTime updatedAt,
                Value<bool> deleted = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> purged = const Value.absent(),
                Value<List<String>> lineup = const Value.absent(),
                Value<bool> lineupCustom = const Value.absent(),
                Value<List<String>> lineupContacts = const Value.absent(),
                Value<List<DateTime>> extraDates = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SetlistsCompanion.insert(
                id: id,
                bandId: bandId,
                name: name,
                gigDate: gigDate,
                venue: venue,
                origin: origin,
                updatedBy: updatedBy,
                revision: revision,
                updatedAt: updatedAt,
                deleted: deleted,
                deletedAt: deletedAt,
                purged: purged,
                lineup: lineup,
                lineupCustom: lineupCustom,
                lineupContacts: lineupContacts,
                extraDates: extraDates,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SetlistsTable, SetlistEntry>(table),
                  $$SetlistsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bandId = false, setItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (setItemsRefs) db.setItems],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bandId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.bandId,
                        referencedTable: $$SetlistsTableReferences._bandIdTable(
                          db,
                        ),
                        referencedColumn: $$SetlistsTableReferences
                            ._bandIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (setItemsRefs)
                    await $_getPrefetchedDataByColumns<
                      SetlistEntry,
                      $SetlistsTable,
                      SetItemEntry,
                      $SetItemsTable
                    >(
                      currentTable: table,
                      referencedTable: $$SetlistsTableReferences
                          ._setItemsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$SetlistsTableReferences(db, table, p0).setItemsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'set_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$SetlistsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SetlistsTable,
      SetlistEntry,
      $$SetlistsTableFilterComposer,
      $$SetlistsTableOrderingComposer,
      $$SetlistsTableAnnotationComposer,
      $$SetlistsTableCreateCompanionBuilder,
      $$SetlistsTableUpdateCompanionBuilder,
      (SetlistEntry, $$SetlistsTableReferences),
      SetlistEntry,
      PrefetchHooks Function({bool bandId, bool setItemsRefs})
    >;
typedef $$SetItemsTableCreateCompanionBuilder = SetItemsCompanion Function({
  required String id,
  required String setId,
  Value<String?> songId,
  Value<String?> missingSongId,
  required int position,
  Value<int> transpose,
  Value<String?> sequence,
  Value<String?> note,
  required SetItemType type,
  Value<String?> icon,
  Value<String?> details,
  Value<PlayedValues?> played,
  Value<String?> extra,
  Value<int> rowid,
});
typedef $$SetItemsTableUpdateCompanionBuilder = SetItemsCompanion Function({
  Value<String> id,
  Value<String> setId,
  Value<String?> songId,
  Value<String?> missingSongId,
  Value<int> position,
  Value<int> transpose,
  Value<String?> sequence,
  Value<String?> note,
  Value<SetItemType> type,
  Value<String?> icon,
  Value<String?> details,
  Value<PlayedValues?> played,
  Value<String?> extra,
  Value<int> rowid,
});

final class $$SetItemsTableReferences
    extends BaseReferences<_$AppDatabase, $SetItemsTable, SetItemEntry> {
  $$SetItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SetlistsTable _setIdTable(_$AppDatabase db) =>
      db.setlists.createAlias('set_items__set_id__setlists__id');

  $$SetlistsTableProcessedTableManager get setId {
    final $_column = $_itemColumn<String>('set_id')!;

    final manager = $$SetlistsTableTableManager(
      $_db,
      $_db.setlists,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_setIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('set_items__song_id__songs__id');

  $$SongsTableProcessedTableManager? get songId {
    final $_column = $_itemColumn<String>('song_id');
    if ($_column == null) return null;
    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SetItemsTableFilterComposer
    extends Composer<_$AppDatabase, $SetItemsTable> {
  $$SetItemsTableFilterComposer({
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

  ColumnFilters<String> get missingSongId => $composableBuilder(
    column: $table.missingSongId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get transpose => $composableBuilder(
    column: $table.transpose,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SetItemType, SetItemType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get details => $composableBuilder(
    column: $table.details,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PlayedValues?, PlayedValues, String>
  get played => $composableBuilder(
    column: $table.played,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get extra => $composableBuilder(
    column: $table.extra,
    builder: (column) => ColumnFilters(column),
  );

  $$SetlistsTableFilterComposer get setId {
    final $$SetlistsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.setId,
      referencedTable: $db.setlists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SetlistsTableFilterComposer(
            $db: $db,
            $table: $db.setlists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SetItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $SetItemsTable> {
  $$SetItemsTableOrderingComposer({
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

  ColumnOrderings<String> get missingSongId => $composableBuilder(
    column: $table.missingSongId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get transpose => $composableBuilder(
    column: $table.transpose,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get details => $composableBuilder(
    column: $table.details,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get played => $composableBuilder(
    column: $table.played,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get extra => $composableBuilder(
    column: $table.extra,
    builder: (column) => ColumnOrderings(column),
  );

  $$SetlistsTableOrderingComposer get setId {
    final $$SetlistsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.setId,
      referencedTable: $db.setlists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SetlistsTableOrderingComposer(
            $db: $db,
            $table: $db.setlists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SetItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SetItemsTable> {
  $$SetItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get missingSongId => $composableBuilder(
    column: $table.missingSongId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<int> get transpose =>
      $composableBuilder(column: $table.transpose, builder: (column) => column);

  GeneratedColumn<String> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SetItemType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get details =>
      $composableBuilder(column: $table.details, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PlayedValues?, String> get played =>
      $composableBuilder(column: $table.played, builder: (column) => column);

  GeneratedColumn<String> get extra =>
      $composableBuilder(column: $table.extra, builder: (column) => column);

  $$SetlistsTableAnnotationComposer get setId {
    final $$SetlistsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.setId,
      referencedTable: $db.setlists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SetlistsTableAnnotationComposer(
            $db: $db,
            $table: $db.setlists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SetItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SetItemsTable,
          SetItemEntry,
          $$SetItemsTableFilterComposer,
          $$SetItemsTableOrderingComposer,
          $$SetItemsTableAnnotationComposer,
          $$SetItemsTableCreateCompanionBuilder,
          $$SetItemsTableUpdateCompanionBuilder,
          (SetItemEntry, $$SetItemsTableReferences),
          SetItemEntry,
          PrefetchHooks Function({bool setId, bool songId})
        > {
  $$SetItemsTableTableManager(_$AppDatabase db, $SetItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SetItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SetItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SetItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> setId = const Value.absent(),
                Value<String?> songId = const Value.absent(),
                Value<String?> missingSongId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> transpose = const Value.absent(),
                Value<String?> sequence = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<SetItemType> type = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<String?> details = const Value.absent(),
                Value<PlayedValues?> played = const Value.absent(),
                Value<String?> extra = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SetItemsCompanion(
                id: id,
                setId: setId,
                songId: songId,
                missingSongId: missingSongId,
                position: position,
                transpose: transpose,
                sequence: sequence,
                note: note,
                type: type,
                icon: icon,
                details: details,
                played: played,
                extra: extra,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String setId,
                Value<String?> songId = const Value.absent(),
                Value<String?> missingSongId = const Value.absent(),
                required int position,
                Value<int> transpose = const Value.absent(),
                Value<String?> sequence = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required SetItemType type,
                Value<String?> icon = const Value.absent(),
                Value<String?> details = const Value.absent(),
                Value<PlayedValues?> played = const Value.absent(),
                Value<String?> extra = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SetItemsCompanion.insert(
                id: id,
                setId: setId,
                songId: songId,
                missingSongId: missingSongId,
                position: position,
                transpose: transpose,
                sequence: sequence,
                note: note,
                type: type,
                icon: icon,
                details: details,
                played: played,
                extra: extra,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SetItemsTable, SetItemEntry>(table),
                  $$SetItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({setId = false, songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (setId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.setId,
                        referencedTable: $$SetItemsTableReferences._setIdTable(
                          db,
                        ),
                        referencedColumn: $$SetItemsTableReferences
                            ._setIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (songId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.songId,
                        referencedTable: $$SetItemsTableReferences._songIdTable(
                          db,
                        ),
                        referencedColumn: $$SetItemsTableReferences
                            ._songIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SetItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SetItemsTable,
      SetItemEntry,
      $$SetItemsTableFilterComposer,
      $$SetItemsTableOrderingComposer,
      $$SetItemsTableAnnotationComposer,
      $$SetItemsTableCreateCompanionBuilder,
      $$SetItemsTableUpdateCompanionBuilder,
      (SetItemEntry, $$SetItemsTableReferences),
      SetItemEntry,
      PrefetchHooks Function({bool setId, bool songId})
    >;
typedef $$PersonalOverlaysTableCreateCompanionBuilder =
    PersonalOverlaysCompanion Function({
      Value<String> ownerId,
      required String songId,
      Value<int> transpose,
      Value<int> capo,
      Value<int?> capoFret,
      Value<double> fontScale,
      Value<String?> notes,
      Value<ChordView?> chordView,
      Value<String?> liveView,
      Value<bool> hideAnnotations,
      Value<VerseChords?> verseChords,
      Value<bool?> stackedChoruses,
      Value<bool?> diagrams,
      Value<bool?> cropPdf,
      Value<MidiProgram?> midi,
      Value<MidiPrograms?> midiPrograms,
      Value<String?> clickGrouping,
      Value<Subdivision?> clickSubdivision,
      Value<bool?> clickAccent,
      Value<NoteSpace?> noteSpace,
      Value<PartNotes?> partNotes,
      Value<int> revision,
      Value<String?> syncedData,
      Value<int> rowid,
    });
typedef $$PersonalOverlaysTableUpdateCompanionBuilder =
    PersonalOverlaysCompanion Function({
      Value<String> ownerId,
      Value<String> songId,
      Value<int> transpose,
      Value<int> capo,
      Value<int?> capoFret,
      Value<double> fontScale,
      Value<String?> notes,
      Value<ChordView?> chordView,
      Value<String?> liveView,
      Value<bool> hideAnnotations,
      Value<VerseChords?> verseChords,
      Value<bool?> stackedChoruses,
      Value<bool?> diagrams,
      Value<bool?> cropPdf,
      Value<MidiProgram?> midi,
      Value<MidiPrograms?> midiPrograms,
      Value<String?> clickGrouping,
      Value<Subdivision?> clickSubdivision,
      Value<bool?> clickAccent,
      Value<NoteSpace?> noteSpace,
      Value<PartNotes?> partNotes,
      Value<int> revision,
      Value<String?> syncedData,
      Value<int> rowid,
    });

final class $$PersonalOverlaysTableReferences
    extends BaseReferences<_$AppDatabase, $PersonalOverlaysTable, SongOverlay> {
  $$PersonalOverlaysTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('personal_overlays__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<String>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PersonalOverlaysTableFilterComposer
    extends Composer<_$AppDatabase, $PersonalOverlaysTable> {
  $$PersonalOverlaysTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get transpose => $composableBuilder(
    column: $table.transpose,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get capo => $composableBuilder(
    column: $table.capo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get capoFret => $composableBuilder(
    column: $table.capoFret,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fontScale => $composableBuilder(
    column: $table.fontScale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ChordView?, ChordView, String> get chordView =>
      $composableBuilder(
        column: $table.chordView,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get liveView => $composableBuilder(
    column: $table.liveView,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hideAnnotations => $composableBuilder(
    column: $table.hideAnnotations,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<VerseChords?, VerseChords, String>
  get verseChords => $composableBuilder(
    column: $table.verseChords,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get stackedChoruses => $composableBuilder(
    column: $table.stackedChoruses,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get diagrams => $composableBuilder(
    column: $table.diagrams,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get cropPdf => $composableBuilder(
    column: $table.cropPdf,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<MidiProgram?, MidiProgram, String> get midi =>
      $composableBuilder(
        column: $table.midi,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<MidiPrograms?, MidiPrograms, String>
  get midiPrograms => $composableBuilder(
    column: $table.midiPrograms,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get clickGrouping => $composableBuilder(
    column: $table.clickGrouping,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Subdivision?, Subdivision, String>
  get clickSubdivision => $composableBuilder(
    column: $table.clickSubdivision,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get clickAccent => $composableBuilder(
    column: $table.clickAccent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<NoteSpace?, NoteSpace, String> get noteSpace =>
      $composableBuilder(
        column: $table.noteSpace,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<PartNotes?, PartNotes, String> get partNotes =>
      $composableBuilder(
        column: $table.partNotes,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncedData => $composableBuilder(
    column: $table.syncedData,
    builder: (column) => ColumnFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PersonalOverlaysTableOrderingComposer
    extends Composer<_$AppDatabase, $PersonalOverlaysTable> {
  $$PersonalOverlaysTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get transpose => $composableBuilder(
    column: $table.transpose,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get capo => $composableBuilder(
    column: $table.capo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get capoFret => $composableBuilder(
    column: $table.capoFret,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fontScale => $composableBuilder(
    column: $table.fontScale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chordView => $composableBuilder(
    column: $table.chordView,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get liveView => $composableBuilder(
    column: $table.liveView,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hideAnnotations => $composableBuilder(
    column: $table.hideAnnotations,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verseChords => $composableBuilder(
    column: $table.verseChords,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get stackedChoruses => $composableBuilder(
    column: $table.stackedChoruses,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get diagrams => $composableBuilder(
    column: $table.diagrams,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get cropPdf => $composableBuilder(
    column: $table.cropPdf,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get midi => $composableBuilder(
    column: $table.midi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get midiPrograms => $composableBuilder(
    column: $table.midiPrograms,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clickGrouping => $composableBuilder(
    column: $table.clickGrouping,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clickSubdivision => $composableBuilder(
    column: $table.clickSubdivision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get clickAccent => $composableBuilder(
    column: $table.clickAccent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get noteSpace => $composableBuilder(
    column: $table.noteSpace,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get partNotes => $composableBuilder(
    column: $table.partNotes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncedData => $composableBuilder(
    column: $table.syncedData,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PersonalOverlaysTableAnnotationComposer
    extends Composer<_$AppDatabase, $PersonalOverlaysTable> {
  $$PersonalOverlaysTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<int> get transpose =>
      $composableBuilder(column: $table.transpose, builder: (column) => column);

  GeneratedColumn<int> get capo =>
      $composableBuilder(column: $table.capo, builder: (column) => column);

  GeneratedColumn<int> get capoFret =>
      $composableBuilder(column: $table.capoFret, builder: (column) => column);

  GeneratedColumn<double> get fontScale =>
      $composableBuilder(column: $table.fontScale, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ChordView?, String> get chordView =>
      $composableBuilder(column: $table.chordView, builder: (column) => column);

  GeneratedColumn<String> get liveView =>
      $composableBuilder(column: $table.liveView, builder: (column) => column);

  GeneratedColumn<bool> get hideAnnotations => $composableBuilder(
    column: $table.hideAnnotations,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<VerseChords?, String> get verseChords =>
      $composableBuilder(
        column: $table.verseChords,
        builder: (column) => column,
      );

  GeneratedColumn<bool> get stackedChoruses => $composableBuilder(
    column: $table.stackedChoruses,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get diagrams =>
      $composableBuilder(column: $table.diagrams, builder: (column) => column);

  GeneratedColumn<bool> get cropPdf =>
      $composableBuilder(column: $table.cropPdf, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MidiProgram?, String> get midi =>
      $composableBuilder(column: $table.midi, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MidiPrograms?, String> get midiPrograms =>
      $composableBuilder(
        column: $table.midiPrograms,
        builder: (column) => column,
      );

  GeneratedColumn<String> get clickGrouping => $composableBuilder(
    column: $table.clickGrouping,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<Subdivision?, String> get clickSubdivision =>
      $composableBuilder(
        column: $table.clickSubdivision,
        builder: (column) => column,
      );

  GeneratedColumn<bool> get clickAccent => $composableBuilder(
    column: $table.clickAccent,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<NoteSpace?, String> get noteSpace =>
      $composableBuilder(column: $table.noteSpace, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PartNotes?, String> get partNotes =>
      $composableBuilder(column: $table.partNotes, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<String> get syncedData => $composableBuilder(
    column: $table.syncedData,
    builder: (column) => column,
  );

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PersonalOverlaysTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PersonalOverlaysTable,
          SongOverlay,
          $$PersonalOverlaysTableFilterComposer,
          $$PersonalOverlaysTableOrderingComposer,
          $$PersonalOverlaysTableAnnotationComposer,
          $$PersonalOverlaysTableCreateCompanionBuilder,
          $$PersonalOverlaysTableUpdateCompanionBuilder,
          (SongOverlay, $$PersonalOverlaysTableReferences),
          SongOverlay,
          PrefetchHooks Function({bool songId})
        > {
  $$PersonalOverlaysTableTableManager(
    _$AppDatabase db,
    $PersonalOverlaysTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PersonalOverlaysTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PersonalOverlaysTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PersonalOverlaysTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ownerId = const Value.absent(),
                Value<String> songId = const Value.absent(),
                Value<int> transpose = const Value.absent(),
                Value<int> capo = const Value.absent(),
                Value<int?> capoFret = const Value.absent(),
                Value<double> fontScale = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<ChordView?> chordView = const Value.absent(),
                Value<String?> liveView = const Value.absent(),
                Value<bool> hideAnnotations = const Value.absent(),
                Value<VerseChords?> verseChords = const Value.absent(),
                Value<bool?> stackedChoruses = const Value.absent(),
                Value<bool?> diagrams = const Value.absent(),
                Value<bool?> cropPdf = const Value.absent(),
                Value<MidiProgram?> midi = const Value.absent(),
                Value<MidiPrograms?> midiPrograms = const Value.absent(),
                Value<String?> clickGrouping = const Value.absent(),
                Value<Subdivision?> clickSubdivision = const Value.absent(),
                Value<bool?> clickAccent = const Value.absent(),
                Value<NoteSpace?> noteSpace = const Value.absent(),
                Value<PartNotes?> partNotes = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String?> syncedData = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PersonalOverlaysCompanion(
                ownerId: ownerId,
                songId: songId,
                transpose: transpose,
                capo: capo,
                capoFret: capoFret,
                fontScale: fontScale,
                notes: notes,
                chordView: chordView,
                liveView: liveView,
                hideAnnotations: hideAnnotations,
                verseChords: verseChords,
                stackedChoruses: stackedChoruses,
                diagrams: diagrams,
                cropPdf: cropPdf,
                midi: midi,
                midiPrograms: midiPrograms,
                clickGrouping: clickGrouping,
                clickSubdivision: clickSubdivision,
                clickAccent: clickAccent,
                noteSpace: noteSpace,
                partNotes: partNotes,
                revision: revision,
                syncedData: syncedData,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> ownerId = const Value.absent(),
                required String songId,
                Value<int> transpose = const Value.absent(),
                Value<int> capo = const Value.absent(),
                Value<int?> capoFret = const Value.absent(),
                Value<double> fontScale = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<ChordView?> chordView = const Value.absent(),
                Value<String?> liveView = const Value.absent(),
                Value<bool> hideAnnotations = const Value.absent(),
                Value<VerseChords?> verseChords = const Value.absent(),
                Value<bool?> stackedChoruses = const Value.absent(),
                Value<bool?> diagrams = const Value.absent(),
                Value<bool?> cropPdf = const Value.absent(),
                Value<MidiProgram?> midi = const Value.absent(),
                Value<MidiPrograms?> midiPrograms = const Value.absent(),
                Value<String?> clickGrouping = const Value.absent(),
                Value<Subdivision?> clickSubdivision = const Value.absent(),
                Value<bool?> clickAccent = const Value.absent(),
                Value<NoteSpace?> noteSpace = const Value.absent(),
                Value<PartNotes?> partNotes = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String?> syncedData = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PersonalOverlaysCompanion.insert(
                ownerId: ownerId,
                songId: songId,
                transpose: transpose,
                capo: capo,
                capoFret: capoFret,
                fontScale: fontScale,
                notes: notes,
                chordView: chordView,
                liveView: liveView,
                hideAnnotations: hideAnnotations,
                verseChords: verseChords,
                stackedChoruses: stackedChoruses,
                diagrams: diagrams,
                cropPdf: cropPdf,
                midi: midi,
                midiPrograms: midiPrograms,
                clickGrouping: clickGrouping,
                clickSubdivision: clickSubdivision,
                clickAccent: clickAccent,
                noteSpace: noteSpace,
                partNotes: partNotes,
                revision: revision,
                syncedData: syncedData,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PersonalOverlaysTable, SongOverlay>(table),
                  $$PersonalOverlaysTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (songId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.songId,
                        referencedTable: $$PersonalOverlaysTableReferences
                            ._songIdTable(db),
                        referencedColumn: $$PersonalOverlaysTableReferences
                            ._songIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PersonalOverlaysTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PersonalOverlaysTable,
      SongOverlay,
      $$PersonalOverlaysTableFilterComposer,
      $$PersonalOverlaysTableOrderingComposer,
      $$PersonalOverlaysTableAnnotationComposer,
      $$PersonalOverlaysTableCreateCompanionBuilder,
      $$PersonalOverlaysTableUpdateCompanionBuilder,
      (SongOverlay, $$PersonalOverlaysTableReferences),
      SongOverlay,
      PrefetchHooks Function({bool songId})
    >;
typedef $$BandArrangementsTableCreateCompanionBuilder =
    BandArrangementsCompanion Function({
      required String bandId,
      required String songId,
      Value<int> transpose,
      Value<String?> sequence,
      Value<int?> tempo,
      Value<String?> updatedBy,
      Value<int> revision,
      Value<bool> deleted,
      Value<int> rowid,
    });
typedef $$BandArrangementsTableUpdateCompanionBuilder =
    BandArrangementsCompanion Function({
      Value<String> bandId,
      Value<String> songId,
      Value<int> transpose,
      Value<String?> sequence,
      Value<int?> tempo,
      Value<String?> updatedBy,
      Value<int> revision,
      Value<bool> deleted,
      Value<int> rowid,
    });

final class $$BandArrangementsTableReferences
    extends
        BaseReferences<_$AppDatabase, $BandArrangementsTable, BandArrangement> {
  $$BandArrangementsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('band_arrangements__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<String>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$BandArrangementsTableFilterComposer
    extends Composer<_$AppDatabase, $BandArrangementsTable> {
  $$BandArrangementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get bandId => $composableBuilder(
    column: $table.bandId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get transpose => $composableBuilder(
    column: $table.transpose,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tempo => $composableBuilder(
    column: $table.tempo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedBy => $composableBuilder(
    column: $table.updatedBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BandArrangementsTableOrderingComposer
    extends Composer<_$AppDatabase, $BandArrangementsTable> {
  $$BandArrangementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get bandId => $composableBuilder(
    column: $table.bandId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get transpose => $composableBuilder(
    column: $table.transpose,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tempo => $composableBuilder(
    column: $table.tempo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedBy => $composableBuilder(
    column: $table.updatedBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BandArrangementsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BandArrangementsTable> {
  $$BandArrangementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get bandId =>
      $composableBuilder(column: $table.bandId, builder: (column) => column);

  GeneratedColumn<int> get transpose =>
      $composableBuilder(column: $table.transpose, builder: (column) => column);

  GeneratedColumn<String> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);

  GeneratedColumn<int> get tempo =>
      $composableBuilder(column: $table.tempo, builder: (column) => column);

  GeneratedColumn<String> get updatedBy =>
      $composableBuilder(column: $table.updatedBy, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BandArrangementsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BandArrangementsTable,
          BandArrangement,
          $$BandArrangementsTableFilterComposer,
          $$BandArrangementsTableOrderingComposer,
          $$BandArrangementsTableAnnotationComposer,
          $$BandArrangementsTableCreateCompanionBuilder,
          $$BandArrangementsTableUpdateCompanionBuilder,
          (BandArrangement, $$BandArrangementsTableReferences),
          BandArrangement,
          PrefetchHooks Function({bool songId})
        > {
  $$BandArrangementsTableTableManager(
    _$AppDatabase db,
    $BandArrangementsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BandArrangementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BandArrangementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BandArrangementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> bandId = const Value.absent(),
                Value<String> songId = const Value.absent(),
                Value<int> transpose = const Value.absent(),
                Value<String?> sequence = const Value.absent(),
                Value<int?> tempo = const Value.absent(),
                Value<String?> updatedBy = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BandArrangementsCompanion(
                bandId: bandId,
                songId: songId,
                transpose: transpose,
                sequence: sequence,
                tempo: tempo,
                updatedBy: updatedBy,
                revision: revision,
                deleted: deleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String bandId,
                required String songId,
                Value<int> transpose = const Value.absent(),
                Value<String?> sequence = const Value.absent(),
                Value<int?> tempo = const Value.absent(),
                Value<String?> updatedBy = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BandArrangementsCompanion.insert(
                bandId: bandId,
                songId: songId,
                transpose: transpose,
                sequence: sequence,
                tempo: tempo,
                updatedBy: updatedBy,
                revision: revision,
                deleted: deleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BandArrangementsTable, BandArrangement>(table),
                  $$BandArrangementsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (songId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.songId,
                        referencedTable: $$BandArrangementsTableReferences
                            ._songIdTable(db),
                        referencedColumn: $$BandArrangementsTableReferences
                            ._songIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$BandArrangementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BandArrangementsTable,
      BandArrangement,
      $$BandArrangementsTableFilterComposer,
      $$BandArrangementsTableOrderingComposer,
      $$BandArrangementsTableAnnotationComposer,
      $$BandArrangementsTableCreateCompanionBuilder,
      $$BandArrangementsTableUpdateCompanionBuilder,
      (BandArrangement, $$BandArrangementsTableReferences),
      BandArrangement,
      PrefetchHooks Function({bool songId})
    >;
typedef $$UserSettingsTableCreateCompanionBuilder =
    UserSettingsCompanion Function({
      required String ownerId,
      Value<String> data,
      Value<String> dirtyKeys,
      Value<int> revision,
      Value<bool> adopting,
      Value<int> rowid,
    });
typedef $$UserSettingsTableUpdateCompanionBuilder =
    UserSettingsCompanion Function({
      Value<String> ownerId,
      Value<String> data,
      Value<String> dirtyKeys,
      Value<int> revision,
      Value<bool> adopting,
      Value<int> rowid,
    });

class $$UserSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $UserSettingsTable> {
  $$UserSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dirtyKeys => $composableBuilder(
    column: $table.dirtyKeys,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get adopting => $composableBuilder(
    column: $table.adopting,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UserSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $UserSettingsTable> {
  $$UserSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dirtyKeys => $composableBuilder(
    column: $table.dirtyKeys,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get adopting => $composableBuilder(
    column: $table.adopting,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserSettingsTable> {
  $$UserSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<String> get dirtyKeys =>
      $composableBuilder(column: $table.dirtyKeys, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<bool> get adopting =>
      $composableBuilder(column: $table.adopting, builder: (column) => column);
}

class $$UserSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserSettingsTable,
          UserSettingsRow,
          $$UserSettingsTableFilterComposer,
          $$UserSettingsTableOrderingComposer,
          $$UserSettingsTableAnnotationComposer,
          $$UserSettingsTableCreateCompanionBuilder,
          $$UserSettingsTableUpdateCompanionBuilder,
          (
            UserSettingsRow,
            BaseReferences<_$AppDatabase, $UserSettingsTable, UserSettingsRow>,
          ),
          UserSettingsRow,
          PrefetchHooks Function()
        > {
  $$UserSettingsTableTableManager(_$AppDatabase db, $UserSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ownerId = const Value.absent(),
                Value<String> data = const Value.absent(),
                Value<String> dirtyKeys = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<bool> adopting = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserSettingsCompanion(
                ownerId: ownerId,
                data: data,
                dirtyKeys: dirtyKeys,
                revision: revision,
                adopting: adopting,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerId,
                Value<String> data = const Value.absent(),
                Value<String> dirtyKeys = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<bool> adopting = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserSettingsCompanion.insert(
                ownerId: ownerId,
                data: data,
                dirtyKeys: dirtyKeys,
                revision: revision,
                adopting: adopting,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserSettingsTable, UserSettingsRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $UserSettingsTable,
                    UserSettingsRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UserSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserSettingsTable,
      UserSettingsRow,
      $$UserSettingsTableFilterComposer,
      $$UserSettingsTableOrderingComposer,
      $$UserSettingsTableAnnotationComposer,
      $$UserSettingsTableCreateCompanionBuilder,
      $$UserSettingsTableUpdateCompanionBuilder,
      (
        UserSettingsRow,
        BaseReferences<_$AppDatabase, $UserSettingsTable, UserSettingsRow>,
      ),
      UserSettingsRow,
      PrefetchHooks Function()
    >;
typedef $$AnnotationsTableCreateCompanionBuilder =
    AnnotationsCompanion Function({
      required String id,
      required String ownerId,
      required String songId,
      Value<String> target,
      Value<String?> stroke,
      required int updatedAt,
      Value<int> pending,
      Value<int> rowid,
    });
typedef $$AnnotationsTableUpdateCompanionBuilder =
    AnnotationsCompanion Function({
      Value<String> id,
      Value<String> ownerId,
      Value<String> songId,
      Value<String> target,
      Value<String?> stroke,
      Value<int> updatedAt,
      Value<int> pending,
      Value<int> rowid,
    });

final class $$AnnotationsTableReferences
    extends BaseReferences<_$AppDatabase, $AnnotationsTable, AnnotationRow> {
  $$AnnotationsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('annotations__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<String>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$AnnotationsTableFilterComposer
    extends Composer<_$AppDatabase, $AnnotationsTable> {
  $$AnnotationsTableFilterComposer({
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

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stroke => $composableBuilder(
    column: $table.stroke,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pending => $composableBuilder(
    column: $table.pending,
    builder: (column) => ColumnFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AnnotationsTableOrderingComposer
    extends Composer<_$AppDatabase, $AnnotationsTable> {
  $$AnnotationsTableOrderingComposer({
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

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stroke => $composableBuilder(
    column: $table.stroke,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pending => $composableBuilder(
    column: $table.pending,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AnnotationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AnnotationsTable> {
  $$AnnotationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get target =>
      $composableBuilder(column: $table.target, builder: (column) => column);

  GeneratedColumn<String> get stroke =>
      $composableBuilder(column: $table.stroke, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get pending =>
      $composableBuilder(column: $table.pending, builder: (column) => column);

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AnnotationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AnnotationsTable,
          AnnotationRow,
          $$AnnotationsTableFilterComposer,
          $$AnnotationsTableOrderingComposer,
          $$AnnotationsTableAnnotationComposer,
          $$AnnotationsTableCreateCompanionBuilder,
          $$AnnotationsTableUpdateCompanionBuilder,
          (AnnotationRow, $$AnnotationsTableReferences),
          AnnotationRow,
          PrefetchHooks Function({bool songId})
        > {
  $$AnnotationsTableTableManager(_$AppDatabase db, $AnnotationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AnnotationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AnnotationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AnnotationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> songId = const Value.absent(),
                Value<String> target = const Value.absent(),
                Value<String?> stroke = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> pending = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AnnotationsCompanion(
                id: id,
                ownerId: ownerId,
                songId: songId,
                target: target,
                stroke: stroke,
                updatedAt: updatedAt,
                pending: pending,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String songId,
                Value<String> target = const Value.absent(),
                Value<String?> stroke = const Value.absent(),
                required int updatedAt,
                Value<int> pending = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AnnotationsCompanion.insert(
                id: id,
                ownerId: ownerId,
                songId: songId,
                target: target,
                stroke: stroke,
                updatedAt: updatedAt,
                pending: pending,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AnnotationsTable, AnnotationRow>(table),
                  $$AnnotationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (songId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.songId,
                        referencedTable: $$AnnotationsTableReferences
                            ._songIdTable(db),
                        referencedColumn: $$AnnotationsTableReferences
                            ._songIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$AnnotationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AnnotationsTable,
      AnnotationRow,
      $$AnnotationsTableFilterComposer,
      $$AnnotationsTableOrderingComposer,
      $$AnnotationsTableAnnotationComposer,
      $$AnnotationsTableCreateCompanionBuilder,
      $$AnnotationsTableUpdateCompanionBuilder,
      (AnnotationRow, $$AnnotationsTableReferences),
      AnnotationRow,
      PrefetchHooks Function({bool songId})
    >;
typedef $$SyncOutboxTableCreateCompanionBuilder = SyncOutboxCompanion Function({
  required String collection,
  required String recordId,
  Value<int> version,
  Value<String> userId,
  Value<bool> automatic,
  Value<String?> sent,
  Value<int> failures,
  Value<String?> lastError,
  Value<bool> discard,
  Value<int> rowid,
});
typedef $$SyncOutboxTableUpdateCompanionBuilder = SyncOutboxCompanion Function({
  Value<String> collection,
  Value<String> recordId,
  Value<int> version,
  Value<String> userId,
  Value<bool> automatic,
  Value<String?> sent,
  Value<int> failures,
  Value<String?> lastError,
  Value<bool> discard,
  Value<int> rowid,
});

class $$SyncOutboxTableFilterComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get automatic => $composableBuilder(
    column: $table.automatic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sent => $composableBuilder(
    column: $table.sent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get failures => $composableBuilder(
    column: $table.failures,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get discard => $composableBuilder(
    column: $table.discard,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncOutboxTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get automatic => $composableBuilder(
    column: $table.automatic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sent => $composableBuilder(
    column: $table.sent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get failures => $composableBuilder(
    column: $table.failures,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get discard => $composableBuilder(
    column: $table.discard,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncOutboxTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recordId =>
      $composableBuilder(column: $table.recordId, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<bool> get automatic =>
      $composableBuilder(column: $table.automatic, builder: (column) => column);

  GeneratedColumn<String> get sent =>
      $composableBuilder(column: $table.sent, builder: (column) => column);

  GeneratedColumn<int> get failures =>
      $composableBuilder(column: $table.failures, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<bool> get discard =>
      $composableBuilder(column: $table.discard, builder: (column) => column);
}

class $$SyncOutboxTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncOutboxTable,
          OutboxEntry,
          $$SyncOutboxTableFilterComposer,
          $$SyncOutboxTableOrderingComposer,
          $$SyncOutboxTableAnnotationComposer,
          $$SyncOutboxTableCreateCompanionBuilder,
          $$SyncOutboxTableUpdateCompanionBuilder,
          (
            OutboxEntry,
            BaseReferences<_$AppDatabase, $SyncOutboxTable, OutboxEntry>,
          ),
          OutboxEntry,
          PrefetchHooks Function()
        > {
  $$SyncOutboxTableTableManager(_$AppDatabase db, $SyncOutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncOutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncOutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncOutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> collection = const Value.absent(),
                Value<String> recordId = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<bool> automatic = const Value.absent(),
                Value<String?> sent = const Value.absent(),
                Value<int> failures = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<bool> discard = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncOutboxCompanion(
                collection: collection,
                recordId: recordId,
                version: version,
                userId: userId,
                automatic: automatic,
                sent: sent,
                failures: failures,
                lastError: lastError,
                discard: discard,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String collection,
                required String recordId,
                Value<int> version = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<bool> automatic = const Value.absent(),
                Value<String?> sent = const Value.absent(),
                Value<int> failures = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<bool> discard = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncOutboxCompanion.insert(
                collection: collection,
                recordId: recordId,
                version: version,
                userId: userId,
                automatic: automatic,
                sent: sent,
                failures: failures,
                lastError: lastError,
                discard: discard,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncOutboxTable, OutboxEntry>(table),
                  BaseReferences<_$AppDatabase, $SyncOutboxTable, OutboxEntry>(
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

typedef $$SyncOutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncOutboxTable,
      OutboxEntry,
      $$SyncOutboxTableFilterComposer,
      $$SyncOutboxTableOrderingComposer,
      $$SyncOutboxTableAnnotationComposer,
      $$SyncOutboxTableCreateCompanionBuilder,
      $$SyncOutboxTableUpdateCompanionBuilder,
      (
        OutboxEntry,
        BaseReferences<_$AppDatabase, $SyncOutboxTable, OutboxEntry>,
      ),
      OutboxEntry,
      PrefetchHooks Function()
    >;
typedef $$SyncCursorsTableCreateCompanionBuilder =
    SyncCursorsCompanion Function({
      required String scope,
      required String collection,
      Value<int> revision,
      Value<int> rowid,
    });
typedef $$SyncCursorsTableUpdateCompanionBuilder =
    SyncCursorsCompanion Function({
      Value<String> scope,
      Value<String> collection,
      Value<int> revision,
      Value<int> rowid,
    });

class $$SyncCursorsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncCursorsTable> {
  $$SyncCursorsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncCursorsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncCursorsTable> {
  $$SyncCursorsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncCursorsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncCursorsTable> {
  $$SyncCursorsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);
}

class $$SyncCursorsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncCursorsTable,
          SyncCursor,
          $$SyncCursorsTableFilterComposer,
          $$SyncCursorsTableOrderingComposer,
          $$SyncCursorsTableAnnotationComposer,
          $$SyncCursorsTableCreateCompanionBuilder,
          $$SyncCursorsTableUpdateCompanionBuilder,
          (
            SyncCursor,
            BaseReferences<_$AppDatabase, $SyncCursorsTable, SyncCursor>,
          ),
          SyncCursor,
          PrefetchHooks Function()
        > {
  $$SyncCursorsTableTableManager(_$AppDatabase db, $SyncCursorsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncCursorsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncCursorsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncCursorsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> scope = const Value.absent(),
                Value<String> collection = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncCursorsCompanion(
                scope: scope,
                collection: collection,
                revision: revision,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scope,
                required String collection,
                Value<int> revision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncCursorsCompanion.insert(
                scope: scope,
                collection: collection,
                revision: revision,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncCursorsTable, SyncCursor>(table),
                  BaseReferences<_$AppDatabase, $SyncCursorsTable, SyncCursor>(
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

typedef $$SyncCursorsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncCursorsTable,
      SyncCursor,
      $$SyncCursorsTableFilterComposer,
      $$SyncCursorsTableOrderingComposer,
      $$SyncCursorsTableAnnotationComposer,
      $$SyncCursorsTableCreateCompanionBuilder,
      $$SyncCursorsTableUpdateCompanionBuilder,
      (
        SyncCursor,
        BaseReferences<_$AppDatabase, $SyncCursorsTable, SyncCursor>,
      ),
      SyncCursor,
      PrefetchHooks Function()
    >;
typedef $$SongConflictsTableCreateCompanionBuilder =
    SongConflictsCompanion Function({
      required String songId,
      required String title,
      required String chordproSource,
      required int revision,
      Value<bool> deleted,
      required DateTime detectedAt,
      Value<String?> updatedBy,
      Value<int> rowid,
    });
typedef $$SongConflictsTableUpdateCompanionBuilder =
    SongConflictsCompanion Function({
      Value<String> songId,
      Value<String> title,
      Value<String> chordproSource,
      Value<int> revision,
      Value<bool> deleted,
      Value<DateTime> detectedAt,
      Value<String?> updatedBy,
      Value<int> rowid,
    });

class $$SongConflictsTableFilterComposer
    extends Composer<_$AppDatabase, $SongConflictsTable> {
  $$SongConflictsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get songId => $composableBuilder(
    column: $table.songId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chordproSource => $composableBuilder(
    column: $table.chordproSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedBy => $composableBuilder(
    column: $table.updatedBy,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SongConflictsTableOrderingComposer
    extends Composer<_$AppDatabase, $SongConflictsTable> {
  $$SongConflictsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get songId => $composableBuilder(
    column: $table.songId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chordproSource => $composableBuilder(
    column: $table.chordproSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedBy => $composableBuilder(
    column: $table.updatedBy,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SongConflictsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SongConflictsTable> {
  $$SongConflictsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get songId =>
      $composableBuilder(column: $table.songId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get chordproSource => $composableBuilder(
    column: $table.chordproSource,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<DateTime> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get updatedBy =>
      $composableBuilder(column: $table.updatedBy, builder: (column) => column);
}

class $$SongConflictsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SongConflictsTable,
          SongConflict,
          $$SongConflictsTableFilterComposer,
          $$SongConflictsTableOrderingComposer,
          $$SongConflictsTableAnnotationComposer,
          $$SongConflictsTableCreateCompanionBuilder,
          $$SongConflictsTableUpdateCompanionBuilder,
          (
            SongConflict,
            BaseReferences<_$AppDatabase, $SongConflictsTable, SongConflict>,
          ),
          SongConflict,
          PrefetchHooks Function()
        > {
  $$SongConflictsTableTableManager(_$AppDatabase db, $SongConflictsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SongConflictsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SongConflictsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SongConflictsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> songId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> chordproSource = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<DateTime> detectedAt = const Value.absent(),
                Value<String?> updatedBy = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SongConflictsCompanion(
                songId: songId,
                title: title,
                chordproSource: chordproSource,
                revision: revision,
                deleted: deleted,
                detectedAt: detectedAt,
                updatedBy: updatedBy,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String songId,
                required String title,
                required String chordproSource,
                required int revision,
                Value<bool> deleted = const Value.absent(),
                required DateTime detectedAt,
                Value<String?> updatedBy = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SongConflictsCompanion.insert(
                songId: songId,
                title: title,
                chordproSource: chordproSource,
                revision: revision,
                deleted: deleted,
                detectedAt: detectedAt,
                updatedBy: updatedBy,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SongConflictsTable, SongConflict>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SongConflictsTable,
                    SongConflict
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SongConflictsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SongConflictsTable,
      SongConflict,
      $$SongConflictsTableFilterComposer,
      $$SongConflictsTableOrderingComposer,
      $$SongConflictsTableAnnotationComposer,
      $$SongConflictsTableCreateCompanionBuilder,
      $$SongConflictsTableUpdateCompanionBuilder,
      (
        SongConflict,
        BaseReferences<_$AppDatabase, $SongConflictsTable, SongConflict>,
      ),
      SongConflict,
      PrefetchHooks Function()
    >;
typedef $$ChangeLogTableCreateCompanionBuilder = ChangeLogCompanion Function({
  Value<int> id,
  required DateTime at,
  required ChangeKind kind,
  required String scopeId,
  required String recordId,
  required String title,
  Value<String?> userId,
  Value<String> details,
});
typedef $$ChangeLogTableUpdateCompanionBuilder = ChangeLogCompanion Function({
  Value<int> id,
  Value<DateTime> at,
  Value<ChangeKind> kind,
  Value<String> scopeId,
  Value<String> recordId,
  Value<String> title,
  Value<String?> userId,
  Value<String> details,
});

class $$ChangeLogTableFilterComposer
    extends Composer<_$AppDatabase, $ChangeLogTable> {
  $$ChangeLogTableFilterComposer({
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

  ColumnFilters<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ChangeKind, ChangeKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get scopeId => $composableBuilder(
    column: $table.scopeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get details => $composableBuilder(
    column: $table.details,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ChangeLogTableOrderingComposer
    extends Composer<_$AppDatabase, $ChangeLogTable> {
  $$ChangeLogTableOrderingComposer({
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

  ColumnOrderings<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scopeId => $composableBuilder(
    column: $table.scopeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get details => $composableBuilder(
    column: $table.details,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ChangeLogTableAnnotationComposer
    extends Composer<_$AppDatabase, $ChangeLogTable> {
  $$ChangeLogTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ChangeKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get scopeId =>
      $composableBuilder(column: $table.scopeId, builder: (column) => column);

  GeneratedColumn<String> get recordId =>
      $composableBuilder(column: $table.recordId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get details =>
      $composableBuilder(column: $table.details, builder: (column) => column);
}

class $$ChangeLogTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ChangeLogTable,
          ChangeLogRow,
          $$ChangeLogTableFilterComposer,
          $$ChangeLogTableOrderingComposer,
          $$ChangeLogTableAnnotationComposer,
          $$ChangeLogTableCreateCompanionBuilder,
          $$ChangeLogTableUpdateCompanionBuilder,
          (
            ChangeLogRow,
            BaseReferences<_$AppDatabase, $ChangeLogTable, ChangeLogRow>,
          ),
          ChangeLogRow,
          PrefetchHooks Function()
        > {
  $$ChangeLogTableTableManager(_$AppDatabase db, $ChangeLogTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChangeLogTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChangeLogTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChangeLogTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<ChangeKind> kind = const Value.absent(),
                Value<String> scopeId = const Value.absent(),
                Value<String> recordId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> details = const Value.absent(),
              }) => ChangeLogCompanion(
                id: id,
                at: at,
                kind: kind,
                scopeId: scopeId,
                recordId: recordId,
                title: title,
                userId: userId,
                details: details,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime at,
                required ChangeKind kind,
                required String scopeId,
                required String recordId,
                required String title,
                Value<String?> userId = const Value.absent(),
                Value<String> details = const Value.absent(),
              }) => ChangeLogCompanion.insert(
                id: id,
                at: at,
                kind: kind,
                scopeId: scopeId,
                recordId: recordId,
                title: title,
                userId: userId,
                details: details,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ChangeLogTable, ChangeLogRow>(table),
                  BaseReferences<_$AppDatabase, $ChangeLogTable, ChangeLogRow>(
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

typedef $$ChangeLogTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ChangeLogTable,
      ChangeLogRow,
      $$ChangeLogTableFilterComposer,
      $$ChangeLogTableOrderingComposer,
      $$ChangeLogTableAnnotationComposer,
      $$ChangeLogTableCreateCompanionBuilder,
      $$ChangeLogTableUpdateCompanionBuilder,
      (
        ChangeLogRow,
        BaseReferences<_$AppDatabase, $ChangeLogTable, ChangeLogRow>,
      ),
      ChangeLogRow,
      PrefetchHooks Function()
    >;
typedef $$SongDraftsTableCreateCompanionBuilder = SongDraftsCompanion Function({
  required String ownerId,
  required String draftKey,
  required String source,
  required String baseSource,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$SongDraftsTableUpdateCompanionBuilder = SongDraftsCompanion Function({
  Value<String> ownerId,
  Value<String> draftKey,
  Value<String> source,
  Value<String> baseSource,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$SongDraftsTableFilterComposer
    extends Composer<_$AppDatabase, $SongDraftsTable> {
  $$SongDraftsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get draftKey => $composableBuilder(
    column: $table.draftKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseSource => $composableBuilder(
    column: $table.baseSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SongDraftsTableOrderingComposer
    extends Composer<_$AppDatabase, $SongDraftsTable> {
  $$SongDraftsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get draftKey => $composableBuilder(
    column: $table.draftKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseSource => $composableBuilder(
    column: $table.baseSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SongDraftsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SongDraftsTable> {
  $$SongDraftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get draftKey =>
      $composableBuilder(column: $table.draftKey, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get baseSource => $composableBuilder(
    column: $table.baseSource,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SongDraftsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SongDraftsTable,
          SongDraft,
          $$SongDraftsTableFilterComposer,
          $$SongDraftsTableOrderingComposer,
          $$SongDraftsTableAnnotationComposer,
          $$SongDraftsTableCreateCompanionBuilder,
          $$SongDraftsTableUpdateCompanionBuilder,
          (
            SongDraft,
            BaseReferences<_$AppDatabase, $SongDraftsTable, SongDraft>,
          ),
          SongDraft,
          PrefetchHooks Function()
        > {
  $$SongDraftsTableTableManager(_$AppDatabase db, $SongDraftsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SongDraftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SongDraftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SongDraftsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ownerId = const Value.absent(),
                Value<String> draftKey = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> baseSource = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SongDraftsCompanion(
                ownerId: ownerId,
                draftKey: draftKey,
                source: source,
                baseSource: baseSource,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerId,
                required String draftKey,
                required String source,
                required String baseSource,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SongDraftsCompanion.insert(
                ownerId: ownerId,
                draftKey: draftKey,
                source: source,
                baseSource: baseSource,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SongDraftsTable, SongDraft>(table),
                  BaseReferences<_$AppDatabase, $SongDraftsTable, SongDraft>(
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

typedef $$SongDraftsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SongDraftsTable,
      SongDraft,
      $$SongDraftsTableFilterComposer,
      $$SongDraftsTableOrderingComposer,
      $$SongDraftsTableAnnotationComposer,
      $$SongDraftsTableCreateCompanionBuilder,
      $$SongDraftsTableUpdateCompanionBuilder,
      (SongDraft, BaseReferences<_$AppDatabase, $SongDraftsTable, SongDraft>),
      SongDraft,
      PrefetchHooks Function()
    >;
typedef $$OrgPlaysTableCreateCompanionBuilder = OrgPlaysCompanion Function({
  required String organizationId,
  required String songId,
  required String bandId,
  required String bandName,
  required int playCount,
  required DateTime lastPlayed,
  Value<String?> playedKey,
  Value<List<DateTime>?> playDates,
  Value<int> rowid,
});
typedef $$OrgPlaysTableUpdateCompanionBuilder = OrgPlaysCompanion Function({
  Value<String> organizationId,
  Value<String> songId,
  Value<String> bandId,
  Value<String> bandName,
  Value<int> playCount,
  Value<DateTime> lastPlayed,
  Value<String?> playedKey,
  Value<List<DateTime>?> playDates,
  Value<int> rowid,
});

class $$OrgPlaysTableFilterComposer
    extends Composer<_$AppDatabase, $OrgPlaysTable> {
  $$OrgPlaysTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get organizationId => $composableBuilder(
    column: $table.organizationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get songId => $composableBuilder(
    column: $table.songId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bandId => $composableBuilder(
    column: $table.bandId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bandName => $composableBuilder(
    column: $table.bandName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get playCount => $composableBuilder(
    column: $table.playCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastPlayed => $composableBuilder(
    column: $table.lastPlayed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get playedKey => $composableBuilder(
    column: $table.playedKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<DateTime>?, List<DateTime>, String>
  get playDates => $composableBuilder(
    column: $table.playDates,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$OrgPlaysTableOrderingComposer
    extends Composer<_$AppDatabase, $OrgPlaysTable> {
  $$OrgPlaysTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get organizationId => $composableBuilder(
    column: $table.organizationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get songId => $composableBuilder(
    column: $table.songId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bandId => $composableBuilder(
    column: $table.bandId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bandName => $composableBuilder(
    column: $table.bandName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get playCount => $composableBuilder(
    column: $table.playCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastPlayed => $composableBuilder(
    column: $table.lastPlayed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get playedKey => $composableBuilder(
    column: $table.playedKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get playDates => $composableBuilder(
    column: $table.playDates,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OrgPlaysTableAnnotationComposer
    extends Composer<_$AppDatabase, $OrgPlaysTable> {
  $$OrgPlaysTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get organizationId => $composableBuilder(
    column: $table.organizationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get songId =>
      $composableBuilder(column: $table.songId, builder: (column) => column);

  GeneratedColumn<String> get bandId =>
      $composableBuilder(column: $table.bandId, builder: (column) => column);

  GeneratedColumn<String> get bandName =>
      $composableBuilder(column: $table.bandName, builder: (column) => column);

  GeneratedColumn<int> get playCount =>
      $composableBuilder(column: $table.playCount, builder: (column) => column);

  GeneratedColumn<DateTime> get lastPlayed => $composableBuilder(
    column: $table.lastPlayed,
    builder: (column) => column,
  );

  GeneratedColumn<String> get playedKey =>
      $composableBuilder(column: $table.playedKey, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<DateTime>?, String> get playDates =>
      $composableBuilder(column: $table.playDates, builder: (column) => column);
}

class $$OrgPlaysTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OrgPlaysTable,
          OrgPlay,
          $$OrgPlaysTableFilterComposer,
          $$OrgPlaysTableOrderingComposer,
          $$OrgPlaysTableAnnotationComposer,
          $$OrgPlaysTableCreateCompanionBuilder,
          $$OrgPlaysTableUpdateCompanionBuilder,
          (OrgPlay, BaseReferences<_$AppDatabase, $OrgPlaysTable, OrgPlay>),
          OrgPlay,
          PrefetchHooks Function()
        > {
  $$OrgPlaysTableTableManager(_$AppDatabase db, $OrgPlaysTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OrgPlaysTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OrgPlaysTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OrgPlaysTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> organizationId = const Value.absent(),
                Value<String> songId = const Value.absent(),
                Value<String> bandId = const Value.absent(),
                Value<String> bandName = const Value.absent(),
                Value<int> playCount = const Value.absent(),
                Value<DateTime> lastPlayed = const Value.absent(),
                Value<String?> playedKey = const Value.absent(),
                Value<List<DateTime>?> playDates = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OrgPlaysCompanion(
                organizationId: organizationId,
                songId: songId,
                bandId: bandId,
                bandName: bandName,
                playCount: playCount,
                lastPlayed: lastPlayed,
                playedKey: playedKey,
                playDates: playDates,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String organizationId,
                required String songId,
                required String bandId,
                required String bandName,
                required int playCount,
                required DateTime lastPlayed,
                Value<String?> playedKey = const Value.absent(),
                Value<List<DateTime>?> playDates = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OrgPlaysCompanion.insert(
                organizationId: organizationId,
                songId: songId,
                bandId: bandId,
                bandName: bandName,
                playCount: playCount,
                lastPlayed: lastPlayed,
                playedKey: playedKey,
                playDates: playDates,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OrgPlaysTable, OrgPlay>(table),
                  BaseReferences<_$AppDatabase, $OrgPlaysTable, OrgPlay>(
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

typedef $$OrgPlaysTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OrgPlaysTable,
      OrgPlay,
      $$OrgPlaysTableFilterComposer,
      $$OrgPlaysTableOrderingComposer,
      $$OrgPlaysTableAnnotationComposer,
      $$OrgPlaysTableCreateCompanionBuilder,
      $$OrgPlaysTableUpdateCompanionBuilder,
      (OrgPlay, BaseReferences<_$AppDatabase, $OrgPlaysTable, OrgPlay>),
      OrgPlay,
      PrefetchHooks Function()
    >;
typedef $$SongReportsTableCreateCompanionBuilder =
    SongReportsCompanion Function({
      required String id,
      required String songId,
      required String libraryId,
      Value<String?> authorId,
      required String category,
      Value<String> comment,
      Value<String?> location,
      Value<String?> screenshotFile,
      Value<String?> remoteScreenshot,
      Value<String> status,
      Value<String?> resolution,
      Value<String?> resolvedBy,
      Value<DateTime?> resolvedAt,
      required DateTime createdAt,
      Value<int> revision,
      Value<bool> deleted,
      Value<bool> purged,
      Value<UploadRefusal?> uploadRefused,
      Value<int> rowid,
    });
typedef $$SongReportsTableUpdateCompanionBuilder =
    SongReportsCompanion Function({
      Value<String> id,
      Value<String> songId,
      Value<String> libraryId,
      Value<String?> authorId,
      Value<String> category,
      Value<String> comment,
      Value<String?> location,
      Value<String?> screenshotFile,
      Value<String?> remoteScreenshot,
      Value<String> status,
      Value<String?> resolution,
      Value<String?> resolvedBy,
      Value<DateTime?> resolvedAt,
      Value<DateTime> createdAt,
      Value<int> revision,
      Value<bool> deleted,
      Value<bool> purged,
      Value<UploadRefusal?> uploadRefused,
      Value<int> rowid,
    });

class $$SongReportsTableFilterComposer
    extends Composer<_$AppDatabase, $SongReportsTable> {
  $$SongReportsTableFilterComposer({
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

  ColumnFilters<String> get songId => $composableBuilder(
    column: $table.songId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get libraryId => $composableBuilder(
    column: $table.libraryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorId => $composableBuilder(
    column: $table.authorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get location => $composableBuilder(
    column: $table.location,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get screenshotFile => $composableBuilder(
    column: $table.screenshotFile,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteScreenshot => $composableBuilder(
    column: $table.remoteScreenshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resolution => $composableBuilder(
    column: $table.resolution,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resolvedBy => $composableBuilder(
    column: $table.resolvedBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get purged => $composableBuilder(
    column: $table.purged,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<UploadRefusal?, UploadRefusal, String>
  get uploadRefused => $composableBuilder(
    column: $table.uploadRefused,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$SongReportsTableOrderingComposer
    extends Composer<_$AppDatabase, $SongReportsTable> {
  $$SongReportsTableOrderingComposer({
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

  ColumnOrderings<String> get songId => $composableBuilder(
    column: $table.songId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get libraryId => $composableBuilder(
    column: $table.libraryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorId => $composableBuilder(
    column: $table.authorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get location => $composableBuilder(
    column: $table.location,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get screenshotFile => $composableBuilder(
    column: $table.screenshotFile,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteScreenshot => $composableBuilder(
    column: $table.remoteScreenshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resolution => $composableBuilder(
    column: $table.resolution,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resolvedBy => $composableBuilder(
    column: $table.resolvedBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get purged => $composableBuilder(
    column: $table.purged,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uploadRefused => $composableBuilder(
    column: $table.uploadRefused,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SongReportsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SongReportsTable> {
  $$SongReportsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get songId =>
      $composableBuilder(column: $table.songId, builder: (column) => column);

  GeneratedColumn<String> get libraryId =>
      $composableBuilder(column: $table.libraryId, builder: (column) => column);

  GeneratedColumn<String> get authorId =>
      $composableBuilder(column: $table.authorId, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get comment =>
      $composableBuilder(column: $table.comment, builder: (column) => column);

  GeneratedColumn<String> get location =>
      $composableBuilder(column: $table.location, builder: (column) => column);

  GeneratedColumn<String> get screenshotFile => $composableBuilder(
    column: $table.screenshotFile,
    builder: (column) => column,
  );

  GeneratedColumn<String> get remoteScreenshot => $composableBuilder(
    column: $table.remoteScreenshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get resolution => $composableBuilder(
    column: $table.resolution,
    builder: (column) => column,
  );

  GeneratedColumn<String> get resolvedBy => $composableBuilder(
    column: $table.resolvedBy,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<bool> get purged =>
      $composableBuilder(column: $table.purged, builder: (column) => column);

  GeneratedColumnWithTypeConverter<UploadRefusal?, String> get uploadRefused =>
      $composableBuilder(
        column: $table.uploadRefused,
        builder: (column) => column,
      );
}

class $$SongReportsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SongReportsTable,
          SongReportRow,
          $$SongReportsTableFilterComposer,
          $$SongReportsTableOrderingComposer,
          $$SongReportsTableAnnotationComposer,
          $$SongReportsTableCreateCompanionBuilder,
          $$SongReportsTableUpdateCompanionBuilder,
          (
            SongReportRow,
            BaseReferences<_$AppDatabase, $SongReportsTable, SongReportRow>,
          ),
          SongReportRow,
          PrefetchHooks Function()
        > {
  $$SongReportsTableTableManager(_$AppDatabase db, $SongReportsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SongReportsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SongReportsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SongReportsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> songId = const Value.absent(),
                Value<String> libraryId = const Value.absent(),
                Value<String?> authorId = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> comment = const Value.absent(),
                Value<String?> location = const Value.absent(),
                Value<String?> screenshotFile = const Value.absent(),
                Value<String?> remoteScreenshot = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> resolution = const Value.absent(),
                Value<String?> resolvedBy = const Value.absent(),
                Value<DateTime?> resolvedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<bool> purged = const Value.absent(),
                Value<UploadRefusal?> uploadRefused = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SongReportsCompanion(
                id: id,
                songId: songId,
                libraryId: libraryId,
                authorId: authorId,
                category: category,
                comment: comment,
                location: location,
                screenshotFile: screenshotFile,
                remoteScreenshot: remoteScreenshot,
                status: status,
                resolution: resolution,
                resolvedBy: resolvedBy,
                resolvedAt: resolvedAt,
                createdAt: createdAt,
                revision: revision,
                deleted: deleted,
                purged: purged,
                uploadRefused: uploadRefused,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String songId,
                required String libraryId,
                Value<String?> authorId = const Value.absent(),
                required String category,
                Value<String> comment = const Value.absent(),
                Value<String?> location = const Value.absent(),
                Value<String?> screenshotFile = const Value.absent(),
                Value<String?> remoteScreenshot = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> resolution = const Value.absent(),
                Value<String?> resolvedBy = const Value.absent(),
                Value<DateTime?> resolvedAt = const Value.absent(),
                required DateTime createdAt,
                Value<int> revision = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<bool> purged = const Value.absent(),
                Value<UploadRefusal?> uploadRefused = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SongReportsCompanion.insert(
                id: id,
                songId: songId,
                libraryId: libraryId,
                authorId: authorId,
                category: category,
                comment: comment,
                location: location,
                screenshotFile: screenshotFile,
                remoteScreenshot: remoteScreenshot,
                status: status,
                resolution: resolution,
                resolvedBy: resolvedBy,
                resolvedAt: resolvedAt,
                createdAt: createdAt,
                revision: revision,
                deleted: deleted,
                purged: purged,
                uploadRefused: uploadRefused,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SongReportsTable, SongReportRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SongReportsTable,
                    SongReportRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SongReportsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SongReportsTable,
      SongReportRow,
      $$SongReportsTableFilterComposer,
      $$SongReportsTableOrderingComposer,
      $$SongReportsTableAnnotationComposer,
      $$SongReportsTableCreateCompanionBuilder,
      $$SongReportsTableUpdateCompanionBuilder,
      (
        SongReportRow,
        BaseReferences<_$AppDatabase, $SongReportsTable, SongReportRow>,
      ),
      SongReportRow,
      PrefetchHooks Function()
    >;
typedef $$ContactsTableCreateCompanionBuilder = ContactsCompanion Function({
  required String id,
  required String organizationId,
  required String firstName,
  Value<String> lastName,
  Value<String> nickname,
  Value<String?> email,
  Value<String?> linkedUserId,
  Value<String?> createdBy,
  Value<int> revision,
  required DateTime updatedAt,
  Value<bool> deleted,
  Value<int> rowid,
});
typedef $$ContactsTableUpdateCompanionBuilder = ContactsCompanion Function({
  Value<String> id,
  Value<String> organizationId,
  Value<String> firstName,
  Value<String> lastName,
  Value<String> nickname,
  Value<String?> email,
  Value<String?> linkedUserId,
  Value<String?> createdBy,
  Value<int> revision,
  Value<DateTime> updatedAt,
  Value<bool> deleted,
  Value<int> rowid,
});

class $$ContactsTableFilterComposer
    extends Composer<_$AppDatabase, $ContactsTable> {
  $$ContactsTableFilterComposer({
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

  ColumnFilters<String> get organizationId => $composableBuilder(
    column: $table.organizationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get firstName => $composableBuilder(
    column: $table.firstName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastName => $composableBuilder(
    column: $table.lastName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nickname => $composableBuilder(
    column: $table.nickname,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get linkedUserId => $composableBuilder(
    column: $table.linkedUserId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ContactsTableOrderingComposer
    extends Composer<_$AppDatabase, $ContactsTable> {
  $$ContactsTableOrderingComposer({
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

  ColumnOrderings<String> get organizationId => $composableBuilder(
    column: $table.organizationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get firstName => $composableBuilder(
    column: $table.firstName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastName => $composableBuilder(
    column: $table.lastName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nickname => $composableBuilder(
    column: $table.nickname,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get linkedUserId => $composableBuilder(
    column: $table.linkedUserId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ContactsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ContactsTable> {
  $$ContactsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get organizationId => $composableBuilder(
    column: $table.organizationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get firstName =>
      $composableBuilder(column: $table.firstName, builder: (column) => column);

  GeneratedColumn<String> get lastName =>
      $composableBuilder(column: $table.lastName, builder: (column) => column);

  GeneratedColumn<String> get nickname =>
      $composableBuilder(column: $table.nickname, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get linkedUserId => $composableBuilder(
    column: $table.linkedUserId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);
}

class $$ContactsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ContactsTable,
          ContactEntry,
          $$ContactsTableFilterComposer,
          $$ContactsTableOrderingComposer,
          $$ContactsTableAnnotationComposer,
          $$ContactsTableCreateCompanionBuilder,
          $$ContactsTableUpdateCompanionBuilder,
          (
            ContactEntry,
            BaseReferences<_$AppDatabase, $ContactsTable, ContactEntry>,
          ),
          ContactEntry,
          PrefetchHooks Function()
        > {
  $$ContactsTableTableManager(_$AppDatabase db, $ContactsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ContactsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ContactsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ContactsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> organizationId = const Value.absent(),
                Value<String> firstName = const Value.absent(),
                Value<String> lastName = const Value.absent(),
                Value<String> nickname = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String?> linkedUserId = const Value.absent(),
                Value<String?> createdBy = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ContactsCompanion(
                id: id,
                organizationId: organizationId,
                firstName: firstName,
                lastName: lastName,
                nickname: nickname,
                email: email,
                linkedUserId: linkedUserId,
                createdBy: createdBy,
                revision: revision,
                updatedAt: updatedAt,
                deleted: deleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String organizationId,
                required String firstName,
                Value<String> lastName = const Value.absent(),
                Value<String> nickname = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String?> linkedUserId = const Value.absent(),
                Value<String?> createdBy = const Value.absent(),
                Value<int> revision = const Value.absent(),
                required DateTime updatedAt,
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ContactsCompanion.insert(
                id: id,
                organizationId: organizationId,
                firstName: firstName,
                lastName: lastName,
                nickname: nickname,
                email: email,
                linkedUserId: linkedUserId,
                createdBy: createdBy,
                revision: revision,
                updatedAt: updatedAt,
                deleted: deleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ContactsTable, ContactEntry>(table),
                  BaseReferences<_$AppDatabase, $ContactsTable, ContactEntry>(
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

typedef $$ContactsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ContactsTable,
      ContactEntry,
      $$ContactsTableFilterComposer,
      $$ContactsTableOrderingComposer,
      $$ContactsTableAnnotationComposer,
      $$ContactsTableCreateCompanionBuilder,
      $$ContactsTableUpdateCompanionBuilder,
      (
        ContactEntry,
        BaseReferences<_$AppDatabase, $ContactsTable, ContactEntry>,
      ),
      ContactEntry,
      PrefetchHooks Function()
    >;
typedef $$SubstituteBandsTableCreateCompanionBuilder =
    SubstituteBandsCompanion Function({
      required String userId,
      required String bandId,
      Value<int> rowid,
    });
typedef $$SubstituteBandsTableUpdateCompanionBuilder =
    SubstituteBandsCompanion Function({
      Value<String> userId,
      Value<String> bandId,
      Value<int> rowid,
    });

class $$SubstituteBandsTableFilterComposer
    extends Composer<_$AppDatabase, $SubstituteBandsTable> {
  $$SubstituteBandsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bandId => $composableBuilder(
    column: $table.bandId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SubstituteBandsTableOrderingComposer
    extends Composer<_$AppDatabase, $SubstituteBandsTable> {
  $$SubstituteBandsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bandId => $composableBuilder(
    column: $table.bandId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SubstituteBandsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SubstituteBandsTable> {
  $$SubstituteBandsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get bandId =>
      $composableBuilder(column: $table.bandId, builder: (column) => column);
}

class $$SubstituteBandsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SubstituteBandsTable,
          SubstituteBand,
          $$SubstituteBandsTableFilterComposer,
          $$SubstituteBandsTableOrderingComposer,
          $$SubstituteBandsTableAnnotationComposer,
          $$SubstituteBandsTableCreateCompanionBuilder,
          $$SubstituteBandsTableUpdateCompanionBuilder,
          (
            SubstituteBand,
            BaseReferences<
              _$AppDatabase,
              $SubstituteBandsTable,
              SubstituteBand
            >,
          ),
          SubstituteBand,
          PrefetchHooks Function()
        > {
  $$SubstituteBandsTableTableManager(
    _$AppDatabase db,
    $SubstituteBandsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SubstituteBandsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SubstituteBandsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SubstituteBandsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> userId = const Value.absent(),
                Value<String> bandId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SubstituteBandsCompanion(
                userId: userId,
                bandId: bandId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String userId,
                required String bandId,
                Value<int> rowid = const Value.absent(),
              }) => SubstituteBandsCompanion.insert(
                userId: userId,
                bandId: bandId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SubstituteBandsTable, SubstituteBand>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SubstituteBandsTable,
                    SubstituteBand
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SubstituteBandsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SubstituteBandsTable,
      SubstituteBand,
      $$SubstituteBandsTableFilterComposer,
      $$SubstituteBandsTableOrderingComposer,
      $$SubstituteBandsTableAnnotationComposer,
      $$SubstituteBandsTableCreateCompanionBuilder,
      $$SubstituteBandsTableUpdateCompanionBuilder,
      (
        SubstituteBand,
        BaseReferences<_$AppDatabase, $SubstituteBandsTable, SubstituteBand>,
      ),
      SubstituteBand,
      PrefetchHooks Function()
    >;
typedef $$OtherBandSetsCacheTableCreateCompanionBuilder =
    OtherBandSetsCacheCompanion Function({
      required String userId,
      required String data,
      required DateTime fetchedAt,
      Value<int> rowid,
    });
typedef $$OtherBandSetsCacheTableUpdateCompanionBuilder =
    OtherBandSetsCacheCompanion Function({
      Value<String> userId,
      Value<String> data,
      Value<DateTime> fetchedAt,
      Value<int> rowid,
    });

class $$OtherBandSetsCacheTableFilterComposer
    extends Composer<_$AppDatabase, $OtherBandSetsCacheTable> {
  $$OtherBandSetsCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OtherBandSetsCacheTableOrderingComposer
    extends Composer<_$AppDatabase, $OtherBandSetsCacheTable> {
  $$OtherBandSetsCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OtherBandSetsCacheTableAnnotationComposer
    extends Composer<_$AppDatabase, $OtherBandSetsCacheTable> {
  $$OtherBandSetsCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);
}

class $$OtherBandSetsCacheTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OtherBandSetsCacheTable,
          OtherBandSetsEntry,
          $$OtherBandSetsCacheTableFilterComposer,
          $$OtherBandSetsCacheTableOrderingComposer,
          $$OtherBandSetsCacheTableAnnotationComposer,
          $$OtherBandSetsCacheTableCreateCompanionBuilder,
          $$OtherBandSetsCacheTableUpdateCompanionBuilder,
          (
            OtherBandSetsEntry,
            BaseReferences<
              _$AppDatabase,
              $OtherBandSetsCacheTable,
              OtherBandSetsEntry
            >,
          ),
          OtherBandSetsEntry,
          PrefetchHooks Function()
        > {
  $$OtherBandSetsCacheTableTableManager(
    _$AppDatabase db,
    $OtherBandSetsCacheTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OtherBandSetsCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OtherBandSetsCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OtherBandSetsCacheTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> userId = const Value.absent(),
                Value<String> data = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OtherBandSetsCacheCompanion(
                userId: userId,
                data: data,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String userId,
                required String data,
                required DateTime fetchedAt,
                Value<int> rowid = const Value.absent(),
              }) => OtherBandSetsCacheCompanion.insert(
                userId: userId,
                data: data,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OtherBandSetsCacheTable, OtherBandSetsEntry>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $OtherBandSetsCacheTable,
                    OtherBandSetsEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OtherBandSetsCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OtherBandSetsCacheTable,
      OtherBandSetsEntry,
      $$OtherBandSetsCacheTableFilterComposer,
      $$OtherBandSetsCacheTableOrderingComposer,
      $$OtherBandSetsCacheTableAnnotationComposer,
      $$OtherBandSetsCacheTableCreateCompanionBuilder,
      $$OtherBandSetsCacheTableUpdateCompanionBuilder,
      (
        OtherBandSetsEntry,
        BaseReferences<
          _$AppDatabase,
          $OtherBandSetsCacheTable,
          OtherBandSetsEntry
        >,
      ),
      OtherBandSetsEntry,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $SongsFtsTableManager get songsFts =>
      $SongsFtsTableManager(_db, _db.songsFts);
  $$SongsTableTableManager get songs =>
      $$SongsTableTableManager(_db, _db.songs);
  $$OrganizationsTableTableManager get organizations =>
      $$OrganizationsTableTableManager(_db, _db.organizations);
  $$OrgMembershipsTableTableManager get orgMemberships =>
      $$OrgMembershipsTableTableManager(_db, _db.orgMemberships);
  $$BandsTableTableManager get bands =>
      $$BandsTableTableManager(_db, _db.bands);
  $$MembershipsTableTableManager get memberships =>
      $$MembershipsTableTableManager(_db, _db.memberships);
  $$AttachmentsTableTableManager get attachments =>
      $$AttachmentsTableTableManager(_db, _db.attachments);
  $$SetlistsTableTableManager get setlists =>
      $$SetlistsTableTableManager(_db, _db.setlists);
  $$SetItemsTableTableManager get setItems =>
      $$SetItemsTableTableManager(_db, _db.setItems);
  $$PersonalOverlaysTableTableManager get personalOverlays =>
      $$PersonalOverlaysTableTableManager(_db, _db.personalOverlays);
  $$BandArrangementsTableTableManager get bandArrangements =>
      $$BandArrangementsTableTableManager(_db, _db.bandArrangements);
  $$UserSettingsTableTableManager get userSettings =>
      $$UserSettingsTableTableManager(_db, _db.userSettings);
  $$AnnotationsTableTableManager get annotations =>
      $$AnnotationsTableTableManager(_db, _db.annotations);
  $$SyncOutboxTableTableManager get syncOutbox =>
      $$SyncOutboxTableTableManager(_db, _db.syncOutbox);
  $$SyncCursorsTableTableManager get syncCursors =>
      $$SyncCursorsTableTableManager(_db, _db.syncCursors);
  $$SongConflictsTableTableManager get songConflicts =>
      $$SongConflictsTableTableManager(_db, _db.songConflicts);
  $$ChangeLogTableTableManager get changeLog =>
      $$ChangeLogTableTableManager(_db, _db.changeLog);
  $$SongDraftsTableTableManager get songDrafts =>
      $$SongDraftsTableTableManager(_db, _db.songDrafts);
  $$OrgPlaysTableTableManager get orgPlays =>
      $$OrgPlaysTableTableManager(_db, _db.orgPlays);
  $$SongReportsTableTableManager get songReports =>
      $$SongReportsTableTableManager(_db, _db.songReports);
  $$ContactsTableTableManager get contacts =>
      $$ContactsTableTableManager(_db, _db.contacts);
  $$SubstituteBandsTableTableManager get substituteBands =>
      $$SubstituteBandsTableTableManager(_db, _db.substituteBands);
  $$OtherBandSetsCacheTableTableManager get otherBandSetsCache =>
      $$OtherBandSetsCacheTableTableManager(_db, _db.otherBandSetsCache);
}
