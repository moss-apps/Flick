// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'network_sync_entry_entity.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetNetworkSyncEntryEntityCollection on Isar {
  IsarCollection<NetworkSyncEntryEntity> get networkSyncEntryEntitys =>
      this.collection();
}

const NetworkSyncEntryEntitySchema = CollectionSchema(
  name: r'NetworkSyncEntryEntity',
  id: 593266144485019562,
  properties: {
    r'contentRevision': PropertySchema(
      id: 0,
      name: r'contentRevision',
      type: IsarType.string,
    ),
    r'generation': PropertySchema(
      id: 1,
      name: r'generation',
      type: IsarType.long,
    ),
    r'inventoryRevision': PropertySchema(
      id: 2,
      name: r'inventoryRevision',
      type: IsarType.string,
    ),
    r'metadataRevision': PropertySchema(
      id: 3,
      name: r'metadataRevision',
      type: IsarType.string,
    ),
    r'observedAt': PropertySchema(
      id: 4,
      name: r'observedAt',
      type: IsarType.dateTime,
    ),
    r'remoteId': PropertySchema(
      id: 5,
      name: r'remoteId',
      type: IsarType.string,
    ),
    r'rootIds': PropertySchema(
      id: 6,
      name: r'rootIds',
      type: IsarType.stringList,
    ),
    r'serverId': PropertySchema(id: 7, name: r'serverId', type: IsarType.long),
    r'userStateRevision': PropertySchema(
      id: 8,
      name: r'userStateRevision',
      type: IsarType.string,
    ),
  },

  estimateSize: _networkSyncEntryEntityEstimateSize,
  serialize: _networkSyncEntryEntitySerialize,
  deserialize: _networkSyncEntryEntityDeserialize,
  deserializeProp: _networkSyncEntryEntityDeserializeProp,
  idName: r'id',
  indexes: {
    r'serverId_remoteId': IndexSchema(
      id: 433624889969435222,
      name: r'serverId_remoteId',
      unique: true,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'serverId',
          type: IndexType.value,
          caseSensitive: false,
        ),
        IndexPropertySchema(
          name: r'remoteId',
          type: IndexType.hash,
          caseSensitive: true,
        ),
      ],
    ),
  },
  links: {},
  embeddedSchemas: {},

  getId: _networkSyncEntryEntityGetId,
  getLinks: _networkSyncEntryEntityGetLinks,
  attach: _networkSyncEntryEntityAttach,
  version: '3.3.2',
);

int _networkSyncEntryEntityEstimateSize(
  NetworkSyncEntryEntity object,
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
    final value = object.inventoryRevision;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.metadataRevision;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.remoteId.length * 3;
  bytesCount += 3 + object.rootIds.length * 3;
  {
    for (var i = 0; i < object.rootIds.length; i++) {
      final value = object.rootIds[i];
      bytesCount += value.length * 3;
    }
  }
  {
    final value = object.userStateRevision;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  return bytesCount;
}

void _networkSyncEntryEntitySerialize(
  NetworkSyncEntryEntity object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeString(offsets[0], object.contentRevision);
  writer.writeLong(offsets[1], object.generation);
  writer.writeString(offsets[2], object.inventoryRevision);
  writer.writeString(offsets[3], object.metadataRevision);
  writer.writeDateTime(offsets[4], object.observedAt);
  writer.writeString(offsets[5], object.remoteId);
  writer.writeStringList(offsets[6], object.rootIds);
  writer.writeLong(offsets[7], object.serverId);
  writer.writeString(offsets[8], object.userStateRevision);
}

NetworkSyncEntryEntity _networkSyncEntryEntityDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = NetworkSyncEntryEntity();
  object.contentRevision = reader.readStringOrNull(offsets[0]);
  object.generation = reader.readLong(offsets[1]);
  object.id = id;
  object.inventoryRevision = reader.readStringOrNull(offsets[2]);
  object.metadataRevision = reader.readStringOrNull(offsets[3]);
  object.observedAt = reader.readDateTimeOrNull(offsets[4]);
  object.remoteId = reader.readString(offsets[5]);
  object.rootIds = reader.readStringList(offsets[6]) ?? [];
  object.serverId = reader.readLong(offsets[7]);
  object.userStateRevision = reader.readStringOrNull(offsets[8]);
  return object;
}

P _networkSyncEntryEntityDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readStringOrNull(offset)) as P;
    case 1:
      return (reader.readLong(offset)) as P;
    case 2:
      return (reader.readStringOrNull(offset)) as P;
    case 3:
      return (reader.readStringOrNull(offset)) as P;
    case 4:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 5:
      return (reader.readString(offset)) as P;
    case 6:
      return (reader.readStringList(offset) ?? []) as P;
    case 7:
      return (reader.readLong(offset)) as P;
    case 8:
      return (reader.readStringOrNull(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _networkSyncEntryEntityGetId(NetworkSyncEntryEntity object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _networkSyncEntryEntityGetLinks(
  NetworkSyncEntryEntity object,
) {
  return [];
}

void _networkSyncEntryEntityAttach(
  IsarCollection<dynamic> col,
  Id id,
  NetworkSyncEntryEntity object,
) {
  object.id = id;
}

extension NetworkSyncEntryEntityByIndex
    on IsarCollection<NetworkSyncEntryEntity> {
  Future<NetworkSyncEntryEntity?> getByServerIdRemoteId(
    int serverId,
    String remoteId,
  ) {
    return getByIndex(r'serverId_remoteId', [serverId, remoteId]);
  }

  NetworkSyncEntryEntity? getByServerIdRemoteIdSync(
    int serverId,
    String remoteId,
  ) {
    return getByIndexSync(r'serverId_remoteId', [serverId, remoteId]);
  }

  Future<bool> deleteByServerIdRemoteId(int serverId, String remoteId) {
    return deleteByIndex(r'serverId_remoteId', [serverId, remoteId]);
  }

  bool deleteByServerIdRemoteIdSync(int serverId, String remoteId) {
    return deleteByIndexSync(r'serverId_remoteId', [serverId, remoteId]);
  }

  Future<List<NetworkSyncEntryEntity?>> getAllByServerIdRemoteId(
    List<int> serverIdValues,
    List<String> remoteIdValues,
  ) {
    final len = serverIdValues.length;
    assert(
      remoteIdValues.length == len,
      'All index values must have the same length',
    );
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([serverIdValues[i], remoteIdValues[i]]);
    }

    return getAllByIndex(r'serverId_remoteId', values);
  }

  List<NetworkSyncEntryEntity?> getAllByServerIdRemoteIdSync(
    List<int> serverIdValues,
    List<String> remoteIdValues,
  ) {
    final len = serverIdValues.length;
    assert(
      remoteIdValues.length == len,
      'All index values must have the same length',
    );
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([serverIdValues[i], remoteIdValues[i]]);
    }

    return getAllByIndexSync(r'serverId_remoteId', values);
  }

  Future<int> deleteAllByServerIdRemoteId(
    List<int> serverIdValues,
    List<String> remoteIdValues,
  ) {
    final len = serverIdValues.length;
    assert(
      remoteIdValues.length == len,
      'All index values must have the same length',
    );
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([serverIdValues[i], remoteIdValues[i]]);
    }

    return deleteAllByIndex(r'serverId_remoteId', values);
  }

  int deleteAllByServerIdRemoteIdSync(
    List<int> serverIdValues,
    List<String> remoteIdValues,
  ) {
    final len = serverIdValues.length;
    assert(
      remoteIdValues.length == len,
      'All index values must have the same length',
    );
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([serverIdValues[i], remoteIdValues[i]]);
    }

    return deleteAllByIndexSync(r'serverId_remoteId', values);
  }

  Future<Id> putByServerIdRemoteId(NetworkSyncEntryEntity object) {
    return putByIndex(r'serverId_remoteId', object);
  }

  Id putByServerIdRemoteIdSync(
    NetworkSyncEntryEntity object, {
    bool saveLinks = true,
  }) {
    return putByIndexSync(r'serverId_remoteId', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByServerIdRemoteId(
    List<NetworkSyncEntryEntity> objects,
  ) {
    return putAllByIndex(r'serverId_remoteId', objects);
  }

  List<Id> putAllByServerIdRemoteIdSync(
    List<NetworkSyncEntryEntity> objects, {
    bool saveLinks = true,
  }) {
    return putAllByIndexSync(
      r'serverId_remoteId',
      objects,
      saveLinks: saveLinks,
    );
  }
}

extension NetworkSyncEntryEntityQueryWhereSort
    on QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QWhere> {
  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterWhere>
  anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }
}

extension NetworkSyncEntryEntityQueryWhere
    on
        QueryBuilder<
          NetworkSyncEntryEntity,
          NetworkSyncEntryEntity,
          QWhereClause
        > {
  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterWhereClause
  >
  idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterWhereClause
  >
  serverIdEqualToAnyRemoteId(int serverId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(
          indexName: r'serverId_remoteId',
          value: [serverId],
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterWhereClause
  >
  serverIdNotEqualToAnyRemoteId(int serverId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId_remoteId',
                lower: [],
                upper: [serverId],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId_remoteId',
                lower: [serverId],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId_remoteId',
                lower: [serverId],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId_remoteId',
                lower: [],
                upper: [serverId],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterWhereClause
  >
  serverIdGreaterThanAnyRemoteId(int serverId, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'serverId_remoteId',
          lower: [serverId],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterWhereClause
  >
  serverIdLessThanAnyRemoteId(int serverId, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'serverId_remoteId',
          lower: [],
          upper: [serverId],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterWhereClause
  >
  serverIdBetweenAnyRemoteId(
    int lowerServerId,
    int upperServerId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'serverId_remoteId',
          lower: [lowerServerId],
          includeLower: includeLower,
          upper: [upperServerId],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterWhereClause
  >
  serverIdRemoteIdEqualTo(int serverId, String remoteId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(
          indexName: r'serverId_remoteId',
          value: [serverId, remoteId],
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterWhereClause
  >
  serverIdEqualToRemoteIdNotEqualTo(int serverId, String remoteId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId_remoteId',
                lower: [serverId],
                upper: [serverId, remoteId],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId_remoteId',
                lower: [serverId, remoteId],
                includeLower: false,
                upper: [serverId],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId_remoteId',
                lower: [serverId, remoteId],
                includeLower: false,
                upper: [serverId],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'serverId_remoteId',
                lower: [serverId],
                upper: [serverId, remoteId],
                includeUpper: false,
              ),
            );
      }
    });
  }
}

extension NetworkSyncEntryEntityQueryFilter
    on
        QueryBuilder<
          NetworkSyncEntryEntity,
          NetworkSyncEntryEntity,
          QFilterCondition
        > {
  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  inventoryRevisionIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'inventoryRevision'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  inventoryRevisionIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'inventoryRevision'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  inventoryRevisionEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'inventoryRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  inventoryRevisionGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'inventoryRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  inventoryRevisionLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'inventoryRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  inventoryRevisionBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'inventoryRevision',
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  inventoryRevisionStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'inventoryRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  inventoryRevisionEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'inventoryRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  inventoryRevisionContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'inventoryRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  inventoryRevisionMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'inventoryRevision',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  inventoryRevisionIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'inventoryRevision', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  inventoryRevisionIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'inventoryRevision', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  metadataRevisionIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'metadataRevision'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  metadataRevisionIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'metadataRevision'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  metadataRevisionEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'metadataRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  metadataRevisionGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'metadataRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  metadataRevisionLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'metadataRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  metadataRevisionBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'metadataRevision',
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  metadataRevisionStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'metadataRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  metadataRevisionEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'metadataRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  metadataRevisionContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'metadataRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  metadataRevisionMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'metadataRevision',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  metadataRevisionIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'metadataRevision', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  metadataRevisionIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'metadataRevision', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  observedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'observedAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  observedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'observedAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  observedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'observedAt', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  observedAtGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'observedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  observedAtLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'observedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  observedAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'observedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  rootIdsElementEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'rootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  rootIdsElementGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'rootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  rootIdsElementLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'rootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  rootIdsElementBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'rootIds',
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  rootIdsElementStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'rootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  rootIdsElementEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'rootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  rootIdsElementContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'rootIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  rootIdsElementMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'rootIds',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  rootIdsElementIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'rootIds', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  rootIdsElementIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'rootIds', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  rootIdsLengthEqualTo(int length) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'rootIds', length, true, length, true);
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  rootIdsIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'rootIds', 0, true, 0, true);
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  rootIdsIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'rootIds', 0, false, 999999, true);
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  rootIdsLengthLessThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'rootIds', 0, true, length, include);
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  rootIdsLengthGreaterThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'rootIds', length, include, 999999, true);
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  rootIdsLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'rootIds',
        lower,
        includeLower,
        upper,
        includeUpper,
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  userStateRevisionIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'userStateRevision'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  userStateRevisionIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'userStateRevision'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  userStateRevisionEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'userStateRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  userStateRevisionGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'userStateRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  userStateRevisionLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'userStateRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  userStateRevisionBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'userStateRevision',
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
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  userStateRevisionStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'userStateRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  userStateRevisionEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'userStateRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  userStateRevisionContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'userStateRevision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  userStateRevisionMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'userStateRevision',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  userStateRevisionIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'userStateRevision', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncEntryEntity,
    NetworkSyncEntryEntity,
    QAfterFilterCondition
  >
  userStateRevisionIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'userStateRevision', value: ''),
      );
    });
  }
}

extension NetworkSyncEntryEntityQueryObject
    on
        QueryBuilder<
          NetworkSyncEntryEntity,
          NetworkSyncEntryEntity,
          QFilterCondition
        > {}

extension NetworkSyncEntryEntityQueryLinks
    on
        QueryBuilder<
          NetworkSyncEntryEntity,
          NetworkSyncEntryEntity,
          QFilterCondition
        > {}

extension NetworkSyncEntryEntityQuerySortBy
    on QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QSortBy> {
  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  sortByContentRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'contentRevision', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  sortByContentRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'contentRevision', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  sortByGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'generation', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  sortByGenerationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'generation', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  sortByInventoryRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'inventoryRevision', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  sortByInventoryRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'inventoryRevision', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  sortByMetadataRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'metadataRevision', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  sortByMetadataRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'metadataRevision', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  sortByObservedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'observedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  sortByObservedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'observedAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  sortByRemoteId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  sortByRemoteIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  sortByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  sortByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  sortByUserStateRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userStateRevision', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  sortByUserStateRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userStateRevision', Sort.desc);
    });
  }
}

extension NetworkSyncEntryEntityQuerySortThenBy
    on
        QueryBuilder<
          NetworkSyncEntryEntity,
          NetworkSyncEntryEntity,
          QSortThenBy
        > {
  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenByContentRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'contentRevision', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenByContentRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'contentRevision', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenByGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'generation', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenByGenerationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'generation', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenByInventoryRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'inventoryRevision', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenByInventoryRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'inventoryRevision', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenByMetadataRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'metadataRevision', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenByMetadataRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'metadataRevision', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenByObservedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'observedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenByObservedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'observedAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenByRemoteId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenByRemoteIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenByUserStateRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userStateRevision', Sort.asc);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QAfterSortBy>
  thenByUserStateRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userStateRevision', Sort.desc);
    });
  }
}

extension NetworkSyncEntryEntityQueryWhereDistinct
    on QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QDistinct> {
  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QDistinct>
  distinctByContentRevision({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'contentRevision',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QDistinct>
  distinctByGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'generation');
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QDistinct>
  distinctByInventoryRevision({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'inventoryRevision',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QDistinct>
  distinctByMetadataRevision({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'metadataRevision',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QDistinct>
  distinctByObservedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'observedAt');
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QDistinct>
  distinctByRemoteId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'remoteId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QDistinct>
  distinctByRootIds() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'rootIds');
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QDistinct>
  distinctByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'serverId');
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, NetworkSyncEntryEntity, QDistinct>
  distinctByUserStateRevision({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'userStateRevision',
        caseSensitive: caseSensitive,
      );
    });
  }
}

extension NetworkSyncEntryEntityQueryProperty
    on
        QueryBuilder<
          NetworkSyncEntryEntity,
          NetworkSyncEntryEntity,
          QQueryProperty
        > {
  QueryBuilder<NetworkSyncEntryEntity, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, String?, QQueryOperations>
  contentRevisionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'contentRevision');
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, int, QQueryOperations>
  generationProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'generation');
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, String?, QQueryOperations>
  inventoryRevisionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'inventoryRevision');
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, String?, QQueryOperations>
  metadataRevisionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'metadataRevision');
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, DateTime?, QQueryOperations>
  observedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'observedAt');
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, String, QQueryOperations>
  remoteIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'remoteId');
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, List<String>, QQueryOperations>
  rootIdsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'rootIds');
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, int, QQueryOperations>
  serverIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'serverId');
    });
  }

  QueryBuilder<NetworkSyncEntryEntity, String?, QQueryOperations>
  userStateRevisionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'userStateRevision');
    });
  }
}
