// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'network_sync_job_entity.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetNetworkSyncJobEntityCollection on Isar {
  IsarCollection<NetworkSyncJobEntity> get networkSyncJobEntitys =>
      this.collection();
}

const NetworkSyncJobEntitySchema = CollectionSchema(
  name: r'NetworkSyncJobEntity',
  id: -4594212132576993312,
  properties: {
    r'cancelRequested': PropertySchema(
      id: 0,
      name: r'cancelRequested',
      type: IsarType.bool,
    ),
    r'configFingerprint': PropertySchema(
      id: 1,
      name: r'configFingerprint',
      type: IsarType.string,
    ),
    r'currentItem': PropertySchema(
      id: 2,
      name: r'currentItem',
      type: IsarType.string,
    ),
    r'failureCode': PropertySchema(
      id: 3,
      name: r'failureCode',
      type: IsarType.string,
    ),
    r'finalizationStarted': PropertySchema(
      id: 4,
      name: r'finalizationStarted',
      type: IsarType.bool,
    ),
    r'finishedAt': PropertySchema(
      id: 5,
      name: r'finishedAt',
      type: IsarType.dateTime,
    ),
    r'generation': PropertySchema(
      id: 6,
      name: r'generation',
      type: IsarType.long,
    ),
    r'itemsProcessed': PropertySchema(
      id: 7,
      name: r'itemsProcessed',
      type: IsarType.long,
    ),
    r'mode': PropertySchema(id: 8, name: r'mode', type: IsarType.string),
    r'progressFraction': PropertySchema(
      id: 9,
      name: r'progressFraction',
      type: IsarType.double,
    ),
    r'progressProcessed': PropertySchema(
      id: 10,
      name: r'progressProcessed',
      type: IsarType.long,
    ),
    r'progressTotal': PropertySchema(
      id: 11,
      name: r'progressTotal',
      type: IsarType.long,
    ),
    r'protocol': PropertySchema(
      id: 12,
      name: r'protocol',
      type: IsarType.string,
    ),
    r'queuedAt': PropertySchema(
      id: 13,
      name: r'queuedAt',
      type: IsarType.dateTime,
    ),
    r'serverId': PropertySchema(id: 14, name: r'serverId', type: IsarType.long),
    r'songsFound': PropertySchema(
      id: 15,
      name: r'songsFound',
      type: IsarType.long,
    ),
    r'songsProcessed': PropertySchema(
      id: 16,
      name: r'songsProcessed',
      type: IsarType.long,
    ),
    r'stage': PropertySchema(id: 17, name: r'stage', type: IsarType.string),
    r'startedAt': PropertySchema(
      id: 18,
      name: r'startedAt',
      type: IsarType.dateTime,
    ),
    r'status': PropertySchema(id: 19, name: r'status', type: IsarType.string),
    r'totalItems': PropertySchema(
      id: 20,
      name: r'totalItems',
      type: IsarType.long,
    ),
    r'updatedAt': PropertySchema(
      id: 21,
      name: r'updatedAt',
      type: IsarType.dateTime,
    ),
    r'zEffectiveMode': PropertySchema(
      id: 22,
      name: r'zEffectiveMode',
      type: IsarType.string,
    ),
    r'zReconciliation': PropertySchema(
      id: 23,
      name: r'zReconciliation',
      type: IsarType.string,
    ),
    r'zRequestedMode': PropertySchema(
      id: 24,
      name: r'zRequestedMode',
      type: IsarType.string,
    ),
    r'zRetryCount': PropertySchema(
      id: 25,
      name: r'zRetryCount',
      type: IsarType.long,
    ),
    r'zSongsAdded': PropertySchema(
      id: 26,
      name: r'zSongsAdded',
      type: IsarType.long,
    ),
    r'zSongsRemoved': PropertySchema(
      id: 27,
      name: r'zSongsRemoved',
      type: IsarType.long,
    ),
    r'zSongsUpdated': PropertySchema(
      id: 28,
      name: r'zSongsUpdated',
      type: IsarType.long,
    ),
    r'zTrigger': PropertySchema(
      id: 29,
      name: r'zTrigger',
      type: IsarType.string,
    ),
  },

  estimateSize: _networkSyncJobEntityEstimateSize,
  serialize: _networkSyncJobEntitySerialize,
  deserialize: _networkSyncJobEntityDeserialize,
  deserializeProp: _networkSyncJobEntityDeserializeProp,
  idName: r'id',
  indexes: {
    r'serverId': IndexSchema(
      id: -7950187970872907662,
      name: r'serverId',
      unique: true,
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

  getId: _networkSyncJobEntityGetId,
  getLinks: _networkSyncJobEntityGetLinks,
  attach: _networkSyncJobEntityAttach,
  version: '3.3.2',
);

int _networkSyncJobEntityEstimateSize(
  NetworkSyncJobEntity object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.configFingerprint.length * 3;
  {
    final value = object.currentItem;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.failureCode;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.mode.length * 3;
  bytesCount += 3 + object.protocol.length * 3;
  bytesCount += 3 + object.stage.length * 3;
  bytesCount += 3 + object.status.length * 3;
  {
    final value = object.effectiveMode;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.reconciliation;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.requestedMode;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.trigger;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  return bytesCount;
}

void _networkSyncJobEntitySerialize(
  NetworkSyncJobEntity object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeBool(offsets[0], object.cancelRequested);
  writer.writeString(offsets[1], object.configFingerprint);
  writer.writeString(offsets[2], object.currentItem);
  writer.writeString(offsets[3], object.failureCode);
  writer.writeBool(offsets[4], object.finalizationStarted);
  writer.writeDateTime(offsets[5], object.finishedAt);
  writer.writeLong(offsets[6], object.generation);
  writer.writeLong(offsets[7], object.itemsProcessed);
  writer.writeString(offsets[8], object.mode);
  writer.writeDouble(offsets[9], object.progressFraction);
  writer.writeLong(offsets[10], object.progressProcessed);
  writer.writeLong(offsets[11], object.progressTotal);
  writer.writeString(offsets[12], object.protocol);
  writer.writeDateTime(offsets[13], object.queuedAt);
  writer.writeLong(offsets[14], object.serverId);
  writer.writeLong(offsets[15], object.songsFound);
  writer.writeLong(offsets[16], object.songsProcessed);
  writer.writeString(offsets[17], object.stage);
  writer.writeDateTime(offsets[18], object.startedAt);
  writer.writeString(offsets[19], object.status);
  writer.writeLong(offsets[20], object.totalItems);
  writer.writeDateTime(offsets[21], object.updatedAt);
  writer.writeString(offsets[22], object.effectiveMode);
  writer.writeString(offsets[23], object.reconciliation);
  writer.writeString(offsets[24], object.requestedMode);
  writer.writeLong(offsets[25], object.retryCount);
  writer.writeLong(offsets[26], object.songsAdded);
  writer.writeLong(offsets[27], object.songsRemoved);
  writer.writeLong(offsets[28], object.songsUpdated);
  writer.writeString(offsets[29], object.trigger);
}

NetworkSyncJobEntity _networkSyncJobEntityDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = NetworkSyncJobEntity();
  object.cancelRequested = reader.readBool(offsets[0]);
  object.configFingerprint = reader.readString(offsets[1]);
  object.currentItem = reader.readStringOrNull(offsets[2]);
  object.failureCode = reader.readStringOrNull(offsets[3]);
  object.finalizationStarted = reader.readBool(offsets[4]);
  object.finishedAt = reader.readDateTimeOrNull(offsets[5]);
  object.generation = reader.readLong(offsets[6]);
  object.id = id;
  object.itemsProcessed = reader.readLong(offsets[7]);
  object.mode = reader.readString(offsets[8]);
  object.protocol = reader.readString(offsets[12]);
  object.queuedAt = reader.readDateTime(offsets[13]);
  object.serverId = reader.readLong(offsets[14]);
  object.songsFound = reader.readLong(offsets[15]);
  object.songsProcessed = reader.readLong(offsets[16]);
  object.stage = reader.readString(offsets[17]);
  object.startedAt = reader.readDateTimeOrNull(offsets[18]);
  object.status = reader.readString(offsets[19]);
  object.totalItems = reader.readLong(offsets[20]);
  object.updatedAt = reader.readDateTimeOrNull(offsets[21]);
  object.effectiveMode = reader.readStringOrNull(offsets[22]);
  object.reconciliation = reader.readStringOrNull(offsets[23]);
  object.requestedMode = reader.readStringOrNull(offsets[24]);
  object.retryCount = reader.readLongOrNull(offsets[25]);
  object.songsAdded = reader.readLongOrNull(offsets[26]);
  object.songsRemoved = reader.readLongOrNull(offsets[27]);
  object.songsUpdated = reader.readLongOrNull(offsets[28]);
  object.trigger = reader.readStringOrNull(offsets[29]);
  return object;
}

P _networkSyncJobEntityDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readBool(offset)) as P;
    case 1:
      return (reader.readString(offset)) as P;
    case 2:
      return (reader.readStringOrNull(offset)) as P;
    case 3:
      return (reader.readStringOrNull(offset)) as P;
    case 4:
      return (reader.readBool(offset)) as P;
    case 5:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 6:
      return (reader.readLong(offset)) as P;
    case 7:
      return (reader.readLong(offset)) as P;
    case 8:
      return (reader.readString(offset)) as P;
    case 9:
      return (reader.readDoubleOrNull(offset)) as P;
    case 10:
      return (reader.readLong(offset)) as P;
    case 11:
      return (reader.readLong(offset)) as P;
    case 12:
      return (reader.readString(offset)) as P;
    case 13:
      return (reader.readDateTime(offset)) as P;
    case 14:
      return (reader.readLong(offset)) as P;
    case 15:
      return (reader.readLong(offset)) as P;
    case 16:
      return (reader.readLong(offset)) as P;
    case 17:
      return (reader.readString(offset)) as P;
    case 18:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 19:
      return (reader.readString(offset)) as P;
    case 20:
      return (reader.readLong(offset)) as P;
    case 21:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 22:
      return (reader.readStringOrNull(offset)) as P;
    case 23:
      return (reader.readStringOrNull(offset)) as P;
    case 24:
      return (reader.readStringOrNull(offset)) as P;
    case 25:
      return (reader.readLongOrNull(offset)) as P;
    case 26:
      return (reader.readLongOrNull(offset)) as P;
    case 27:
      return (reader.readLongOrNull(offset)) as P;
    case 28:
      return (reader.readLongOrNull(offset)) as P;
    case 29:
      return (reader.readStringOrNull(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _networkSyncJobEntityGetId(NetworkSyncJobEntity object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _networkSyncJobEntityGetLinks(
  NetworkSyncJobEntity object,
) {
  return [];
}

void _networkSyncJobEntityAttach(
  IsarCollection<dynamic> col,
  Id id,
  NetworkSyncJobEntity object,
) {
  object.id = id;
}

extension NetworkSyncJobEntityByIndex on IsarCollection<NetworkSyncJobEntity> {
  Future<NetworkSyncJobEntity?> getByServerId(int serverId) {
    return getByIndex(r'serverId', [serverId]);
  }

  NetworkSyncJobEntity? getByServerIdSync(int serverId) {
    return getByIndexSync(r'serverId', [serverId]);
  }

  Future<bool> deleteByServerId(int serverId) {
    return deleteByIndex(r'serverId', [serverId]);
  }

  bool deleteByServerIdSync(int serverId) {
    return deleteByIndexSync(r'serverId', [serverId]);
  }

  Future<List<NetworkSyncJobEntity?>> getAllByServerId(
    List<int> serverIdValues,
  ) {
    final values = serverIdValues.map((e) => [e]).toList();
    return getAllByIndex(r'serverId', values);
  }

  List<NetworkSyncJobEntity?> getAllByServerIdSync(List<int> serverIdValues) {
    final values = serverIdValues.map((e) => [e]).toList();
    return getAllByIndexSync(r'serverId', values);
  }

  Future<int> deleteAllByServerId(List<int> serverIdValues) {
    final values = serverIdValues.map((e) => [e]).toList();
    return deleteAllByIndex(r'serverId', values);
  }

  int deleteAllByServerIdSync(List<int> serverIdValues) {
    final values = serverIdValues.map((e) => [e]).toList();
    return deleteAllByIndexSync(r'serverId', values);
  }

  Future<Id> putByServerId(NetworkSyncJobEntity object) {
    return putByIndex(r'serverId', object);
  }

  Id putByServerIdSync(NetworkSyncJobEntity object, {bool saveLinks = true}) {
    return putByIndexSync(r'serverId', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByServerId(List<NetworkSyncJobEntity> objects) {
    return putAllByIndex(r'serverId', objects);
  }

  List<Id> putAllByServerIdSync(
    List<NetworkSyncJobEntity> objects, {
    bool saveLinks = true,
  }) {
    return putAllByIndexSync(r'serverId', objects, saveLinks: saveLinks);
  }
}

extension NetworkSyncJobEntityQueryWhereSort
    on QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QWhere> {
  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterWhere>
  anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterWhere>
  anyServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'serverId'),
      );
    });
  }
}

extension NetworkSyncJobEntityQueryWhere
    on QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QWhereClause> {
  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterWhereClause>
  idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterWhereClause>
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

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterWhereClause>
  idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterWhereClause>
  idLessThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterWhereClause>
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

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterWhereClause>
  serverIdEqualTo(int serverId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'serverId', value: [serverId]),
      );
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterWhereClause>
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

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterWhereClause>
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

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterWhereClause>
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

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterWhereClause>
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

extension NetworkSyncJobEntityQueryFilter
    on
        QueryBuilder<
          NetworkSyncJobEntity,
          NetworkSyncJobEntity,
          QFilterCondition
        > {
  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  cancelRequestedEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'cancelRequested', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  configFingerprintEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'configFingerprint',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  configFingerprintGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'configFingerprint',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  configFingerprintLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'configFingerprint',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  configFingerprintBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'configFingerprint',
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  configFingerprintStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'configFingerprint',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  configFingerprintEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'configFingerprint',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  configFingerprintContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'configFingerprint',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  configFingerprintMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'configFingerprint',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  configFingerprintIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'configFingerprint', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  configFingerprintIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'configFingerprint', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  currentItemIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'currentItem'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  currentItemIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'currentItem'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  currentItemEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'currentItem',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  currentItemGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'currentItem',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  currentItemLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'currentItem',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  currentItemBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'currentItem',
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  currentItemStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'currentItem',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  currentItemEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'currentItem',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  currentItemContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'currentItem',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  currentItemMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'currentItem',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  currentItemIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'currentItem', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  currentItemIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'currentItem', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  finalizationStartedEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'finalizationStarted', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  finishedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'finishedAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  finishedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'finishedAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  finishedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'finishedAt', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  finishedAtGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'finishedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  finishedAtLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'finishedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  finishedAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'finishedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  generationEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'generation', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  generationGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'generation',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  generationLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'generation',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  generationBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'generation',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  itemsProcessedEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'itemsProcessed', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  itemsProcessedGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'itemsProcessed',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  itemsProcessedLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'itemsProcessed',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  itemsProcessedBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'itemsProcessed',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  modeEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'mode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  modeGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'mode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  modeLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'mode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  modeBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'mode',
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  modeStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'mode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  modeEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'mode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  modeContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'mode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  modeMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'mode',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  modeIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'mode', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  modeIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'mode', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  progressFractionIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'progressFraction'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  progressFractionIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'progressFraction'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  progressFractionEqualTo(double? value, {double epsilon = Query.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'progressFraction',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  progressFractionGreaterThan(
    double? value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'progressFraction',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  progressFractionLessThan(
    double? value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'progressFraction',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  progressFractionBetween(
    double? lower,
    double? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'progressFraction',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  progressProcessedEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'progressProcessed', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  progressProcessedGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'progressProcessed',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  progressProcessedLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'progressProcessed',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  progressProcessedBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'progressProcessed',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  progressTotalEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'progressTotal', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  progressTotalGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'progressTotal',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  progressTotalLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'progressTotal',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  progressTotalBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'progressTotal',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  queuedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'queuedAt', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  queuedAtGreaterThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'queuedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  queuedAtLessThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'queuedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  queuedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'queuedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsFoundEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'songsFound', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsFoundGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'songsFound',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsFoundLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'songsFound',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsFoundBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'songsFound',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsProcessedEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'songsProcessed', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsProcessedGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'songsProcessed',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsProcessedLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'songsProcessed',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsProcessedBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'songsProcessed',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  stageEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'stage',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  stageGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'stage',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  stageLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'stage',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  stageBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'stage',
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  stageStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'stage',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  stageEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'stage',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  stageContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'stage',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  stageMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'stage',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  stageIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'stage', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  stageIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'stage', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  startedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'startedAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  startedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'startedAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  startedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'startedAt', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  startedAtGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'startedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  startedAtLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'startedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  startedAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'startedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  totalItemsEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'totalItems', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  totalItemsGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'totalItems',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  totalItemsLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'totalItems',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  totalItemsBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'totalItems',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  updatedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'updatedAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  updatedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'updatedAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  updatedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'updatedAt', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  updatedAtGreaterThan(DateTime? value, {bool include = false}) {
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  updatedAtLessThan(DateTime? value, {bool include = false}) {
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  updatedAtBetween(
    DateTime? lower,
    DateTime? upper, {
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

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  effectiveModeIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'zEffectiveMode'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  effectiveModeIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'zEffectiveMode'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  effectiveModeEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'zEffectiveMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  effectiveModeGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'zEffectiveMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  effectiveModeLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'zEffectiveMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  effectiveModeBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'zEffectiveMode',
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  effectiveModeStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'zEffectiveMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  effectiveModeEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'zEffectiveMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  effectiveModeContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'zEffectiveMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  effectiveModeMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'zEffectiveMode',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  effectiveModeIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'zEffectiveMode', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  effectiveModeIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'zEffectiveMode', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  reconciliationIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'zReconciliation'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  reconciliationIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'zReconciliation'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  reconciliationEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'zReconciliation',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  reconciliationGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'zReconciliation',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  reconciliationLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'zReconciliation',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  reconciliationBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'zReconciliation',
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  reconciliationStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'zReconciliation',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  reconciliationEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'zReconciliation',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  reconciliationContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'zReconciliation',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  reconciliationMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'zReconciliation',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  reconciliationIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'zReconciliation', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  reconciliationIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'zReconciliation', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  requestedModeIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'zRequestedMode'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  requestedModeIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'zRequestedMode'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  requestedModeEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'zRequestedMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  requestedModeGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'zRequestedMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  requestedModeLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'zRequestedMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  requestedModeBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'zRequestedMode',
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  requestedModeStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'zRequestedMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  requestedModeEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'zRequestedMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  requestedModeContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'zRequestedMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  requestedModeMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'zRequestedMode',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  requestedModeIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'zRequestedMode', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  requestedModeIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'zRequestedMode', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  retryCountIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'zRetryCount'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  retryCountIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'zRetryCount'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  retryCountEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'zRetryCount', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  retryCountGreaterThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'zRetryCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  retryCountLessThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'zRetryCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  retryCountBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'zRetryCount',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsAddedIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'zSongsAdded'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsAddedIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'zSongsAdded'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsAddedEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'zSongsAdded', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsAddedGreaterThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'zSongsAdded',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsAddedLessThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'zSongsAdded',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsAddedBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'zSongsAdded',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsRemovedIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'zSongsRemoved'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsRemovedIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'zSongsRemoved'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsRemovedEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'zSongsRemoved', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsRemovedGreaterThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'zSongsRemoved',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsRemovedLessThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'zSongsRemoved',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsRemovedBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'zSongsRemoved',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsUpdatedIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'zSongsUpdated'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsUpdatedIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'zSongsUpdated'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsUpdatedEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'zSongsUpdated', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsUpdatedGreaterThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'zSongsUpdated',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsUpdatedLessThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'zSongsUpdated',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  songsUpdatedBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'zSongsUpdated',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  triggerIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'zTrigger'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  triggerIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'zTrigger'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  triggerEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'zTrigger',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  triggerGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'zTrigger',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  triggerLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'zTrigger',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  triggerBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'zTrigger',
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
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  triggerStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'zTrigger',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  triggerEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'zTrigger',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  triggerContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'zTrigger',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  triggerMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'zTrigger',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  triggerIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'zTrigger', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncJobEntity,
    NetworkSyncJobEntity,
    QAfterFilterCondition
  >
  triggerIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'zTrigger', value: ''),
      );
    });
  }
}

extension NetworkSyncJobEntityQueryObject
    on
        QueryBuilder<
          NetworkSyncJobEntity,
          NetworkSyncJobEntity,
          QFilterCondition
        > {}

extension NetworkSyncJobEntityQueryLinks
    on
        QueryBuilder<
          NetworkSyncJobEntity,
          NetworkSyncJobEntity,
          QFilterCondition
        > {}

extension NetworkSyncJobEntityQuerySortBy
    on QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QSortBy> {
  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByCancelRequested() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cancelRequested', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByCancelRequestedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cancelRequested', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByConfigFingerprint() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'configFingerprint', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByConfigFingerprintDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'configFingerprint', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByCurrentItem() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'currentItem', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByCurrentItemDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'currentItem', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByFailureCode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'failureCode', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByFailureCodeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'failureCode', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByFinalizationStarted() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'finalizationStarted', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByFinalizationStartedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'finalizationStarted', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByFinishedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'finishedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByFinishedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'finishedAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'generation', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByGenerationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'generation', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByItemsProcessed() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'itemsProcessed', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByItemsProcessedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'itemsProcessed', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByMode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mode', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByModeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mode', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByProgressFraction() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'progressFraction', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByProgressFractionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'progressFraction', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByProgressProcessed() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'progressProcessed', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByProgressProcessedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'progressProcessed', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByProgressTotal() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'progressTotal', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByProgressTotalDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'progressTotal', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByProtocol() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByProtocolDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByQueuedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'queuedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByQueuedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'queuedAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortBySongsFound() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsFound', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortBySongsFoundDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsFound', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortBySongsProcessed() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsProcessed', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortBySongsProcessedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsProcessed', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByStage() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'stage', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByStageDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'stage', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByStartedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'startedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByStartedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'startedAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByStatus() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'status', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByStatusDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'status', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByTotalItems() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalItems', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByTotalItemsDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalItems', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByEffectiveMode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zEffectiveMode', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByEffectiveModeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zEffectiveMode', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByReconciliation() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zReconciliation', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByReconciliationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zReconciliation', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByRequestedMode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zRequestedMode', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByRequestedModeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zRequestedMode', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByRetryCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zRetryCount', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByRetryCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zRetryCount', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortBySongsAdded() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zSongsAdded', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortBySongsAddedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zSongsAdded', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortBySongsRemoved() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zSongsRemoved', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortBySongsRemovedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zSongsRemoved', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortBySongsUpdated() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zSongsUpdated', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortBySongsUpdatedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zSongsUpdated', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByTrigger() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zTrigger', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  sortByTriggerDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zTrigger', Sort.desc);
    });
  }
}

extension NetworkSyncJobEntityQuerySortThenBy
    on QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QSortThenBy> {
  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByCancelRequested() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cancelRequested', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByCancelRequestedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cancelRequested', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByConfigFingerprint() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'configFingerprint', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByConfigFingerprintDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'configFingerprint', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByCurrentItem() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'currentItem', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByCurrentItemDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'currentItem', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByFailureCode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'failureCode', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByFailureCodeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'failureCode', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByFinalizationStarted() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'finalizationStarted', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByFinalizationStartedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'finalizationStarted', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByFinishedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'finishedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByFinishedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'finishedAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'generation', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByGenerationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'generation', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByItemsProcessed() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'itemsProcessed', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByItemsProcessedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'itemsProcessed', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByMode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mode', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByModeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mode', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByProgressFraction() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'progressFraction', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByProgressFractionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'progressFraction', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByProgressProcessed() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'progressProcessed', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByProgressProcessedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'progressProcessed', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByProgressTotal() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'progressTotal', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByProgressTotalDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'progressTotal', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByProtocol() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByProtocolDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByQueuedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'queuedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByQueuedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'queuedAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenBySongsFound() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsFound', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenBySongsFoundDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsFound', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenBySongsProcessed() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsProcessed', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenBySongsProcessedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsProcessed', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByStage() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'stage', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByStageDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'stage', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByStartedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'startedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByStartedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'startedAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByStatus() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'status', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByStatusDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'status', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByTotalItems() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalItems', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByTotalItemsDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalItems', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByEffectiveMode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zEffectiveMode', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByEffectiveModeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zEffectiveMode', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByReconciliation() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zReconciliation', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByReconciliationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zReconciliation', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByRequestedMode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zRequestedMode', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByRequestedModeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zRequestedMode', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByRetryCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zRetryCount', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByRetryCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zRetryCount', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenBySongsAdded() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zSongsAdded', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenBySongsAddedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zSongsAdded', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenBySongsRemoved() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zSongsRemoved', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenBySongsRemovedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zSongsRemoved', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenBySongsUpdated() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zSongsUpdated', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenBySongsUpdatedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zSongsUpdated', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByTrigger() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zTrigger', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QAfterSortBy>
  thenByTriggerDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zTrigger', Sort.desc);
    });
  }
}

extension NetworkSyncJobEntityQueryWhereDistinct
    on QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct> {
  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByCancelRequested() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'cancelRequested');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByConfigFingerprint({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'configFingerprint',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByCurrentItem({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'currentItem', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByFailureCode({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'failureCode', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByFinalizationStarted() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'finalizationStarted');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByFinishedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'finishedAt');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'generation');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByItemsProcessed() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'itemsProcessed');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByMode({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'mode', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByProgressFraction() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'progressFraction');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByProgressProcessed() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'progressProcessed');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByProgressTotal() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'progressTotal');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByProtocol({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'protocol', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByQueuedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'queuedAt');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'serverId');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctBySongsFound() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'songsFound');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctBySongsProcessed() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'songsProcessed');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByStage({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'stage', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByStartedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'startedAt');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByStatus({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'status', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByTotalItems() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'totalItems');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'updatedAt');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByEffectiveMode({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'zEffectiveMode',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByReconciliation({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'zReconciliation',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByRequestedMode({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'zRequestedMode',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByRetryCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'zRetryCount');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctBySongsAdded() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'zSongsAdded');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctBySongsRemoved() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'zSongsRemoved');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctBySongsUpdated() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'zSongsUpdated');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, NetworkSyncJobEntity, QDistinct>
  distinctByTrigger({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'zTrigger', caseSensitive: caseSensitive);
    });
  }
}

extension NetworkSyncJobEntityQueryProperty
    on
        QueryBuilder<
          NetworkSyncJobEntity,
          NetworkSyncJobEntity,
          QQueryProperty
        > {
  QueryBuilder<NetworkSyncJobEntity, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, bool, QQueryOperations>
  cancelRequestedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'cancelRequested');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, String, QQueryOperations>
  configFingerprintProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'configFingerprint');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, String?, QQueryOperations>
  currentItemProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'currentItem');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, String?, QQueryOperations>
  failureCodeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'failureCode');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, bool, QQueryOperations>
  finalizationStartedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'finalizationStarted');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, DateTime?, QQueryOperations>
  finishedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'finishedAt');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, int, QQueryOperations>
  generationProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'generation');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, int, QQueryOperations>
  itemsProcessedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'itemsProcessed');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, String, QQueryOperations> modeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'mode');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, double?, QQueryOperations>
  progressFractionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'progressFraction');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, int, QQueryOperations>
  progressProcessedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'progressProcessed');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, int, QQueryOperations>
  progressTotalProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'progressTotal');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, String, QQueryOperations>
  protocolProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'protocol');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, DateTime, QQueryOperations>
  queuedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'queuedAt');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, int, QQueryOperations> serverIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'serverId');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, int, QQueryOperations>
  songsFoundProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'songsFound');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, int, QQueryOperations>
  songsProcessedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'songsProcessed');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, String, QQueryOperations> stageProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'stage');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, DateTime?, QQueryOperations>
  startedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'startedAt');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, String, QQueryOperations>
  statusProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'status');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, int, QQueryOperations>
  totalItemsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'totalItems');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, DateTime?, QQueryOperations>
  updatedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'updatedAt');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, String?, QQueryOperations>
  effectiveModeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'zEffectiveMode');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, String?, QQueryOperations>
  reconciliationProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'zReconciliation');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, String?, QQueryOperations>
  requestedModeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'zRequestedMode');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, int?, QQueryOperations>
  retryCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'zRetryCount');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, int?, QQueryOperations>
  songsAddedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'zSongsAdded');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, int?, QQueryOperations>
  songsRemovedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'zSongsRemoved');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, int?, QQueryOperations>
  songsUpdatedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'zSongsUpdated');
    });
  }

  QueryBuilder<NetworkSyncJobEntity, String?, QQueryOperations>
  triggerProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'zTrigger');
    });
  }
}
