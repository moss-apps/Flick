// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'network_sync_history_entity.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetNetworkSyncHistoryEntityCollection on Isar {
  IsarCollection<NetworkSyncHistoryEntity> get networkSyncHistoryEntitys =>
      this.collection();
}

const NetworkSyncHistoryEntitySchema = CollectionSchema(
  name: r'NetworkSyncHistoryEntity',
  id: 1214512009991354337,
  properties: {
    r'committed': PropertySchema(
      id: 0,
      name: r'committed',
      type: IsarType.bool,
    ),
    r'durationMs': PropertySchema(
      id: 1,
      name: r'durationMs',
      type: IsarType.long,
    ),
    r'failureCode': PropertySchema(
      id: 2,
      name: r'failureCode',
      type: IsarType.string,
    ),
    r'finishedAt': PropertySchema(
      id: 3,
      name: r'finishedAt',
      type: IsarType.dateTime,
    ),
    r'generation': PropertySchema(
      id: 4,
      name: r'generation',
      type: IsarType.long,
    ),
    r'mode': PropertySchema(id: 5, name: r'mode', type: IsarType.string),
    r'protocol': PropertySchema(
      id: 6,
      name: r'protocol',
      type: IsarType.string,
    ),
    r'queuedAt': PropertySchema(
      id: 7,
      name: r'queuedAt',
      type: IsarType.dateTime,
    ),
    r'reconciliation': PropertySchema(
      id: 8,
      name: r'reconciliation',
      type: IsarType.string,
    ),
    r'requestedMode': PropertySchema(
      id: 9,
      name: r'requestedMode',
      type: IsarType.string,
    ),
    r'retryCount': PropertySchema(
      id: 10,
      name: r'retryCount',
      type: IsarType.long,
    ),
    r'serverId': PropertySchema(id: 11, name: r'serverId', type: IsarType.long),
    r'songsAdded': PropertySchema(
      id: 12,
      name: r'songsAdded',
      type: IsarType.long,
    ),
    r'songsFound': PropertySchema(
      id: 13,
      name: r'songsFound',
      type: IsarType.long,
    ),
    r'songsProcessed': PropertySchema(
      id: 14,
      name: r'songsProcessed',
      type: IsarType.long,
    ),
    r'songsRemoved': PropertySchema(
      id: 15,
      name: r'songsRemoved',
      type: IsarType.long,
    ),
    r'songsUpdated': PropertySchema(
      id: 16,
      name: r'songsUpdated',
      type: IsarType.long,
    ),
    r'stage': PropertySchema(id: 17, name: r'stage', type: IsarType.string),
    r'startedAt': PropertySchema(
      id: 18,
      name: r'startedAt',
      type: IsarType.dateTime,
    ),
    r'status': PropertySchema(id: 19, name: r'status', type: IsarType.string),
    r'trigger': PropertySchema(id: 20, name: r'trigger', type: IsarType.string),
  },

  estimateSize: _networkSyncHistoryEntityEstimateSize,
  serialize: _networkSyncHistoryEntitySerialize,
  deserialize: _networkSyncHistoryEntityDeserialize,
  deserializeProp: _networkSyncHistoryEntityDeserializeProp,
  idName: r'id',
  indexes: {
    r'serverId_generation': IndexSchema(
      id: 8337899534066599517,
      name: r'serverId_generation',
      unique: true,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'serverId',
          type: IndexType.value,
          caseSensitive: false,
        ),
        IndexPropertySchema(
          name: r'generation',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
  },
  links: {},
  embeddedSchemas: {},

  getId: _networkSyncHistoryEntityGetId,
  getLinks: _networkSyncHistoryEntityGetLinks,
  attach: _networkSyncHistoryEntityAttach,
  version: '3.3.2',
);

int _networkSyncHistoryEntityEstimateSize(
  NetworkSyncHistoryEntity object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  {
    final value = object.failureCode;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.mode;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.protocol.length * 3;
  {
    final value = object.reconciliation;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.requestedMode.length * 3;
  bytesCount += 3 + object.stage.length * 3;
  bytesCount += 3 + object.status.length * 3;
  bytesCount += 3 + object.trigger.length * 3;
  return bytesCount;
}

void _networkSyncHistoryEntitySerialize(
  NetworkSyncHistoryEntity object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeBool(offsets[0], object.committed);
  writer.writeLong(offsets[1], object.durationMs);
  writer.writeString(offsets[2], object.failureCode);
  writer.writeDateTime(offsets[3], object.finishedAt);
  writer.writeLong(offsets[4], object.generation);
  writer.writeString(offsets[5], object.mode);
  writer.writeString(offsets[6], object.protocol);
  writer.writeDateTime(offsets[7], object.queuedAt);
  writer.writeString(offsets[8], object.reconciliation);
  writer.writeString(offsets[9], object.requestedMode);
  writer.writeLong(offsets[10], object.retryCount);
  writer.writeLong(offsets[11], object.serverId);
  writer.writeLong(offsets[12], object.songsAdded);
  writer.writeLong(offsets[13], object.songsFound);
  writer.writeLong(offsets[14], object.songsProcessed);
  writer.writeLong(offsets[15], object.songsRemoved);
  writer.writeLong(offsets[16], object.songsUpdated);
  writer.writeString(offsets[17], object.stage);
  writer.writeDateTime(offsets[18], object.startedAt);
  writer.writeString(offsets[19], object.status);
  writer.writeString(offsets[20], object.trigger);
}

NetworkSyncHistoryEntity _networkSyncHistoryEntityDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = NetworkSyncHistoryEntity();
  object.committed = reader.readBool(offsets[0]);
  object.durationMs = reader.readLong(offsets[1]);
  object.failureCode = reader.readStringOrNull(offsets[2]);
  object.finishedAt = reader.readDateTime(offsets[3]);
  object.generation = reader.readLong(offsets[4]);
  object.id = id;
  object.mode = reader.readStringOrNull(offsets[5]);
  object.protocol = reader.readString(offsets[6]);
  object.queuedAt = reader.readDateTimeOrNull(offsets[7]);
  object.reconciliation = reader.readStringOrNull(offsets[8]);
  object.requestedMode = reader.readString(offsets[9]);
  object.retryCount = reader.readLong(offsets[10]);
  object.serverId = reader.readLong(offsets[11]);
  object.songsAdded = reader.readLong(offsets[12]);
  object.songsFound = reader.readLong(offsets[13]);
  object.songsProcessed = reader.readLong(offsets[14]);
  object.songsRemoved = reader.readLong(offsets[15]);
  object.songsUpdated = reader.readLong(offsets[16]);
  object.stage = reader.readString(offsets[17]);
  object.startedAt = reader.readDateTimeOrNull(offsets[18]);
  object.status = reader.readString(offsets[19]);
  object.trigger = reader.readString(offsets[20]);
  return object;
}

P _networkSyncHistoryEntityDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readBool(offset)) as P;
    case 1:
      return (reader.readLong(offset)) as P;
    case 2:
      return (reader.readStringOrNull(offset)) as P;
    case 3:
      return (reader.readDateTime(offset)) as P;
    case 4:
      return (reader.readLong(offset)) as P;
    case 5:
      return (reader.readStringOrNull(offset)) as P;
    case 6:
      return (reader.readString(offset)) as P;
    case 7:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 8:
      return (reader.readStringOrNull(offset)) as P;
    case 9:
      return (reader.readString(offset)) as P;
    case 10:
      return (reader.readLong(offset)) as P;
    case 11:
      return (reader.readLong(offset)) as P;
    case 12:
      return (reader.readLong(offset)) as P;
    case 13:
      return (reader.readLong(offset)) as P;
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
      return (reader.readString(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _networkSyncHistoryEntityGetId(NetworkSyncHistoryEntity object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _networkSyncHistoryEntityGetLinks(
  NetworkSyncHistoryEntity object,
) {
  return [];
}

void _networkSyncHistoryEntityAttach(
  IsarCollection<dynamic> col,
  Id id,
  NetworkSyncHistoryEntity object,
) {
  object.id = id;
}

extension NetworkSyncHistoryEntityByIndex
    on IsarCollection<NetworkSyncHistoryEntity> {
  Future<NetworkSyncHistoryEntity?> getByServerIdGeneration(
    int serverId,
    int generation,
  ) {
    return getByIndex(r'serverId_generation', [serverId, generation]);
  }

  NetworkSyncHistoryEntity? getByServerIdGenerationSync(
    int serverId,
    int generation,
  ) {
    return getByIndexSync(r'serverId_generation', [serverId, generation]);
  }

  Future<bool> deleteByServerIdGeneration(int serverId, int generation) {
    return deleteByIndex(r'serverId_generation', [serverId, generation]);
  }

  bool deleteByServerIdGenerationSync(int serverId, int generation) {
    return deleteByIndexSync(r'serverId_generation', [serverId, generation]);
  }

  Future<List<NetworkSyncHistoryEntity?>> getAllByServerIdGeneration(
    List<int> serverIdValues,
    List<int> generationValues,
  ) {
    final len = serverIdValues.length;
    assert(
      generationValues.length == len,
      'All index values must have the same length',
    );
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([serverIdValues[i], generationValues[i]]);
    }

    return getAllByIndex(r'serverId_generation', values);
  }

  List<NetworkSyncHistoryEntity?> getAllByServerIdGenerationSync(
    List<int> serverIdValues,
    List<int> generationValues,
  ) {
    final len = serverIdValues.length;
    assert(
      generationValues.length == len,
      'All index values must have the same length',
    );
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([serverIdValues[i], generationValues[i]]);
    }

    return getAllByIndexSync(r'serverId_generation', values);
  }

  Future<int> deleteAllByServerIdGeneration(
    List<int> serverIdValues,
    List<int> generationValues,
  ) {
    final len = serverIdValues.length;
    assert(
      generationValues.length == len,
      'All index values must have the same length',
    );
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([serverIdValues[i], generationValues[i]]);
    }

    return deleteAllByIndex(r'serverId_generation', values);
  }

  int deleteAllByServerIdGenerationSync(
    List<int> serverIdValues,
    List<int> generationValues,
  ) {
    final len = serverIdValues.length;
    assert(
      generationValues.length == len,
      'All index values must have the same length',
    );
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([serverIdValues[i], generationValues[i]]);
    }

    return deleteAllByIndexSync(r'serverId_generation', values);
  }

  Future<Id> putByServerIdGeneration(NetworkSyncHistoryEntity object) {
    return putByIndex(r'serverId_generation', object);
  }

  Id putByServerIdGenerationSync(
    NetworkSyncHistoryEntity object, {
    bool saveLinks = true,
  }) {
    return putByIndexSync(r'serverId_generation', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByServerIdGeneration(
    List<NetworkSyncHistoryEntity> objects,
  ) {
    return putAllByIndex(r'serverId_generation', objects);
  }

  List<Id> putAllByServerIdGenerationSync(
    List<NetworkSyncHistoryEntity> objects, {
    bool saveLinks = true,
  }) {
    return putAllByIndexSync(
      r'serverId_generation',
      objects,
      saveLinks: saveLinks,
    );
  }
}

extension NetworkSyncHistoryEntityQueryWhereSort
    on
        QueryBuilder<
          NetworkSyncHistoryEntity,
          NetworkSyncHistoryEntity,
          QWhere
        > {
  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterWhere>
  anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterWhere>
  anyServerIdGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'serverId_generation'),
      );
    });
  }
}

extension NetworkSyncHistoryEntityQueryWhere
    on
        QueryBuilder<
          NetworkSyncHistoryEntity,
          NetworkSyncHistoryEntity,
          QWhereClause
        > {
  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterWhereClause
  >
  idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterWhereClause
  >
  serverIdEqualToAnyGeneration(int serverId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(
          indexName: r'serverId_generation',
          value: [serverId],
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterWhereClause
  >
  serverIdNotEqualToAnyGeneration(int serverId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId_generation',
                lower: [],
                upper: [serverId],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId_generation',
                lower: [serverId],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId_generation',
                lower: [serverId],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId_generation',
                lower: [],
                upper: [serverId],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterWhereClause
  >
  serverIdGreaterThanAnyGeneration(int serverId, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'serverId_generation',
          lower: [serverId],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterWhereClause
  >
  serverIdLessThanAnyGeneration(int serverId, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'serverId_generation',
          lower: [],
          upper: [serverId],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterWhereClause
  >
  serverIdBetweenAnyGeneration(
    int lowerServerId,
    int upperServerId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'serverId_generation',
          lower: [lowerServerId],
          includeLower: includeLower,
          upper: [upperServerId],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterWhereClause
  >
  serverIdGenerationEqualTo(int serverId, int generation) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(
          indexName: r'serverId_generation',
          value: [serverId, generation],
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterWhereClause
  >
  serverIdEqualToGenerationNotEqualTo(int serverId, int generation) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId_generation',
                lower: [serverId],
                upper: [serverId, generation],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId_generation',
                lower: [serverId, generation],
                includeLower: false,
                upper: [serverId],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId_generation',
                lower: [serverId, generation],
                includeLower: false,
                upper: [serverId],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId_generation',
                lower: [serverId],
                upper: [serverId, generation],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterWhereClause
  >
  serverIdEqualToGenerationGreaterThan(
    int serverId,
    int generation, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'serverId_generation',
          lower: [serverId, generation],
          includeLower: include,
          upper: [serverId],
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterWhereClause
  >
  serverIdEqualToGenerationLessThan(
    int serverId,
    int generation, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'serverId_generation',
          lower: [serverId],
          upper: [serverId, generation],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterWhereClause
  >
  serverIdEqualToGenerationBetween(
    int serverId,
    int lowerGeneration,
    int upperGeneration, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'serverId_generation',
          lower: [serverId, lowerGeneration],
          includeLower: includeLower,
          upper: [serverId, upperGeneration],
          includeUpper: includeUpper,
        ),
      );
    });
  }
}

extension NetworkSyncHistoryEntityQueryFilter
    on
        QueryBuilder<
          NetworkSyncHistoryEntity,
          NetworkSyncHistoryEntity,
          QFilterCondition
        > {
  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  committedEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'committed', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  durationMsEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'durationMs', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  durationMsGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'durationMs',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  durationMsLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'durationMs',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  durationMsBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'durationMs',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  finishedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'finishedAt', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  finishedAtGreaterThan(DateTime value, {bool include = false}) {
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  finishedAtLessThan(DateTime value, {bool include = false}) {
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  finishedAtBetween(
    DateTime lower,
    DateTime upper, {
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  modeIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'mode'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  modeIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'mode'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  modeEqualTo(String? value, {bool caseSensitive = true}) {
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  modeGreaterThan(
    String? value, {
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  modeLessThan(
    String? value, {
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  modeBetween(
    String? lower,
    String? upper, {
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  queuedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'queuedAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  queuedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'queuedAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  queuedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'queuedAt', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  queuedAtGreaterThan(DateTime? value, {bool include = false}) {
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  queuedAtLessThan(DateTime? value, {bool include = false}) {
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  queuedAtBetween(
    DateTime? lower,
    DateTime? upper, {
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  reconciliationIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'reconciliation'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  reconciliationIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'reconciliation'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  reconciliationEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'reconciliation',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
          property: r'reconciliation',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
          property: r'reconciliation',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
          property: r'reconciliation',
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  reconciliationStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'reconciliation',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  reconciliationEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'reconciliation',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  reconciliationContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'reconciliation',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  reconciliationMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'reconciliation',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  reconciliationIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'reconciliation', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  reconciliationIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'reconciliation', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  requestedModeEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'requestedMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  requestedModeGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'requestedMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  requestedModeLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'requestedMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  requestedModeBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'requestedMode',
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  requestedModeStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'requestedMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  requestedModeEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'requestedMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  requestedModeContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'requestedMode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  requestedModeMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'requestedMode',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  requestedModeIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'requestedMode', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  requestedModeIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'requestedMode', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  retryCountEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'retryCount', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  retryCountGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'retryCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  retryCountLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'retryCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  retryCountBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'retryCount',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  songsAddedEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'songsAdded', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  songsAddedGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'songsAdded',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  songsAddedLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'songsAdded',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  songsAddedBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'songsAdded',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  songsRemovedEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'songsRemoved', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  songsRemovedGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'songsRemoved',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  songsRemovedLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'songsRemoved',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  songsRemovedBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'songsRemoved',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  songsUpdatedEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'songsUpdated', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  songsUpdatedGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'songsUpdated',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  songsUpdatedLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'songsUpdated',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  songsUpdatedBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'songsUpdated',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  triggerEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'trigger',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  triggerGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'trigger',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  triggerLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'trigger',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  triggerBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'trigger',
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
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  triggerStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'trigger',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  triggerEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'trigger',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  triggerContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'trigger',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  triggerMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'trigger',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  triggerIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'trigger', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncHistoryEntity,
    NetworkSyncHistoryEntity,
    QAfterFilterCondition
  >
  triggerIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'trigger', value: ''),
      );
    });
  }
}

extension NetworkSyncHistoryEntityQueryObject
    on
        QueryBuilder<
          NetworkSyncHistoryEntity,
          NetworkSyncHistoryEntity,
          QFilterCondition
        > {}

extension NetworkSyncHistoryEntityQueryLinks
    on
        QueryBuilder<
          NetworkSyncHistoryEntity,
          NetworkSyncHistoryEntity,
          QFilterCondition
        > {}

extension NetworkSyncHistoryEntityQuerySortBy
    on
        QueryBuilder<
          NetworkSyncHistoryEntity,
          NetworkSyncHistoryEntity,
          QSortBy
        > {
  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByCommitted() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'committed', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByCommittedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'committed', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByDurationMs() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'durationMs', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByDurationMsDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'durationMs', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByFailureCode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'failureCode', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByFailureCodeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'failureCode', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByFinishedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'finishedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByFinishedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'finishedAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'generation', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByGenerationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'generation', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByMode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mode', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByModeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mode', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByProtocol() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByProtocolDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByQueuedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'queuedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByQueuedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'queuedAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByReconciliation() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'reconciliation', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByReconciliationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'reconciliation', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByRequestedMode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'requestedMode', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByRequestedModeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'requestedMode', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByRetryCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'retryCount', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByRetryCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'retryCount', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortBySongsAdded() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsAdded', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortBySongsAddedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsAdded', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortBySongsFound() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsFound', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortBySongsFoundDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsFound', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortBySongsProcessed() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsProcessed', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortBySongsProcessedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsProcessed', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortBySongsRemoved() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsRemoved', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortBySongsRemovedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsRemoved', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortBySongsUpdated() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsUpdated', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortBySongsUpdatedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsUpdated', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByStage() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'stage', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByStageDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'stage', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByStartedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'startedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByStartedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'startedAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByStatus() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'status', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByStatusDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'status', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByTrigger() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'trigger', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  sortByTriggerDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'trigger', Sort.desc);
    });
  }
}

extension NetworkSyncHistoryEntityQuerySortThenBy
    on
        QueryBuilder<
          NetworkSyncHistoryEntity,
          NetworkSyncHistoryEntity,
          QSortThenBy
        > {
  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByCommitted() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'committed', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByCommittedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'committed', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByDurationMs() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'durationMs', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByDurationMsDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'durationMs', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByFailureCode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'failureCode', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByFailureCodeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'failureCode', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByFinishedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'finishedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByFinishedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'finishedAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'generation', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByGenerationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'generation', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByMode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mode', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByModeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mode', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByProtocol() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByProtocolDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByQueuedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'queuedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByQueuedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'queuedAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByReconciliation() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'reconciliation', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByReconciliationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'reconciliation', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByRequestedMode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'requestedMode', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByRequestedModeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'requestedMode', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByRetryCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'retryCount', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByRetryCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'retryCount', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenBySongsAdded() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsAdded', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenBySongsAddedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsAdded', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenBySongsFound() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsFound', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenBySongsFoundDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsFound', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenBySongsProcessed() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsProcessed', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenBySongsProcessedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsProcessed', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenBySongsRemoved() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsRemoved', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenBySongsRemovedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsRemoved', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenBySongsUpdated() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsUpdated', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenBySongsUpdatedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songsUpdated', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByStage() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'stage', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByStageDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'stage', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByStartedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'startedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByStartedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'startedAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByStatus() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'status', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByStatusDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'status', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByTrigger() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'trigger', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QAfterSortBy>
  thenByTriggerDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'trigger', Sort.desc);
    });
  }
}

extension NetworkSyncHistoryEntityQueryWhereDistinct
    on
        QueryBuilder<
          NetworkSyncHistoryEntity,
          NetworkSyncHistoryEntity,
          QDistinct
        > {
  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctByCommitted() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'committed');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctByDurationMs() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'durationMs');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctByFailureCode({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'failureCode', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctByFinishedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'finishedAt');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctByGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'generation');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctByMode({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'mode', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctByProtocol({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'protocol', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctByQueuedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'queuedAt');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctByReconciliation({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'reconciliation',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctByRequestedMode({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'requestedMode',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctByRetryCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'retryCount');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'serverId');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctBySongsAdded() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'songsAdded');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctBySongsFound() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'songsFound');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctBySongsProcessed() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'songsProcessed');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctBySongsRemoved() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'songsRemoved');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctBySongsUpdated() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'songsUpdated');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctByStage({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'stage', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctByStartedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'startedAt');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctByStatus({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'status', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, NetworkSyncHistoryEntity, QDistinct>
  distinctByTrigger({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'trigger', caseSensitive: caseSensitive);
    });
  }
}

extension NetworkSyncHistoryEntityQueryProperty
    on
        QueryBuilder<
          NetworkSyncHistoryEntity,
          NetworkSyncHistoryEntity,
          QQueryProperty
        > {
  QueryBuilder<NetworkSyncHistoryEntity, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, bool, QQueryOperations>
  committedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'committed');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, int, QQueryOperations>
  durationMsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'durationMs');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, String?, QQueryOperations>
  failureCodeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'failureCode');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, DateTime, QQueryOperations>
  finishedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'finishedAt');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, int, QQueryOperations>
  generationProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'generation');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, String?, QQueryOperations>
  modeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'mode');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, String, QQueryOperations>
  protocolProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'protocol');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, DateTime?, QQueryOperations>
  queuedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'queuedAt');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, String?, QQueryOperations>
  reconciliationProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'reconciliation');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, String, QQueryOperations>
  requestedModeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'requestedMode');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, int, QQueryOperations>
  retryCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'retryCount');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, int, QQueryOperations>
  serverIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'serverId');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, int, QQueryOperations>
  songsAddedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'songsAdded');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, int, QQueryOperations>
  songsFoundProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'songsFound');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, int, QQueryOperations>
  songsProcessedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'songsProcessed');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, int, QQueryOperations>
  songsRemovedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'songsRemoved');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, int, QQueryOperations>
  songsUpdatedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'songsUpdated');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, String, QQueryOperations>
  stageProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'stage');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, DateTime?, QQueryOperations>
  startedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'startedAt');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, String, QQueryOperations>
  statusProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'status');
    });
  }

  QueryBuilder<NetworkSyncHistoryEntity, String, QQueryOperations>
  triggerProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'trigger');
    });
  }
}
