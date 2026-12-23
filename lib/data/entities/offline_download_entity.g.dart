// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'offline_download_entity.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetOfflineDownloadEntityCollection on Isar {
  IsarCollection<OfflineDownloadEntity> get offlineDownloadEntitys =>
      this.collection();
}

const OfflineDownloadEntitySchema = CollectionSchema(
  name: r'OfflineDownloadEntity',
  id: -173643841191181325,
  properties: {
    r'available': PropertySchema(
      id: 0,
      name: r'available',
      type: IsarType.bool,
    ),
    r'contentRevision': PropertySchema(
      id: 1,
      name: r'contentRevision',
      type: IsarType.string,
    ),
    r'downloadedRemoteSize': PropertySchema(
      id: 2,
      name: r'downloadedRemoteSize',
      type: IsarType.long,
    ),
    r'downloadedRevision': PropertySchema(
      id: 3,
      name: r'downloadedRevision',
      type: IsarType.string,
    ),
    r'extension': PropertySchema(
      id: 4,
      name: r'extension',
      type: IsarType.string,
    ),
    r'fileType': PropertySchema(
      id: 5,
      name: r'fileType',
      type: IsarType.string,
    ),
    r'identityKey': PropertySchema(
      id: 6,
      name: r'identityKey',
      type: IsarType.string,
    ),
    r'localPath': PropertySchema(
      id: 7,
      name: r'localPath',
      type: IsarType.string,
    ),
    r'metadataJson': PropertySchema(
      id: 8,
      name: r'metadataJson',
      type: IsarType.string,
    ),
    r'pendingDeletion': PropertySchema(
      id: 9,
      name: r'pendingDeletion',
      type: IsarType.bool,
    ),
    r'protocol': PropertySchema(
      id: 10,
      name: r'protocol',
      type: IsarType.string,
    ),
    r'relativePath': PropertySchema(
      id: 11,
      name: r'relativePath',
      type: IsarType.string,
    ),
    r'remoteId': PropertySchema(
      id: 12,
      name: r'remoteId',
      type: IsarType.string,
    ),
    r'remoteRevision': PropertySchema(
      id: 13,
      name: r'remoteRevision',
      type: IsarType.string,
    ),
    r'remoteSize': PropertySchema(
      id: 14,
      name: r'remoteSize',
      type: IsarType.long,
    ),
    r'savedAt': PropertySchema(
      id: 15,
      name: r'savedAt',
      type: IsarType.dateTime,
    ),
    r'serverId': PropertySchema(id: 16, name: r'serverId', type: IsarType.long),
    r'sizeBytes': PropertySchema(
      id: 17,
      name: r'sizeBytes',
      type: IsarType.long,
    ),
    r'songId': PropertySchema(id: 18, name: r'songId', type: IsarType.string),
    r'sourceMissing': PropertySchema(
      id: 19,
      name: r'sourceMissing',
      type: IsarType.bool,
    ),
    r'updateAvailable': PropertySchema(
      id: 20,
      name: r'updateAvailable',
      type: IsarType.bool,
    ),
    r'verifiedAt': PropertySchema(
      id: 21,
      name: r'verifiedAt',
      type: IsarType.dateTime,
    ),
    r'volumeId': PropertySchema(
      id: 22,
      name: r'volumeId',
      type: IsarType.string,
    ),
  },

  estimateSize: _offlineDownloadEntityEstimateSize,
  serialize: _offlineDownloadEntitySerialize,
  deserialize: _offlineDownloadEntityDeserialize,
  deserializeProp: _offlineDownloadEntityDeserializeProp,
  idName: r'id',
  indexes: {
    r'identityKey': IndexSchema(
      id: -8766698333387136649,
      name: r'identityKey',
      unique: true,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'identityKey',
          type: IndexType.hash,
          caseSensitive: true,
        ),
      ],
    ),
    r'serverId': IndexSchema(
      id: -7950187970872907662,
      name: r'serverId',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'serverId',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
  },
  links: {},
  embeddedSchemas: {},

  getId: _offlineDownloadEntityGetId,
  getLinks: _offlineDownloadEntityGetLinks,
  attach: _offlineDownloadEntityAttach,
  version: '3.3.2',
);

int _offlineDownloadEntityEstimateSize(
  OfflineDownloadEntity object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  {
    final value = object.contentRevision;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.downloadedRevision;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.extension.length * 3;
  bytesCount += 3 + object.fileType.length * 3;
  bytesCount += 3 + object.identityKey.length * 3;
  bytesCount += 3 + object.localPath.length * 3;
  bytesCount += 3 + object.metadataJson.length * 3;
  bytesCount += 3 + object.protocol.length * 3;
  bytesCount += 3 + object.relativePath.length * 3;
  bytesCount += 3 + object.remoteId.length * 3;
  {
    final value = object.remoteRevision;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.songId.length * 3;
  bytesCount += 3 + object.volumeId.length * 3;
  return bytesCount;
}

void _offlineDownloadEntitySerialize(
  OfflineDownloadEntity object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeBool(offsets[0], object.available);
  writer.writeString(offsets[1], object.contentRevision);
  writer.writeLong(offsets[2], object.downloadedRemoteSize);
  writer.writeString(offsets[3], object.downloadedRevision);
  writer.writeString(offsets[4], object.extension);
  writer.writeString(offsets[5], object.fileType);
  writer.writeString(offsets[6], object.identityKey);
  writer.writeString(offsets[7], object.localPath);
  writer.writeString(offsets[8], object.metadataJson);
  writer.writeBool(offsets[9], object.pendingDeletion);
  writer.writeString(offsets[10], object.protocol);
  writer.writeString(offsets[11], object.relativePath);
  writer.writeString(offsets[12], object.remoteId);
  writer.writeString(offsets[13], object.remoteRevision);
  writer.writeLong(offsets[14], object.remoteSize);
  writer.writeDateTime(offsets[15], object.savedAt);
  writer.writeLong(offsets[16], object.serverId);
  writer.writeLong(offsets[17], object.sizeBytes);
  writer.writeString(offsets[18], object.songId);
  writer.writeBool(offsets[19], object.sourceMissing);
  writer.writeBool(offsets[20], object.updateAvailable);
  writer.writeDateTime(offsets[21], object.verifiedAt);
  writer.writeString(offsets[22], object.volumeId);
}

OfflineDownloadEntity _offlineDownloadEntityDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = OfflineDownloadEntity();
  object.available = reader.readBool(offsets[0]);
  object.contentRevision = reader.readStringOrNull(offsets[1]);
  object.downloadedRemoteSize = reader.readLongOrNull(offsets[2]);
  object.downloadedRevision = reader.readStringOrNull(offsets[3]);
  object.extension = reader.readString(offsets[4]);
  object.fileType = reader.readString(offsets[5]);
  object.id = id;
  object.identityKey = reader.readString(offsets[6]);
  object.localPath = reader.readString(offsets[7]);
  object.metadataJson = reader.readString(offsets[8]);
  object.pendingDeletion = reader.readBool(offsets[9]);
  object.protocol = reader.readString(offsets[10]);
  object.relativePath = reader.readString(offsets[11]);
  object.remoteId = reader.readString(offsets[12]);
  object.remoteRevision = reader.readStringOrNull(offsets[13]);
  object.remoteSize = reader.readLongOrNull(offsets[14]);
  object.savedAt = reader.readDateTime(offsets[15]);
  object.serverId = reader.readLong(offsets[16]);
  object.sizeBytes = reader.readLong(offsets[17]);
  object.songId = reader.readString(offsets[18]);
  object.sourceMissing = reader.readBool(offsets[19]);
  object.updateAvailable = reader.readBool(offsets[20]);
  object.verifiedAt = reader.readDateTimeOrNull(offsets[21]);
  object.volumeId = reader.readString(offsets[22]);
  return object;
}

P _offlineDownloadEntityDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readBool(offset)) as P;
    case 1:
      return (reader.readStringOrNull(offset)) as P;
    case 2:
      return (reader.readLongOrNull(offset)) as P;
    case 3:
      return (reader.readStringOrNull(offset)) as P;
    case 4:
      return (reader.readString(offset)) as P;
    case 5:
      return (reader.readString(offset)) as P;
    case 6:
      return (reader.readString(offset)) as P;
    case 7:
      return (reader.readString(offset)) as P;
    case 8:
      return (reader.readString(offset)) as P;
    case 9:
      return (reader.readBool(offset)) as P;
    case 10:
      return (reader.readString(offset)) as P;
    case 11:
      return (reader.readString(offset)) as P;
    case 12:
      return (reader.readString(offset)) as P;
    case 13:
      return (reader.readStringOrNull(offset)) as P;
    case 14:
      return (reader.readLongOrNull(offset)) as P;
    case 15:
      return (reader.readDateTime(offset)) as P;
    case 16:
      return (reader.readLong(offset)) as P;
    case 17:
      return (reader.readLong(offset)) as P;
    case 18:
      return (reader.readString(offset)) as P;
    case 19:
      return (reader.readBool(offset)) as P;
    case 20:
      return (reader.readBool(offset)) as P;
    case 21:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 22:
      return (reader.readString(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _offlineDownloadEntityGetId(OfflineDownloadEntity object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _offlineDownloadEntityGetLinks(
  OfflineDownloadEntity object,
) {
  return [];
}

void _offlineDownloadEntityAttach(
  IsarCollection<dynamic> col,
  Id id,
  OfflineDownloadEntity object,
) {
  object.id = id;
}

extension OfflineDownloadEntityByIndex
    on IsarCollection<OfflineDownloadEntity> {
  Future<OfflineDownloadEntity?> getByIdentityKey(String identityKey) {
    return getByIndex(r'identityKey', [identityKey]);
  }

  OfflineDownloadEntity? getByIdentityKeySync(String identityKey) {
    return getByIndexSync(r'identityKey', [identityKey]);
  }

  Future<bool> deleteByIdentityKey(String identityKey) {
    return deleteByIndex(r'identityKey', [identityKey]);
  }

  bool deleteByIdentityKeySync(String identityKey) {
    return deleteByIndexSync(r'identityKey', [identityKey]);
  }

  Future<List<OfflineDownloadEntity?>> getAllByIdentityKey(
    List<String> identityKeyValues,
  ) {
    final values = identityKeyValues.map((e) => [e]).toList();
    return getAllByIndex(r'identityKey', values);
  }

  List<OfflineDownloadEntity?> getAllByIdentityKeySync(
    List<String> identityKeyValues,
  ) {
    final values = identityKeyValues.map((e) => [e]).toList();
    return getAllByIndexSync(r'identityKey', values);
  }

  Future<int> deleteAllByIdentityKey(List<String> identityKeyValues) {
    final values = identityKeyValues.map((e) => [e]).toList();
    return deleteAllByIndex(r'identityKey', values);
  }

  int deleteAllByIdentityKeySync(List<String> identityKeyValues) {
    final values = identityKeyValues.map((e) => [e]).toList();
    return deleteAllByIndexSync(r'identityKey', values);
  }

  Future<Id> putByIdentityKey(OfflineDownloadEntity object) {
    return putByIndex(r'identityKey', object);
  }

  Id putByIdentityKeySync(
    OfflineDownloadEntity object, {
    bool saveLinks = true,
  }) {
    return putByIndexSync(r'identityKey', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByIdentityKey(List<OfflineDownloadEntity> objects) {
    return putAllByIndex(r'identityKey', objects);
  }

  List<Id> putAllByIdentityKeySync(
    List<OfflineDownloadEntity> objects, {
    bool saveLinks = true,
  }) {
    return putAllByIndexSync(r'identityKey', objects, saveLinks: saveLinks);
  }
}

extension OfflineDownloadEntityQueryWhereSort
    on QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QWhere> {
  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterWhere>
  anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterWhere>
  anyServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'serverId'),
      );
    });
  }
}

extension OfflineDownloadEntityQueryWhere
    on
        QueryBuilder<
          OfflineDownloadEntity,
          OfflineDownloadEntity,
          QWhereClause
        > {
  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterWhereClause>
  idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterWhereClause>
  idNotEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            )
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            );
      } else {
        return query
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            )
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            );
      }
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterWhereClause>
  idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterWhereClause>
  idLessThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterWhereClause>
  idBetween(
    Id lowerId,
    Id upperId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.between(
          lower: lowerId,
          includeLower: includeLower,
          upper: upperId,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterWhereClause>
  identityKeyEqualTo(String identityKey) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(
          indexName: r'identityKey',
          value: [identityKey],
        ),
      );
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterWhereClause>
  identityKeyNotEqualTo(String identityKey) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'identityKey',
                lower: [],
                upper: [identityKey],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'identityKey',
                lower: [identityKey],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'identityKey',
                lower: [identityKey],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'identityKey',
                lower: [],
                upper: [identityKey],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterWhereClause>
  serverIdEqualTo(int serverId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'serverId', value: [serverId]),
      );
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterWhereClause>
  serverIdNotEqualTo(int serverId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId',
                lower: [],
                upper: [serverId],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId',
                lower: [serverId],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId',
                lower: [serverId],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId',
                lower: [],
                upper: [serverId],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterWhereClause>
  serverIdGreaterThan(int serverId, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'serverId',
          lower: [serverId],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterWhereClause>
  serverIdLessThan(int serverId, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'serverId',
          lower: [],
          upper: [serverId],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterWhereClause>
  serverIdBetween(
    int lowerServerId,
    int upperServerId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'serverId',
          lower: [lowerServerId],
          includeLower: includeLower,
          upper: [upperServerId],
          includeUpper: includeUpper,
        ),
      );
    });
  }
}

extension OfflineDownloadEntityQueryFilter
    on
        QueryBuilder<
          OfflineDownloadEntity,
          OfflineDownloadEntity,
          QFilterCondition
        > {
  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  availableEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'available', value: value),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  contentRevisionIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'contentRevision'),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  contentRevisionIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'contentRevision'),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  contentRevisionEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'contentRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  contentRevisionGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'contentRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  contentRevisionLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'contentRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  contentRevisionBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'contentRevision',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  contentRevisionStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'contentRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  contentRevisionEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'contentRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  contentRevisionContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'contentRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  contentRevisionMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'contentRevision',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  contentRevisionIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'contentRevision', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  contentRevisionIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'contentRevision', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRemoteSizeIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'downloadedRemoteSize'),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRemoteSizeIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'downloadedRemoteSize'),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRemoteSizeEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'downloadedRemoteSize',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRemoteSizeGreaterThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'downloadedRemoteSize',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRemoteSizeLessThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'downloadedRemoteSize',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRemoteSizeBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'downloadedRemoteSize',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRevisionIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'downloadedRevision'),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRevisionIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'downloadedRevision'),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRevisionEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'downloadedRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRevisionGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'downloadedRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRevisionLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'downloadedRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRevisionBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'downloadedRevision',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRevisionStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'downloadedRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRevisionEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'downloadedRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRevisionContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'downloadedRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRevisionMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'downloadedRevision',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRevisionIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'downloadedRevision', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  downloadedRevisionIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'downloadedRevision', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  extensionEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'extension',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  extensionGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'extension',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  extensionLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'extension',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  extensionBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'extension',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  extensionStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'extension',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  extensionEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'extension',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  extensionContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'extension',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  extensionMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'extension',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  extensionIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'extension', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  extensionIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'extension', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  fileTypeEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'fileType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  fileTypeGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'fileType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  fileTypeLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'fileType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  fileTypeBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'fileType',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  fileTypeStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'fileType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  fileTypeEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'fileType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  fileTypeContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'fileType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  fileTypeMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'fileType',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  fileTypeIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'fileType', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  fileTypeIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'fileType', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'id', value: value),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  idGreaterThan(Id value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'id',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  idLessThan(Id value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'id',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  idBetween(
    Id lower,
    Id upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'id',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  identityKeyEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'identityKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  identityKeyGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'identityKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  identityKeyLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'identityKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  identityKeyBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'identityKey',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  identityKeyStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'identityKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  identityKeyEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'identityKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  identityKeyContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'identityKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  identityKeyMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'identityKey',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  identityKeyIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'identityKey', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  identityKeyIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'identityKey', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  localPathEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'localPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  localPathGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'localPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  localPathLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'localPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  localPathBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'localPath',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  localPathStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'localPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  localPathEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'localPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  localPathContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'localPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  localPathMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'localPath',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  localPathIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'localPath', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  localPathIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'localPath', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  metadataJsonEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'metadataJson',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  metadataJsonGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'metadataJson',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  metadataJsonLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'metadataJson',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  metadataJsonBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'metadataJson',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  metadataJsonStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'metadataJson',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  metadataJsonEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'metadataJson',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  metadataJsonContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'metadataJson',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  metadataJsonMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'metadataJson',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  metadataJsonIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'metadataJson', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  metadataJsonIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'metadataJson', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  pendingDeletionEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'pendingDeletion', value: value),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  protocolEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'protocol',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  protocolGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'protocol',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  protocolLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'protocol',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  protocolBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'protocol',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  protocolStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'protocol',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  protocolEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'protocol',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  protocolContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'protocol',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  protocolMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'protocol',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  protocolIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'protocol', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  protocolIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'protocol', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  relativePathEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'relativePath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  relativePathGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'relativePath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  relativePathLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'relativePath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  relativePathBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'relativePath',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  relativePathStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'relativePath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  relativePathEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'relativePath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  relativePathContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'relativePath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  relativePathMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'relativePath',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  relativePathIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'relativePath', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  relativePathIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'relativePath', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteIdEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'remoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteIdGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'remoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteIdLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'remoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteIdBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'remoteId',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteIdStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'remoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteIdEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'remoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'remoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteIdMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'remoteId',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'remoteId', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'remoteId', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteRevisionIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'remoteRevision'),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteRevisionIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'remoteRevision'),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteRevisionEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'remoteRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteRevisionGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'remoteRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteRevisionLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'remoteRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteRevisionBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'remoteRevision',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteRevisionStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'remoteRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteRevisionEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'remoteRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteRevisionContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'remoteRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteRevisionMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'remoteRevision',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteRevisionIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'remoteRevision', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteRevisionIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'remoteRevision', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteSizeIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'remoteSize'),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteSizeIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'remoteSize'),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteSizeEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'remoteSize', value: value),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteSizeGreaterThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'remoteSize',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteSizeLessThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'remoteSize',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  remoteSizeBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'remoteSize',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  savedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'savedAt', value: value),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  savedAtGreaterThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'savedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  savedAtLessThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'savedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  savedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'savedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  serverIdEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'serverId', value: value),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  serverIdGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'serverId',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  serverIdLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'serverId',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  serverIdBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'serverId',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  sizeBytesEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'sizeBytes', value: value),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  sizeBytesGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'sizeBytes',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  sizeBytesLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'sizeBytes',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  sizeBytesBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'sizeBytes',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  songIdEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'songId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  songIdGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'songId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  songIdLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'songId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  songIdBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'songId',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  songIdStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'songId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  songIdEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'songId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  songIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'songId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  songIdMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'songId',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  songIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'songId', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  songIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'songId', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  sourceMissingEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'sourceMissing', value: value),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  updateAvailableEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'updateAvailable', value: value),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  verifiedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'verifiedAt'),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  verifiedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'verifiedAt'),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  verifiedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'verifiedAt', value: value),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  verifiedAtGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'verifiedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  verifiedAtLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'verifiedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  verifiedAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'verifiedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  volumeIdEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'volumeId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  volumeIdGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'volumeId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  volumeIdLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'volumeId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  volumeIdBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'volumeId',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  volumeIdStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'volumeId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  volumeIdEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'volumeId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  volumeIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'volumeId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  volumeIdMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'volumeId',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  volumeIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'volumeId', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadEntity,
    OfflineDownloadEntity,
    QAfterFilterCondition
  >
  volumeIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'volumeId', value: ''),
      );
    });
  }
}

extension OfflineDownloadEntityQueryObject
    on
        QueryBuilder<
          OfflineDownloadEntity,
          OfflineDownloadEntity,
          QFilterCondition
        > {}

extension OfflineDownloadEntityQueryLinks
    on
        QueryBuilder<
          OfflineDownloadEntity,
          OfflineDownloadEntity,
          QFilterCondition
        > {}

extension OfflineDownloadEntityQuerySortBy
    on QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QSortBy> {
  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByAvailable() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'available', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByAvailableDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'available', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByContentRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'contentRevision', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByContentRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'contentRevision', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByDownloadedRemoteSize() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'downloadedRemoteSize', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByDownloadedRemoteSizeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'downloadedRemoteSize', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByDownloadedRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'downloadedRevision', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByDownloadedRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'downloadedRevision', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByExtension() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'extension', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByExtensionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'extension', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByFileType() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'fileType', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByFileTypeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'fileType', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByIdentityKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'identityKey', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByIdentityKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'identityKey', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByLocalPath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'localPath', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByLocalPathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'localPath', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByMetadataJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'metadataJson', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByMetadataJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'metadataJson', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByPendingDeletion() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pendingDeletion', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByPendingDeletionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pendingDeletion', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByProtocol() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByProtocolDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByRelativePath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'relativePath', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByRelativePathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'relativePath', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByRemoteId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByRemoteIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByRemoteRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteRevision', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByRemoteRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteRevision', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByRemoteSize() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteSize', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByRemoteSizeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteSize', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortBySavedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'savedAt', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortBySavedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'savedAt', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortBySizeBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sizeBytes', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortBySizeBytesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sizeBytes', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortBySongId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songId', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortBySongIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songId', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortBySourceMissing() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sourceMissing', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortBySourceMissingDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sourceMissing', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByUpdateAvailable() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updateAvailable', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByUpdateAvailableDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updateAvailable', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByVerifiedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'verifiedAt', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByVerifiedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'verifiedAt', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByVolumeId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'volumeId', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  sortByVolumeIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'volumeId', Sort.desc);
    });
  }
}

extension OfflineDownloadEntityQuerySortThenBy
    on QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QSortThenBy> {
  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByAvailable() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'available', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByAvailableDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'available', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByContentRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'contentRevision', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByContentRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'contentRevision', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByDownloadedRemoteSize() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'downloadedRemoteSize', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByDownloadedRemoteSizeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'downloadedRemoteSize', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByDownloadedRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'downloadedRevision', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByDownloadedRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'downloadedRevision', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByExtension() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'extension', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByExtensionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'extension', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByFileType() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'fileType', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByFileTypeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'fileType', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByIdentityKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'identityKey', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByIdentityKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'identityKey', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByLocalPath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'localPath', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByLocalPathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'localPath', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByMetadataJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'metadataJson', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByMetadataJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'metadataJson', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByPendingDeletion() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pendingDeletion', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByPendingDeletionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pendingDeletion', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByProtocol() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByProtocolDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByRelativePath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'relativePath', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByRelativePathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'relativePath', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByRemoteId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByRemoteIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByRemoteRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteRevision', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByRemoteRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteRevision', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByRemoteSize() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteSize', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByRemoteSizeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteSize', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenBySavedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'savedAt', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenBySavedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'savedAt', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenBySizeBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sizeBytes', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenBySizeBytesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sizeBytes', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenBySongId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songId', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenBySongIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songId', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenBySourceMissing() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sourceMissing', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenBySourceMissingDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sourceMissing', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByUpdateAvailable() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updateAvailable', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByUpdateAvailableDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updateAvailable', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByVerifiedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'verifiedAt', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByVerifiedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'verifiedAt', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByVolumeId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'volumeId', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QAfterSortBy>
  thenByVolumeIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'volumeId', Sort.desc);
    });
  }
}

extension OfflineDownloadEntityQueryWhereDistinct
    on QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct> {
  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByAvailable() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'available');
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByContentRevision({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'contentRevision',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByDownloadedRemoteSize() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'downloadedRemoteSize');
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByDownloadedRevision({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'downloadedRevision',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByExtension({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'extension', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByFileType({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'fileType', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByIdentityKey({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'identityKey', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByLocalPath({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'localPath', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByMetadataJson({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'metadataJson', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByPendingDeletion() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'pendingDeletion');
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByProtocol({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'protocol', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByRelativePath({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'relativePath', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByRemoteId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'remoteId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByRemoteRevision({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'remoteRevision',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByRemoteSize() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'remoteSize');
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctBySavedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'savedAt');
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'serverId');
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctBySizeBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'sizeBytes');
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctBySongId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'songId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctBySourceMissing() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'sourceMissing');
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByUpdateAvailable() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'updateAvailable');
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByVerifiedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'verifiedAt');
    });
  }

  QueryBuilder<OfflineDownloadEntity, OfflineDownloadEntity, QDistinct>
  distinctByVolumeId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'volumeId', caseSensitive: caseSensitive);
    });
  }
}

extension OfflineDownloadEntityQueryProperty
    on
        QueryBuilder<
          OfflineDownloadEntity,
          OfflineDownloadEntity,
          QQueryProperty
        > {
  QueryBuilder<OfflineDownloadEntity, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<OfflineDownloadEntity, bool, QQueryOperations>
  availableProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'available');
    });
  }

  QueryBuilder<OfflineDownloadEntity, String?, QQueryOperations>
  contentRevisionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'contentRevision');
    });
  }

  QueryBuilder<OfflineDownloadEntity, int?, QQueryOperations>
  downloadedRemoteSizeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'downloadedRemoteSize');
    });
  }

  QueryBuilder<OfflineDownloadEntity, String?, QQueryOperations>
  downloadedRevisionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'downloadedRevision');
    });
  }

  QueryBuilder<OfflineDownloadEntity, String, QQueryOperations>
  extensionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'extension');
    });
  }

  QueryBuilder<OfflineDownloadEntity, String, QQueryOperations>
  fileTypeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'fileType');
    });
  }

  QueryBuilder<OfflineDownloadEntity, String, QQueryOperations>
  identityKeyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'identityKey');
    });
  }

  QueryBuilder<OfflineDownloadEntity, String, QQueryOperations>
  localPathProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'localPath');
    });
  }

  QueryBuilder<OfflineDownloadEntity, String, QQueryOperations>
  metadataJsonProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'metadataJson');
    });
  }

  QueryBuilder<OfflineDownloadEntity, bool, QQueryOperations>
  pendingDeletionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'pendingDeletion');
    });
  }

  QueryBuilder<OfflineDownloadEntity, String, QQueryOperations>
  protocolProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'protocol');
    });
  }

  QueryBuilder<OfflineDownloadEntity, String, QQueryOperations>
  relativePathProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'relativePath');
    });
  }

  QueryBuilder<OfflineDownloadEntity, String, QQueryOperations>
  remoteIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'remoteId');
    });
  }

  QueryBuilder<OfflineDownloadEntity, String?, QQueryOperations>
  remoteRevisionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'remoteRevision');
    });
  }

  QueryBuilder<OfflineDownloadEntity, int?, QQueryOperations>
  remoteSizeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'remoteSize');
    });
  }

  QueryBuilder<OfflineDownloadEntity, DateTime, QQueryOperations>
  savedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'savedAt');
    });
  }

  QueryBuilder<OfflineDownloadEntity, int, QQueryOperations>
  serverIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'serverId');
    });
  }

  QueryBuilder<OfflineDownloadEntity, int, QQueryOperations>
  sizeBytesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'sizeBytes');
    });
  }

  QueryBuilder<OfflineDownloadEntity, String, QQueryOperations>
  songIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'songId');
    });
  }

  QueryBuilder<OfflineDownloadEntity, bool, QQueryOperations>
  sourceMissingProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'sourceMissing');
    });
  }

  QueryBuilder<OfflineDownloadEntity, bool, QQueryOperations>
  updateAvailableProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'updateAvailable');
    });
  }

  QueryBuilder<OfflineDownloadEntity, DateTime?, QQueryOperations>
  verifiedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'verifiedAt');
    });
  }

  QueryBuilder<OfflineDownloadEntity, String, QQueryOperations>
  volumeIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'volumeId');
    });
  }
}
