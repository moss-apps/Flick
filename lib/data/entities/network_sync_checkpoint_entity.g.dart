// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'network_sync_checkpoint_entity.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetNetworkSyncCheckpointEntityCollection on Isar {
  IsarCollection<NetworkSyncCheckpointEntity>
  get networkSyncCheckpointEntitys => this.collection();
}

const NetworkSyncCheckpointEntitySchema = CollectionSchema(
  name: r'NetworkSyncCheckpointEntity',
  id: -4784444259250780857,
  properties: {
    r'complete': PropertySchema(id: 0, name: r'complete', type: IsarType.bool),
    r'configFingerprint': PropertySchema(
      id: 1,
      name: r'configFingerprint',
      type: IsarType.string,
    ),
    r'cursor': PropertySchema(id: 2, name: r'cursor', type: IsarType.string),
    r'generation': PropertySchema(
      id: 3,
      name: r'generation',
      type: IsarType.long,
    ),
    r'lastAttemptAt': PropertySchema(
      id: 4,
      name: r'lastAttemptAt',
      type: IsarType.dateTime,
    ),
    r'lastFailureCode': PropertySchema(
      id: 5,
      name: r'lastFailureCode',
      type: IsarType.string,
    ),
    r'lastSuccessfulSyncAt': PropertySchema(
      id: 6,
      name: r'lastSuccessfulSyncAt',
      type: IsarType.dateTime,
    ),
    r'protocol': PropertySchema(
      id: 7,
      name: r'protocol',
      type: IsarType.string,
    ),
    r'revision': PropertySchema(
      id: 8,
      name: r'revision',
      type: IsarType.string,
    ),
    r'serverId': PropertySchema(id: 9, name: r'serverId', type: IsarType.long),
    r'updatedAt': PropertySchema(
      id: 10,
      name: r'updatedAt',
      type: IsarType.dateTime,
    ),
    r'zeroGuardPending': PropertySchema(
      id: 11,
      name: r'zeroGuardPending',
      type: IsarType.bool,
    ),
  },

  estimateSize: _networkSyncCheckpointEntityEstimateSize,
  serialize: _networkSyncCheckpointEntitySerialize,
  deserialize: _networkSyncCheckpointEntityDeserialize,
  deserializeProp: _networkSyncCheckpointEntityDeserializeProp,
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

  getId: _networkSyncCheckpointEntityGetId,
  getLinks: _networkSyncCheckpointEntityGetLinks,
  attach: _networkSyncCheckpointEntityAttach,
  version: '3.3.2',
);

int _networkSyncCheckpointEntityEstimateSize(
  NetworkSyncCheckpointEntity object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.configFingerprint.length * 3;
  {
    final value = object.cursor;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.lastFailureCode;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.protocol.length * 3;
  {
    final value = object.revision;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  return bytesCount;
}

void _networkSyncCheckpointEntitySerialize(
  NetworkSyncCheckpointEntity object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeBool(offsets[0], object.complete);
  writer.writeString(offsets[1], object.configFingerprint);
  writer.writeString(offsets[2], object.cursor);
  writer.writeLong(offsets[3], object.generation);
  writer.writeDateTime(offsets[4], object.lastAttemptAt);
  writer.writeString(offsets[5], object.lastFailureCode);
  writer.writeDateTime(offsets[6], object.lastSuccessfulSyncAt);
  writer.writeString(offsets[7], object.protocol);
  writer.writeString(offsets[8], object.revision);
  writer.writeLong(offsets[9], object.serverId);
  writer.writeDateTime(offsets[10], object.updatedAt);
  writer.writeBool(offsets[11], object.zeroGuardPending);
}

NetworkSyncCheckpointEntity _networkSyncCheckpointEntityDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = NetworkSyncCheckpointEntity();
  object.complete = reader.readBool(offsets[0]);
  object.configFingerprint = reader.readString(offsets[1]);
  object.cursor = reader.readStringOrNull(offsets[2]);
  object.generation = reader.readLong(offsets[3]);
  object.id = id;
  object.lastAttemptAt = reader.readDateTimeOrNull(offsets[4]);
  object.lastFailureCode = reader.readStringOrNull(offsets[5]);
  object.lastSuccessfulSyncAt = reader.readDateTimeOrNull(offsets[6]);
  object.protocol = reader.readString(offsets[7]);
  object.revision = reader.readStringOrNull(offsets[8]);
  object.serverId = reader.readLong(offsets[9]);
  object.updatedAt = reader.readDateTimeOrNull(offsets[10]);
  object.zeroGuardPending = reader.readBool(offsets[11]);
  return object;
}

P _networkSyncCheckpointEntityDeserializeProp<P>(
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
      return (reader.readLong(offset)) as P;
    case 4:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 5:
      return (reader.readStringOrNull(offset)) as P;
    case 6:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 7:
      return (reader.readString(offset)) as P;
    case 8:
      return (reader.readStringOrNull(offset)) as P;
    case 9:
      return (reader.readLong(offset)) as P;
    case 10:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 11:
      return (reader.readBool(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _networkSyncCheckpointEntityGetId(NetworkSyncCheckpointEntity object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _networkSyncCheckpointEntityGetLinks(
  NetworkSyncCheckpointEntity object,
) {
  return [];
}

void _networkSyncCheckpointEntityAttach(
  IsarCollection<dynamic> col,
  Id id,
  NetworkSyncCheckpointEntity object,
) {
  object.id = id;
}

extension NetworkSyncCheckpointEntityByIndex
    on IsarCollection<NetworkSyncCheckpointEntity> {
  Future<NetworkSyncCheckpointEntity?> getByServerId(int serverId) {
    return getByIndex(r'serverId', [serverId]);
  }

  NetworkSyncCheckpointEntity? getByServerIdSync(int serverId) {
    return getByIndexSync(r'serverId', [serverId]);
  }

  Future<bool> deleteByServerId(int serverId) {
    return deleteByIndex(r'serverId', [serverId]);
  }

  bool deleteByServerIdSync(int serverId) {
    return deleteByIndexSync(r'serverId', [serverId]);
  }

  Future<List<NetworkSyncCheckpointEntity?>> getAllByServerId(
    List<int> serverIdValues,
  ) {
    final values = serverIdValues.map((e) => [e]).toList();
    return getAllByIndex(r'serverId', values);
  }

  List<NetworkSyncCheckpointEntity?> getAllByServerIdSync(
    List<int> serverIdValues,
  ) {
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

  Future<Id> putByServerId(NetworkSyncCheckpointEntity object) {
    return putByIndex(r'serverId', object);
  }

  Id putByServerIdSync(
    NetworkSyncCheckpointEntity object, {
    bool saveLinks = true,
  }) {
    return putByIndexSync(r'serverId', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByServerId(List<NetworkSyncCheckpointEntity> objects) {
    return putAllByIndex(r'serverId', objects);
  }

  List<Id> putAllByServerIdSync(
    List<NetworkSyncCheckpointEntity> objects, {
    bool saveLinks = true,
  }) {
    return putAllByIndexSync(r'serverId', objects, saveLinks: saveLinks);
  }
}

extension NetworkSyncCheckpointEntityQueryWhereSort
    on
        QueryBuilder<
          NetworkSyncCheckpointEntity,
          NetworkSyncCheckpointEntity,
          QWhere
        > {
  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterWhere
  >
  anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterWhere
  >
  anyServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'serverId'),
      );
    });
  }
}

extension NetworkSyncCheckpointEntityQueryWhere
    on
        QueryBuilder<
          NetworkSyncCheckpointEntity,
          NetworkSyncCheckpointEntity,
          QWhereClause
        > {
  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterWhereClause
  >
  idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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

extension NetworkSyncCheckpointEntityQueryFilter
    on
        QueryBuilder<
          NetworkSyncCheckpointEntity,
          NetworkSyncCheckpointEntity,
          QFilterCondition
        > {
  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  completeEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'complete', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  cursorIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'cursor'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  cursorIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'cursor'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  cursorEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'cursor',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  cursorGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'cursor',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  cursorLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'cursor',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  cursorBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'cursor',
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  cursorStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'cursor',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  cursorEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'cursor',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  cursorContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'cursor',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  cursorMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'cursor',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  cursorIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'cursor', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  cursorIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'cursor', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastAttemptAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'lastAttemptAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastAttemptAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'lastAttemptAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastAttemptAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'lastAttemptAt', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastAttemptAtGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'lastAttemptAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastAttemptAtLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'lastAttemptAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastAttemptAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'lastAttemptAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastFailureCodeIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'lastFailureCode'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastFailureCodeIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'lastFailureCode'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastFailureCodeEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'lastFailureCode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastFailureCodeGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'lastFailureCode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastFailureCodeLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'lastFailureCode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastFailureCodeBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'lastFailureCode',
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastFailureCodeStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'lastFailureCode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastFailureCodeEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'lastFailureCode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastFailureCodeContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'lastFailureCode',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastFailureCodeMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'lastFailureCode',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastFailureCodeIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'lastFailureCode', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastFailureCodeIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'lastFailureCode', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastSuccessfulSyncAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'lastSuccessfulSyncAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastSuccessfulSyncAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'lastSuccessfulSyncAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastSuccessfulSyncAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'lastSuccessfulSyncAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastSuccessfulSyncAtGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'lastSuccessfulSyncAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastSuccessfulSyncAtLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'lastSuccessfulSyncAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  lastSuccessfulSyncAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'lastSuccessfulSyncAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  revisionIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'revision'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  revisionIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'revision'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  revisionEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'revision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  revisionGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'revision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  revisionLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'revision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  revisionBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'revision',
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  revisionStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'revision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  revisionEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'revision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  revisionContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'revision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  revisionMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'revision',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  revisionIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'revision', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  revisionIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'revision', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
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
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterFilterCondition
  >
  zeroGuardPendingEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'zeroGuardPending', value: value),
      );
    });
  }
}

extension NetworkSyncCheckpointEntityQueryObject
    on
        QueryBuilder<
          NetworkSyncCheckpointEntity,
          NetworkSyncCheckpointEntity,
          QFilterCondition
        > {}

extension NetworkSyncCheckpointEntityQueryLinks
    on
        QueryBuilder<
          NetworkSyncCheckpointEntity,
          NetworkSyncCheckpointEntity,
          QFilterCondition
        > {}

extension NetworkSyncCheckpointEntityQuerySortBy
    on
        QueryBuilder<
          NetworkSyncCheckpointEntity,
          NetworkSyncCheckpointEntity,
          QSortBy
        > {
  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByComplete() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'complete', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByCompleteDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'complete', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByConfigFingerprint() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'configFingerprint', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByConfigFingerprintDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'configFingerprint', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByCursor() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cursor', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByCursorDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cursor', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'generation', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByGenerationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'generation', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByLastAttemptAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastAttemptAt', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByLastAttemptAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastAttemptAt', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByLastFailureCode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastFailureCode', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByLastFailureCodeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastFailureCode', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByLastSuccessfulSyncAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSuccessfulSyncAt', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByLastSuccessfulSyncAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSuccessfulSyncAt', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByProtocol() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByProtocolDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'revision', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'revision', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByZeroGuardPending() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zeroGuardPending', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  sortByZeroGuardPendingDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zeroGuardPending', Sort.desc);
    });
  }
}

extension NetworkSyncCheckpointEntityQuerySortThenBy
    on
        QueryBuilder<
          NetworkSyncCheckpointEntity,
          NetworkSyncCheckpointEntity,
          QSortThenBy
        > {
  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByComplete() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'complete', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByCompleteDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'complete', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByConfigFingerprint() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'configFingerprint', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByConfigFingerprintDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'configFingerprint', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByCursor() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cursor', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByCursorDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cursor', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'generation', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByGenerationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'generation', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByLastAttemptAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastAttemptAt', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByLastAttemptAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastAttemptAt', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByLastFailureCode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastFailureCode', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByLastFailureCodeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastFailureCode', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByLastSuccessfulSyncAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSuccessfulSyncAt', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByLastSuccessfulSyncAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSuccessfulSyncAt', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByProtocol() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByProtocolDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'protocol', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'revision', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'revision', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByZeroGuardPending() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zeroGuardPending', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QAfterSortBy
  >
  thenByZeroGuardPendingDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'zeroGuardPending', Sort.desc);
    });
  }
}

extension NetworkSyncCheckpointEntityQueryWhereDistinct
    on
        QueryBuilder<
          NetworkSyncCheckpointEntity,
          NetworkSyncCheckpointEntity,
          QDistinct
        > {
  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QDistinct
  >
  distinctByComplete() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'complete');
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QDistinct
  >
  distinctByConfigFingerprint({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'configFingerprint',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QDistinct
  >
  distinctByCursor({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'cursor', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QDistinct
  >
  distinctByGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'generation');
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QDistinct
  >
  distinctByLastAttemptAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastAttemptAt');
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QDistinct
  >
  distinctByLastFailureCode({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'lastFailureCode',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QDistinct
  >
  distinctByLastSuccessfulSyncAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastSuccessfulSyncAt');
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QDistinct
  >
  distinctByProtocol({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'protocol', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QDistinct
  >
  distinctByRevision({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'revision', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QDistinct
  >
  distinctByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'serverId');
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QDistinct
  >
  distinctByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'updatedAt');
    });
  }

  QueryBuilder<
    NetworkSyncCheckpointEntity,
    NetworkSyncCheckpointEntity,
    QDistinct
  >
  distinctByZeroGuardPending() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'zeroGuardPending');
    });
  }
}

extension NetworkSyncCheckpointEntityQueryProperty
    on
        QueryBuilder<
          NetworkSyncCheckpointEntity,
          NetworkSyncCheckpointEntity,
          QQueryProperty
        > {
  QueryBuilder<NetworkSyncCheckpointEntity, int, QQueryOperations>
  idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<NetworkSyncCheckpointEntity, bool, QQueryOperations>
  completeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'complete');
    });
  }

  QueryBuilder<NetworkSyncCheckpointEntity, String, QQueryOperations>
  configFingerprintProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'configFingerprint');
    });
  }

  QueryBuilder<NetworkSyncCheckpointEntity, String?, QQueryOperations>
  cursorProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'cursor');
    });
  }

  QueryBuilder<NetworkSyncCheckpointEntity, int, QQueryOperations>
  generationProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'generation');
    });
  }

  QueryBuilder<NetworkSyncCheckpointEntity, DateTime?, QQueryOperations>
  lastAttemptAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastAttemptAt');
    });
  }

  QueryBuilder<NetworkSyncCheckpointEntity, String?, QQueryOperations>
  lastFailureCodeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastFailureCode');
    });
  }

  QueryBuilder<NetworkSyncCheckpointEntity, DateTime?, QQueryOperations>
  lastSuccessfulSyncAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastSuccessfulSyncAt');
    });
  }

  QueryBuilder<NetworkSyncCheckpointEntity, String, QQueryOperations>
  protocolProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'protocol');
    });
  }

  QueryBuilder<NetworkSyncCheckpointEntity, String?, QQueryOperations>
  revisionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'revision');
    });
  }

  QueryBuilder<NetworkSyncCheckpointEntity, int, QQueryOperations>
  serverIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'serverId');
    });
  }

  QueryBuilder<NetworkSyncCheckpointEntity, DateTime?, QQueryOperations>
  updatedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'updatedAt');
    });
  }

  QueryBuilder<NetworkSyncCheckpointEntity, bool, QQueryOperations>
  zeroGuardPendingProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'zeroGuardPending');
    });
  }
}
