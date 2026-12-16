// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scan_index_entity.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetScanRootEntityCollection on Isar {
  IsarCollection<ScanRootEntity> get scanRootEntitys => this.collection();
}

const ScanRootEntitySchema = CollectionSchema(
  name: r'ScanRootEntity',
  id: -5090289128761024682,
  properties: {
    r'complete': PropertySchema(id: 0, name: r'complete', type: IsarType.bool),
    r'filterSignature': PropertySchema(
      id: 1,
      name: r'filterSignature',
      type: IsarType.string,
    ),
    r'invalidatedAt': PropertySchema(
      id: 2,
      name: r'invalidatedAt',
      type: IsarType.dateTime,
    ),
    r'invalidationReason': PropertySchema(
      id: 3,
      name: r'invalidationReason',
      type: IsarType.string,
    ),
    r'lastCompletedAt': PropertySchema(
      id: 4,
      name: r'lastCompletedAt',
      type: IsarType.dateTime,
    ),
    r'lastCompletedGeneration': PropertySchema(
      id: 5,
      name: r'lastCompletedGeneration',
      type: IsarType.long,
    ),
    r'location': PropertySchema(
      id: 6,
      name: r'location',
      type: IsarType.string,
    ),
    r'permissionGrant': PropertySchema(
      id: 7,
      name: r'permissionGrant',
      type: IsarType.string,
    ),
    r'providerAuthority': PropertySchema(
      id: 8,
      name: r'providerAuthority',
      type: IsarType.string,
    ),
    r'providerVerified': PropertySchema(
      id: 9,
      name: r'providerVerified',
      type: IsarType.bool,
    ),
    r'providerVersion': PropertySchema(
      id: 10,
      name: r'providerVersion',
      type: IsarType.long,
    ),
    r'rootKey': PropertySchema(id: 11, name: r'rootKey', type: IsarType.string),
    r'sourceType': PropertySchema(
      id: 12,
      name: r'sourceType',
      type: IsarType.string,
    ),
    r'treeUri': PropertySchema(id: 13, name: r'treeUri', type: IsarType.string),
    r'volumeId': PropertySchema(
      id: 14,
      name: r'volumeId',
      type: IsarType.string,
    ),
  },

  estimateSize: _scanRootEntityEstimateSize,
  serialize: _scanRootEntitySerialize,
  deserialize: _scanRootEntityDeserialize,
  deserializeProp: _scanRootEntityDeserializeProp,
  idName: r'id',
  indexes: {
    r'rootKey': IndexSchema(
      id: 5117423623961858342,
      name: r'rootKey',
      unique: true,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'rootKey',
          type: IndexType.hash,
          caseSensitive: true,
        ),
      ],
    ),
  },
  links: {},
  embeddedSchemas: {},

  getId: _scanRootEntityGetId,
  getLinks: _scanRootEntityGetLinks,
  attach: _scanRootEntityAttach,
  version: '3.3.2',
);

int _scanRootEntityEstimateSize(
  ScanRootEntity object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  {
    final value = object.filterSignature;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.invalidationReason;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.location.length * 3;
  {
    final value = object.permissionGrant;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.providerAuthority;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.rootKey.length * 3;
  bytesCount += 3 + object.sourceType.length * 3;
  {
    final value = object.treeUri;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.volumeId;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  return bytesCount;
}

void _scanRootEntitySerialize(
  ScanRootEntity object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeBool(offsets[0], object.complete);
  writer.writeString(offsets[1], object.filterSignature);
  writer.writeDateTime(offsets[2], object.invalidatedAt);
  writer.writeString(offsets[3], object.invalidationReason);
  writer.writeDateTime(offsets[4], object.lastCompletedAt);
  writer.writeLong(offsets[5], object.lastCompletedGeneration);
  writer.writeString(offsets[6], object.location);
  writer.writeString(offsets[7], object.permissionGrant);
  writer.writeString(offsets[8], object.providerAuthority);
  writer.writeBool(offsets[9], object.providerVerified);
  writer.writeLong(offsets[10], object.providerVersion);
  writer.writeString(offsets[11], object.rootKey);
  writer.writeString(offsets[12], object.sourceType);
  writer.writeString(offsets[13], object.treeUri);
  writer.writeString(offsets[14], object.volumeId);
}

ScanRootEntity _scanRootEntityDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = ScanRootEntity();
  object.complete = reader.readBool(offsets[0]);
  object.filterSignature = reader.readStringOrNull(offsets[1]);
  object.id = id;
  object.invalidatedAt = reader.readDateTimeOrNull(offsets[2]);
  object.invalidationReason = reader.readStringOrNull(offsets[3]);
  object.lastCompletedAt = reader.readDateTimeOrNull(offsets[4]);
  object.lastCompletedGeneration = reader.readLong(offsets[5]);
  object.location = reader.readString(offsets[6]);
  object.permissionGrant = reader.readStringOrNull(offsets[7]);
  object.providerAuthority = reader.readStringOrNull(offsets[8]);
  object.providerVerified = reader.readBool(offsets[9]);
  object.providerVersion = reader.readLong(offsets[10]);
  object.rootKey = reader.readString(offsets[11]);
  object.sourceType = reader.readString(offsets[12]);
  object.treeUri = reader.readStringOrNull(offsets[13]);
  object.volumeId = reader.readStringOrNull(offsets[14]);
  return object;
}

P _scanRootEntityDeserializeProp<P>(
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
      return (reader.readDateTimeOrNull(offset)) as P;
    case 3:
      return (reader.readStringOrNull(offset)) as P;
    case 4:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 5:
      return (reader.readLong(offset)) as P;
    case 6:
      return (reader.readString(offset)) as P;
    case 7:
      return (reader.readStringOrNull(offset)) as P;
    case 8:
      return (reader.readStringOrNull(offset)) as P;
    case 9:
      return (reader.readBool(offset)) as P;
    case 10:
      return (reader.readLong(offset)) as P;
    case 11:
      return (reader.readString(offset)) as P;
    case 12:
      return (reader.readString(offset)) as P;
    case 13:
      return (reader.readStringOrNull(offset)) as P;
    case 14:
      return (reader.readStringOrNull(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _scanRootEntityGetId(ScanRootEntity object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _scanRootEntityGetLinks(ScanRootEntity object) {
  return [];
}

void _scanRootEntityAttach(
  IsarCollection<dynamic> col,
  Id id,
  ScanRootEntity object,
) {
  object.id = id;
}

extension ScanRootEntityByIndex on IsarCollection<ScanRootEntity> {
  Future<ScanRootEntity?> getByRootKey(String rootKey) {
    return getByIndex(r'rootKey', [rootKey]);
  }

  ScanRootEntity? getByRootKeySync(String rootKey) {
    return getByIndexSync(r'rootKey', [rootKey]);
  }

  Future<bool> deleteByRootKey(String rootKey) {
    return deleteByIndex(r'rootKey', [rootKey]);
  }

  bool deleteByRootKeySync(String rootKey) {
    return deleteByIndexSync(r'rootKey', [rootKey]);
  }

  Future<List<ScanRootEntity?>> getAllByRootKey(List<String> rootKeyValues) {
    final values = rootKeyValues.map((e) => [e]).toList();
    return getAllByIndex(r'rootKey', values);
  }

  List<ScanRootEntity?> getAllByRootKeySync(List<String> rootKeyValues) {
    final values = rootKeyValues.map((e) => [e]).toList();
    return getAllByIndexSync(r'rootKey', values);
  }

  Future<int> deleteAllByRootKey(List<String> rootKeyValues) {
    final values = rootKeyValues.map((e) => [e]).toList();
    return deleteAllByIndex(r'rootKey', values);
  }

  int deleteAllByRootKeySync(List<String> rootKeyValues) {
    final values = rootKeyValues.map((e) => [e]).toList();
    return deleteAllByIndexSync(r'rootKey', values);
  }

  Future<Id> putByRootKey(ScanRootEntity object) {
    return putByIndex(r'rootKey', object);
  }

  Id putByRootKeySync(ScanRootEntity object, {bool saveLinks = true}) {
    return putByIndexSync(r'rootKey', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByRootKey(List<ScanRootEntity> objects) {
    return putAllByIndex(r'rootKey', objects);
  }

  List<Id> putAllByRootKeySync(
    List<ScanRootEntity> objects, {
    bool saveLinks = true,
  }) {
    return putAllByIndexSync(r'rootKey', objects, saveLinks: saveLinks);
  }
}

extension ScanRootEntityQueryWhereSort
    on QueryBuilder<ScanRootEntity, ScanRootEntity, QWhere> {
  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }
}

extension ScanRootEntityQueryWhere
    on QueryBuilder<ScanRootEntity, ScanRootEntity, QWhereClause> {
  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterWhereClause> idEqualTo(
    Id id,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterWhereClause> idNotEqualTo(
    Id id,
  ) {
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

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterWhereClause> idGreaterThan(
    Id id, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterWhereClause> idLessThan(
    Id id, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterWhereClause> idBetween(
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

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterWhereClause>
  rootKeyEqualTo(String rootKey) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'rootKey', value: [rootKey]),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterWhereClause>
  rootKeyNotEqualTo(String rootKey) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'rootKey',
                lower: [],
                upper: [rootKey],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'rootKey',
                lower: [rootKey],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'rootKey',
                lower: [rootKey],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'rootKey',
                lower: [],
                upper: [rootKey],
                includeUpper: false,
              ),
            );
      }
    });
  }
}

extension ScanRootEntityQueryFilter
    on QueryBuilder<ScanRootEntity, ScanRootEntity, QFilterCondition> {
  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  completeEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'complete', value: value),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  filterSignatureIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'filterSignature'),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  filterSignatureIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'filterSignature'),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  filterSignatureEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'filterSignature',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  filterSignatureGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'filterSignature',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  filterSignatureLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'filterSignature',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  filterSignatureBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'filterSignature',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  filterSignatureStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'filterSignature',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  filterSignatureEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'filterSignature',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  filterSignatureContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'filterSignature',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  filterSignatureMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'filterSignature',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  filterSignatureIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'filterSignature', value: ''),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  filterSignatureIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'filterSignature', value: ''),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition> idEqualTo(
    Id value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'id', value: value),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition> idBetween(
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

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidatedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'invalidatedAt'),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidatedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'invalidatedAt'),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidatedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'invalidatedAt', value: value),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidatedAtGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'invalidatedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidatedAtLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'invalidatedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidatedAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'invalidatedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidationReasonIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'invalidationReason'),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidationReasonIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'invalidationReason'),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidationReasonEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'invalidationReason',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidationReasonGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'invalidationReason',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidationReasonLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'invalidationReason',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidationReasonBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'invalidationReason',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidationReasonStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'invalidationReason',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidationReasonEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'invalidationReason',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidationReasonContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'invalidationReason',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidationReasonMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'invalidationReason',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidationReasonIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'invalidationReason', value: ''),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  invalidationReasonIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'invalidationReason', value: ''),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  lastCompletedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'lastCompletedAt'),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  lastCompletedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'lastCompletedAt'),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  lastCompletedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'lastCompletedAt', value: value),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  lastCompletedAtGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'lastCompletedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  lastCompletedAtLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'lastCompletedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  lastCompletedAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'lastCompletedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  lastCompletedGenerationEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'lastCompletedGeneration',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  lastCompletedGenerationGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'lastCompletedGeneration',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  lastCompletedGenerationLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'lastCompletedGeneration',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  lastCompletedGenerationBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'lastCompletedGeneration',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  locationEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'location',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  locationGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'location',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  locationLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'location',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  locationBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'location',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  locationStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'location',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  locationEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'location',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  locationContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'location',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  locationMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'location',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  locationIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'location', value: ''),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  locationIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'location', value: ''),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  permissionGrantIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'permissionGrant'),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  permissionGrantIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'permissionGrant'),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  permissionGrantEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'permissionGrant',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  permissionGrantGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'permissionGrant',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  permissionGrantLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'permissionGrant',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  permissionGrantBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'permissionGrant',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  permissionGrantStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'permissionGrant',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  permissionGrantEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'permissionGrant',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  permissionGrantContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'permissionGrant',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  permissionGrantMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'permissionGrant',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  permissionGrantIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'permissionGrant', value: ''),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  permissionGrantIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'permissionGrant', value: ''),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  providerAuthorityIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'providerAuthority'),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  providerAuthorityIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'providerAuthority'),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  providerAuthorityEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'providerAuthority',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  providerAuthorityGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'providerAuthority',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  providerAuthorityLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'providerAuthority',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  providerAuthorityBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'providerAuthority',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  providerAuthorityStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'providerAuthority',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  providerAuthorityEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'providerAuthority',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  providerAuthorityContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'providerAuthority',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  providerAuthorityMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'providerAuthority',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  providerAuthorityIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'providerAuthority', value: ''),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  providerAuthorityIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'providerAuthority', value: ''),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  providerVerifiedEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'providerVerified', value: value),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  providerVersionEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'providerVersion', value: value),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  providerVersionGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'providerVersion',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  providerVersionLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'providerVersion',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  providerVersionBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'providerVersion',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  rootKeyEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'rootKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  rootKeyGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'rootKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  rootKeyLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'rootKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  rootKeyBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'rootKey',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  rootKeyStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'rootKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  rootKeyEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'rootKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  rootKeyContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'rootKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  rootKeyMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'rootKey',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  rootKeyIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'rootKey', value: ''),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  rootKeyIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'rootKey', value: ''),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  sourceTypeEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'sourceType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  sourceTypeGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'sourceType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  sourceTypeLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'sourceType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  sourceTypeBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'sourceType',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  sourceTypeStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'sourceType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  sourceTypeEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'sourceType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  sourceTypeContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'sourceType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  sourceTypeMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'sourceType',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  sourceTypeIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'sourceType', value: ''),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  sourceTypeIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'sourceType', value: ''),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  treeUriIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'treeUri'),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  treeUriIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'treeUri'),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  treeUriEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'treeUri',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  treeUriGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'treeUri',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  treeUriLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'treeUri',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  treeUriBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'treeUri',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  treeUriStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'treeUri',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  treeUriEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'treeUri',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  treeUriContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'treeUri',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  treeUriMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'treeUri',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  treeUriIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'treeUri', value: ''),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  treeUriIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'treeUri', value: ''),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  volumeIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'volumeId'),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  volumeIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'volumeId'),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  volumeIdEqualTo(String? value, {bool caseSensitive = true}) {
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

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  volumeIdGreaterThan(
    String? value, {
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

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  volumeIdLessThan(
    String? value, {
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

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  volumeIdBetween(
    String? lower,
    String? upper, {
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

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  volumeIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'volumeId', value: ''),
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterFilterCondition>
  volumeIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'volumeId', value: ''),
      );
    });
  }
}

extension ScanRootEntityQueryObject
    on QueryBuilder<ScanRootEntity, ScanRootEntity, QFilterCondition> {}

extension ScanRootEntityQueryLinks
    on QueryBuilder<ScanRootEntity, ScanRootEntity, QFilterCondition> {}

extension ScanRootEntityQuerySortBy
    on QueryBuilder<ScanRootEntity, ScanRootEntity, QSortBy> {
  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy> sortByComplete() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'complete', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByCompleteDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'complete', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByFilterSignature() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'filterSignature', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByFilterSignatureDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'filterSignature', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByInvalidatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'invalidatedAt', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByInvalidatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'invalidatedAt', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByInvalidationReason() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'invalidationReason', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByInvalidationReasonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'invalidationReason', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByLastCompletedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastCompletedAt', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByLastCompletedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastCompletedAt', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByLastCompletedGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastCompletedGeneration', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByLastCompletedGenerationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastCompletedGeneration', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy> sortByLocation() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'location', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByLocationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'location', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByPermissionGrant() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'permissionGrant', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByPermissionGrantDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'permissionGrant', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByProviderAuthority() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerAuthority', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByProviderAuthorityDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerAuthority', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByProviderVerified() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerVerified', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByProviderVerifiedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerVerified', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByProviderVersion() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerVersion', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByProviderVersionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerVersion', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy> sortByRootKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rootKey', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByRootKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rootKey', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortBySourceType() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sourceType', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortBySourceTypeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sourceType', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy> sortByTreeUri() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'treeUri', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByTreeUriDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'treeUri', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy> sortByVolumeId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'volumeId', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  sortByVolumeIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'volumeId', Sort.desc);
    });
  }
}

extension ScanRootEntityQuerySortThenBy
    on QueryBuilder<ScanRootEntity, ScanRootEntity, QSortThenBy> {
  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy> thenByComplete() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'complete', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByCompleteDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'complete', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByFilterSignature() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'filterSignature', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByFilterSignatureDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'filterSignature', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByInvalidatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'invalidatedAt', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByInvalidatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'invalidatedAt', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByInvalidationReason() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'invalidationReason', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByInvalidationReasonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'invalidationReason', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByLastCompletedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastCompletedAt', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByLastCompletedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastCompletedAt', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByLastCompletedGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastCompletedGeneration', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByLastCompletedGenerationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastCompletedGeneration', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy> thenByLocation() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'location', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByLocationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'location', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByPermissionGrant() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'permissionGrant', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByPermissionGrantDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'permissionGrant', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByProviderAuthority() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerAuthority', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByProviderAuthorityDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerAuthority', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByProviderVerified() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerVerified', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByProviderVerifiedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerVerified', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByProviderVersion() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerVersion', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByProviderVersionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerVersion', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy> thenByRootKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rootKey', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByRootKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rootKey', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenBySourceType() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sourceType', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenBySourceTypeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sourceType', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy> thenByTreeUri() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'treeUri', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByTreeUriDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'treeUri', Sort.desc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy> thenByVolumeId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'volumeId', Sort.asc);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QAfterSortBy>
  thenByVolumeIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'volumeId', Sort.desc);
    });
  }
}

extension ScanRootEntityQueryWhereDistinct
    on QueryBuilder<ScanRootEntity, ScanRootEntity, QDistinct> {
  QueryBuilder<ScanRootEntity, ScanRootEntity, QDistinct> distinctByComplete() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'complete');
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QDistinct>
  distinctByFilterSignature({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'filterSignature',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QDistinct>
  distinctByInvalidatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'invalidatedAt');
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QDistinct>
  distinctByInvalidationReason({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'invalidationReason',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QDistinct>
  distinctByLastCompletedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastCompletedAt');
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QDistinct>
  distinctByLastCompletedGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastCompletedGeneration');
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QDistinct> distinctByLocation({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'location', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QDistinct>
  distinctByPermissionGrant({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'permissionGrant',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QDistinct>
  distinctByProviderAuthority({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'providerAuthority',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QDistinct>
  distinctByProviderVerified() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'providerVerified');
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QDistinct>
  distinctByProviderVersion() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'providerVersion');
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QDistinct> distinctByRootKey({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'rootKey', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QDistinct> distinctBySourceType({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'sourceType', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QDistinct> distinctByTreeUri({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'treeUri', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ScanRootEntity, ScanRootEntity, QDistinct> distinctByVolumeId({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'volumeId', caseSensitive: caseSensitive);
    });
  }
}

extension ScanRootEntityQueryProperty
    on QueryBuilder<ScanRootEntity, ScanRootEntity, QQueryProperty> {
  QueryBuilder<ScanRootEntity, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<ScanRootEntity, bool, QQueryOperations> completeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'complete');
    });
  }

  QueryBuilder<ScanRootEntity, String?, QQueryOperations>
  filterSignatureProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'filterSignature');
    });
  }

  QueryBuilder<ScanRootEntity, DateTime?, QQueryOperations>
  invalidatedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'invalidatedAt');
    });
  }

  QueryBuilder<ScanRootEntity, String?, QQueryOperations>
  invalidationReasonProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'invalidationReason');
    });
  }

  QueryBuilder<ScanRootEntity, DateTime?, QQueryOperations>
  lastCompletedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastCompletedAt');
    });
  }

  QueryBuilder<ScanRootEntity, int, QQueryOperations>
  lastCompletedGenerationProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastCompletedGeneration');
    });
  }

  QueryBuilder<ScanRootEntity, String, QQueryOperations> locationProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'location');
    });
  }

  QueryBuilder<ScanRootEntity, String?, QQueryOperations>
  permissionGrantProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'permissionGrant');
    });
  }

  QueryBuilder<ScanRootEntity, String?, QQueryOperations>
  providerAuthorityProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'providerAuthority');
    });
  }

  QueryBuilder<ScanRootEntity, bool, QQueryOperations>
  providerVerifiedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'providerVerified');
    });
  }

  QueryBuilder<ScanRootEntity, int, QQueryOperations>
  providerVersionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'providerVersion');
    });
  }

  QueryBuilder<ScanRootEntity, String, QQueryOperations> rootKeyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'rootKey');
    });
  }

  QueryBuilder<ScanRootEntity, String, QQueryOperations> sourceTypeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'sourceType');
    });
  }

  QueryBuilder<ScanRootEntity, String?, QQueryOperations> treeUriProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'treeUri');
    });
  }

  QueryBuilder<ScanRootEntity, String?, QQueryOperations> volumeIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'volumeId');
    });
  }
}

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetScanDirectoryEntityCollection on Isar {
  IsarCollection<ScanDirectoryEntity> get scanDirectoryEntitys =>
      this.collection();
}

const ScanDirectoryEntitySchema = CollectionSchema(
  name: r'ScanDirectoryEntity',
  id: -7857272444747832459,
  properties: {
    r'complete': PropertySchema(id: 0, name: r'complete', type: IsarType.bool),
    r'documentId': PropertySchema(
      id: 1,
      name: r'documentId',
      type: IsarType.string,
    ),
    r'entryCount': PropertySchema(
      id: 2,
      name: r'entryCount',
      type: IsarType.long,
    ),
    r'lastModifiedMs': PropertySchema(
      id: 3,
      name: r'lastModifiedMs',
      type: IsarType.long,
    ),
    r'location': PropertySchema(
      id: 4,
      name: r'location',
      type: IsarType.string,
    ),
    r'observedAt': PropertySchema(
      id: 5,
      name: r'observedAt',
      type: IsarType.dateTime,
    ),
    r'parentPath': PropertySchema(
      id: 6,
      name: r'parentPath',
      type: IsarType.string,
    ),
    r'providerReportsStableTimestamp': PropertySchema(
      id: 7,
      name: r'providerReportsStableTimestamp',
      type: IsarType.bool,
    ),
    r'relativePath': PropertySchema(
      id: 8,
      name: r'relativePath',
      type: IsarType.string,
    ),
    r'rootKey': PropertySchema(id: 9, name: r'rootKey', type: IsarType.string),
    r'scanGeneration': PropertySchema(
      id: 10,
      name: r'scanGeneration',
      type: IsarType.long,
    ),
  },

  estimateSize: _scanDirectoryEntityEstimateSize,
  serialize: _scanDirectoryEntitySerialize,
  deserialize: _scanDirectoryEntityDeserialize,
  deserializeProp: _scanDirectoryEntityDeserializeProp,
  idName: r'id',
  indexes: {
    r'rootKey_relativePath': IndexSchema(
      id: -2451513945465224556,
      name: r'rootKey_relativePath',
      unique: true,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'rootKey',
          type: IndexType.hash,
          caseSensitive: true,
        ),
        IndexPropertySchema(
          name: r'relativePath',
          type: IndexType.hash,
          caseSensitive: true,
        ),
      ],
    ),
  },
  links: {},
  embeddedSchemas: {},

  getId: _scanDirectoryEntityGetId,
  getLinks: _scanDirectoryEntityGetLinks,
  attach: _scanDirectoryEntityAttach,
  version: '3.3.2',
);

int _scanDirectoryEntityEstimateSize(
  ScanDirectoryEntity object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  {
    final value = object.documentId;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.location;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.parentPath;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.relativePath.length * 3;
  bytesCount += 3 + object.rootKey.length * 3;
  return bytesCount;
}

void _scanDirectoryEntitySerialize(
  ScanDirectoryEntity object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeBool(offsets[0], object.complete);
  writer.writeString(offsets[1], object.documentId);
  writer.writeLong(offsets[2], object.entryCount);
  writer.writeLong(offsets[3], object.lastModifiedMs);
  writer.writeString(offsets[4], object.location);
  writer.writeDateTime(offsets[5], object.observedAt);
  writer.writeString(offsets[6], object.parentPath);
  writer.writeBool(offsets[7], object.providerReportsStableTimestamp);
  writer.writeString(offsets[8], object.relativePath);
  writer.writeString(offsets[9], object.rootKey);
  writer.writeLong(offsets[10], object.scanGeneration);
}

ScanDirectoryEntity _scanDirectoryEntityDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = ScanDirectoryEntity();
  object.complete = reader.readBool(offsets[0]);
  object.documentId = reader.readStringOrNull(offsets[1]);
  object.entryCount = reader.readLong(offsets[2]);
  object.id = id;
  object.lastModifiedMs = reader.readLongOrNull(offsets[3]);
  object.location = reader.readStringOrNull(offsets[4]);
  object.observedAt = reader.readDateTimeOrNull(offsets[5]);
  object.parentPath = reader.readStringOrNull(offsets[6]);
  object.providerReportsStableTimestamp = reader.readBool(offsets[7]);
  object.relativePath = reader.readString(offsets[8]);
  object.rootKey = reader.readString(offsets[9]);
  object.scanGeneration = reader.readLong(offsets[10]);
  return object;
}

P _scanDirectoryEntityDeserializeProp<P>(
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
      return (reader.readLong(offset)) as P;
    case 3:
      return (reader.readLongOrNull(offset)) as P;
    case 4:
      return (reader.readStringOrNull(offset)) as P;
    case 5:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 6:
      return (reader.readStringOrNull(offset)) as P;
    case 7:
      return (reader.readBool(offset)) as P;
    case 8:
      return (reader.readString(offset)) as P;
    case 9:
      return (reader.readString(offset)) as P;
    case 10:
      return (reader.readLong(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _scanDirectoryEntityGetId(ScanDirectoryEntity object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _scanDirectoryEntityGetLinks(
  ScanDirectoryEntity object,
) {
  return [];
}

void _scanDirectoryEntityAttach(
  IsarCollection<dynamic> col,
  Id id,
  ScanDirectoryEntity object,
) {
  object.id = id;
}

extension ScanDirectoryEntityByIndex on IsarCollection<ScanDirectoryEntity> {
  Future<ScanDirectoryEntity?> getByRootKeyRelativePath(
    String rootKey,
    String relativePath,
  ) {
    return getByIndex(r'rootKey_relativePath', [rootKey, relativePath]);
  }

  ScanDirectoryEntity? getByRootKeyRelativePathSync(
    String rootKey,
    String relativePath,
  ) {
    return getByIndexSync(r'rootKey_relativePath', [rootKey, relativePath]);
  }

  Future<bool> deleteByRootKeyRelativePath(
    String rootKey,
    String relativePath,
  ) {
    return deleteByIndex(r'rootKey_relativePath', [rootKey, relativePath]);
  }

  bool deleteByRootKeyRelativePathSync(String rootKey, String relativePath) {
    return deleteByIndexSync(r'rootKey_relativePath', [rootKey, relativePath]);
  }

  Future<List<ScanDirectoryEntity?>> getAllByRootKeyRelativePath(
    List<String> rootKeyValues,
    List<String> relativePathValues,
  ) {
    final len = rootKeyValues.length;
    assert(
      relativePathValues.length == len,
      'All index values must have the same length',
    );
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([rootKeyValues[i], relativePathValues[i]]);
    }

    return getAllByIndex(r'rootKey_relativePath', values);
  }

  List<ScanDirectoryEntity?> getAllByRootKeyRelativePathSync(
    List<String> rootKeyValues,
    List<String> relativePathValues,
  ) {
    final len = rootKeyValues.length;
    assert(
      relativePathValues.length == len,
      'All index values must have the same length',
    );
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([rootKeyValues[i], relativePathValues[i]]);
    }

    return getAllByIndexSync(r'rootKey_relativePath', values);
  }

  Future<int> deleteAllByRootKeyRelativePath(
    List<String> rootKeyValues,
    List<String> relativePathValues,
  ) {
    final len = rootKeyValues.length;
    assert(
      relativePathValues.length == len,
      'All index values must have the same length',
    );
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([rootKeyValues[i], relativePathValues[i]]);
    }

    return deleteAllByIndex(r'rootKey_relativePath', values);
  }

  int deleteAllByRootKeyRelativePathSync(
    List<String> rootKeyValues,
    List<String> relativePathValues,
  ) {
    final len = rootKeyValues.length;
    assert(
      relativePathValues.length == len,
      'All index values must have the same length',
    );
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([rootKeyValues[i], relativePathValues[i]]);
    }

    return deleteAllByIndexSync(r'rootKey_relativePath', values);
  }

  Future<Id> putByRootKeyRelativePath(ScanDirectoryEntity object) {
    return putByIndex(r'rootKey_relativePath', object);
  }

  Id putByRootKeyRelativePathSync(
    ScanDirectoryEntity object, {
    bool saveLinks = true,
  }) {
    return putByIndexSync(
      r'rootKey_relativePath',
      object,
      saveLinks: saveLinks,
    );
  }

  Future<List<Id>> putAllByRootKeyRelativePath(
    List<ScanDirectoryEntity> objects,
  ) {
    return putAllByIndex(r'rootKey_relativePath', objects);
  }

  List<Id> putAllByRootKeyRelativePathSync(
    List<ScanDirectoryEntity> objects, {
    bool saveLinks = true,
  }) {
    return putAllByIndexSync(
      r'rootKey_relativePath',
      objects,
      saveLinks: saveLinks,
    );
  }
}

extension ScanDirectoryEntityQueryWhereSort
    on QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QWhere> {
  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }
}

extension ScanDirectoryEntityQueryWhere
    on QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QWhereClause> {
  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterWhereClause>
  idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterWhereClause>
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

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterWhereClause>
  idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterWhereClause>
  idLessThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterWhereClause>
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

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterWhereClause>
  rootKeyEqualToAnyRelativePath(String rootKey) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(
          indexName: r'rootKey_relativePath',
          value: [rootKey],
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterWhereClause>
  rootKeyNotEqualToAnyRelativePath(String rootKey) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'rootKey_relativePath',
                lower: [],
                upper: [rootKey],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'rootKey_relativePath',
                lower: [rootKey],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'rootKey_relativePath',
                lower: [rootKey],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'rootKey_relativePath',
                lower: [],
                upper: [rootKey],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterWhereClause>
  rootKeyRelativePathEqualTo(String rootKey, String relativePath) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(
          indexName: r'rootKey_relativePath',
          value: [rootKey, relativePath],
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterWhereClause>
  rootKeyEqualToRelativePathNotEqualTo(String rootKey, String relativePath) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'rootKey_relativePath',
                lower: [rootKey],
                upper: [rootKey, relativePath],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'rootKey_relativePath',
                lower: [rootKey, relativePath],
                includeLower: false,
                upper: [rootKey],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'rootKey_relativePath',
                lower: [rootKey, relativePath],
                includeLower: false,
                upper: [rootKey],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'rootKey_relativePath',
                lower: [rootKey],
                upper: [rootKey, relativePath],
                includeUpper: false,
              ),
            );
      }
    });
  }
}

extension ScanDirectoryEntityQueryFilter
    on
        QueryBuilder<
          ScanDirectoryEntity,
          ScanDirectoryEntity,
          QFilterCondition
        > {
  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  completeEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'complete', value: value),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  documentIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'documentId'),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  documentIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'documentId'),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  documentIdEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'documentId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  documentIdGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'documentId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  documentIdLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'documentId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  documentIdBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'documentId',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  documentIdStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'documentId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  documentIdEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'documentId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  documentIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'documentId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  documentIdMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'documentId',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  documentIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'documentId', value: ''),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  documentIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'documentId', value: ''),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  entryCountEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'entryCount', value: value),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  entryCountGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'entryCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  entryCountLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'entryCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  entryCountBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'entryCount',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'id', value: value),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  lastModifiedMsIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'lastModifiedMs'),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  lastModifiedMsIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'lastModifiedMs'),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  lastModifiedMsEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'lastModifiedMs', value: value),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  lastModifiedMsGreaterThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'lastModifiedMs',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  lastModifiedMsLessThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'lastModifiedMs',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  lastModifiedMsBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'lastModifiedMs',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  locationIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'location'),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  locationIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'location'),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  locationEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'location',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  locationGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'location',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  locationLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'location',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  locationBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'location',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  locationStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'location',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  locationEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'location',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  locationContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'location',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  locationMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'location',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  locationIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'location', value: ''),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  locationIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'location', value: ''),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  observedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'observedAt'),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  observedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'observedAt'),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  observedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'observedAt', value: value),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  parentPathIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'parentPath'),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  parentPathIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'parentPath'),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  parentPathEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'parentPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  parentPathGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'parentPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  parentPathLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'parentPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  parentPathBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'parentPath',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  parentPathStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'parentPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  parentPathEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'parentPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  parentPathContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'parentPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  parentPathMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'parentPath',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  parentPathIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'parentPath', value: ''),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  parentPathIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'parentPath', value: ''),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  providerReportsStableTimestampEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'providerReportsStableTimestamp',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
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

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  relativePathIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'relativePath', value: ''),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  relativePathIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'relativePath', value: ''),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  rootKeyEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'rootKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  rootKeyGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'rootKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  rootKeyLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'rootKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  rootKeyBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'rootKey',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  rootKeyStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'rootKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  rootKeyEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'rootKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  rootKeyContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'rootKey',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  rootKeyMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'rootKey',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  rootKeyIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'rootKey', value: ''),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  rootKeyIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'rootKey', value: ''),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  scanGenerationEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'scanGeneration', value: value),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  scanGenerationGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'scanGeneration',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  scanGenerationLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'scanGeneration',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterFilterCondition>
  scanGenerationBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'scanGeneration',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }
}

extension ScanDirectoryEntityQueryObject
    on
        QueryBuilder<
          ScanDirectoryEntity,
          ScanDirectoryEntity,
          QFilterCondition
        > {}

extension ScanDirectoryEntityQueryLinks
    on
        QueryBuilder<
          ScanDirectoryEntity,
          ScanDirectoryEntity,
          QFilterCondition
        > {}

extension ScanDirectoryEntityQuerySortBy
    on QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QSortBy> {
  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByComplete() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'complete', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByCompleteDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'complete', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByDocumentId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'documentId', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByDocumentIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'documentId', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByEntryCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'entryCount', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByEntryCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'entryCount', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByLastModifiedMs() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastModifiedMs', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByLastModifiedMsDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastModifiedMs', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByLocation() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'location', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByLocationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'location', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByObservedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'observedAt', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByObservedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'observedAt', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByParentPath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'parentPath', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByParentPathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'parentPath', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByProviderReportsStableTimestamp() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerReportsStableTimestamp', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByProviderReportsStableTimestampDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerReportsStableTimestamp', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByRelativePath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'relativePath', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByRelativePathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'relativePath', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByRootKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rootKey', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByRootKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rootKey', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByScanGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'scanGeneration', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  sortByScanGenerationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'scanGeneration', Sort.desc);
    });
  }
}

extension ScanDirectoryEntityQuerySortThenBy
    on QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QSortThenBy> {
  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByComplete() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'complete', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByCompleteDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'complete', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByDocumentId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'documentId', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByDocumentIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'documentId', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByEntryCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'entryCount', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByEntryCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'entryCount', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByLastModifiedMs() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastModifiedMs', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByLastModifiedMsDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastModifiedMs', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByLocation() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'location', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByLocationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'location', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByObservedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'observedAt', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByObservedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'observedAt', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByParentPath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'parentPath', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByParentPathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'parentPath', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByProviderReportsStableTimestamp() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerReportsStableTimestamp', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByProviderReportsStableTimestampDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerReportsStableTimestamp', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByRelativePath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'relativePath', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByRelativePathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'relativePath', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByRootKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rootKey', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByRootKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rootKey', Sort.desc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByScanGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'scanGeneration', Sort.asc);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QAfterSortBy>
  thenByScanGenerationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'scanGeneration', Sort.desc);
    });
  }
}

extension ScanDirectoryEntityQueryWhereDistinct
    on QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QDistinct> {
  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QDistinct>
  distinctByComplete() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'complete');
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QDistinct>
  distinctByDocumentId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'documentId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QDistinct>
  distinctByEntryCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'entryCount');
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QDistinct>
  distinctByLastModifiedMs() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastModifiedMs');
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QDistinct>
  distinctByLocation({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'location', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QDistinct>
  distinctByObservedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'observedAt');
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QDistinct>
  distinctByParentPath({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'parentPath', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QDistinct>
  distinctByProviderReportsStableTimestamp() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'providerReportsStableTimestamp');
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QDistinct>
  distinctByRelativePath({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'relativePath', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QDistinct>
  distinctByRootKey({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'rootKey', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QDistinct>
  distinctByScanGeneration() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'scanGeneration');
    });
  }
}

extension ScanDirectoryEntityQueryProperty
    on QueryBuilder<ScanDirectoryEntity, ScanDirectoryEntity, QQueryProperty> {
  QueryBuilder<ScanDirectoryEntity, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<ScanDirectoryEntity, bool, QQueryOperations> completeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'complete');
    });
  }

  QueryBuilder<ScanDirectoryEntity, String?, QQueryOperations>
  documentIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'documentId');
    });
  }

  QueryBuilder<ScanDirectoryEntity, int, QQueryOperations>
  entryCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'entryCount');
    });
  }

  QueryBuilder<ScanDirectoryEntity, int?, QQueryOperations>
  lastModifiedMsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastModifiedMs');
    });
  }

  QueryBuilder<ScanDirectoryEntity, String?, QQueryOperations>
  locationProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'location');
    });
  }

  QueryBuilder<ScanDirectoryEntity, DateTime?, QQueryOperations>
  observedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'observedAt');
    });
  }

  QueryBuilder<ScanDirectoryEntity, String?, QQueryOperations>
  parentPathProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'parentPath');
    });
  }

  QueryBuilder<ScanDirectoryEntity, bool, QQueryOperations>
  providerReportsStableTimestampProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'providerReportsStableTimestamp');
    });
  }

  QueryBuilder<ScanDirectoryEntity, String, QQueryOperations>
  relativePathProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'relativePath');
    });
  }

  QueryBuilder<ScanDirectoryEntity, String, QQueryOperations>
  rootKeyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'rootKey');
    });
  }

  QueryBuilder<ScanDirectoryEntity, int, QQueryOperations>
  scanGenerationProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'scanGeneration');
    });
  }
}
