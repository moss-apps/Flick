// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'network_sync_scope_entity.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetNetworkSyncScopeEntityCollection on Isar {
  IsarCollection<NetworkSyncScopeEntity> get networkSyncScopeEntitys =>
      this.collection();
}

const NetworkSyncScopeEntitySchema = CollectionSchema(
  name: r'NetworkSyncScopeEntity',
  id: -3503310012933281846,
  properties: {
    r'activeIsEntire': PropertySchema(
      id: 0,
      name: r'activeIsEntire',
      type: IsarType.bool,
    ),
    r'activeRootIds': PropertySchema(
      id: 1,
      name: r'activeRootIds',
      type: IsarType.stringList,
    ),
    r'hasPendingScope': PropertySchema(
      id: 2,
      name: r'hasPendingScope',
      type: IsarType.bool,
    ),
    r'pendingIsEntire': PropertySchema(
      id: 3,
      name: r'pendingIsEntire',
      type: IsarType.bool,
    ),
    r'pendingRootIds': PropertySchema(
      id: 4,
      name: r'pendingRootIds',
      type: IsarType.stringList,
    ),
    r'revision': PropertySchema(id: 5, name: r'revision', type: IsarType.long),
    r'serverId': PropertySchema(id: 6, name: r'serverId', type: IsarType.long),
    r'updatedAt': PropertySchema(
      id: 7,
      name: r'updatedAt',
      type: IsarType.dateTime,
    ),
  },

  estimateSize: _networkSyncScopeEntityEstimateSize,
  serialize: _networkSyncScopeEntitySerialize,
  deserialize: _networkSyncScopeEntityDeserialize,
  deserializeProp: _networkSyncScopeEntityDeserializeProp,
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

  getId: _networkSyncScopeEntityGetId,
  getLinks: _networkSyncScopeEntityGetLinks,
  attach: _networkSyncScopeEntityAttach,
  version: '3.3.2',
);

int _networkSyncScopeEntityEstimateSize(
  NetworkSyncScopeEntity object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.activeRootIds.length * 3;
  {
    for (var i = 0; i < object.activeRootIds.length; i++) {
      final value = object.activeRootIds[i];
      bytesCount += value.length * 3;
    }
  }
  bytesCount += 3 + object.pendingRootIds.length * 3;
  {
    for (var i = 0; i < object.pendingRootIds.length; i++) {
      final value = object.pendingRootIds[i];
      bytesCount += value.length * 3;
    }
  }
  return bytesCount;
}

void _networkSyncScopeEntitySerialize(
  NetworkSyncScopeEntity object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeBool(offsets[0], object.activeIsEntire);
  writer.writeStringList(offsets[1], object.activeRootIds);
  writer.writeBool(offsets[2], object.hasPendingScope);
  writer.writeBool(offsets[3], object.pendingIsEntire);
  writer.writeStringList(offsets[4], object.pendingRootIds);
  writer.writeLong(offsets[5], object.revision);
  writer.writeLong(offsets[6], object.serverId);
  writer.writeDateTime(offsets[7], object.updatedAt);
}

NetworkSyncScopeEntity _networkSyncScopeEntityDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = NetworkSyncScopeEntity();
  object.activeIsEntire = reader.readBool(offsets[0]);
  object.activeRootIds = reader.readStringList(offsets[1]) ?? [];
  object.hasPendingScope = reader.readBool(offsets[2]);
  object.id = id;
  object.pendingIsEntire = reader.readBool(offsets[3]);
  object.pendingRootIds = reader.readStringList(offsets[4]) ?? [];
  object.revision = reader.readLong(offsets[5]);
  object.serverId = reader.readLong(offsets[6]);
  object.updatedAt = reader.readDateTimeOrNull(offsets[7]);
  return object;
}

P _networkSyncScopeEntityDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readBool(offset)) as P;
    case 1:
      return (reader.readStringList(offset) ?? []) as P;
    case 2:
      return (reader.readBool(offset)) as P;
    case 3:
      return (reader.readBool(offset)) as P;
    case 4:
      return (reader.readStringList(offset) ?? []) as P;
    case 5:
      return (reader.readLong(offset)) as P;
    case 6:
      return (reader.readLong(offset)) as P;
    case 7:
      return (reader.readDateTimeOrNull(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _networkSyncScopeEntityGetId(NetworkSyncScopeEntity object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _networkSyncScopeEntityGetLinks(
  NetworkSyncScopeEntity object,
) {
  return [];
}

void _networkSyncScopeEntityAttach(
  IsarCollection<dynamic> col,
  Id id,
  NetworkSyncScopeEntity object,
) {
  object.id = id;
}

extension NetworkSyncScopeEntityByIndex
    on IsarCollection<NetworkSyncScopeEntity> {
  Future<NetworkSyncScopeEntity?> getByServerId(int serverId) {
    return getByIndex(r'serverId', [serverId]);
  }

  NetworkSyncScopeEntity? getByServerIdSync(int serverId) {
    return getByIndexSync(r'serverId', [serverId]);
  }

  Future<bool> deleteByServerId(int serverId) {
    return deleteByIndex(r'serverId', [serverId]);
  }

  bool deleteByServerIdSync(int serverId) {
    return deleteByIndexSync(r'serverId', [serverId]);
  }

  Future<List<NetworkSyncScopeEntity?>> getAllByServerId(
    List<int> serverIdValues,
  ) {
    final values = serverIdValues.map((e) => [e]).toList();
    return getAllByIndex(r'serverId', values);
  }

  List<NetworkSyncScopeEntity?> getAllByServerIdSync(List<int> serverIdValues) {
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

  Future<Id> putByServerId(NetworkSyncScopeEntity object) {
    return putByIndex(r'serverId', object);
  }

  Id putByServerIdSync(NetworkSyncScopeEntity object, {bool saveLinks = true}) {
    return putByIndexSync(r'serverId', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByServerId(List<NetworkSyncScopeEntity> objects) {
    return putAllByIndex(r'serverId', objects);
  }

  List<Id> putAllByServerIdSync(
    List<NetworkSyncScopeEntity> objects, {
    bool saveLinks = true,
  }) {
    return putAllByIndexSync(r'serverId', objects, saveLinks: saveLinks);
  }
}

extension NetworkSyncScopeEntityQueryWhereSort
    on QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QWhere> {
  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterWhere>
  anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterWhere>
  anyServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'serverId'),
      );
    });
  }
}

extension NetworkSyncScopeEntityQueryWhere
    on
        QueryBuilder<
          NetworkSyncScopeEntity,
          NetworkSyncScopeEntity,
          QWhereClause
        > {
  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterWhereClause
  >
  idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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

extension NetworkSyncScopeEntityQueryFilter
    on
        QueryBuilder<
          NetworkSyncScopeEntity,
          NetworkSyncScopeEntity,
          QFilterCondition
        > {
  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  activeIsEntireEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'activeIsEntire', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  activeRootIdsElementEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'activeRootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  activeRootIdsElementGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'activeRootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  activeRootIdsElementLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'activeRootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  activeRootIdsElementBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'activeRootIds',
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  activeRootIdsElementStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'activeRootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  activeRootIdsElementEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'activeRootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  activeRootIdsElementContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'activeRootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  activeRootIdsElementMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'activeRootIds',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  activeRootIdsElementIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'activeRootIds', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  activeRootIdsElementIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'activeRootIds', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  activeRootIdsLengthEqualTo(int length) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'activeRootIds', length, true, length, true);
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  activeRootIdsIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'activeRootIds', 0, true, 0, true);
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  activeRootIdsIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'activeRootIds', 0, false, 999999, true);
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  activeRootIdsLengthLessThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'activeRootIds', 0, true, length, include);
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  activeRootIdsLengthGreaterThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'activeRootIds', length, include, 999999, true);
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  activeRootIdsLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'activeRootIds',
        lower,
        includeLower,
        upper,
        includeUpper,
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  hasPendingScopeEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'hasPendingScope', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  pendingIsEntireEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'pendingIsEntire', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  pendingRootIdsElementEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'pendingRootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  pendingRootIdsElementGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'pendingRootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  pendingRootIdsElementLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'pendingRootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  pendingRootIdsElementBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'pendingRootIds',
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  pendingRootIdsElementStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'pendingRootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  pendingRootIdsElementEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'pendingRootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  pendingRootIdsElementContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'pendingRootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  pendingRootIdsElementMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'pendingRootIds',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  pendingRootIdsElementIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'pendingRootIds', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  pendingRootIdsElementIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'pendingRootIds', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  pendingRootIdsLengthEqualTo(int length) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'pendingRootIds', length, true, length, true);
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  pendingRootIdsIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'pendingRootIds', 0, true, 0, true);
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  pendingRootIdsIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'pendingRootIds', 0, false, 999999, true);
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  pendingRootIdsLengthLessThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'pendingRootIds', 0, true, length, include);
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  pendingRootIdsLengthGreaterThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'pendingRootIds', length, include, 999999, true);
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  pendingRootIdsLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'pendingRootIds',
        lower,
        includeLower,
        upper,
        includeUpper,
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  revisionEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'revision', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  revisionGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'revision',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  revisionLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'revision',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
    QAfterFilterCondition
  >
  revisionBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'revision',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
    NetworkSyncScopeEntity,
    NetworkSyncScopeEntity,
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
}

extension NetworkSyncScopeEntityQueryObject
    on
        QueryBuilder<
          NetworkSyncScopeEntity,
          NetworkSyncScopeEntity,
          QFilterCondition
        > {}

extension NetworkSyncScopeEntityQueryLinks
    on
        QueryBuilder<
          NetworkSyncScopeEntity,
          NetworkSyncScopeEntity,
          QFilterCondition
        > {}

extension NetworkSyncScopeEntityQuerySortBy
    on QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QSortBy> {
  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  sortByActiveIsEntire() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'activeIsEntire', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  sortByActiveIsEntireDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'activeIsEntire', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  sortByHasPendingScope() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'hasPendingScope', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  sortByHasPendingScopeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'hasPendingScope', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  sortByPendingIsEntire() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pendingIsEntire', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  sortByPendingIsEntireDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pendingIsEntire', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  sortByRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'revision', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  sortByRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'revision', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  sortByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  sortByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  sortByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  sortByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }
}

extension NetworkSyncScopeEntityQuerySortThenBy
    on
        QueryBuilder<
          NetworkSyncScopeEntity,
          NetworkSyncScopeEntity,
          QSortThenBy
        > {
  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  thenByActiveIsEntire() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'activeIsEntire', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  thenByActiveIsEntireDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'activeIsEntire', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  thenByHasPendingScope() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'hasPendingScope', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  thenByHasPendingScopeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'hasPendingScope', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  thenByPendingIsEntire() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pendingIsEntire', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  thenByPendingIsEntireDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pendingIsEntire', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  thenByRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'revision', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  thenByRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'revision', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  thenByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  thenByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  thenByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QAfterSortBy>
  thenByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }
}

extension NetworkSyncScopeEntityQueryWhereDistinct
    on QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QDistinct> {
  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QDistinct>
  distinctByActiveIsEntire() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'activeIsEntire');
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QDistinct>
  distinctByActiveRootIds() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'activeRootIds');
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QDistinct>
  distinctByHasPendingScope() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'hasPendingScope');
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QDistinct>
  distinctByPendingIsEntire() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'pendingIsEntire');
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QDistinct>
  distinctByPendingRootIds() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'pendingRootIds');
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QDistinct>
  distinctByRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'revision');
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QDistinct>
  distinctByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'serverId');
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, NetworkSyncScopeEntity, QDistinct>
  distinctByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'updatedAt');
    });
  }
}

extension NetworkSyncScopeEntityQueryProperty
    on
        QueryBuilder<
          NetworkSyncScopeEntity,
          NetworkSyncScopeEntity,
          QQueryProperty
        > {
  QueryBuilder<NetworkSyncScopeEntity, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, bool, QQueryOperations>
  activeIsEntireProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'activeIsEntire');
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, List<String>, QQueryOperations>
  activeRootIdsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'activeRootIds');
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, bool, QQueryOperations>
  hasPendingScopeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'hasPendingScope');
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, bool, QQueryOperations>
  pendingIsEntireProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'pendingIsEntire');
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, List<String>, QQueryOperations>
  pendingRootIdsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'pendingRootIds');
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, int, QQueryOperations>
  revisionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'revision');
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, int, QQueryOperations>
  serverIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'serverId');
    });
  }

  QueryBuilder<NetworkSyncScopeEntity, DateTime?, QQueryOperations>
  updatedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'updatedAt');
    });
  }
}
