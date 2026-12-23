// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'network_playlist_entity.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetNetworkPlaylistEntityCollection on Isar {
  IsarCollection<NetworkPlaylistEntity> get networkPlaylistEntitys =>
      this.collection();
}

const NetworkPlaylistEntitySchema = CollectionSchema(
  name: r'NetworkPlaylistEntity',
  id: 5634621209111599992,
  properties: {
    r'coverPath': PropertySchema(
      id: 0,
      name: r'coverPath',
      type: IsarType.string,
    ),
    r'createdAt': PropertySchema(
      id: 1,
      name: r'createdAt',
      type: IsarType.dateTime,
    ),
    r'name': PropertySchema(id: 2, name: r'name', type: IsarType.string),
    r'playlistId': PropertySchema(
      id: 3,
      name: r'playlistId',
      type: IsarType.string,
    ),
    r'remoteEntryIds': PropertySchema(
      id: 4,
      name: r'remoteEntryIds',
      type: IsarType.stringList,
    ),
    r'remoteId': PropertySchema(
      id: 5,
      name: r'remoteId',
      type: IsarType.string,
    ),
    r'serverId': PropertySchema(id: 6, name: r'serverId', type: IsarType.long),
    r'songAddedAtJson': PropertySchema(
      id: 7,
      name: r'songAddedAtJson',
      type: IsarType.string,
    ),
    r'songIds': PropertySchema(
      id: 8,
      name: r'songIds',
      type: IsarType.stringList,
    ),
    r'sourcePath': PropertySchema(
      id: 9,
      name: r'sourcePath',
      type: IsarType.string,
    ),
    r'updatedAt': PropertySchema(
      id: 10,
      name: r'updatedAt',
      type: IsarType.dateTime,
    ),
  },

  estimateSize: _networkPlaylistEntityEstimateSize,
  serialize: _networkPlaylistEntitySerialize,
  deserialize: _networkPlaylistEntityDeserialize,
  deserializeProp: _networkPlaylistEntityDeserializeProp,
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

  getId: _networkPlaylistEntityGetId,
  getLinks: _networkPlaylistEntityGetLinks,
  attach: _networkPlaylistEntityAttach,
  version: '3.3.2',
);

int _networkPlaylistEntityEstimateSize(
  NetworkPlaylistEntity object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  {
    final value = object.coverPath;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.name.length * 3;
  bytesCount += 3 + object.playlistId.length * 3;
  bytesCount += 3 + object.remoteEntryIds.length * 3;
  {
    for (var i = 0; i < object.remoteEntryIds.length; i++) {
      final value = object.remoteEntryIds[i];
      bytesCount += value.length * 3;
    }
  }
  bytesCount += 3 + object.remoteId.length * 3;
  {
    final value = object.songAddedAtJson;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.songIds.length * 3;
  {
    for (var i = 0; i < object.songIds.length; i++) {
      final value = object.songIds[i];
      bytesCount += value.length * 3;
    }
  }
  {
    final value = object.sourcePath;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  return bytesCount;
}

void _networkPlaylistEntitySerialize(
  NetworkPlaylistEntity object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeString(offsets[0], object.coverPath);
  writer.writeDateTime(offsets[1], object.createdAt);
  writer.writeString(offsets[2], object.name);
  writer.writeString(offsets[3], object.playlistId);
  writer.writeStringList(offsets[4], object.remoteEntryIds);
  writer.writeString(offsets[5], object.remoteId);
  writer.writeLong(offsets[6], object.serverId);
  writer.writeString(offsets[7], object.songAddedAtJson);
  writer.writeStringList(offsets[8], object.songIds);
  writer.writeString(offsets[9], object.sourcePath);
  writer.writeDateTime(offsets[10], object.updatedAt);
}

NetworkPlaylistEntity _networkPlaylistEntityDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = NetworkPlaylistEntity();
  object.coverPath = reader.readStringOrNull(offsets[0]);
  object.createdAt = reader.readDateTime(offsets[1]);
  object.id = id;
  object.name = reader.readString(offsets[2]);
  object.playlistId = reader.readString(offsets[3]);
  object.remoteEntryIds = reader.readStringList(offsets[4]) ?? [];
  object.remoteId = reader.readString(offsets[5]);
  object.serverId = reader.readLong(offsets[6]);
  object.songAddedAtJson = reader.readStringOrNull(offsets[7]);
  object.songIds = reader.readStringList(offsets[8]) ?? [];
  object.sourcePath = reader.readStringOrNull(offsets[9]);
  object.updatedAt = reader.readDateTimeOrNull(offsets[10]);
  return object;
}

P _networkPlaylistEntityDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readStringOrNull(offset)) as P;
    case 1:
      return (reader.readDateTime(offset)) as P;
    case 2:
      return (reader.readString(offset)) as P;
    case 3:
      return (reader.readString(offset)) as P;
    case 4:
      return (reader.readStringList(offset) ?? []) as P;
    case 5:
      return (reader.readString(offset)) as P;
    case 6:
      return (reader.readLong(offset)) as P;
    case 7:
      return (reader.readStringOrNull(offset)) as P;
    case 8:
      return (reader.readStringList(offset) ?? []) as P;
    case 9:
      return (reader.readStringOrNull(offset)) as P;
    case 10:
      return (reader.readDateTimeOrNull(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _networkPlaylistEntityGetId(NetworkPlaylistEntity object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _networkPlaylistEntityGetLinks(
  NetworkPlaylistEntity object,
) {
  return [];
}

void _networkPlaylistEntityAttach(
  IsarCollection<dynamic> col,
  Id id,
  NetworkPlaylistEntity object,
) {
  object.id = id;
}

extension NetworkPlaylistEntityByIndex
    on IsarCollection<NetworkPlaylistEntity> {
  Future<NetworkPlaylistEntity?> getByServerIdRemoteId(
    int serverId,
    String remoteId,
  ) {
    return getByIndex(r'serverId_remoteId', [serverId, remoteId]);
  }

  NetworkPlaylistEntity? getByServerIdRemoteIdSync(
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

  Future<List<NetworkPlaylistEntity?>> getAllByServerIdRemoteId(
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

  List<NetworkPlaylistEntity?> getAllByServerIdRemoteIdSync(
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

  Future<Id> putByServerIdRemoteId(NetworkPlaylistEntity object) {
    return putByIndex(r'serverId_remoteId', object);
  }

  Id putByServerIdRemoteIdSync(
    NetworkPlaylistEntity object, {
    bool saveLinks = true,
  }) {
    return putByIndexSync(r'serverId_remoteId', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByServerIdRemoteId(
    List<NetworkPlaylistEntity> objects,
  ) {
    return putAllByIndex(r'serverId_remoteId', objects);
  }

  List<Id> putAllByServerIdRemoteIdSync(
    List<NetworkPlaylistEntity> objects, {
    bool saveLinks = true,
  }) {
    return putAllByIndexSync(
      r'serverId_remoteId',
      objects,
      saveLinks: saveLinks,
    );
  }
}

extension NetworkPlaylistEntityQueryWhereSort
    on QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QWhere> {
  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterWhere>
  anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }
}

extension NetworkPlaylistEntityQueryWhere
    on
        QueryBuilder<
          NetworkPlaylistEntity,
          NetworkPlaylistEntity,
          QWhereClause
        > {
  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterWhereClause>
  idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterWhereClause>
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

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterWhereClause>
  idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterWhereClause>
  idLessThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterWhereClause>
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

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterWhereClause>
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

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterWhereClause>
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

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterWhereClause>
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

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterWhereClause>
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

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterWhereClause>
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

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterWhereClause>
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

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterWhereClause>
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

extension NetworkPlaylistEntityQueryFilter
    on
        QueryBuilder<
          NetworkPlaylistEntity,
          NetworkPlaylistEntity,
          QFilterCondition
        > {
  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  coverPathIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'coverPath'),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  coverPathIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'coverPath'),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  coverPathEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'coverPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  coverPathGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'coverPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  coverPathLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'coverPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  coverPathBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'coverPath',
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  coverPathStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'coverPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  coverPathEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'coverPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  coverPathContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'coverPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  coverPathMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'coverPath',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  coverPathIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'coverPath', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  coverPathIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'coverPath', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  nameEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  nameGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  nameLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  nameBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'name',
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  nameStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  nameEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  nameContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  nameMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'name',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  nameIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'name', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  nameIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'name', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  playlistIdEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'playlistId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  playlistIdGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'playlistId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  playlistIdLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'playlistId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  playlistIdBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'playlistId',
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  playlistIdStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'playlistId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  playlistIdEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'playlistId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  playlistIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'playlistId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  playlistIdMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'playlistId',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  playlistIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'playlistId', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  playlistIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'playlistId', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  remoteEntryIdsElementEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'remoteEntryIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  remoteEntryIdsElementGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'remoteEntryIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  remoteEntryIdsElementLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'remoteEntryIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  remoteEntryIdsElementBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'remoteEntryIds',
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  remoteEntryIdsElementStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'remoteEntryIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  remoteEntryIdsElementEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'remoteEntryIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  remoteEntryIdsElementContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'remoteEntryIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  remoteEntryIdsElementMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'remoteEntryIds',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  remoteEntryIdsElementIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'remoteEntryIds', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  remoteEntryIdsElementIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'remoteEntryIds', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  remoteEntryIdsLengthEqualTo(int length) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'remoteEntryIds', length, true, length, true);
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  remoteEntryIdsIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'remoteEntryIds', 0, true, 0, true);
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  remoteEntryIdsIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'remoteEntryIds', 0, false, 999999, true);
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  remoteEntryIdsLengthLessThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'remoteEntryIds', 0, true, length, include);
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  remoteEntryIdsLengthGreaterThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'remoteEntryIds', length, include, 999999, true);
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  remoteEntryIdsLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'remoteEntryIds',
        lower,
        includeLower,
        upper,
        includeUpper,
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songAddedAtJsonIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'songAddedAtJson'),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songAddedAtJsonIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'songAddedAtJson'),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songAddedAtJsonEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'songAddedAtJson',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songAddedAtJsonGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'songAddedAtJson',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songAddedAtJsonLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'songAddedAtJson',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songAddedAtJsonBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'songAddedAtJson',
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songAddedAtJsonStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'songAddedAtJson',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songAddedAtJsonEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'songAddedAtJson',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songAddedAtJsonContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'songAddedAtJson',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songAddedAtJsonMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'songAddedAtJson',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songAddedAtJsonIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'songAddedAtJson', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songAddedAtJsonIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'songAddedAtJson', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songIdsElementEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'songIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songIdsElementGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'songIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songIdsElementLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'songIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songIdsElementBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'songIds',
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songIdsElementStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'songIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songIdsElementEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'songIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songIdsElementContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'songIds',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songIdsElementMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'songIds',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songIdsElementIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'songIds', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songIdsElementIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'songIds', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songIdsLengthEqualTo(int length) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'songIds', length, true, length, true);
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songIdsIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'songIds', 0, true, 0, true);
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songIdsIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'songIds', 0, false, 999999, true);
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songIdsLengthLessThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'songIds', 0, true, length, include);
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songIdsLengthGreaterThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'songIds', length, include, 999999, true);
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  songIdsLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'songIds',
        lower,
        includeLower,
        upper,
        includeUpper,
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  sourcePathIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'sourcePath'),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  sourcePathIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'sourcePath'),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  sourcePathEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'sourcePath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  sourcePathGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'sourcePath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  sourcePathLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'sourcePath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  sourcePathBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'sourcePath',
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  sourcePathStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'sourcePath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  sourcePathEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'sourcePath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  sourcePathContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'sourcePath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  sourcePathMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'sourcePath',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  sourcePathIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'sourcePath', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
    QAfterFilterCondition
  >
  sourcePathIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'sourcePath', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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
    NetworkPlaylistEntity,
    NetworkPlaylistEntity,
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

extension NetworkPlaylistEntityQueryObject
    on
        QueryBuilder<
          NetworkPlaylistEntity,
          NetworkPlaylistEntity,
          QFilterCondition
        > {}

extension NetworkPlaylistEntityQueryLinks
    on
        QueryBuilder<
          NetworkPlaylistEntity,
          NetworkPlaylistEntity,
          QFilterCondition
        > {}

extension NetworkPlaylistEntityQuerySortBy
    on QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QSortBy> {
  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortByCoverPath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'coverPath', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortByCoverPathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'coverPath', Sort.desc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortByCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortByName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'name', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortByNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'name', Sort.desc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortByPlaylistId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'playlistId', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortByPlaylistIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'playlistId', Sort.desc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortByRemoteId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortByRemoteIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.desc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortBySongAddedAtJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songAddedAtJson', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortBySongAddedAtJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songAddedAtJson', Sort.desc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortBySourcePath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sourcePath', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortBySourcePathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sourcePath', Sort.desc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  sortByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }
}

extension NetworkPlaylistEntityQuerySortThenBy
    on QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QSortThenBy> {
  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenByCoverPath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'coverPath', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenByCoverPathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'coverPath', Sort.desc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenByCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.desc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenByName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'name', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenByNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'name', Sort.desc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenByPlaylistId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'playlistId', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenByPlaylistIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'playlistId', Sort.desc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenByRemoteId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenByRemoteIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.desc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenBySongAddedAtJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songAddedAtJson', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenBySongAddedAtJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'songAddedAtJson', Sort.desc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenBySourcePath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sourcePath', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenBySourcePathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sourcePath', Sort.desc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QAfterSortBy>
  thenByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }
}

extension NetworkPlaylistEntityQueryWhereDistinct
    on QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QDistinct> {
  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QDistinct>
  distinctByCoverPath({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'coverPath', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QDistinct>
  distinctByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'createdAt');
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QDistinct>
  distinctByName({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'name', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QDistinct>
  distinctByPlaylistId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'playlistId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QDistinct>
  distinctByRemoteEntryIds() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'remoteEntryIds');
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QDistinct>
  distinctByRemoteId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'remoteId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QDistinct>
  distinctByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'serverId');
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QDistinct>
  distinctBySongAddedAtJson({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'songAddedAtJson',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QDistinct>
  distinctBySongIds() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'songIds');
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QDistinct>
  distinctBySourcePath({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'sourcePath', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<NetworkPlaylistEntity, NetworkPlaylistEntity, QDistinct>
  distinctByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'updatedAt');
    });
  }
}

extension NetworkPlaylistEntityQueryProperty
    on
        QueryBuilder<
          NetworkPlaylistEntity,
          NetworkPlaylistEntity,
          QQueryProperty
        > {
  QueryBuilder<NetworkPlaylistEntity, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<NetworkPlaylistEntity, String?, QQueryOperations>
  coverPathProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'coverPath');
    });
  }

  QueryBuilder<NetworkPlaylistEntity, DateTime, QQueryOperations>
  createdAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'createdAt');
    });
  }

  QueryBuilder<NetworkPlaylistEntity, String, QQueryOperations> nameProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'name');
    });
  }

  QueryBuilder<NetworkPlaylistEntity, String, QQueryOperations>
  playlistIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'playlistId');
    });
  }

  QueryBuilder<NetworkPlaylistEntity, List<String>, QQueryOperations>
  remoteEntryIdsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'remoteEntryIds');
    });
  }

  QueryBuilder<NetworkPlaylistEntity, String, QQueryOperations>
  remoteIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'remoteId');
    });
  }

  QueryBuilder<NetworkPlaylistEntity, int, QQueryOperations>
  serverIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'serverId');
    });
  }

  QueryBuilder<NetworkPlaylistEntity, String?, QQueryOperations>
  songAddedAtJsonProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'songAddedAtJson');
    });
  }

  QueryBuilder<NetworkPlaylistEntity, List<String>, QQueryOperations>
  songIdsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'songIds');
    });
  }

  QueryBuilder<NetworkPlaylistEntity, String?, QQueryOperations>
  sourcePathProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'sourcePath');
    });
  }

  QueryBuilder<NetworkPlaylistEntity, DateTime?, QQueryOperations>
  updatedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'updatedAt');
    });
  }
}
