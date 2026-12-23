// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'offline_download_membership_entity.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetOfflineDownloadMembershipEntityCollection on Isar {
  IsarCollection<OfflineDownloadMembershipEntity>
  get offlineDownloadMembershipEntitys => this.collection();
}

const OfflineDownloadMembershipEntitySchema = CollectionSchema(
  name: r'OfflineDownloadMembershipEntity',
  id: -3914077969244072298,
  properties: {
    r'addedAt': PropertySchema(
      id: 0,
      name: r'addedAt',
      type: IsarType.dateTime,
    ),
    r'downloadKey': PropertySchema(
      id: 1,
      name: r'downloadKey',
      type: IsarType.string,
    ),
    r'identityKey': PropertySchema(
      id: 2,
      name: r'identityKey',
      type: IsarType.string,
    ),
    r'ownerKey': PropertySchema(
      id: 3,
      name: r'ownerKey',
      type: IsarType.string,
    ),
    r'serverId': PropertySchema(id: 4, name: r'serverId', type: IsarType.long),
  },

  estimateSize: _offlineDownloadMembershipEntityEstimateSize,
  serialize: _offlineDownloadMembershipEntitySerialize,
  deserialize: _offlineDownloadMembershipEntityDeserialize,
  deserializeProp: _offlineDownloadMembershipEntityDeserializeProp,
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
    r'ownerKey': IndexSchema(
      id: -688544438286220026,
      name: r'ownerKey',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'ownerKey',
          type: IndexType.hash,
          caseSensitive: true,
        ),
      ],
    ),
    r'downloadKey': IndexSchema(
      id: -3924819050589750973,
      name: r'downloadKey',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'downloadKey',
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

  getId: _offlineDownloadMembershipEntityGetId,
  getLinks: _offlineDownloadMembershipEntityGetLinks,
  attach: _offlineDownloadMembershipEntityAttach,
  version: '3.3.2',
);

int _offlineDownloadMembershipEntityEstimateSize(
  OfflineDownloadMembershipEntity object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.downloadKey.length * 3;
  bytesCount += 3 + object.identityKey.length * 3;
  bytesCount += 3 + object.ownerKey.length * 3;
  return bytesCount;
}

void _offlineDownloadMembershipEntitySerialize(
  OfflineDownloadMembershipEntity object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeDateTime(offsets[0], object.addedAt);
  writer.writeString(offsets[1], object.downloadKey);
  writer.writeString(offsets[2], object.identityKey);
  writer.writeString(offsets[3], object.ownerKey);
  writer.writeLong(offsets[4], object.serverId);
}

OfflineDownloadMembershipEntity _offlineDownloadMembershipEntityDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = OfflineDownloadMembershipEntity();
  object.addedAt = reader.readDateTime(offsets[0]);
  object.downloadKey = reader.readString(offsets[1]);
  object.id = id;
  object.identityKey = reader.readString(offsets[2]);
  object.ownerKey = reader.readString(offsets[3]);
  object.serverId = reader.readLong(offsets[4]);
  return object;
}

P _offlineDownloadMembershipEntityDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readDateTime(offset)) as P;
    case 1:
      return (reader.readString(offset)) as P;
    case 2:
      return (reader.readString(offset)) as P;
    case 3:
      return (reader.readString(offset)) as P;
    case 4:
      return (reader.readLong(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _offlineDownloadMembershipEntityGetId(
  OfflineDownloadMembershipEntity object,
) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _offlineDownloadMembershipEntityGetLinks(
  OfflineDownloadMembershipEntity object,
) {
  return [];
}

void _offlineDownloadMembershipEntityAttach(
  IsarCollection<dynamic> col,
  Id id,
  OfflineDownloadMembershipEntity object,
) {
  object.id = id;
}

extension OfflineDownloadMembershipEntityByIndex
    on IsarCollection<OfflineDownloadMembershipEntity> {
  Future<OfflineDownloadMembershipEntity?> getByIdentityKey(
    String identityKey,
  ) {
    return getByIndex(r'identityKey', [identityKey]);
  }

  OfflineDownloadMembershipEntity? getByIdentityKeySync(String identityKey) {
    return getByIndexSync(r'identityKey', [identityKey]);
  }

  Future<bool> deleteByIdentityKey(String identityKey) {
    return deleteByIndex(r'identityKey', [identityKey]);
  }

  bool deleteByIdentityKeySync(String identityKey) {
    return deleteByIndexSync(r'identityKey', [identityKey]);
  }

  Future<List<OfflineDownloadMembershipEntity?>> getAllByIdentityKey(
    List<String> identityKeyValues,
  ) {
    final values = identityKeyValues.map((e) => [e]).toList();
    return getAllByIndex(r'identityKey', values);
  }

  List<OfflineDownloadMembershipEntity?> getAllByIdentityKeySync(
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

  Future<Id> putByIdentityKey(OfflineDownloadMembershipEntity object) {
    return putByIndex(r'identityKey', object);
  }

  Id putByIdentityKeySync(
    OfflineDownloadMembershipEntity object, {
    bool saveLinks = true,
  }) {
    return putByIndexSync(r'identityKey', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByIdentityKey(
    List<OfflineDownloadMembershipEntity> objects,
  ) {
    return putAllByIndex(r'identityKey', objects);
  }

  List<Id> putAllByIdentityKeySync(
    List<OfflineDownloadMembershipEntity> objects, {
    bool saveLinks = true,
  }) {
    return putAllByIndexSync(r'identityKey', objects, saveLinks: saveLinks);
  }
}

extension OfflineDownloadMembershipEntityQueryWhereSort
    on
        QueryBuilder<
          OfflineDownloadMembershipEntity,
          OfflineDownloadMembershipEntity,
          QWhere
        > {
  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterWhere
  >
  anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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

extension OfflineDownloadMembershipEntityQueryWhere
    on
        QueryBuilder<
          OfflineDownloadMembershipEntity,
          OfflineDownloadMembershipEntity,
          QWhereClause
        > {
  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterWhereClause
  >
  idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterWhereClause
  >
  ownerKeyEqualTo(String ownerKey) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ownerKey', value: [ownerKey]),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterWhereClause
  >
  ownerKeyNotEqualTo(String ownerKey) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ownerKey',
                lower: [],
                upper: [ownerKey],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ownerKey',
                lower: [ownerKey],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ownerKey',
                lower: [ownerKey],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ownerKey',
                lower: [],
                upper: [ownerKey],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterWhereClause
  >
  downloadKeyEqualTo(String downloadKey) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(
          indexName: r'downloadKey',
          value: [downloadKey],
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterWhereClause
  >
  downloadKeyNotEqualTo(String downloadKey) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'downloadKey',
                lower: [],
                upper: [downloadKey],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'downloadKey',
                lower: [downloadKey],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'downloadKey',
                lower: [downloadKey],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'downloadKey',
                lower: [],
                upper: [downloadKey],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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

extension OfflineDownloadMembershipEntityQueryFilter
    on
        QueryBuilder<
          OfflineDownloadMembershipEntity,
          OfflineDownloadMembershipEntity,
          QFilterCondition
        > {
  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterFilterCondition
  >
  addedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'addedAt', value: value),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterFilterCondition
  >
  addedAtGreaterThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'addedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterFilterCondition
  >
  addedAtLessThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'addedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterFilterCondition
  >
  addedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'addedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterFilterCondition
  >
  downloadKeyEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'downloadKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterFilterCondition
  >
  downloadKeyGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'downloadKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterFilterCondition
  >
  downloadKeyLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'downloadKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterFilterCondition
  >
  downloadKeyBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'downloadKey',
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterFilterCondition
  >
  downloadKeyStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'downloadKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterFilterCondition
  >
  downloadKeyEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'downloadKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterFilterCondition
  >
  downloadKeyContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'downloadKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterFilterCondition
  >
  downloadKeyMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'downloadKey',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterFilterCondition
  >
  downloadKeyIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'downloadKey', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterFilterCondition
  >
  downloadKeyIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'downloadKey', value: ''),
      );
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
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
}

extension OfflineDownloadMembershipEntityQueryObject
    on
        QueryBuilder<
          OfflineDownloadMembershipEntity,
          OfflineDownloadMembershipEntity,
          QFilterCondition
        > {}

extension OfflineDownloadMembershipEntityQueryLinks
    on
        QueryBuilder<
          OfflineDownloadMembershipEntity,
          OfflineDownloadMembershipEntity,
          QFilterCondition
        > {}

extension OfflineDownloadMembershipEntityQuerySortBy
    on
        QueryBuilder<
          OfflineDownloadMembershipEntity,
          OfflineDownloadMembershipEntity,
          QSortBy
        > {
  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  sortByAddedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'addedAt', Sort.asc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  sortByAddedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'addedAt', Sort.desc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  sortByDownloadKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'downloadKey', Sort.asc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  sortByDownloadKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'downloadKey', Sort.desc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  sortByIdentityKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'identityKey', Sort.asc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  sortByIdentityKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'identityKey', Sort.desc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  sortByOwnerKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ownerKey', Sort.asc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  sortByOwnerKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ownerKey', Sort.desc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  sortByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  sortByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }
}

extension OfflineDownloadMembershipEntityQuerySortThenBy
    on
        QueryBuilder<
          OfflineDownloadMembershipEntity,
          OfflineDownloadMembershipEntity,
          QSortThenBy
        > {
  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  thenByAddedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'addedAt', Sort.asc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  thenByAddedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'addedAt', Sort.desc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  thenByDownloadKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'downloadKey', Sort.asc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  thenByDownloadKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'downloadKey', Sort.desc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  thenByIdentityKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'identityKey', Sort.asc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  thenByIdentityKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'identityKey', Sort.desc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  thenByOwnerKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ownerKey', Sort.asc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  thenByOwnerKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ownerKey', Sort.desc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  thenByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QAfterSortBy
  >
  thenByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }
}

extension OfflineDownloadMembershipEntityQueryWhereDistinct
    on
        QueryBuilder<
          OfflineDownloadMembershipEntity,
          OfflineDownloadMembershipEntity,
          QDistinct
        > {
  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QDistinct
  >
  distinctByAddedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'addedAt');
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QDistinct
  >
  distinctByDownloadKey({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'downloadKey', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QDistinct
  >
  distinctByIdentityKey({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'identityKey', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QDistinct
  >
  distinctByOwnerKey({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ownerKey', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<
    OfflineDownloadMembershipEntity,
    OfflineDownloadMembershipEntity,
    QDistinct
  >
  distinctByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'serverId');
    });
  }
}

extension OfflineDownloadMembershipEntityQueryProperty
    on
        QueryBuilder<
          OfflineDownloadMembershipEntity,
          OfflineDownloadMembershipEntity,
          QQueryProperty
        > {
  QueryBuilder<OfflineDownloadMembershipEntity, int, QQueryOperations>
  idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<OfflineDownloadMembershipEntity, DateTime, QQueryOperations>
  addedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'addedAt');
    });
  }

  QueryBuilder<OfflineDownloadMembershipEntity, String, QQueryOperations>
  downloadKeyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'downloadKey');
    });
  }

  QueryBuilder<OfflineDownloadMembershipEntity, String, QQueryOperations>
  identityKeyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'identityKey');
    });
  }

  QueryBuilder<OfflineDownloadMembershipEntity, String, QQueryOperations>
  ownerKeyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ownerKey');
    });
  }

  QueryBuilder<OfflineDownloadMembershipEntity, int, QQueryOperations>
  serverIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'serverId');
    });
  }
}
