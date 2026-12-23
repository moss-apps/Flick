// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'offline_download_job_entity.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetOfflineDownloadJobEntityCollection on Isar {
  IsarCollection<OfflineDownloadJobEntity> get offlineDownloadJobEntitys =>
      this.collection();
}

const OfflineDownloadJobEntitySchema = CollectionSchema(
  name: r'OfflineDownloadJobEntity',
  id: -2803553087101384562,
  properties: {
    r'attempts': PropertySchema(id: 0, name: r'attempts', type: IsarType.long),
    r'createdAt': PropertySchema(
      id: 1,
      name: r'createdAt',
      type: IsarType.dateTime,
    ),
    r'extension': PropertySchema(
      id: 2,
      name: r'extension',
      type: IsarType.string,
    ),
    r'failureCode': PropertySchema(
      id: 3,
      name: r'failureCode',
      type: IsarType.string,
    ),
    r'identityKey': PropertySchema(
      id: 4,
      name: r'identityKey',
      type: IsarType.string,
    ),
    r'metadataJson': PropertySchema(
      id: 5,
      name: r'metadataJson',
      type: IsarType.string,
    ),
    r'ownerKey': PropertySchema(
      id: 6,
      name: r'ownerKey',
      type: IsarType.string,
    ),
    r'priority': PropertySchema(id: 7, name: r'priority', type: IsarType.long),
    r'protocol': PropertySchema(
      id: 8,
      name: r'protocol',
      type: IsarType.string,
    ),
    r'receivedBytes': PropertySchema(
      id: 9,
      name: r'receivedBytes',
      type: IsarType.long,
    ),
    r'remoteId': PropertySchema(
      id: 10,
      name: r'remoteId',
      type: IsarType.string,
    ),
    r'serverId': PropertySchema(id: 11, name: r'serverId', type: IsarType.long),
    r'songId': PropertySchema(id: 12, name: r'songId', type: IsarType.string),
    r'status': PropertySchema(id: 13, name: r'status', type: IsarType.string),
    r'totalBytes': PropertySchema(
      id: 14,
      name: r'totalBytes',
      type: IsarType.long,
    ),
    r'updatedAt': PropertySchema(
      id: 15,
      name: r'updatedAt',
      type: IsarType.dateTime,
    ),
  },

  estimateSize: _offlineDownloadJobEntityEstimateSize,
  serialize: _offlineDownloadJobEntitySerialize,
  deserialize: _offlineDownloadJobEntityDeserialize,
  deserializeProp: _offlineDownloadJobEntityDeserializeProp,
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

  getId: _offlineDownloadJobEntityGetId,
  getLinks: _offlineDownloadJobEntityGetLinks,
  attach: _offlineDownloadJobEntityAttach,
  version: '3.3.2',
);

int _offlineDownloadJobEntityEstimateSize(
  OfflineDownloadJobEntity object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.extension.length * 3;
  {
    final value = object.failureCode;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.identityKey.length * 3;
  bytesCount += 3 + object.metadataJson.length * 3;
  bytesCount += 3 + object.ownerKey.length * 3;
  bytesCount += 3 + object.protocol.length * 3;
  bytesCount += 3 + object.remoteId.length * 3;
  bytesCount += 3 + object.songId.length * 3;
  bytesCount += 3 + object.status.length * 3;
  return bytesCount;
}

void _offlineDownloadJobEntitySerialize(
  OfflineDownloadJobEntity object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeLong(offsets[0], object.attempts);
  writer.writeDateTime(offsets[1], object.createdAt);
  writer.writeString(offsets[2], object.extension);
  writer.writeString(offsets[3], object.failureCode);
  writer.writeString(offsets[4], object.identityKey);
  writer.writeString(offsets[5], object.metadataJson);
  writer.writeString(offsets[6], object.ownerKey);
  writer.writeLong(offsets[7], object.priority);
  writer.writeString(offsets[8], object.protocol);
  writer.writeLong(offsets[9], object.receivedBytes);
  writer.writeString(offsets[10], object.remoteId);
  writer.writeLong(offsets[11], object.serverId);
  writer.writeString(offsets[12], object.songId);
  writer.writeString(offsets[13], object.status);
  writer.writeLong(offsets[14], object.totalBytes);
  writer.writeDateTime(offsets[15], object.updatedAt);
}

OfflineDownloadJobEntity _offlineDownloadJobEntityDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = OfflineDownloadJobEntity();
  object.attempts = reader.readLong(offsets[0]);
  object.createdAt = reader.readDateTime(offsets[1]);
  object.extension = reader.readString(offsets[2]);
  object.failureCode = reader.readStringOrNull(offsets[3]);
  object.id = id;
  object.identityKey = reader.readString(offsets[4]);
  object.metadataJson = reader.readString(offsets[5]);
  object.ownerKey = reader.readString(offsets[6]);
  object.priority = reader.readLong(offsets[7]);
  object.protocol = reader.readString(offsets[8]);
  object.receivedBytes = reader.readLong(offsets[9]);
  object.remoteId = reader.readString(offsets[10]);
  object.serverId = reader.readLong(offsets[11]);
  object.songId = reader.readString(offsets[12]);
  object.status = reader.readString(offsets[13]);
  object.totalBytes = reader.readLong(offsets[14]);
  object.updatedAt = reader.readDateTime(offsets[15]);
  return object;
}

P _offlineDownloadJobEntityDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readLong(offset)) as P;
    case 1:
      return (reader.readDateTime(offset)) as P;
    case 2:
      return (reader.readString(offset)) as P;
    case 3:
      return (reader.readStringOrNull(offset)) as P;
    case 4:
      return (reader.readString(offset)) as P;
    case 5:
      return (reader.readString(offset)) as P;
    case 6:
      return (reader.readString(offset)) as P;
    case 7:
      return (reader.readLong(offset)) as P;
    case 8:
      return (reader.readString(offset)) as P;
    case 9:
      return (reader.readLong(offset)) as P;
    case 10:
      return (reader.readString(offset)) as P;
    case 11:
      return (reader.readLong(offset)) as P;
    case 12:
      return (reader.readString(offset)) as P;
    case 13:
      return (reader.readString(offset)) as P;
    case 14:
      return (reader.readLong(offset)) as P;
    case 15:
      return (reader.readDateTime(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _offlineDownloadJobEntityGetId(OfflineDownloadJobEntity object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _offlineDownloadJobEntityGetLinks(
  OfflineDownloadJobEntity object,
) {
  return [];
}

void _offlineDownloadJobEntityAttach(
  IsarCollection<dynamic> col,
  Id id,
  OfflineDownloadJobEntity object,
) {
  object.id = id;
}

extension OfflineDownloadJobEntityByIndex
    on IsarCollection<OfflineDownloadJobEntity> {
  Future<OfflineDownloadJobEntity?> getByIdentityKey(String identityKey) {
    return getByIndex(r'identityKey', [identityKey]);
  }

  OfflineDownloadJobEntity? getByIdentityKeySync(String identityKey) {
    return getByIndexSync(r'identityKey', [identityKey]);
  }

  Future<bool> deleteByIdentityKey(String identityKey) {
    return deleteByIndex(r'identityKey', [identityKey]);
  }

  bool deleteByIdentityKeySync(String identityKey) {
    return deleteByIndexSync(r'identityKey', [identityKey]);
  }

  Future<List<OfflineDownloadJobEntity?>> getAllByIdentityKey(
    List<String> identityKeyValues,
  ) {
    final values = identityKeyValues.map((e) => [e]).toList();
    return getAllByIndex(r'identityKey', values);
  }

  List<OfflineDownloadJobEntity?> getAllByIdentityKeySync(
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

  Future<Id> putByIdentityKey(OfflineDownloadJobEntity object) {
    return putByIndex(r'identityKey', object);
  }

  Id putByIdentityKeySync(
    OfflineDownloadJobEntity object, {
    bool saveLinks = true,
  }) {
    return putByIndexSync(r'identityKey', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByIdentityKey(List<OfflineDownloadJobEntity> objects) {
    return putAllByIndex(r'identityKey', objects);
  }

  List<Id> putAllByIdentityKeySync(
    List<OfflineDownloadJobEntity> objects, {
    bool saveLinks = true,
  }) {
    return putAllByIndexSync(r'identityKey', objects, saveLinks: saveLinks);
  }
}

extension OfflineDownloadJobEntityQueryWhereSort
    on
        QueryBuilder<
          OfflineDownloadJobEntity,
          OfflineDownloadJobEntity,
          QWhere
        > {
  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterWhere>
  anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterWhere>
  anyServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'serverId'),
      );
    });
  }
}

extension OfflineDownloadJobEntityQueryWhere
    on
        QueryBuilder<
          OfflineDownloadJobEntity,
          OfflineDownloadJobEntity,
          QWhereClause
        > {
  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterWhereClause
  >
  idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterWhereClause
  >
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

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterWhereClause
  >
  idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterWhereClause
  >
  idLessThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterWhereClause
  >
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

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterWhereClause
  >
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

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterWhereClause
  >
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

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterWhereClause
  >
  serverIdEqualTo(int serverId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'serverId', value: [serverId]),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterWhereClause
  >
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

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterWhereClause
  >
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

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterWhereClause
  >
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

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterWhereClause
  >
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

extension OfflineDownloadJobEntityQueryFilter
    on
        QueryBuilder<
          OfflineDownloadJobEntity,
          OfflineDownloadJobEntity,
          QFilterCondition
        > {
  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  attemptsEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'attempts', value: value),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  attemptsGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'attempts',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  attemptsLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'attempts',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  attemptsBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'attempts',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  createdAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'createdAt', value: value),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  createdAtGreaterThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'createdAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  createdAtLessThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'createdAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  createdAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'createdAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  failureCodeIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'failureCode'),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  failureCodeIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'failureCode'),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  failureCodeEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'failureCode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  failureCodeGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'failureCode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  failureCodeLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'failureCode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  failureCodeBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'failureCode',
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  failureCodeStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'failureCode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  failureCodeEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'failureCode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  failureCodeContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'failureCode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  failureCodeMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'failureCode',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  failureCodeIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'failureCode', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  failureCodeIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'failureCode', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  ownerKeyEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'ownerKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  ownerKeyGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'ownerKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  ownerKeyLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'ownerKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  ownerKeyBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'ownerKey',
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  ownerKeyStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'ownerKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  ownerKeyEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'ownerKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  ownerKeyContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'ownerKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  ownerKeyMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'ownerKey',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  ownerKeyIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'ownerKey', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  ownerKeyIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'ownerKey', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  priorityEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'priority', value: value),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  priorityGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'priority',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  priorityLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'priority',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  priorityBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'priority',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  receivedBytesEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'receivedBytes', value: value),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  receivedBytesGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'receivedBytes',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  receivedBytesLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'receivedBytes',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  receivedBytesBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'receivedBytes',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  statusEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'status',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  statusGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'status',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  statusLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'status',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  statusBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'status',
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
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  statusStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'status',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  statusEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'status',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  statusContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'status',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  statusMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'status',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  statusIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'status', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  statusIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'status', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  totalBytesEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'totalBytes', value: value),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  totalBytesGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'totalBytes',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  totalBytesLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'totalBytes',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  totalBytesBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'totalBytes',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  updatedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'updatedAt', value: value),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  updatedAtGreaterThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'updatedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  updatedAtLessThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'updatedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadJobEntity,
    OfflineDownloadJobEntity,
    QAfterFilterCondition
  >
  updatedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'updatedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }
}

extension OfflineDownloadJobEntityQueryObject
    on
        QueryBuilder<
          OfflineDownloadJobEntity,
          OfflineDownloadJobEntity,
          QFilterCondition
        > {}

extension OfflineDownloadJobEntityQueryLinks
    on
        QueryBuilder<
          OfflineDownloadJobEntity,
          OfflineDownloadJobEntity,
          QFilterCondition
        > {}

extension OfflineDownloadJobEntityQuerySortBy
    on
        QueryBuilder<
          OfflineDownloadJobEntity,
          OfflineDownloadJobEntity,
          QSortBy
        > {
  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByAttempts() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'attempts', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByAttemptsDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'attempts', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByExtension() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'extension', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByExtensionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'extension', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByFailureCode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'failureCode', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByFailureCodeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'failureCode', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByIdentityKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'identityKey', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByIdentityKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'identityKey', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByMetadataJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'metadataJson', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByMetadataJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'metadataJson', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByOwnerKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ownerKey', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByOwnerKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ownerKey', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByPriority() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'priority', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByPriorityDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'priority', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByProtocol() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByProtocolDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByReceivedBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'receivedBytes', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByReceivedBytesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'receivedBytes', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByRemoteId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByRemoteIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortBySongId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songId', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortBySongIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songId', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByStatus() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'status', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByStatusDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'status', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByTotalBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalBytes', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByTotalBytesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalBytes', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  sortByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }
}

extension OfflineDownloadJobEntityQuerySortThenBy
    on
        QueryBuilder<
          OfflineDownloadJobEntity,
          OfflineDownloadJobEntity,
          QSortThenBy
        > {
  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByAttempts() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'attempts', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByAttemptsDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'attempts', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByExtension() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'extension', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByExtensionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'extension', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByFailureCode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'failureCode', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByFailureCodeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'failureCode', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByIdentityKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'identityKey', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByIdentityKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'identityKey', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByMetadataJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'metadataJson', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByMetadataJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'metadataJson', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByOwnerKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ownerKey', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByOwnerKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ownerKey', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByPriority() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'priority', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByPriorityDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'priority', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByProtocol() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByProtocolDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByReceivedBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'receivedBytes', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByReceivedBytesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'receivedBytes', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByRemoteId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByRemoteIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenBySongId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songId', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenBySongIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songId', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByStatus() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'status', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByStatusDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'status', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByTotalBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalBytes', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByTotalBytesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalBytes', Sort.desc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QAfterSortBy>
  thenByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }
}

extension OfflineDownloadJobEntityQueryWhereDistinct
    on
        QueryBuilder<
          OfflineDownloadJobEntity,
          OfflineDownloadJobEntity,
          QDistinct
        > {
  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QDistinct>
  distinctByAttempts() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'attempts');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QDistinct>
  distinctByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'createdAt');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QDistinct>
  distinctByExtension({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'extension', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QDistinct>
  distinctByFailureCode({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'failureCode', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QDistinct>
  distinctByIdentityKey({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'identityKey', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QDistinct>
  distinctByMetadataJson({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'metadataJson', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QDistinct>
  distinctByOwnerKey({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ownerKey', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QDistinct>
  distinctByPriority() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'priority');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QDistinct>
  distinctByProtocol({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'protocol', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QDistinct>
  distinctByReceivedBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'receivedBytes');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QDistinct>
  distinctByRemoteId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'remoteId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QDistinct>
  distinctByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'serverId');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QDistinct>
  distinctBySongId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'songId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QDistinct>
  distinctByStatus({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'status', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QDistinct>
  distinctByTotalBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'totalBytes');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, OfflineDownloadJobEntity, QDistinct>
  distinctByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'updatedAt');
    });
  }
}

extension OfflineDownloadJobEntityQueryProperty
    on
        QueryBuilder<
          OfflineDownloadJobEntity,
          OfflineDownloadJobEntity,
          QQueryProperty
        > {
  QueryBuilder<OfflineDownloadJobEntity, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, int, QQueryOperations>
  attemptsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'attempts');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, DateTime, QQueryOperations>
  createdAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'createdAt');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, String, QQueryOperations>
  extensionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'extension');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, String?, QQueryOperations>
  failureCodeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'failureCode');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, String, QQueryOperations>
  identityKeyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'identityKey');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, String, QQueryOperations>
  metadataJsonProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'metadataJson');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, String, QQueryOperations>
  ownerKeyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ownerKey');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, int, QQueryOperations>
  priorityProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'priority');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, String, QQueryOperations>
  protocolProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'protocol');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, int, QQueryOperations>
  receivedBytesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'receivedBytes');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, String, QQueryOperations>
  remoteIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'remoteId');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, int, QQueryOperations>
  serverIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'serverId');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, String, QQueryOperations>
  songIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'songId');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, String, QQueryOperations>
  statusProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'status');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, int, QQueryOperations>
  totalBytesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'totalBytes');
    });
  }

  QueryBuilder<OfflineDownloadJobEntity, DateTime, QQueryOperations>
  updatedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'updatedAt');
    });
  }
}
