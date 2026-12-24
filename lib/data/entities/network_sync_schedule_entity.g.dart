// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'network_sync_schedule_entity.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetNetworkSyncScheduleEntityCollection on Isar {
  IsarCollection<NetworkSyncScheduleEntity> get networkSyncScheduleEntitys =>
      this.collection();
}

const NetworkSyncScheduleEntitySchema = CollectionSchema(
  name: r'NetworkSyncScheduleEntity',
  id: -1023243897841295712,
  properties: {
    r'consecutiveFailures': PropertySchema(
      id: 0,
      name: r'consecutiveFailures',
      type: IsarType.long,
    ),
    r'enabled': PropertySchema(id: 1, name: r'enabled', type: IsarType.bool),
    r'intervalHours': PropertySchema(
      id: 2,
      name: r'intervalHours',
      type: IsarType.long,
    ),
    r'lastScheduledAttemptAt': PropertySchema(
      id: 3,
      name: r'lastScheduledAttemptAt',
      type: IsarType.dateTime,
    ),
    r'nextEligibleAt': PropertySchema(
      id: 4,
      name: r'nextEligibleAt',
      type: IsarType.dateTime,
    ),
    r'requiresCharging': PropertySchema(
      id: 5,
      name: r'requiresCharging',
      type: IsarType.bool,
    ),
    r'serverId': PropertySchema(id: 6, name: r'serverId', type: IsarType.long),
    r'suspensionReason': PropertySchema(
      id: 7,
      name: r'suspensionReason',
      type: IsarType.string,
    ),
    r'updatedAt': PropertySchema(
      id: 8,
      name: r'updatedAt',
      type: IsarType.dateTime,
    ),
    r'wifiOnly': PropertySchema(id: 9, name: r'wifiOnly', type: IsarType.bool),
  },

  estimateSize: _networkSyncScheduleEntityEstimateSize,
  serialize: _networkSyncScheduleEntitySerialize,
  deserialize: _networkSyncScheduleEntityDeserialize,
  deserializeProp: _networkSyncScheduleEntityDeserializeProp,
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

  getId: _networkSyncScheduleEntityGetId,
  getLinks: _networkSyncScheduleEntityGetLinks,
  attach: _networkSyncScheduleEntityAttach,
  version: '3.3.2',
);

int _networkSyncScheduleEntityEstimateSize(
  NetworkSyncScheduleEntity object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  {
    final value = object.suspensionReason;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  return bytesCount;
}

void _networkSyncScheduleEntitySerialize(
  NetworkSyncScheduleEntity object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeLong(offsets[0], object.consecutiveFailures);
  writer.writeBool(offsets[1], object.enabled);
  writer.writeLong(offsets[2], object.intervalHours);
  writer.writeDateTime(offsets[3], object.lastScheduledAttemptAt);
  writer.writeDateTime(offsets[4], object.nextEligibleAt);
  writer.writeBool(offsets[5], object.requiresCharging);
  writer.writeLong(offsets[6], object.serverId);
  writer.writeString(offsets[7], object.suspensionReason);
  writer.writeDateTime(offsets[8], object.updatedAt);
  writer.writeBool(offsets[9], object.wifiOnly);
}

NetworkSyncScheduleEntity _networkSyncScheduleEntityDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = NetworkSyncScheduleEntity();
  object.consecutiveFailures = reader.readLong(offsets[0]);
  object.enabled = reader.readBool(offsets[1]);
  object.id = id;
  object.intervalHours = reader.readLong(offsets[2]);
  object.lastScheduledAttemptAt = reader.readDateTimeOrNull(offsets[3]);
  object.nextEligibleAt = reader.readDateTimeOrNull(offsets[4]);
  object.requiresCharging = reader.readBool(offsets[5]);
  object.serverId = reader.readLong(offsets[6]);
  object.suspensionReason = reader.readStringOrNull(offsets[7]);
  object.updatedAt = reader.readDateTimeOrNull(offsets[8]);
  object.wifiOnly = reader.readBool(offsets[9]);
  return object;
}

P _networkSyncScheduleEntityDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readLong(offset)) as P;
    case 1:
      return (reader.readBool(offset)) as P;
    case 2:
      return (reader.readLong(offset)) as P;
    case 3:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 4:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 5:
      return (reader.readBool(offset)) as P;
    case 6:
      return (reader.readLong(offset)) as P;
    case 7:
      return (reader.readStringOrNull(offset)) as P;
    case 8:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 9:
      return (reader.readBool(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _networkSyncScheduleEntityGetId(NetworkSyncScheduleEntity object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _networkSyncScheduleEntityGetLinks(
  NetworkSyncScheduleEntity object,
) {
  return [];
}

void _networkSyncScheduleEntityAttach(
  IsarCollection<dynamic> col,
  Id id,
  NetworkSyncScheduleEntity object,
) {
  object.id = id;
}

extension NetworkSyncScheduleEntityByIndex
    on IsarCollection<NetworkSyncScheduleEntity> {
  Future<NetworkSyncScheduleEntity?> getByServerId(int serverId) {
    return getByIndex(r'serverId', [serverId]);
  }

  NetworkSyncScheduleEntity? getByServerIdSync(int serverId) {
    return getByIndexSync(r'serverId', [serverId]);
  }

  Future<bool> deleteByServerId(int serverId) {
    return deleteByIndex(r'serverId', [serverId]);
  }

  bool deleteByServerIdSync(int serverId) {
    return deleteByIndexSync(r'serverId', [serverId]);
  }

  Future<List<NetworkSyncScheduleEntity?>> getAllByServerId(
    List<int> serverIdValues,
  ) {
    final values = serverIdValues.map((e) => [e]).toList();
    return getAllByIndex(r'serverId', values);
  }

  List<NetworkSyncScheduleEntity?> getAllByServerIdSync(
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

  Future<Id> putByServerId(NetworkSyncScheduleEntity object) {
    return putByIndex(r'serverId', object);
  }

  Id putByServerIdSync(
    NetworkSyncScheduleEntity object, {
    bool saveLinks = true,
  }) {
    return putByIndexSync(r'serverId', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByServerId(List<NetworkSyncScheduleEntity> objects) {
    return putAllByIndex(r'serverId', objects);
  }

  List<Id> putAllByServerIdSync(
    List<NetworkSyncScheduleEntity> objects, {
    bool saveLinks = true,
  }) {
    return putAllByIndexSync(r'serverId', objects, saveLinks: saveLinks);
  }
}

extension NetworkSyncScheduleEntityQueryWhereSort
    on
        QueryBuilder<
          NetworkSyncScheduleEntity,
          NetworkSyncScheduleEntity,
          QWhere
        > {
  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterWhere
  >
  anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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

extension NetworkSyncScheduleEntityQueryWhere
    on
        QueryBuilder<
          NetworkSyncScheduleEntity,
          NetworkSyncScheduleEntity,
          QWhereClause
        > {
  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterWhereClause
  >
  idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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

extension NetworkSyncScheduleEntityQueryFilter
    on
        QueryBuilder<
          NetworkSyncScheduleEntity,
          NetworkSyncScheduleEntity,
          QFilterCondition
        > {
  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  consecutiveFailuresEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'consecutiveFailures', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  consecutiveFailuresGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'consecutiveFailures',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  consecutiveFailuresLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'consecutiveFailures',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  consecutiveFailuresBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'consecutiveFailures',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  enabledEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'enabled', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  intervalHoursEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'intervalHours', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  intervalHoursGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'intervalHours',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  intervalHoursLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'intervalHours',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  intervalHoursBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'intervalHours',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  lastScheduledAttemptAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'lastScheduledAttemptAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  lastScheduledAttemptAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'lastScheduledAttemptAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  lastScheduledAttemptAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'lastScheduledAttemptAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  lastScheduledAttemptAtGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'lastScheduledAttemptAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  lastScheduledAttemptAtLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'lastScheduledAttemptAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  lastScheduledAttemptAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'lastScheduledAttemptAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  nextEligibleAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'nextEligibleAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  nextEligibleAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'nextEligibleAt'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  nextEligibleAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'nextEligibleAt', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  nextEligibleAtGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'nextEligibleAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  nextEligibleAtLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'nextEligibleAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  nextEligibleAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'nextEligibleAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  requiresChargingEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'requiresCharging', value: value),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  suspensionReasonIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'suspensionReason'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  suspensionReasonIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'suspensionReason'),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  suspensionReasonEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'suspensionReason',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  suspensionReasonGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'suspensionReason',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  suspensionReasonLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'suspensionReason',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  suspensionReasonBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'suspensionReason',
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  suspensionReasonStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'suspensionReason',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  suspensionReasonEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'suspensionReason',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  suspensionReasonContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'suspensionReason',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  suspensionReasonMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'suspensionReason',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  suspensionReasonIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'suspensionReason', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  suspensionReasonIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'suspensionReason', value: ''),
      );
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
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
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterFilterCondition
  >
  wifiOnlyEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'wifiOnly', value: value),
      );
    });
  }
}

extension NetworkSyncScheduleEntityQueryObject
    on
        QueryBuilder<
          NetworkSyncScheduleEntity,
          NetworkSyncScheduleEntity,
          QFilterCondition
        > {}

extension NetworkSyncScheduleEntityQueryLinks
    on
        QueryBuilder<
          NetworkSyncScheduleEntity,
          NetworkSyncScheduleEntity,
          QFilterCondition
        > {}

extension NetworkSyncScheduleEntityQuerySortBy
    on
        QueryBuilder<
          NetworkSyncScheduleEntity,
          NetworkSyncScheduleEntity,
          QSortBy
        > {
  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByConsecutiveFailures() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'consecutiveFailures', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByConsecutiveFailuresDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'consecutiveFailures', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'enabled', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'enabled', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByIntervalHours() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'intervalHours', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByIntervalHoursDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'intervalHours', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByLastScheduledAttemptAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastScheduledAttemptAt', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByLastScheduledAttemptAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastScheduledAttemptAt', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByNextEligibleAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nextEligibleAt', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByNextEligibleAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nextEligibleAt', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByRequiresCharging() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'requiresCharging', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByRequiresChargingDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'requiresCharging', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortBySuspensionReason() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'suspensionReason', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortBySuspensionReasonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'suspensionReason', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByWifiOnly() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'wifiOnly', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  sortByWifiOnlyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'wifiOnly', Sort.desc);
    });
  }
}

extension NetworkSyncScheduleEntityQuerySortThenBy
    on
        QueryBuilder<
          NetworkSyncScheduleEntity,
          NetworkSyncScheduleEntity,
          QSortThenBy
        > {
  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByConsecutiveFailures() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'consecutiveFailures', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByConsecutiveFailuresDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'consecutiveFailures', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'enabled', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'enabled', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByIntervalHours() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'intervalHours', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByIntervalHoursDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'intervalHours', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByLastScheduledAttemptAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastScheduledAttemptAt', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByLastScheduledAttemptAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastScheduledAttemptAt', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByNextEligibleAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nextEligibleAt', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByNextEligibleAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nextEligibleAt', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByRequiresCharging() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'requiresCharging', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByRequiresChargingDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'requiresCharging', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenBySuspensionReason() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'suspensionReason', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenBySuspensionReasonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'suspensionReason', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByWifiOnly() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'wifiOnly', Sort.asc);
    });
  }

  QueryBuilder<
    NetworkSyncScheduleEntity,
    NetworkSyncScheduleEntity,
    QAfterSortBy
  >
  thenByWifiOnlyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'wifiOnly', Sort.desc);
    });
  }
}

extension NetworkSyncScheduleEntityQueryWhereDistinct
    on
        QueryBuilder<
          NetworkSyncScheduleEntity,
          NetworkSyncScheduleEntity,
          QDistinct
        > {
  QueryBuilder<NetworkSyncScheduleEntity, NetworkSyncScheduleEntity, QDistinct>
  distinctByConsecutiveFailures() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'consecutiveFailures');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, NetworkSyncScheduleEntity, QDistinct>
  distinctByEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'enabled');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, NetworkSyncScheduleEntity, QDistinct>
  distinctByIntervalHours() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'intervalHours');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, NetworkSyncScheduleEntity, QDistinct>
  distinctByLastScheduledAttemptAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastScheduledAttemptAt');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, NetworkSyncScheduleEntity, QDistinct>
  distinctByNextEligibleAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'nextEligibleAt');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, NetworkSyncScheduleEntity, QDistinct>
  distinctByRequiresCharging() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'requiresCharging');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, NetworkSyncScheduleEntity, QDistinct>
  distinctByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'serverId');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, NetworkSyncScheduleEntity, QDistinct>
  distinctBySuspensionReason({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'suspensionReason',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, NetworkSyncScheduleEntity, QDistinct>
  distinctByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'updatedAt');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, NetworkSyncScheduleEntity, QDistinct>
  distinctByWifiOnly() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'wifiOnly');
    });
  }
}

extension NetworkSyncScheduleEntityQueryProperty
    on
        QueryBuilder<
          NetworkSyncScheduleEntity,
          NetworkSyncScheduleEntity,
          QQueryProperty
        > {
  QueryBuilder<NetworkSyncScheduleEntity, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, int, QQueryOperations>
  consecutiveFailuresProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'consecutiveFailures');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, bool, QQueryOperations>
  enabledProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'enabled');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, int, QQueryOperations>
  intervalHoursProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'intervalHours');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, DateTime?, QQueryOperations>
  lastScheduledAttemptAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastScheduledAttemptAt');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, DateTime?, QQueryOperations>
  nextEligibleAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'nextEligibleAt');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, bool, QQueryOperations>
  requiresChargingProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'requiresCharging');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, int, QQueryOperations>
  serverIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'serverId');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, String?, QQueryOperations>
  suspensionReasonProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'suspensionReason');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, DateTime?, QQueryOperations>
  updatedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'updatedAt');
    });
  }

  QueryBuilder<NetworkSyncScheduleEntity, bool, QQueryOperations>
  wifiOnlyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'wifiOnly');
    });
  }
}
