// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $PeopleTable extends People with TableInfo<$PeopleTable, PersonRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PeopleTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 100,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _relationMeta = const VerificationMeta(
    'relation',
  );
  @override
  late final GeneratedColumn<String> relation = GeneratedColumn<String>(
    'relation',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, relation, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'people';
  @override
  VerificationContext validateIntegrity(
    Insertable<PersonRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('relation')) {
      context.handle(
        _relationMeta,
        relation.isAcceptableOrUnknown(data['relation']!, _relationMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PersonRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PersonRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      relation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}relation'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PeopleTable createAlias(String alias) {
    return $PeopleTable(attachedDatabase, alias);
  }
}

class PersonRow extends DataClass implements Insertable<PersonRow> {
  final int id;
  final String name;
  final String? relation;
  final DateTime createdAt;
  const PersonRow({
    required this.id,
    required this.name,
    this.relation,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || relation != null) {
      map['relation'] = Variable<String>(relation);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PeopleCompanion toCompanion(bool nullToAbsent) {
    return PeopleCompanion(
      id: Value(id),
      name: Value(name),
      relation: relation == null && nullToAbsent
          ? const Value.absent()
          : Value(relation),
      createdAt: Value(createdAt),
    );
  }

  factory PersonRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PersonRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      relation: serializer.fromJson<String?>(json['relation']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'relation': serializer.toJson<String?>(relation),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PersonRow copyWith({
    int? id,
    String? name,
    Value<String?> relation = const Value.absent(),
    DateTime? createdAt,
  }) => PersonRow(
    id: id ?? this.id,
    name: name ?? this.name,
    relation: relation.present ? relation.value : this.relation,
    createdAt: createdAt ?? this.createdAt,
  );
  PersonRow copyWithCompanion(PeopleCompanion data) {
    return PersonRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      relation: data.relation.present ? data.relation.value : this.relation,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PersonRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('relation: $relation, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, relation, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PersonRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.relation == this.relation &&
          other.createdAt == this.createdAt);
}

class PeopleCompanion extends UpdateCompanion<PersonRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String?> relation;
  final Value<DateTime> createdAt;
  const PeopleCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.relation = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  PeopleCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.relation = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<PersonRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? relation,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (relation != null) 'relation': relation,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  PeopleCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String?>? relation,
    Value<DateTime>? createdAt,
  }) {
    return PeopleCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      relation: relation ?? this.relation,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (relation.present) {
      map['relation'] = Variable<String>(relation.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PeopleCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('relation: $relation, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $HospitalsTable extends Hospitals
    with TableInfo<$HospitalsTable, HospitalRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HospitalsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 200,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _locationMeta = const VerificationMeta(
    'location',
  );
  @override
  late final GeneratedColumn<String> location = GeneratedColumn<String>(
    'location',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _matchKeyMeta = const VerificationMeta(
    'matchKey',
  );
  @override
  late final GeneratedColumn<String> matchKey = GeneratedColumn<String>(
    'match_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    location,
    matchKey,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'hospitals';
  @override
  VerificationContext validateIntegrity(
    Insertable<HospitalRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('location')) {
      context.handle(
        _locationMeta,
        location.isAcceptableOrUnknown(data['location']!, _locationMeta),
      );
    }
    if (data.containsKey('match_key')) {
      context.handle(
        _matchKeyMeta,
        matchKey.isAcceptableOrUnknown(data['match_key']!, _matchKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_matchKeyMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HospitalRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HospitalRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      location: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location'],
      ),
      matchKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}match_key'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $HospitalsTable createAlias(String alias) {
    return $HospitalsTable(attachedDatabase, alias);
  }
}

class HospitalRow extends DataClass implements Insertable<HospitalRow> {
  final int id;

  /// Display name (the first name seen, or as the user renamed it).
  final String name;
  final String? location;

  /// hospitalMatchKey(name): names with the same key are the same
  /// hospital.
  final String matchKey;
  final DateTime createdAt;
  final DateTime updatedAt;
  const HospitalRow({
    required this.id,
    required this.name,
    this.location,
    required this.matchKey,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || location != null) {
      map['location'] = Variable<String>(location);
    }
    map['match_key'] = Variable<String>(matchKey);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  HospitalsCompanion toCompanion(bool nullToAbsent) {
    return HospitalsCompanion(
      id: Value(id),
      name: Value(name),
      location: location == null && nullToAbsent
          ? const Value.absent()
          : Value(location),
      matchKey: Value(matchKey),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory HospitalRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HospitalRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      location: serializer.fromJson<String?>(json['location']),
      matchKey: serializer.fromJson<String>(json['matchKey']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'location': serializer.toJson<String?>(location),
      'matchKey': serializer.toJson<String>(matchKey),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  HospitalRow copyWith({
    int? id,
    String? name,
    Value<String?> location = const Value.absent(),
    String? matchKey,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => HospitalRow(
    id: id ?? this.id,
    name: name ?? this.name,
    location: location.present ? location.value : this.location,
    matchKey: matchKey ?? this.matchKey,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  HospitalRow copyWithCompanion(HospitalsCompanion data) {
    return HospitalRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      location: data.location.present ? data.location.value : this.location,
      matchKey: data.matchKey.present ? data.matchKey.value : this.matchKey,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HospitalRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('location: $location, ')
          ..write('matchKey: $matchKey, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, location, matchKey, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HospitalRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.location == this.location &&
          other.matchKey == this.matchKey &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class HospitalsCompanion extends UpdateCompanion<HospitalRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String?> location;
  final Value<String> matchKey;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const HospitalsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.location = const Value.absent(),
    this.matchKey = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  HospitalsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.location = const Value.absent(),
    required String matchKey,
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : name = Value(name),
       matchKey = Value(matchKey);
  static Insertable<HospitalRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? location,
    Expression<String>? matchKey,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (location != null) 'location': location,
      if (matchKey != null) 'match_key': matchKey,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  HospitalsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String?>? location,
    Value<String>? matchKey,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return HospitalsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
      matchKey: matchKey ?? this.matchKey,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (location.present) {
      map['location'] = Variable<String>(location.value);
    }
    if (matchKey.present) {
      map['match_key'] = Variable<String>(matchKey.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HospitalsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('location: $location, ')
          ..write('matchKey: $matchKey, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $HospitalVisitsTable extends HospitalVisits
    with TableInfo<$HospitalVisitsTable, HospitalVisitRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HospitalVisitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<int> personId = GeneratedColumn<int>(
    'person_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES people (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _hospitalIdMeta = const VerificationMeta(
    'hospitalId',
  );
  @override
  late final GeneratedColumn<int> hospitalId = GeneratedColumn<int>(
    'hospital_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES hospitals (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _visitDateMeta = const VerificationMeta(
    'visitDate',
  );
  @override
  late final GeneratedColumn<DateTime> visitDate = GeneratedColumn<DateTime>(
    'visit_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    personId,
    hospitalId,
    visitDate,
    notes,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'hospital_visits';
  @override
  VerificationContext validateIntegrity(
    Insertable<HospitalVisitRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    } else if (isInserting) {
      context.missing(_personIdMeta);
    }
    if (data.containsKey('hospital_id')) {
      context.handle(
        _hospitalIdMeta,
        hospitalId.isAcceptableOrUnknown(data['hospital_id']!, _hospitalIdMeta),
      );
    }
    if (data.containsKey('visit_date')) {
      context.handle(
        _visitDateMeta,
        visitDate.isAcceptableOrUnknown(data['visit_date']!, _visitDateMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HospitalVisitRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HospitalVisitRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}person_id'],
      )!,
      hospitalId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hospital_id'],
      ),
      visitDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}visit_date'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $HospitalVisitsTable createAlias(String alias) {
    return $HospitalVisitsTable(attachedDatabase, alias);
  }
}

class HospitalVisitRow extends DataClass
    implements Insertable<HospitalVisitRow> {
  final int id;

  /// The patient. Deleting the person deletes their visits (linked
  /// records stay, unlinked).
  final int personId;
  final int? hospitalId;

  /// Day of the visit (midnight, local); null = not known.
  final DateTime? visitDate;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  const HospitalVisitRow({
    required this.id,
    required this.personId,
    this.hospitalId,
    this.visitDate,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['person_id'] = Variable<int>(personId);
    if (!nullToAbsent || hospitalId != null) {
      map['hospital_id'] = Variable<int>(hospitalId);
    }
    if (!nullToAbsent || visitDate != null) {
      map['visit_date'] = Variable<DateTime>(visitDate);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  HospitalVisitsCompanion toCompanion(bool nullToAbsent) {
    return HospitalVisitsCompanion(
      id: Value(id),
      personId: Value(personId),
      hospitalId: hospitalId == null && nullToAbsent
          ? const Value.absent()
          : Value(hospitalId),
      visitDate: visitDate == null && nullToAbsent
          ? const Value.absent()
          : Value(visitDate),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory HospitalVisitRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HospitalVisitRow(
      id: serializer.fromJson<int>(json['id']),
      personId: serializer.fromJson<int>(json['personId']),
      hospitalId: serializer.fromJson<int?>(json['hospitalId']),
      visitDate: serializer.fromJson<DateTime?>(json['visitDate']),
      notes: serializer.fromJson<String?>(json['notes']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'personId': serializer.toJson<int>(personId),
      'hospitalId': serializer.toJson<int?>(hospitalId),
      'visitDate': serializer.toJson<DateTime?>(visitDate),
      'notes': serializer.toJson<String?>(notes),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  HospitalVisitRow copyWith({
    int? id,
    int? personId,
    Value<int?> hospitalId = const Value.absent(),
    Value<DateTime?> visitDate = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => HospitalVisitRow(
    id: id ?? this.id,
    personId: personId ?? this.personId,
    hospitalId: hospitalId.present ? hospitalId.value : this.hospitalId,
    visitDate: visitDate.present ? visitDate.value : this.visitDate,
    notes: notes.present ? notes.value : this.notes,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  HospitalVisitRow copyWithCompanion(HospitalVisitsCompanion data) {
    return HospitalVisitRow(
      id: data.id.present ? data.id.value : this.id,
      personId: data.personId.present ? data.personId.value : this.personId,
      hospitalId: data.hospitalId.present
          ? data.hospitalId.value
          : this.hospitalId,
      visitDate: data.visitDate.present ? data.visitDate.value : this.visitDate,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HospitalVisitRow(')
          ..write('id: $id, ')
          ..write('personId: $personId, ')
          ..write('hospitalId: $hospitalId, ')
          ..write('visitDate: $visitDate, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    personId,
    hospitalId,
    visitDate,
    notes,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HospitalVisitRow &&
          other.id == this.id &&
          other.personId == this.personId &&
          other.hospitalId == this.hospitalId &&
          other.visitDate == this.visitDate &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class HospitalVisitsCompanion extends UpdateCompanion<HospitalVisitRow> {
  final Value<int> id;
  final Value<int> personId;
  final Value<int?> hospitalId;
  final Value<DateTime?> visitDate;
  final Value<String?> notes;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const HospitalVisitsCompanion({
    this.id = const Value.absent(),
    this.personId = const Value.absent(),
    this.hospitalId = const Value.absent(),
    this.visitDate = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  HospitalVisitsCompanion.insert({
    this.id = const Value.absent(),
    required int personId,
    this.hospitalId = const Value.absent(),
    this.visitDate = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : personId = Value(personId);
  static Insertable<HospitalVisitRow> custom({
    Expression<int>? id,
    Expression<int>? personId,
    Expression<int>? hospitalId,
    Expression<DateTime>? visitDate,
    Expression<String>? notes,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (personId != null) 'person_id': personId,
      if (hospitalId != null) 'hospital_id': hospitalId,
      if (visitDate != null) 'visit_date': visitDate,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  HospitalVisitsCompanion copyWith({
    Value<int>? id,
    Value<int>? personId,
    Value<int?>? hospitalId,
    Value<DateTime?>? visitDate,
    Value<String?>? notes,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return HospitalVisitsCompanion(
      id: id ?? this.id,
      personId: personId ?? this.personId,
      hospitalId: hospitalId ?? this.hospitalId,
      visitDate: visitDate ?? this.visitDate,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<int>(personId.value);
    }
    if (hospitalId.present) {
      map['hospital_id'] = Variable<int>(hospitalId.value);
    }
    if (visitDate.present) {
      map['visit_date'] = Variable<DateTime>(visitDate.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HospitalVisitsCompanion(')
          ..write('id: $id, ')
          ..write('personId: $personId, ')
          ..write('hospitalId: $hospitalId, ')
          ..write('visitDate: $visitDate, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $DocumentsTable extends Documents
    with TableInfo<$DocumentsTable, DocumentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DocumentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _documentTypeMeta = const VerificationMeta(
    'documentType',
  );
  @override
  late final GeneratedColumn<String> documentType = GeneratedColumn<String>(
    'document_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 200,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _documentDateMeta = const VerificationMeta(
    'documentDate',
  );
  @override
  late final GeneratedColumn<DateTime> documentDate = GeneratedColumn<DateTime>(
    'document_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _doctorMeta = const VerificationMeta('doctor');
  @override
  late final GeneratedColumn<String> doctor = GeneratedColumn<String>(
    'doctor',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hospitalMeta = const VerificationMeta(
    'hospital',
  );
  @override
  late final GeneratedColumn<String> hospital = GeneratedColumn<String>(
    'hospital',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _fileKindMeta = const VerificationMeta(
    'fileKind',
  );
  @override
  late final GeneratedColumn<String> fileKind = GeneratedColumn<String>(
    'file_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _patientNameMeta = const VerificationMeta(
    'patientName',
  );
  @override
  late final GeneratedColumn<String> patientName = GeneratedColumn<String>(
    'patient_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _departmentMeta = const VerificationMeta(
    'department',
  );
  @override
  late final GeneratedColumn<String> department = GeneratedColumn<String>(
    'department',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _diagnosisMeta = const VerificationMeta(
    'diagnosis',
  );
  @override
  late final GeneratedColumn<String> diagnosis = GeneratedColumn<String>(
    'diagnosis',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _followUpDateMeta = const VerificationMeta(
    'followUpDate',
  );
  @override
  late final GeneratedColumn<DateTime> followUpDate = GeneratedColumn<DateTime>(
    'follow_up_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _followUpInstructionsMeta =
      const VerificationMeta('followUpInstructions');
  @override
  late final GeneratedColumn<String> followUpInstructions =
      GeneratedColumn<String>(
        'follow_up_instructions',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _testsOrderedMeta = const VerificationMeta(
    'testsOrdered',
  );
  @override
  late final GeneratedColumn<String> testsOrdered = GeneratedColumn<String>(
    'tests_ordered',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _extractedTextMeta = const VerificationMeta(
    'extractedText',
  );
  @override
  late final GeneratedColumn<String> extractedText = GeneratedColumn<String>(
    'extracted_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _extractionSourceMeta = const VerificationMeta(
    'extractionSource',
  );
  @override
  late final GeneratedColumn<String> extractionSource = GeneratedColumn<String>(
    'extraction_source',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contentHashMeta = const VerificationMeta(
    'contentHash',
  );
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _extractionEngineMeta = const VerificationMeta(
    'extractionEngine',
  );
  @override
  late final GeneratedColumn<String> extractionEngine = GeneratedColumn<String>(
    'extraction_engine',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _patientAgeMeta = const VerificationMeta(
    'patientAge',
  );
  @override
  late final GeneratedColumn<String> patientAge = GeneratedColumn<String>(
    'patient_age',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _patientSexMeta = const VerificationMeta(
    'patientSex',
  );
  @override
  late final GeneratedColumn<String> patientSex = GeneratedColumn<String>(
    'patient_sex',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _facilityLocationMeta = const VerificationMeta(
    'facilityLocation',
  );
  @override
  late final GeneratedColumn<String> facilityLocation = GeneratedColumn<String>(
    'facility_location',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reportDateMeta = const VerificationMeta(
    'reportDate',
  );
  @override
  late final GeneratedColumn<DateTime> reportDate = GeneratedColumn<DateTime>(
    'report_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _patientIdNumberMeta = const VerificationMeta(
    'patientIdNumber',
  );
  @override
  late final GeneratedColumn<String> patientIdNumber = GeneratedColumn<String>(
    'patient_id_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _visitIdMeta = const VerificationMeta(
    'visitId',
  );
  @override
  late final GeneratedColumn<String> visitId = GeneratedColumn<String>(
    'visit_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _doctorRoleMeta = const VerificationMeta(
    'doctorRole',
  );
  @override
  late final GeneratedColumn<String> doctorRole = GeneratedColumn<String>(
    'doctor_role',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _doctorSourceLabelMeta = const VerificationMeta(
    'doctorSourceLabel',
  );
  @override
  late final GeneratedColumn<String> doctorSourceLabel =
      GeneratedColumn<String>(
        'doctor_source_label',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<int> personId = GeneratedColumn<int>(
    'person_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES people (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _followUpTimeMeta = const VerificationMeta(
    'followUpTime',
  );
  @override
  late final GeneratedColumn<String> followUpTime = GeneratedColumn<String>(
    'follow_up_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _followUpKindMeta = const VerificationMeta(
    'followUpKind',
  );
  @override
  late final GeneratedColumn<String> followUpKind = GeneratedColumn<String>(
    'follow_up_kind',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _followUpIntervalValueMeta =
      const VerificationMeta('followUpIntervalValue');
  @override
  late final GeneratedColumn<int> followUpIntervalValue = GeneratedColumn<int>(
    'follow_up_interval_value',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _followUpIntervalUnitMeta =
      const VerificationMeta('followUpIntervalUnit');
  @override
  late final GeneratedColumn<String> followUpIntervalUnit =
      GeneratedColumn<String>(
        'follow_up_interval_unit',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _hospitalIdMeta = const VerificationMeta(
    'hospitalId',
  );
  @override
  late final GeneratedColumn<int> hospitalId = GeneratedColumn<int>(
    'hospital_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES hospitals (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _hospitalVisitIdMeta = const VerificationMeta(
    'hospitalVisitId',
  );
  @override
  late final GeneratedColumn<int> hospitalVisitId = GeneratedColumn<int>(
    'hospital_visit_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES hospital_visits (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _documentDateKindMeta = const VerificationMeta(
    'documentDateKind',
  );
  @override
  late final GeneratedColumn<String> documentDateKind = GeneratedColumn<String>(
    'document_date_kind',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _verificationStatusMeta =
      const VerificationMeta('verificationStatus');
  @override
  late final GeneratedColumn<String> verificationStatus =
      GeneratedColumn<String>(
        'verification_status',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _verifiedAtMeta = const VerificationMeta(
    'verifiedAt',
  );
  @override
  late final GeneratedColumn<DateTime> verifiedAt = GeneratedColumn<DateTime>(
    'verified_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    documentType,
    title,
    documentDate,
    doctor,
    hospital,
    filePath,
    fileKind,
    createdAt,
    patientName,
    department,
    diagnosis,
    notes,
    followUpDate,
    followUpInstructions,
    testsOrdered,
    extractedText,
    extractionSource,
    contentHash,
    extractionEngine,
    patientAge,
    patientSex,
    facilityLocation,
    reportDate,
    patientIdNumber,
    visitId,
    doctorRole,
    doctorSourceLabel,
    personId,
    followUpTime,
    followUpKind,
    followUpIntervalValue,
    followUpIntervalUnit,
    hospitalId,
    hospitalVisitId,
    documentDateKind,
    verificationStatus,
    verifiedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'documents';
  @override
  VerificationContext validateIntegrity(
    Insertable<DocumentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('document_type')) {
      context.handle(
        _documentTypeMeta,
        documentType.isAcceptableOrUnknown(
          data['document_type']!,
          _documentTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_documentTypeMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('document_date')) {
      context.handle(
        _documentDateMeta,
        documentDate.isAcceptableOrUnknown(
          data['document_date']!,
          _documentDateMeta,
        ),
      );
    }
    if (data.containsKey('doctor')) {
      context.handle(
        _doctorMeta,
        doctor.isAcceptableOrUnknown(data['doctor']!, _doctorMeta),
      );
    }
    if (data.containsKey('hospital')) {
      context.handle(
        _hospitalMeta,
        hospital.isAcceptableOrUnknown(data['hospital']!, _hospitalMeta),
      );
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('file_kind')) {
      context.handle(
        _fileKindMeta,
        fileKind.isAcceptableOrUnknown(data['file_kind']!, _fileKindMeta),
      );
    } else if (isInserting) {
      context.missing(_fileKindMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('patient_name')) {
      context.handle(
        _patientNameMeta,
        patientName.isAcceptableOrUnknown(
          data['patient_name']!,
          _patientNameMeta,
        ),
      );
    }
    if (data.containsKey('department')) {
      context.handle(
        _departmentMeta,
        department.isAcceptableOrUnknown(data['department']!, _departmentMeta),
      );
    }
    if (data.containsKey('diagnosis')) {
      context.handle(
        _diagnosisMeta,
        diagnosis.isAcceptableOrUnknown(data['diagnosis']!, _diagnosisMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('follow_up_date')) {
      context.handle(
        _followUpDateMeta,
        followUpDate.isAcceptableOrUnknown(
          data['follow_up_date']!,
          _followUpDateMeta,
        ),
      );
    }
    if (data.containsKey('follow_up_instructions')) {
      context.handle(
        _followUpInstructionsMeta,
        followUpInstructions.isAcceptableOrUnknown(
          data['follow_up_instructions']!,
          _followUpInstructionsMeta,
        ),
      );
    }
    if (data.containsKey('tests_ordered')) {
      context.handle(
        _testsOrderedMeta,
        testsOrdered.isAcceptableOrUnknown(
          data['tests_ordered']!,
          _testsOrderedMeta,
        ),
      );
    }
    if (data.containsKey('extracted_text')) {
      context.handle(
        _extractedTextMeta,
        extractedText.isAcceptableOrUnknown(
          data['extracted_text']!,
          _extractedTextMeta,
        ),
      );
    }
    if (data.containsKey('extraction_source')) {
      context.handle(
        _extractionSourceMeta,
        extractionSource.isAcceptableOrUnknown(
          data['extraction_source']!,
          _extractionSourceMeta,
        ),
      );
    }
    if (data.containsKey('content_hash')) {
      context.handle(
        _contentHashMeta,
        contentHash.isAcceptableOrUnknown(
          data['content_hash']!,
          _contentHashMeta,
        ),
      );
    }
    if (data.containsKey('extraction_engine')) {
      context.handle(
        _extractionEngineMeta,
        extractionEngine.isAcceptableOrUnknown(
          data['extraction_engine']!,
          _extractionEngineMeta,
        ),
      );
    }
    if (data.containsKey('patient_age')) {
      context.handle(
        _patientAgeMeta,
        patientAge.isAcceptableOrUnknown(data['patient_age']!, _patientAgeMeta),
      );
    }
    if (data.containsKey('patient_sex')) {
      context.handle(
        _patientSexMeta,
        patientSex.isAcceptableOrUnknown(data['patient_sex']!, _patientSexMeta),
      );
    }
    if (data.containsKey('facility_location')) {
      context.handle(
        _facilityLocationMeta,
        facilityLocation.isAcceptableOrUnknown(
          data['facility_location']!,
          _facilityLocationMeta,
        ),
      );
    }
    if (data.containsKey('report_date')) {
      context.handle(
        _reportDateMeta,
        reportDate.isAcceptableOrUnknown(data['report_date']!, _reportDateMeta),
      );
    }
    if (data.containsKey('patient_id_number')) {
      context.handle(
        _patientIdNumberMeta,
        patientIdNumber.isAcceptableOrUnknown(
          data['patient_id_number']!,
          _patientIdNumberMeta,
        ),
      );
    }
    if (data.containsKey('visit_id')) {
      context.handle(
        _visitIdMeta,
        visitId.isAcceptableOrUnknown(data['visit_id']!, _visitIdMeta),
      );
    }
    if (data.containsKey('doctor_role')) {
      context.handle(
        _doctorRoleMeta,
        doctorRole.isAcceptableOrUnknown(data['doctor_role']!, _doctorRoleMeta),
      );
    }
    if (data.containsKey('doctor_source_label')) {
      context.handle(
        _doctorSourceLabelMeta,
        doctorSourceLabel.isAcceptableOrUnknown(
          data['doctor_source_label']!,
          _doctorSourceLabelMeta,
        ),
      );
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    }
    if (data.containsKey('follow_up_time')) {
      context.handle(
        _followUpTimeMeta,
        followUpTime.isAcceptableOrUnknown(
          data['follow_up_time']!,
          _followUpTimeMeta,
        ),
      );
    }
    if (data.containsKey('follow_up_kind')) {
      context.handle(
        _followUpKindMeta,
        followUpKind.isAcceptableOrUnknown(
          data['follow_up_kind']!,
          _followUpKindMeta,
        ),
      );
    }
    if (data.containsKey('follow_up_interval_value')) {
      context.handle(
        _followUpIntervalValueMeta,
        followUpIntervalValue.isAcceptableOrUnknown(
          data['follow_up_interval_value']!,
          _followUpIntervalValueMeta,
        ),
      );
    }
    if (data.containsKey('follow_up_interval_unit')) {
      context.handle(
        _followUpIntervalUnitMeta,
        followUpIntervalUnit.isAcceptableOrUnknown(
          data['follow_up_interval_unit']!,
          _followUpIntervalUnitMeta,
        ),
      );
    }
    if (data.containsKey('hospital_id')) {
      context.handle(
        _hospitalIdMeta,
        hospitalId.isAcceptableOrUnknown(data['hospital_id']!, _hospitalIdMeta),
      );
    }
    if (data.containsKey('hospital_visit_id')) {
      context.handle(
        _hospitalVisitIdMeta,
        hospitalVisitId.isAcceptableOrUnknown(
          data['hospital_visit_id']!,
          _hospitalVisitIdMeta,
        ),
      );
    }
    if (data.containsKey('document_date_kind')) {
      context.handle(
        _documentDateKindMeta,
        documentDateKind.isAcceptableOrUnknown(
          data['document_date_kind']!,
          _documentDateKindMeta,
        ),
      );
    }
    if (data.containsKey('verification_status')) {
      context.handle(
        _verificationStatusMeta,
        verificationStatus.isAcceptableOrUnknown(
          data['verification_status']!,
          _verificationStatusMeta,
        ),
      );
    }
    if (data.containsKey('verified_at')) {
      context.handle(
        _verifiedAtMeta,
        verifiedAt.isAcceptableOrUnknown(data['verified_at']!, _verifiedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DocumentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DocumentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      documentType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}document_type'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      documentDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}document_date'],
      ),
      doctor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}doctor'],
      ),
      hospital: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hospital'],
      ),
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      fileKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_kind'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      patientName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patient_name'],
      ),
      department: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}department'],
      ),
      diagnosis: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}diagnosis'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      followUpDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}follow_up_date'],
      ),
      followUpInstructions: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}follow_up_instructions'],
      ),
      testsOrdered: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tests_ordered'],
      ),
      extractedText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}extracted_text'],
      ),
      extractionSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}extraction_source'],
      ),
      contentHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_hash'],
      ),
      extractionEngine: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}extraction_engine'],
      ),
      patientAge: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patient_age'],
      ),
      patientSex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patient_sex'],
      ),
      facilityLocation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}facility_location'],
      ),
      reportDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}report_date'],
      ),
      patientIdNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patient_id_number'],
      ),
      visitId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}visit_id'],
      ),
      doctorRole: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}doctor_role'],
      ),
      doctorSourceLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}doctor_source_label'],
      ),
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}person_id'],
      ),
      followUpTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}follow_up_time'],
      ),
      followUpKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}follow_up_kind'],
      ),
      followUpIntervalValue: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}follow_up_interval_value'],
      ),
      followUpIntervalUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}follow_up_interval_unit'],
      ),
      hospitalId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hospital_id'],
      ),
      hospitalVisitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hospital_visit_id'],
      ),
      documentDateKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}document_date_kind'],
      ),
      verificationStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verification_status'],
      ),
      verifiedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}verified_at'],
      ),
    );
  }

  @override
  $DocumentsTable createAlias(String alias) {
    return $DocumentsTable(attachedDatabase, alias);
  }
}

class DocumentRow extends DataClass implements Insertable<DocumentRow> {
  final int id;

  /// DocumentType.name
  final String documentType;
  final String title;

  /// Date written on the document. Null when the document has none: the
  /// import date ([createdAt]) is never used as a medical date. (v2)
  final DateTime? documentDate;
  final String? doctor;
  final String? hospital;

  /// Opaque DocumentFileStore reference (not an absolute path): a flat
  /// `<32 hex>.<ext>` from older versions or
  /// `medical_records/YYYY/MM/<32 hex>.<ext>` (see DocumentRefs).
  final String filePath;

  /// DocumentFileKind.name
  final String fileKind;
  final DateTime createdAt;
  final String? patientName;
  final String? department;

  /// Only when explicitly written in the document.
  final String? diagnosis;
  final String? notes;
  final DateTime? followUpDate;
  final String? followUpInstructions;

  /// Doctor visits: tests the doctor ordered, as written.
  final String? testsOrdered;

  /// Full text read from the document (PDF text or OCR). Kept for search
  /// and re-checking; never shown as verified information.
  final String? extractedText;

  /// ExtractionSource.name, or null for records imported before v2.
  final String? extractionSource;

  /// SHA-256 of the original file, for duplicate detection. Null for
  /// records imported before v2.
  final String? contentHash;

  /// ExtractionEngine.name: what suggested the details the user verified
  /// (rules / onDeviceAi / cloudAi / hybrid). Null for manual entry and older records.
  final String? extractionEngine;

  /// Patient age AS WRITTEN on this document ("68 Y 10 M", "34"). The age
  /// on the document's date: never recalculated or guessed.
  final String? patientAge;

  /// Patient sex as written ("F", "Male"). Null unless the document says.
  final String? patientSex;

  /// Branch/centre location or address of the facility, as written.
  final String? facilityLocation;

  /// Date the report was issued ("Reported"), when written separately from
  /// the document/collection date in [documentDate].
  final DateTime? reportDate;

  /// No longer used (v19): hospital identifiers are never stored. Kept
  /// as an always-NULL column (the v19 step set every value to NULL);
  /// dropping it would mean rebuilding `documents`.
  final String? patientIdNumber;

  /// No longer used (v19); always NULL, like [patientIdNumber].
  final String? visitId;

  /// The doctor's role as the document states it ("Referring doctor");
  /// null when the document gives no role. Never inferred.
  final String? doctorRole;

  /// Label written before the doctor's name, as in the document.
  final String? doctorSourceLabel;

  /// The family member this record belongs to; null = unassigned (all
  /// records imported before v6). Deleting the person keeps the record.
  final int? personId;

  /// Time of the next doctor visit ("HH:mm", 24-hour), when written on the
  /// document next to the follow-up / appointment date. Null otherwise.
  final String? followUpTime;

  /// FollowUpKind.dbValue: exact_date / interval / conditional / none /
  /// uncertain. Null = not specified.
  final String? followUpKind;

  /// "Review after 4 weeks" -> 4 (with [followUpIntervalUnit] "weeks").
  final int? followUpIntervalValue;

  /// FollowUpIntervalUnit.dbValue: days / weeks / months.
  final String? followUpIntervalUnit;

  /// The hospital this record is filed under (matched from [hospital],
  /// which keeps the name as printed). Null = unknown hospital.
  final int? hospitalId;

  /// The hospital visit (of the same person) this record belongs to, set
  /// only by the user. Not the printed Visit ID ([visitId]).
  final int? hospitalVisitId;

  /// What kind of date [documentDate] is, from the label printed next to it
  /// (DocumentDateKind.dbValue: collection / report / consultation /
  /// prescription / bill / appointment / issue). Null = unknown: records
  /// saved before v18 or a date read without a label. Never inferred from
  /// the document type.
  final String? documentDateKind;

  /// Cloud check of the record (DocumentVerificationStatus.dbValue); null
  /// for records saved before v22 (not checked; never sent automatically).
  final String? verificationStatus;

  /// When the cloud check last finished (appNow), or null.
  final DateTime? verifiedAt;
  const DocumentRow({
    required this.id,
    required this.documentType,
    required this.title,
    this.documentDate,
    this.doctor,
    this.hospital,
    required this.filePath,
    required this.fileKind,
    required this.createdAt,
    this.patientName,
    this.department,
    this.diagnosis,
    this.notes,
    this.followUpDate,
    this.followUpInstructions,
    this.testsOrdered,
    this.extractedText,
    this.extractionSource,
    this.contentHash,
    this.extractionEngine,
    this.patientAge,
    this.patientSex,
    this.facilityLocation,
    this.reportDate,
    this.patientIdNumber,
    this.visitId,
    this.doctorRole,
    this.doctorSourceLabel,
    this.personId,
    this.followUpTime,
    this.followUpKind,
    this.followUpIntervalValue,
    this.followUpIntervalUnit,
    this.hospitalId,
    this.hospitalVisitId,
    this.documentDateKind,
    this.verificationStatus,
    this.verifiedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['document_type'] = Variable<String>(documentType);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || documentDate != null) {
      map['document_date'] = Variable<DateTime>(documentDate);
    }
    if (!nullToAbsent || doctor != null) {
      map['doctor'] = Variable<String>(doctor);
    }
    if (!nullToAbsent || hospital != null) {
      map['hospital'] = Variable<String>(hospital);
    }
    map['file_path'] = Variable<String>(filePath);
    map['file_kind'] = Variable<String>(fileKind);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || patientName != null) {
      map['patient_name'] = Variable<String>(patientName);
    }
    if (!nullToAbsent || department != null) {
      map['department'] = Variable<String>(department);
    }
    if (!nullToAbsent || diagnosis != null) {
      map['diagnosis'] = Variable<String>(diagnosis);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || followUpDate != null) {
      map['follow_up_date'] = Variable<DateTime>(followUpDate);
    }
    if (!nullToAbsent || followUpInstructions != null) {
      map['follow_up_instructions'] = Variable<String>(followUpInstructions);
    }
    if (!nullToAbsent || testsOrdered != null) {
      map['tests_ordered'] = Variable<String>(testsOrdered);
    }
    if (!nullToAbsent || extractedText != null) {
      map['extracted_text'] = Variable<String>(extractedText);
    }
    if (!nullToAbsent || extractionSource != null) {
      map['extraction_source'] = Variable<String>(extractionSource);
    }
    if (!nullToAbsent || contentHash != null) {
      map['content_hash'] = Variable<String>(contentHash);
    }
    if (!nullToAbsent || extractionEngine != null) {
      map['extraction_engine'] = Variable<String>(extractionEngine);
    }
    if (!nullToAbsent || patientAge != null) {
      map['patient_age'] = Variable<String>(patientAge);
    }
    if (!nullToAbsent || patientSex != null) {
      map['patient_sex'] = Variable<String>(patientSex);
    }
    if (!nullToAbsent || facilityLocation != null) {
      map['facility_location'] = Variable<String>(facilityLocation);
    }
    if (!nullToAbsent || reportDate != null) {
      map['report_date'] = Variable<DateTime>(reportDate);
    }
    if (!nullToAbsent || patientIdNumber != null) {
      map['patient_id_number'] = Variable<String>(patientIdNumber);
    }
    if (!nullToAbsent || visitId != null) {
      map['visit_id'] = Variable<String>(visitId);
    }
    if (!nullToAbsent || doctorRole != null) {
      map['doctor_role'] = Variable<String>(doctorRole);
    }
    if (!nullToAbsent || doctorSourceLabel != null) {
      map['doctor_source_label'] = Variable<String>(doctorSourceLabel);
    }
    if (!nullToAbsent || personId != null) {
      map['person_id'] = Variable<int>(personId);
    }
    if (!nullToAbsent || followUpTime != null) {
      map['follow_up_time'] = Variable<String>(followUpTime);
    }
    if (!nullToAbsent || followUpKind != null) {
      map['follow_up_kind'] = Variable<String>(followUpKind);
    }
    if (!nullToAbsent || followUpIntervalValue != null) {
      map['follow_up_interval_value'] = Variable<int>(followUpIntervalValue);
    }
    if (!nullToAbsent || followUpIntervalUnit != null) {
      map['follow_up_interval_unit'] = Variable<String>(followUpIntervalUnit);
    }
    if (!nullToAbsent || hospitalId != null) {
      map['hospital_id'] = Variable<int>(hospitalId);
    }
    if (!nullToAbsent || hospitalVisitId != null) {
      map['hospital_visit_id'] = Variable<int>(hospitalVisitId);
    }
    if (!nullToAbsent || documentDateKind != null) {
      map['document_date_kind'] = Variable<String>(documentDateKind);
    }
    if (!nullToAbsent || verificationStatus != null) {
      map['verification_status'] = Variable<String>(verificationStatus);
    }
    if (!nullToAbsent || verifiedAt != null) {
      map['verified_at'] = Variable<DateTime>(verifiedAt);
    }
    return map;
  }

  DocumentsCompanion toCompanion(bool nullToAbsent) {
    return DocumentsCompanion(
      id: Value(id),
      documentType: Value(documentType),
      title: Value(title),
      documentDate: documentDate == null && nullToAbsent
          ? const Value.absent()
          : Value(documentDate),
      doctor: doctor == null && nullToAbsent
          ? const Value.absent()
          : Value(doctor),
      hospital: hospital == null && nullToAbsent
          ? const Value.absent()
          : Value(hospital),
      filePath: Value(filePath),
      fileKind: Value(fileKind),
      createdAt: Value(createdAt),
      patientName: patientName == null && nullToAbsent
          ? const Value.absent()
          : Value(patientName),
      department: department == null && nullToAbsent
          ? const Value.absent()
          : Value(department),
      diagnosis: diagnosis == null && nullToAbsent
          ? const Value.absent()
          : Value(diagnosis),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      followUpDate: followUpDate == null && nullToAbsent
          ? const Value.absent()
          : Value(followUpDate),
      followUpInstructions: followUpInstructions == null && nullToAbsent
          ? const Value.absent()
          : Value(followUpInstructions),
      testsOrdered: testsOrdered == null && nullToAbsent
          ? const Value.absent()
          : Value(testsOrdered),
      extractedText: extractedText == null && nullToAbsent
          ? const Value.absent()
          : Value(extractedText),
      extractionSource: extractionSource == null && nullToAbsent
          ? const Value.absent()
          : Value(extractionSource),
      contentHash: contentHash == null && nullToAbsent
          ? const Value.absent()
          : Value(contentHash),
      extractionEngine: extractionEngine == null && nullToAbsent
          ? const Value.absent()
          : Value(extractionEngine),
      patientAge: patientAge == null && nullToAbsent
          ? const Value.absent()
          : Value(patientAge),
      patientSex: patientSex == null && nullToAbsent
          ? const Value.absent()
          : Value(patientSex),
      facilityLocation: facilityLocation == null && nullToAbsent
          ? const Value.absent()
          : Value(facilityLocation),
      reportDate: reportDate == null && nullToAbsent
          ? const Value.absent()
          : Value(reportDate),
      patientIdNumber: patientIdNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(patientIdNumber),
      visitId: visitId == null && nullToAbsent
          ? const Value.absent()
          : Value(visitId),
      doctorRole: doctorRole == null && nullToAbsent
          ? const Value.absent()
          : Value(doctorRole),
      doctorSourceLabel: doctorSourceLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(doctorSourceLabel),
      personId: personId == null && nullToAbsent
          ? const Value.absent()
          : Value(personId),
      followUpTime: followUpTime == null && nullToAbsent
          ? const Value.absent()
          : Value(followUpTime),
      followUpKind: followUpKind == null && nullToAbsent
          ? const Value.absent()
          : Value(followUpKind),
      followUpIntervalValue: followUpIntervalValue == null && nullToAbsent
          ? const Value.absent()
          : Value(followUpIntervalValue),
      followUpIntervalUnit: followUpIntervalUnit == null && nullToAbsent
          ? const Value.absent()
          : Value(followUpIntervalUnit),
      hospitalId: hospitalId == null && nullToAbsent
          ? const Value.absent()
          : Value(hospitalId),
      hospitalVisitId: hospitalVisitId == null && nullToAbsent
          ? const Value.absent()
          : Value(hospitalVisitId),
      documentDateKind: documentDateKind == null && nullToAbsent
          ? const Value.absent()
          : Value(documentDateKind),
      verificationStatus: verificationStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(verificationStatus),
      verifiedAt: verifiedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(verifiedAt),
    );
  }

  factory DocumentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DocumentRow(
      id: serializer.fromJson<int>(json['id']),
      documentType: serializer.fromJson<String>(json['documentType']),
      title: serializer.fromJson<String>(json['title']),
      documentDate: serializer.fromJson<DateTime?>(json['documentDate']),
      doctor: serializer.fromJson<String?>(json['doctor']),
      hospital: serializer.fromJson<String?>(json['hospital']),
      filePath: serializer.fromJson<String>(json['filePath']),
      fileKind: serializer.fromJson<String>(json['fileKind']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      patientName: serializer.fromJson<String?>(json['patientName']),
      department: serializer.fromJson<String?>(json['department']),
      diagnosis: serializer.fromJson<String?>(json['diagnosis']),
      notes: serializer.fromJson<String?>(json['notes']),
      followUpDate: serializer.fromJson<DateTime?>(json['followUpDate']),
      followUpInstructions: serializer.fromJson<String?>(
        json['followUpInstructions'],
      ),
      testsOrdered: serializer.fromJson<String?>(json['testsOrdered']),
      extractedText: serializer.fromJson<String?>(json['extractedText']),
      extractionSource: serializer.fromJson<String?>(json['extractionSource']),
      contentHash: serializer.fromJson<String?>(json['contentHash']),
      extractionEngine: serializer.fromJson<String?>(json['extractionEngine']),
      patientAge: serializer.fromJson<String?>(json['patientAge']),
      patientSex: serializer.fromJson<String?>(json['patientSex']),
      facilityLocation: serializer.fromJson<String?>(json['facilityLocation']),
      reportDate: serializer.fromJson<DateTime?>(json['reportDate']),
      patientIdNumber: serializer.fromJson<String?>(json['patientIdNumber']),
      visitId: serializer.fromJson<String?>(json['visitId']),
      doctorRole: serializer.fromJson<String?>(json['doctorRole']),
      doctorSourceLabel: serializer.fromJson<String?>(
        json['doctorSourceLabel'],
      ),
      personId: serializer.fromJson<int?>(json['personId']),
      followUpTime: serializer.fromJson<String?>(json['followUpTime']),
      followUpKind: serializer.fromJson<String?>(json['followUpKind']),
      followUpIntervalValue: serializer.fromJson<int?>(
        json['followUpIntervalValue'],
      ),
      followUpIntervalUnit: serializer.fromJson<String?>(
        json['followUpIntervalUnit'],
      ),
      hospitalId: serializer.fromJson<int?>(json['hospitalId']),
      hospitalVisitId: serializer.fromJson<int?>(json['hospitalVisitId']),
      documentDateKind: serializer.fromJson<String?>(json['documentDateKind']),
      verificationStatus: serializer.fromJson<String?>(
        json['verificationStatus'],
      ),
      verifiedAt: serializer.fromJson<DateTime?>(json['verifiedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'documentType': serializer.toJson<String>(documentType),
      'title': serializer.toJson<String>(title),
      'documentDate': serializer.toJson<DateTime?>(documentDate),
      'doctor': serializer.toJson<String?>(doctor),
      'hospital': serializer.toJson<String?>(hospital),
      'filePath': serializer.toJson<String>(filePath),
      'fileKind': serializer.toJson<String>(fileKind),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'patientName': serializer.toJson<String?>(patientName),
      'department': serializer.toJson<String?>(department),
      'diagnosis': serializer.toJson<String?>(diagnosis),
      'notes': serializer.toJson<String?>(notes),
      'followUpDate': serializer.toJson<DateTime?>(followUpDate),
      'followUpInstructions': serializer.toJson<String?>(followUpInstructions),
      'testsOrdered': serializer.toJson<String?>(testsOrdered),
      'extractedText': serializer.toJson<String?>(extractedText),
      'extractionSource': serializer.toJson<String?>(extractionSource),
      'contentHash': serializer.toJson<String?>(contentHash),
      'extractionEngine': serializer.toJson<String?>(extractionEngine),
      'patientAge': serializer.toJson<String?>(patientAge),
      'patientSex': serializer.toJson<String?>(patientSex),
      'facilityLocation': serializer.toJson<String?>(facilityLocation),
      'reportDate': serializer.toJson<DateTime?>(reportDate),
      'patientIdNumber': serializer.toJson<String?>(patientIdNumber),
      'visitId': serializer.toJson<String?>(visitId),
      'doctorRole': serializer.toJson<String?>(doctorRole),
      'doctorSourceLabel': serializer.toJson<String?>(doctorSourceLabel),
      'personId': serializer.toJson<int?>(personId),
      'followUpTime': serializer.toJson<String?>(followUpTime),
      'followUpKind': serializer.toJson<String?>(followUpKind),
      'followUpIntervalValue': serializer.toJson<int?>(followUpIntervalValue),
      'followUpIntervalUnit': serializer.toJson<String?>(followUpIntervalUnit),
      'hospitalId': serializer.toJson<int?>(hospitalId),
      'hospitalVisitId': serializer.toJson<int?>(hospitalVisitId),
      'documentDateKind': serializer.toJson<String?>(documentDateKind),
      'verificationStatus': serializer.toJson<String?>(verificationStatus),
      'verifiedAt': serializer.toJson<DateTime?>(verifiedAt),
    };
  }

  DocumentRow copyWith({
    int? id,
    String? documentType,
    String? title,
    Value<DateTime?> documentDate = const Value.absent(),
    Value<String?> doctor = const Value.absent(),
    Value<String?> hospital = const Value.absent(),
    String? filePath,
    String? fileKind,
    DateTime? createdAt,
    Value<String?> patientName = const Value.absent(),
    Value<String?> department = const Value.absent(),
    Value<String?> diagnosis = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<DateTime?> followUpDate = const Value.absent(),
    Value<String?> followUpInstructions = const Value.absent(),
    Value<String?> testsOrdered = const Value.absent(),
    Value<String?> extractedText = const Value.absent(),
    Value<String?> extractionSource = const Value.absent(),
    Value<String?> contentHash = const Value.absent(),
    Value<String?> extractionEngine = const Value.absent(),
    Value<String?> patientAge = const Value.absent(),
    Value<String?> patientSex = const Value.absent(),
    Value<String?> facilityLocation = const Value.absent(),
    Value<DateTime?> reportDate = const Value.absent(),
    Value<String?> patientIdNumber = const Value.absent(),
    Value<String?> visitId = const Value.absent(),
    Value<String?> doctorRole = const Value.absent(),
    Value<String?> doctorSourceLabel = const Value.absent(),
    Value<int?> personId = const Value.absent(),
    Value<String?> followUpTime = const Value.absent(),
    Value<String?> followUpKind = const Value.absent(),
    Value<int?> followUpIntervalValue = const Value.absent(),
    Value<String?> followUpIntervalUnit = const Value.absent(),
    Value<int?> hospitalId = const Value.absent(),
    Value<int?> hospitalVisitId = const Value.absent(),
    Value<String?> documentDateKind = const Value.absent(),
    Value<String?> verificationStatus = const Value.absent(),
    Value<DateTime?> verifiedAt = const Value.absent(),
  }) => DocumentRow(
    id: id ?? this.id,
    documentType: documentType ?? this.documentType,
    title: title ?? this.title,
    documentDate: documentDate.present ? documentDate.value : this.documentDate,
    doctor: doctor.present ? doctor.value : this.doctor,
    hospital: hospital.present ? hospital.value : this.hospital,
    filePath: filePath ?? this.filePath,
    fileKind: fileKind ?? this.fileKind,
    createdAt: createdAt ?? this.createdAt,
    patientName: patientName.present ? patientName.value : this.patientName,
    department: department.present ? department.value : this.department,
    diagnosis: diagnosis.present ? diagnosis.value : this.diagnosis,
    notes: notes.present ? notes.value : this.notes,
    followUpDate: followUpDate.present ? followUpDate.value : this.followUpDate,
    followUpInstructions: followUpInstructions.present
        ? followUpInstructions.value
        : this.followUpInstructions,
    testsOrdered: testsOrdered.present ? testsOrdered.value : this.testsOrdered,
    extractedText: extractedText.present
        ? extractedText.value
        : this.extractedText,
    extractionSource: extractionSource.present
        ? extractionSource.value
        : this.extractionSource,
    contentHash: contentHash.present ? contentHash.value : this.contentHash,
    extractionEngine: extractionEngine.present
        ? extractionEngine.value
        : this.extractionEngine,
    patientAge: patientAge.present ? patientAge.value : this.patientAge,
    patientSex: patientSex.present ? patientSex.value : this.patientSex,
    facilityLocation: facilityLocation.present
        ? facilityLocation.value
        : this.facilityLocation,
    reportDate: reportDate.present ? reportDate.value : this.reportDate,
    patientIdNumber: patientIdNumber.present
        ? patientIdNumber.value
        : this.patientIdNumber,
    visitId: visitId.present ? visitId.value : this.visitId,
    doctorRole: doctorRole.present ? doctorRole.value : this.doctorRole,
    doctorSourceLabel: doctorSourceLabel.present
        ? doctorSourceLabel.value
        : this.doctorSourceLabel,
    personId: personId.present ? personId.value : this.personId,
    followUpTime: followUpTime.present ? followUpTime.value : this.followUpTime,
    followUpKind: followUpKind.present ? followUpKind.value : this.followUpKind,
    followUpIntervalValue: followUpIntervalValue.present
        ? followUpIntervalValue.value
        : this.followUpIntervalValue,
    followUpIntervalUnit: followUpIntervalUnit.present
        ? followUpIntervalUnit.value
        : this.followUpIntervalUnit,
    hospitalId: hospitalId.present ? hospitalId.value : this.hospitalId,
    hospitalVisitId: hospitalVisitId.present
        ? hospitalVisitId.value
        : this.hospitalVisitId,
    documentDateKind: documentDateKind.present
        ? documentDateKind.value
        : this.documentDateKind,
    verificationStatus: verificationStatus.present
        ? verificationStatus.value
        : this.verificationStatus,
    verifiedAt: verifiedAt.present ? verifiedAt.value : this.verifiedAt,
  );
  DocumentRow copyWithCompanion(DocumentsCompanion data) {
    return DocumentRow(
      id: data.id.present ? data.id.value : this.id,
      documentType: data.documentType.present
          ? data.documentType.value
          : this.documentType,
      title: data.title.present ? data.title.value : this.title,
      documentDate: data.documentDate.present
          ? data.documentDate.value
          : this.documentDate,
      doctor: data.doctor.present ? data.doctor.value : this.doctor,
      hospital: data.hospital.present ? data.hospital.value : this.hospital,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      fileKind: data.fileKind.present ? data.fileKind.value : this.fileKind,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      patientName: data.patientName.present
          ? data.patientName.value
          : this.patientName,
      department: data.department.present
          ? data.department.value
          : this.department,
      diagnosis: data.diagnosis.present ? data.diagnosis.value : this.diagnosis,
      notes: data.notes.present ? data.notes.value : this.notes,
      followUpDate: data.followUpDate.present
          ? data.followUpDate.value
          : this.followUpDate,
      followUpInstructions: data.followUpInstructions.present
          ? data.followUpInstructions.value
          : this.followUpInstructions,
      testsOrdered: data.testsOrdered.present
          ? data.testsOrdered.value
          : this.testsOrdered,
      extractedText: data.extractedText.present
          ? data.extractedText.value
          : this.extractedText,
      extractionSource: data.extractionSource.present
          ? data.extractionSource.value
          : this.extractionSource,
      contentHash: data.contentHash.present
          ? data.contentHash.value
          : this.contentHash,
      extractionEngine: data.extractionEngine.present
          ? data.extractionEngine.value
          : this.extractionEngine,
      patientAge: data.patientAge.present
          ? data.patientAge.value
          : this.patientAge,
      patientSex: data.patientSex.present
          ? data.patientSex.value
          : this.patientSex,
      facilityLocation: data.facilityLocation.present
          ? data.facilityLocation.value
          : this.facilityLocation,
      reportDate: data.reportDate.present
          ? data.reportDate.value
          : this.reportDate,
      patientIdNumber: data.patientIdNumber.present
          ? data.patientIdNumber.value
          : this.patientIdNumber,
      visitId: data.visitId.present ? data.visitId.value : this.visitId,
      doctorRole: data.doctorRole.present
          ? data.doctorRole.value
          : this.doctorRole,
      doctorSourceLabel: data.doctorSourceLabel.present
          ? data.doctorSourceLabel.value
          : this.doctorSourceLabel,
      personId: data.personId.present ? data.personId.value : this.personId,
      followUpTime: data.followUpTime.present
          ? data.followUpTime.value
          : this.followUpTime,
      followUpKind: data.followUpKind.present
          ? data.followUpKind.value
          : this.followUpKind,
      followUpIntervalValue: data.followUpIntervalValue.present
          ? data.followUpIntervalValue.value
          : this.followUpIntervalValue,
      followUpIntervalUnit: data.followUpIntervalUnit.present
          ? data.followUpIntervalUnit.value
          : this.followUpIntervalUnit,
      hospitalId: data.hospitalId.present
          ? data.hospitalId.value
          : this.hospitalId,
      hospitalVisitId: data.hospitalVisitId.present
          ? data.hospitalVisitId.value
          : this.hospitalVisitId,
      documentDateKind: data.documentDateKind.present
          ? data.documentDateKind.value
          : this.documentDateKind,
      verificationStatus: data.verificationStatus.present
          ? data.verificationStatus.value
          : this.verificationStatus,
      verifiedAt: data.verifiedAt.present
          ? data.verifiedAt.value
          : this.verifiedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DocumentRow(')
          ..write('id: $id, ')
          ..write('documentType: $documentType, ')
          ..write('title: $title, ')
          ..write('documentDate: $documentDate, ')
          ..write('doctor: $doctor, ')
          ..write('hospital: $hospital, ')
          ..write('filePath: $filePath, ')
          ..write('fileKind: $fileKind, ')
          ..write('createdAt: $createdAt, ')
          ..write('patientName: $patientName, ')
          ..write('department: $department, ')
          ..write('diagnosis: $diagnosis, ')
          ..write('notes: $notes, ')
          ..write('followUpDate: $followUpDate, ')
          ..write('followUpInstructions: $followUpInstructions, ')
          ..write('testsOrdered: $testsOrdered, ')
          ..write('extractedText: $extractedText, ')
          ..write('extractionSource: $extractionSource, ')
          ..write('contentHash: $contentHash, ')
          ..write('extractionEngine: $extractionEngine, ')
          ..write('patientAge: $patientAge, ')
          ..write('patientSex: $patientSex, ')
          ..write('facilityLocation: $facilityLocation, ')
          ..write('reportDate: $reportDate, ')
          ..write('patientIdNumber: $patientIdNumber, ')
          ..write('visitId: $visitId, ')
          ..write('doctorRole: $doctorRole, ')
          ..write('doctorSourceLabel: $doctorSourceLabel, ')
          ..write('personId: $personId, ')
          ..write('followUpTime: $followUpTime, ')
          ..write('followUpKind: $followUpKind, ')
          ..write('followUpIntervalValue: $followUpIntervalValue, ')
          ..write('followUpIntervalUnit: $followUpIntervalUnit, ')
          ..write('hospitalId: $hospitalId, ')
          ..write('hospitalVisitId: $hospitalVisitId, ')
          ..write('documentDateKind: $documentDateKind, ')
          ..write('verificationStatus: $verificationStatus, ')
          ..write('verifiedAt: $verifiedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    documentType,
    title,
    documentDate,
    doctor,
    hospital,
    filePath,
    fileKind,
    createdAt,
    patientName,
    department,
    diagnosis,
    notes,
    followUpDate,
    followUpInstructions,
    testsOrdered,
    extractedText,
    extractionSource,
    contentHash,
    extractionEngine,
    patientAge,
    patientSex,
    facilityLocation,
    reportDate,
    patientIdNumber,
    visitId,
    doctorRole,
    doctorSourceLabel,
    personId,
    followUpTime,
    followUpKind,
    followUpIntervalValue,
    followUpIntervalUnit,
    hospitalId,
    hospitalVisitId,
    documentDateKind,
    verificationStatus,
    verifiedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DocumentRow &&
          other.id == this.id &&
          other.documentType == this.documentType &&
          other.title == this.title &&
          other.documentDate == this.documentDate &&
          other.doctor == this.doctor &&
          other.hospital == this.hospital &&
          other.filePath == this.filePath &&
          other.fileKind == this.fileKind &&
          other.createdAt == this.createdAt &&
          other.patientName == this.patientName &&
          other.department == this.department &&
          other.diagnosis == this.diagnosis &&
          other.notes == this.notes &&
          other.followUpDate == this.followUpDate &&
          other.followUpInstructions == this.followUpInstructions &&
          other.testsOrdered == this.testsOrdered &&
          other.extractedText == this.extractedText &&
          other.extractionSource == this.extractionSource &&
          other.contentHash == this.contentHash &&
          other.extractionEngine == this.extractionEngine &&
          other.patientAge == this.patientAge &&
          other.patientSex == this.patientSex &&
          other.facilityLocation == this.facilityLocation &&
          other.reportDate == this.reportDate &&
          other.patientIdNumber == this.patientIdNumber &&
          other.visitId == this.visitId &&
          other.doctorRole == this.doctorRole &&
          other.doctorSourceLabel == this.doctorSourceLabel &&
          other.personId == this.personId &&
          other.followUpTime == this.followUpTime &&
          other.followUpKind == this.followUpKind &&
          other.followUpIntervalValue == this.followUpIntervalValue &&
          other.followUpIntervalUnit == this.followUpIntervalUnit &&
          other.hospitalId == this.hospitalId &&
          other.hospitalVisitId == this.hospitalVisitId &&
          other.documentDateKind == this.documentDateKind &&
          other.verificationStatus == this.verificationStatus &&
          other.verifiedAt == this.verifiedAt);
}

class DocumentsCompanion extends UpdateCompanion<DocumentRow> {
  final Value<int> id;
  final Value<String> documentType;
  final Value<String> title;
  final Value<DateTime?> documentDate;
  final Value<String?> doctor;
  final Value<String?> hospital;
  final Value<String> filePath;
  final Value<String> fileKind;
  final Value<DateTime> createdAt;
  final Value<String?> patientName;
  final Value<String?> department;
  final Value<String?> diagnosis;
  final Value<String?> notes;
  final Value<DateTime?> followUpDate;
  final Value<String?> followUpInstructions;
  final Value<String?> testsOrdered;
  final Value<String?> extractedText;
  final Value<String?> extractionSource;
  final Value<String?> contentHash;
  final Value<String?> extractionEngine;
  final Value<String?> patientAge;
  final Value<String?> patientSex;
  final Value<String?> facilityLocation;
  final Value<DateTime?> reportDate;
  final Value<String?> patientIdNumber;
  final Value<String?> visitId;
  final Value<String?> doctorRole;
  final Value<String?> doctorSourceLabel;
  final Value<int?> personId;
  final Value<String?> followUpTime;
  final Value<String?> followUpKind;
  final Value<int?> followUpIntervalValue;
  final Value<String?> followUpIntervalUnit;
  final Value<int?> hospitalId;
  final Value<int?> hospitalVisitId;
  final Value<String?> documentDateKind;
  final Value<String?> verificationStatus;
  final Value<DateTime?> verifiedAt;
  const DocumentsCompanion({
    this.id = const Value.absent(),
    this.documentType = const Value.absent(),
    this.title = const Value.absent(),
    this.documentDate = const Value.absent(),
    this.doctor = const Value.absent(),
    this.hospital = const Value.absent(),
    this.filePath = const Value.absent(),
    this.fileKind = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.patientName = const Value.absent(),
    this.department = const Value.absent(),
    this.diagnosis = const Value.absent(),
    this.notes = const Value.absent(),
    this.followUpDate = const Value.absent(),
    this.followUpInstructions = const Value.absent(),
    this.testsOrdered = const Value.absent(),
    this.extractedText = const Value.absent(),
    this.extractionSource = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.extractionEngine = const Value.absent(),
    this.patientAge = const Value.absent(),
    this.patientSex = const Value.absent(),
    this.facilityLocation = const Value.absent(),
    this.reportDate = const Value.absent(),
    this.patientIdNumber = const Value.absent(),
    this.visitId = const Value.absent(),
    this.doctorRole = const Value.absent(),
    this.doctorSourceLabel = const Value.absent(),
    this.personId = const Value.absent(),
    this.followUpTime = const Value.absent(),
    this.followUpKind = const Value.absent(),
    this.followUpIntervalValue = const Value.absent(),
    this.followUpIntervalUnit = const Value.absent(),
    this.hospitalId = const Value.absent(),
    this.hospitalVisitId = const Value.absent(),
    this.documentDateKind = const Value.absent(),
    this.verificationStatus = const Value.absent(),
    this.verifiedAt = const Value.absent(),
  });
  DocumentsCompanion.insert({
    this.id = const Value.absent(),
    required String documentType,
    required String title,
    this.documentDate = const Value.absent(),
    this.doctor = const Value.absent(),
    this.hospital = const Value.absent(),
    required String filePath,
    required String fileKind,
    this.createdAt = const Value.absent(),
    this.patientName = const Value.absent(),
    this.department = const Value.absent(),
    this.diagnosis = const Value.absent(),
    this.notes = const Value.absent(),
    this.followUpDate = const Value.absent(),
    this.followUpInstructions = const Value.absent(),
    this.testsOrdered = const Value.absent(),
    this.extractedText = const Value.absent(),
    this.extractionSource = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.extractionEngine = const Value.absent(),
    this.patientAge = const Value.absent(),
    this.patientSex = const Value.absent(),
    this.facilityLocation = const Value.absent(),
    this.reportDate = const Value.absent(),
    this.patientIdNumber = const Value.absent(),
    this.visitId = const Value.absent(),
    this.doctorRole = const Value.absent(),
    this.doctorSourceLabel = const Value.absent(),
    this.personId = const Value.absent(),
    this.followUpTime = const Value.absent(),
    this.followUpKind = const Value.absent(),
    this.followUpIntervalValue = const Value.absent(),
    this.followUpIntervalUnit = const Value.absent(),
    this.hospitalId = const Value.absent(),
    this.hospitalVisitId = const Value.absent(),
    this.documentDateKind = const Value.absent(),
    this.verificationStatus = const Value.absent(),
    this.verifiedAt = const Value.absent(),
  }) : documentType = Value(documentType),
       title = Value(title),
       filePath = Value(filePath),
       fileKind = Value(fileKind);
  static Insertable<DocumentRow> custom({
    Expression<int>? id,
    Expression<String>? documentType,
    Expression<String>? title,
    Expression<DateTime>? documentDate,
    Expression<String>? doctor,
    Expression<String>? hospital,
    Expression<String>? filePath,
    Expression<String>? fileKind,
    Expression<DateTime>? createdAt,
    Expression<String>? patientName,
    Expression<String>? department,
    Expression<String>? diagnosis,
    Expression<String>? notes,
    Expression<DateTime>? followUpDate,
    Expression<String>? followUpInstructions,
    Expression<String>? testsOrdered,
    Expression<String>? extractedText,
    Expression<String>? extractionSource,
    Expression<String>? contentHash,
    Expression<String>? extractionEngine,
    Expression<String>? patientAge,
    Expression<String>? patientSex,
    Expression<String>? facilityLocation,
    Expression<DateTime>? reportDate,
    Expression<String>? patientIdNumber,
    Expression<String>? visitId,
    Expression<String>? doctorRole,
    Expression<String>? doctorSourceLabel,
    Expression<int>? personId,
    Expression<String>? followUpTime,
    Expression<String>? followUpKind,
    Expression<int>? followUpIntervalValue,
    Expression<String>? followUpIntervalUnit,
    Expression<int>? hospitalId,
    Expression<int>? hospitalVisitId,
    Expression<String>? documentDateKind,
    Expression<String>? verificationStatus,
    Expression<DateTime>? verifiedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (documentType != null) 'document_type': documentType,
      if (title != null) 'title': title,
      if (documentDate != null) 'document_date': documentDate,
      if (doctor != null) 'doctor': doctor,
      if (hospital != null) 'hospital': hospital,
      if (filePath != null) 'file_path': filePath,
      if (fileKind != null) 'file_kind': fileKind,
      if (createdAt != null) 'created_at': createdAt,
      if (patientName != null) 'patient_name': patientName,
      if (department != null) 'department': department,
      if (diagnosis != null) 'diagnosis': diagnosis,
      if (notes != null) 'notes': notes,
      if (followUpDate != null) 'follow_up_date': followUpDate,
      if (followUpInstructions != null)
        'follow_up_instructions': followUpInstructions,
      if (testsOrdered != null) 'tests_ordered': testsOrdered,
      if (extractedText != null) 'extracted_text': extractedText,
      if (extractionSource != null) 'extraction_source': extractionSource,
      if (contentHash != null) 'content_hash': contentHash,
      if (extractionEngine != null) 'extraction_engine': extractionEngine,
      if (patientAge != null) 'patient_age': patientAge,
      if (patientSex != null) 'patient_sex': patientSex,
      if (facilityLocation != null) 'facility_location': facilityLocation,
      if (reportDate != null) 'report_date': reportDate,
      if (patientIdNumber != null) 'patient_id_number': patientIdNumber,
      if (visitId != null) 'visit_id': visitId,
      if (doctorRole != null) 'doctor_role': doctorRole,
      if (doctorSourceLabel != null) 'doctor_source_label': doctorSourceLabel,
      if (personId != null) 'person_id': personId,
      if (followUpTime != null) 'follow_up_time': followUpTime,
      if (followUpKind != null) 'follow_up_kind': followUpKind,
      if (followUpIntervalValue != null)
        'follow_up_interval_value': followUpIntervalValue,
      if (followUpIntervalUnit != null)
        'follow_up_interval_unit': followUpIntervalUnit,
      if (hospitalId != null) 'hospital_id': hospitalId,
      if (hospitalVisitId != null) 'hospital_visit_id': hospitalVisitId,
      if (documentDateKind != null) 'document_date_kind': documentDateKind,
      if (verificationStatus != null) 'verification_status': verificationStatus,
      if (verifiedAt != null) 'verified_at': verifiedAt,
    });
  }

  DocumentsCompanion copyWith({
    Value<int>? id,
    Value<String>? documentType,
    Value<String>? title,
    Value<DateTime?>? documentDate,
    Value<String?>? doctor,
    Value<String?>? hospital,
    Value<String>? filePath,
    Value<String>? fileKind,
    Value<DateTime>? createdAt,
    Value<String?>? patientName,
    Value<String?>? department,
    Value<String?>? diagnosis,
    Value<String?>? notes,
    Value<DateTime?>? followUpDate,
    Value<String?>? followUpInstructions,
    Value<String?>? testsOrdered,
    Value<String?>? extractedText,
    Value<String?>? extractionSource,
    Value<String?>? contentHash,
    Value<String?>? extractionEngine,
    Value<String?>? patientAge,
    Value<String?>? patientSex,
    Value<String?>? facilityLocation,
    Value<DateTime?>? reportDate,
    Value<String?>? patientIdNumber,
    Value<String?>? visitId,
    Value<String?>? doctorRole,
    Value<String?>? doctorSourceLabel,
    Value<int?>? personId,
    Value<String?>? followUpTime,
    Value<String?>? followUpKind,
    Value<int?>? followUpIntervalValue,
    Value<String?>? followUpIntervalUnit,
    Value<int?>? hospitalId,
    Value<int?>? hospitalVisitId,
    Value<String?>? documentDateKind,
    Value<String?>? verificationStatus,
    Value<DateTime?>? verifiedAt,
  }) {
    return DocumentsCompanion(
      id: id ?? this.id,
      documentType: documentType ?? this.documentType,
      title: title ?? this.title,
      documentDate: documentDate ?? this.documentDate,
      doctor: doctor ?? this.doctor,
      hospital: hospital ?? this.hospital,
      filePath: filePath ?? this.filePath,
      fileKind: fileKind ?? this.fileKind,
      createdAt: createdAt ?? this.createdAt,
      patientName: patientName ?? this.patientName,
      department: department ?? this.department,
      diagnosis: diagnosis ?? this.diagnosis,
      notes: notes ?? this.notes,
      followUpDate: followUpDate ?? this.followUpDate,
      followUpInstructions: followUpInstructions ?? this.followUpInstructions,
      testsOrdered: testsOrdered ?? this.testsOrdered,
      extractedText: extractedText ?? this.extractedText,
      extractionSource: extractionSource ?? this.extractionSource,
      contentHash: contentHash ?? this.contentHash,
      extractionEngine: extractionEngine ?? this.extractionEngine,
      patientAge: patientAge ?? this.patientAge,
      patientSex: patientSex ?? this.patientSex,
      facilityLocation: facilityLocation ?? this.facilityLocation,
      reportDate: reportDate ?? this.reportDate,
      patientIdNumber: patientIdNumber ?? this.patientIdNumber,
      visitId: visitId ?? this.visitId,
      doctorRole: doctorRole ?? this.doctorRole,
      doctorSourceLabel: doctorSourceLabel ?? this.doctorSourceLabel,
      personId: personId ?? this.personId,
      followUpTime: followUpTime ?? this.followUpTime,
      followUpKind: followUpKind ?? this.followUpKind,
      followUpIntervalValue:
          followUpIntervalValue ?? this.followUpIntervalValue,
      followUpIntervalUnit: followUpIntervalUnit ?? this.followUpIntervalUnit,
      hospitalId: hospitalId ?? this.hospitalId,
      hospitalVisitId: hospitalVisitId ?? this.hospitalVisitId,
      documentDateKind: documentDateKind ?? this.documentDateKind,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      verifiedAt: verifiedAt ?? this.verifiedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (documentType.present) {
      map['document_type'] = Variable<String>(documentType.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (documentDate.present) {
      map['document_date'] = Variable<DateTime>(documentDate.value);
    }
    if (doctor.present) {
      map['doctor'] = Variable<String>(doctor.value);
    }
    if (hospital.present) {
      map['hospital'] = Variable<String>(hospital.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (fileKind.present) {
      map['file_kind'] = Variable<String>(fileKind.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (patientName.present) {
      map['patient_name'] = Variable<String>(patientName.value);
    }
    if (department.present) {
      map['department'] = Variable<String>(department.value);
    }
    if (diagnosis.present) {
      map['diagnosis'] = Variable<String>(diagnosis.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (followUpDate.present) {
      map['follow_up_date'] = Variable<DateTime>(followUpDate.value);
    }
    if (followUpInstructions.present) {
      map['follow_up_instructions'] = Variable<String>(
        followUpInstructions.value,
      );
    }
    if (testsOrdered.present) {
      map['tests_ordered'] = Variable<String>(testsOrdered.value);
    }
    if (extractedText.present) {
      map['extracted_text'] = Variable<String>(extractedText.value);
    }
    if (extractionSource.present) {
      map['extraction_source'] = Variable<String>(extractionSource.value);
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
    }
    if (extractionEngine.present) {
      map['extraction_engine'] = Variable<String>(extractionEngine.value);
    }
    if (patientAge.present) {
      map['patient_age'] = Variable<String>(patientAge.value);
    }
    if (patientSex.present) {
      map['patient_sex'] = Variable<String>(patientSex.value);
    }
    if (facilityLocation.present) {
      map['facility_location'] = Variable<String>(facilityLocation.value);
    }
    if (reportDate.present) {
      map['report_date'] = Variable<DateTime>(reportDate.value);
    }
    if (patientIdNumber.present) {
      map['patient_id_number'] = Variable<String>(patientIdNumber.value);
    }
    if (visitId.present) {
      map['visit_id'] = Variable<String>(visitId.value);
    }
    if (doctorRole.present) {
      map['doctor_role'] = Variable<String>(doctorRole.value);
    }
    if (doctorSourceLabel.present) {
      map['doctor_source_label'] = Variable<String>(doctorSourceLabel.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<int>(personId.value);
    }
    if (followUpTime.present) {
      map['follow_up_time'] = Variable<String>(followUpTime.value);
    }
    if (followUpKind.present) {
      map['follow_up_kind'] = Variable<String>(followUpKind.value);
    }
    if (followUpIntervalValue.present) {
      map['follow_up_interval_value'] = Variable<int>(
        followUpIntervalValue.value,
      );
    }
    if (followUpIntervalUnit.present) {
      map['follow_up_interval_unit'] = Variable<String>(
        followUpIntervalUnit.value,
      );
    }
    if (hospitalId.present) {
      map['hospital_id'] = Variable<int>(hospitalId.value);
    }
    if (hospitalVisitId.present) {
      map['hospital_visit_id'] = Variable<int>(hospitalVisitId.value);
    }
    if (documentDateKind.present) {
      map['document_date_kind'] = Variable<String>(documentDateKind.value);
    }
    if (verificationStatus.present) {
      map['verification_status'] = Variable<String>(verificationStatus.value);
    }
    if (verifiedAt.present) {
      map['verified_at'] = Variable<DateTime>(verifiedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DocumentsCompanion(')
          ..write('id: $id, ')
          ..write('documentType: $documentType, ')
          ..write('title: $title, ')
          ..write('documentDate: $documentDate, ')
          ..write('doctor: $doctor, ')
          ..write('hospital: $hospital, ')
          ..write('filePath: $filePath, ')
          ..write('fileKind: $fileKind, ')
          ..write('createdAt: $createdAt, ')
          ..write('patientName: $patientName, ')
          ..write('department: $department, ')
          ..write('diagnosis: $diagnosis, ')
          ..write('notes: $notes, ')
          ..write('followUpDate: $followUpDate, ')
          ..write('followUpInstructions: $followUpInstructions, ')
          ..write('testsOrdered: $testsOrdered, ')
          ..write('extractedText: $extractedText, ')
          ..write('extractionSource: $extractionSource, ')
          ..write('contentHash: $contentHash, ')
          ..write('extractionEngine: $extractionEngine, ')
          ..write('patientAge: $patientAge, ')
          ..write('patientSex: $patientSex, ')
          ..write('facilityLocation: $facilityLocation, ')
          ..write('reportDate: $reportDate, ')
          ..write('patientIdNumber: $patientIdNumber, ')
          ..write('visitId: $visitId, ')
          ..write('doctorRole: $doctorRole, ')
          ..write('doctorSourceLabel: $doctorSourceLabel, ')
          ..write('personId: $personId, ')
          ..write('followUpTime: $followUpTime, ')
          ..write('followUpKind: $followUpKind, ')
          ..write('followUpIntervalValue: $followUpIntervalValue, ')
          ..write('followUpIntervalUnit: $followUpIntervalUnit, ')
          ..write('hospitalId: $hospitalId, ')
          ..write('hospitalVisitId: $hospitalVisitId, ')
          ..write('documentDateKind: $documentDateKind, ')
          ..write('verificationStatus: $verificationStatus, ')
          ..write('verifiedAt: $verifiedAt')
          ..write(')'))
        .toString();
  }
}

class $ReferenceSectionsTable extends ReferenceSections
    with TableInfo<$ReferenceSectionsTable, ReferenceSectionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReferenceSectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<int> documentId = GeneratedColumn<int>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES documents (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('reference_table'),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageMeta = const VerificationMeta('page');
  @override
  late final GeneratedColumn<int> page = GeneratedColumn<int>(
    'page',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _firstLineMeta = const VerificationMeta(
    'firstLine',
  );
  @override
  late final GeneratedColumn<int> firstLine = GeneratedColumn<int>(
    'first_line',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    documentId,
    position,
    kind,
    title,
    body,
    page,
    firstLine,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reference_sections';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReferenceSectionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_documentIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('page')) {
      context.handle(
        _pageMeta,
        page.isAcceptableOrUnknown(data['page']!, _pageMeta),
      );
    }
    if (data.containsKey('first_line')) {
      context.handle(
        _firstLineMeta,
        firstLine.isAcceptableOrUnknown(data['first_line']!, _firstLineMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReferenceSectionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReferenceSectionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}document_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      page: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page'],
      ),
      firstLine: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}first_line'],
      ),
    );
  }

  @override
  $ReferenceSectionsTable createAlias(String alias) {
    return $ReferenceSectionsTable(attachedDatabase, alias);
  }
}

class ReferenceSectionRow extends DataClass
    implements Insertable<ReferenceSectionRow> {
  final int id;
  final int documentId;

  /// Order on the report.
  final int position;

  /// Kind of reference information; only 'reference_table' for now.
  final String kind;

  /// Heading as written, if any.
  final String? title;

  /// The lines as written.
  final String body;

  /// Page of the original (1-based); null when unknown.
  final int? page;

  /// Line in the extracted text where it starts (1-based); for "show where".
  final int? firstLine;
  const ReferenceSectionRow({
    required this.id,
    required this.documentId,
    required this.position,
    required this.kind,
    this.title,
    required this.body,
    this.page,
    this.firstLine,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['document_id'] = Variable<int>(documentId);
    map['position'] = Variable<int>(position);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    map['body'] = Variable<String>(body);
    if (!nullToAbsent || page != null) {
      map['page'] = Variable<int>(page);
    }
    if (!nullToAbsent || firstLine != null) {
      map['first_line'] = Variable<int>(firstLine);
    }
    return map;
  }

  ReferenceSectionsCompanion toCompanion(bool nullToAbsent) {
    return ReferenceSectionsCompanion(
      id: Value(id),
      documentId: Value(documentId),
      position: Value(position),
      kind: Value(kind),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      body: Value(body),
      page: page == null && nullToAbsent ? const Value.absent() : Value(page),
      firstLine: firstLine == null && nullToAbsent
          ? const Value.absent()
          : Value(firstLine),
    );
  }

  factory ReferenceSectionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReferenceSectionRow(
      id: serializer.fromJson<int>(json['id']),
      documentId: serializer.fromJson<int>(json['documentId']),
      position: serializer.fromJson<int>(json['position']),
      kind: serializer.fromJson<String>(json['kind']),
      title: serializer.fromJson<String?>(json['title']),
      body: serializer.fromJson<String>(json['body']),
      page: serializer.fromJson<int?>(json['page']),
      firstLine: serializer.fromJson<int?>(json['firstLine']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'documentId': serializer.toJson<int>(documentId),
      'position': serializer.toJson<int>(position),
      'kind': serializer.toJson<String>(kind),
      'title': serializer.toJson<String?>(title),
      'body': serializer.toJson<String>(body),
      'page': serializer.toJson<int?>(page),
      'firstLine': serializer.toJson<int?>(firstLine),
    };
  }

  ReferenceSectionRow copyWith({
    int? id,
    int? documentId,
    int? position,
    String? kind,
    Value<String?> title = const Value.absent(),
    String? body,
    Value<int?> page = const Value.absent(),
    Value<int?> firstLine = const Value.absent(),
  }) => ReferenceSectionRow(
    id: id ?? this.id,
    documentId: documentId ?? this.documentId,
    position: position ?? this.position,
    kind: kind ?? this.kind,
    title: title.present ? title.value : this.title,
    body: body ?? this.body,
    page: page.present ? page.value : this.page,
    firstLine: firstLine.present ? firstLine.value : this.firstLine,
  );
  ReferenceSectionRow copyWithCompanion(ReferenceSectionsCompanion data) {
    return ReferenceSectionRow(
      id: data.id.present ? data.id.value : this.id,
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      position: data.position.present ? data.position.value : this.position,
      kind: data.kind.present ? data.kind.value : this.kind,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      page: data.page.present ? data.page.value : this.page,
      firstLine: data.firstLine.present ? data.firstLine.value : this.firstLine,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReferenceSectionRow(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('position: $position, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('page: $page, ')
          ..write('firstLine: $firstLine')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, documentId, position, kind, title, body, page, firstLine);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReferenceSectionRow &&
          other.id == this.id &&
          other.documentId == this.documentId &&
          other.position == this.position &&
          other.kind == this.kind &&
          other.title == this.title &&
          other.body == this.body &&
          other.page == this.page &&
          other.firstLine == this.firstLine);
}

class ReferenceSectionsCompanion extends UpdateCompanion<ReferenceSectionRow> {
  final Value<int> id;
  final Value<int> documentId;
  final Value<int> position;
  final Value<String> kind;
  final Value<String?> title;
  final Value<String> body;
  final Value<int?> page;
  final Value<int?> firstLine;
  const ReferenceSectionsCompanion({
    this.id = const Value.absent(),
    this.documentId = const Value.absent(),
    this.position = const Value.absent(),
    this.kind = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.page = const Value.absent(),
    this.firstLine = const Value.absent(),
  });
  ReferenceSectionsCompanion.insert({
    this.id = const Value.absent(),
    required int documentId,
    required int position,
    this.kind = const Value.absent(),
    this.title = const Value.absent(),
    required String body,
    this.page = const Value.absent(),
    this.firstLine = const Value.absent(),
  }) : documentId = Value(documentId),
       position = Value(position),
       body = Value(body);
  static Insertable<ReferenceSectionRow> custom({
    Expression<int>? id,
    Expression<int>? documentId,
    Expression<int>? position,
    Expression<String>? kind,
    Expression<String>? title,
    Expression<String>? body,
    Expression<int>? page,
    Expression<int>? firstLine,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (documentId != null) 'document_id': documentId,
      if (position != null) 'position': position,
      if (kind != null) 'kind': kind,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (page != null) 'page': page,
      if (firstLine != null) 'first_line': firstLine,
    });
  }

  ReferenceSectionsCompanion copyWith({
    Value<int>? id,
    Value<int>? documentId,
    Value<int>? position,
    Value<String>? kind,
    Value<String?>? title,
    Value<String>? body,
    Value<int?>? page,
    Value<int?>? firstLine,
  }) {
    return ReferenceSectionsCompanion(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      position: position ?? this.position,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      body: body ?? this.body,
      page: page ?? this.page,
      firstLine: firstLine ?? this.firstLine,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (documentId.present) {
      map['document_id'] = Variable<int>(documentId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (page.present) {
      map['page'] = Variable<int>(page.value);
    }
    if (firstLine.present) {
      map['first_line'] = Variable<int>(firstLine.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReferenceSectionsCompanion(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('position: $position, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('page: $page, ')
          ..write('firstLine: $firstLine')
          ..write(')'))
        .toString();
  }
}

class $LabResultsTable extends LabResults
    with TableInfo<$LabResultsTable, LabResultRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LabResultsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<int> documentId = GeneratedColumn<int>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES documents (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _testNameMeta = const VerificationMeta(
    'testName',
  );
  @override
  late final GeneratedColumn<String> testName = GeneratedColumn<String>(
    'test_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referenceRangeMeta = const VerificationMeta(
    'referenceRange',
  );
  @override
  late final GeneratedColumn<String> referenceRange = GeneratedColumn<String>(
    'reference_range',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _flagMeta = const VerificationMeta('flag');
  @override
  late final GeneratedColumn<String> flag = GeneratedColumn<String>(
    'flag',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _methodMeta = const VerificationMeta('method');
  @override
  late final GeneratedColumn<String> method = GeneratedColumn<String>(
    'method',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pageMeta = const VerificationMeta('page');
  @override
  late final GeneratedColumn<int> page = GeneratedColumn<int>(
    'page',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _approvedMeta = const VerificationMeta(
    'approved',
  );
  @override
  late final GeneratedColumn<bool> approved = GeneratedColumn<bool>(
    'approved',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("approved" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    documentId,
    position,
    testName,
    value,
    unit,
    referenceRange,
    flag,
    method,
    page,
    approved,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lab_results';
  @override
  VerificationContext validateIntegrity(
    Insertable<LabResultRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_documentIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('test_name')) {
      context.handle(
        _testNameMeta,
        testName.isAcceptableOrUnknown(data['test_name']!, _testNameMeta),
      );
    } else if (isInserting) {
      context.missing(_testNameMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    }
    if (data.containsKey('reference_range')) {
      context.handle(
        _referenceRangeMeta,
        referenceRange.isAcceptableOrUnknown(
          data['reference_range']!,
          _referenceRangeMeta,
        ),
      );
    }
    if (data.containsKey('flag')) {
      context.handle(
        _flagMeta,
        flag.isAcceptableOrUnknown(data['flag']!, _flagMeta),
      );
    }
    if (data.containsKey('method')) {
      context.handle(
        _methodMeta,
        method.isAcceptableOrUnknown(data['method']!, _methodMeta),
      );
    }
    if (data.containsKey('page')) {
      context.handle(
        _pageMeta,
        page.isAcceptableOrUnknown(data['page']!, _pageMeta),
      );
    }
    if (data.containsKey('approved')) {
      context.handle(
        _approvedMeta,
        approved.isAcceptableOrUnknown(data['approved']!, _approvedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LabResultRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LabResultRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}document_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      testName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}test_name'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      ),
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      ),
      referenceRange: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference_range'],
      ),
      flag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flag'],
      ),
      method: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}method'],
      ),
      page: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page'],
      ),
      approved: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}approved'],
      )!,
    );
  }

  @override
  $LabResultsTable createAlias(String alias) {
    return $LabResultsTable(attachedDatabase, alias);
  }
}

class LabResultRow extends DataClass implements Insertable<LabResultRow> {
  final int id;
  final int documentId;

  /// Order as printed on the report.
  final int position;
  final String testName;
  final String? value;
  final String? unit;
  final String? referenceRange;
  final String? flag;

  /// Test method as written ("Jaffe", "ISE (Indirect)"). (v4)
  final String? method;

  /// Page of the original document the row was read from (1-based); null
  /// when unknown (all rows saved before v11). (v11)
  final int? page;

  /// False for a row the user left unresolved on review: kept with its
  /// record, shown only there, and never used by Test Results, charts,
  /// the timeline, summaries or reminders. Every row saved before v21 was
  /// confirmed through the review gate, so it is approved. (v21)
  final bool approved;
  const LabResultRow({
    required this.id,
    required this.documentId,
    required this.position,
    required this.testName,
    this.value,
    this.unit,
    this.referenceRange,
    this.flag,
    this.method,
    this.page,
    required this.approved,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['document_id'] = Variable<int>(documentId);
    map['position'] = Variable<int>(position);
    map['test_name'] = Variable<String>(testName);
    if (!nullToAbsent || value != null) {
      map['value'] = Variable<String>(value);
    }
    if (!nullToAbsent || unit != null) {
      map['unit'] = Variable<String>(unit);
    }
    if (!nullToAbsent || referenceRange != null) {
      map['reference_range'] = Variable<String>(referenceRange);
    }
    if (!nullToAbsent || flag != null) {
      map['flag'] = Variable<String>(flag);
    }
    if (!nullToAbsent || method != null) {
      map['method'] = Variable<String>(method);
    }
    if (!nullToAbsent || page != null) {
      map['page'] = Variable<int>(page);
    }
    map['approved'] = Variable<bool>(approved);
    return map;
  }

  LabResultsCompanion toCompanion(bool nullToAbsent) {
    return LabResultsCompanion(
      id: Value(id),
      documentId: Value(documentId),
      position: Value(position),
      testName: Value(testName),
      value: value == null && nullToAbsent
          ? const Value.absent()
          : Value(value),
      unit: unit == null && nullToAbsent ? const Value.absent() : Value(unit),
      referenceRange: referenceRange == null && nullToAbsent
          ? const Value.absent()
          : Value(referenceRange),
      flag: flag == null && nullToAbsent ? const Value.absent() : Value(flag),
      method: method == null && nullToAbsent
          ? const Value.absent()
          : Value(method),
      page: page == null && nullToAbsent ? const Value.absent() : Value(page),
      approved: Value(approved),
    );
  }

  factory LabResultRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LabResultRow(
      id: serializer.fromJson<int>(json['id']),
      documentId: serializer.fromJson<int>(json['documentId']),
      position: serializer.fromJson<int>(json['position']),
      testName: serializer.fromJson<String>(json['testName']),
      value: serializer.fromJson<String?>(json['value']),
      unit: serializer.fromJson<String?>(json['unit']),
      referenceRange: serializer.fromJson<String?>(json['referenceRange']),
      flag: serializer.fromJson<String?>(json['flag']),
      method: serializer.fromJson<String?>(json['method']),
      page: serializer.fromJson<int?>(json['page']),
      approved: serializer.fromJson<bool>(json['approved']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'documentId': serializer.toJson<int>(documentId),
      'position': serializer.toJson<int>(position),
      'testName': serializer.toJson<String>(testName),
      'value': serializer.toJson<String?>(value),
      'unit': serializer.toJson<String?>(unit),
      'referenceRange': serializer.toJson<String?>(referenceRange),
      'flag': serializer.toJson<String?>(flag),
      'method': serializer.toJson<String?>(method),
      'page': serializer.toJson<int?>(page),
      'approved': serializer.toJson<bool>(approved),
    };
  }

  LabResultRow copyWith({
    int? id,
    int? documentId,
    int? position,
    String? testName,
    Value<String?> value = const Value.absent(),
    Value<String?> unit = const Value.absent(),
    Value<String?> referenceRange = const Value.absent(),
    Value<String?> flag = const Value.absent(),
    Value<String?> method = const Value.absent(),
    Value<int?> page = const Value.absent(),
    bool? approved,
  }) => LabResultRow(
    id: id ?? this.id,
    documentId: documentId ?? this.documentId,
    position: position ?? this.position,
    testName: testName ?? this.testName,
    value: value.present ? value.value : this.value,
    unit: unit.present ? unit.value : this.unit,
    referenceRange: referenceRange.present
        ? referenceRange.value
        : this.referenceRange,
    flag: flag.present ? flag.value : this.flag,
    method: method.present ? method.value : this.method,
    page: page.present ? page.value : this.page,
    approved: approved ?? this.approved,
  );
  LabResultRow copyWithCompanion(LabResultsCompanion data) {
    return LabResultRow(
      id: data.id.present ? data.id.value : this.id,
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      position: data.position.present ? data.position.value : this.position,
      testName: data.testName.present ? data.testName.value : this.testName,
      value: data.value.present ? data.value.value : this.value,
      unit: data.unit.present ? data.unit.value : this.unit,
      referenceRange: data.referenceRange.present
          ? data.referenceRange.value
          : this.referenceRange,
      flag: data.flag.present ? data.flag.value : this.flag,
      method: data.method.present ? data.method.value : this.method,
      page: data.page.present ? data.page.value : this.page,
      approved: data.approved.present ? data.approved.value : this.approved,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LabResultRow(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('position: $position, ')
          ..write('testName: $testName, ')
          ..write('value: $value, ')
          ..write('unit: $unit, ')
          ..write('referenceRange: $referenceRange, ')
          ..write('flag: $flag, ')
          ..write('method: $method, ')
          ..write('page: $page, ')
          ..write('approved: $approved')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    documentId,
    position,
    testName,
    value,
    unit,
    referenceRange,
    flag,
    method,
    page,
    approved,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LabResultRow &&
          other.id == this.id &&
          other.documentId == this.documentId &&
          other.position == this.position &&
          other.testName == this.testName &&
          other.value == this.value &&
          other.unit == this.unit &&
          other.referenceRange == this.referenceRange &&
          other.flag == this.flag &&
          other.method == this.method &&
          other.page == this.page &&
          other.approved == this.approved);
}

class LabResultsCompanion extends UpdateCompanion<LabResultRow> {
  final Value<int> id;
  final Value<int> documentId;
  final Value<int> position;
  final Value<String> testName;
  final Value<String?> value;
  final Value<String?> unit;
  final Value<String?> referenceRange;
  final Value<String?> flag;
  final Value<String?> method;
  final Value<int?> page;
  final Value<bool> approved;
  const LabResultsCompanion({
    this.id = const Value.absent(),
    this.documentId = const Value.absent(),
    this.position = const Value.absent(),
    this.testName = const Value.absent(),
    this.value = const Value.absent(),
    this.unit = const Value.absent(),
    this.referenceRange = const Value.absent(),
    this.flag = const Value.absent(),
    this.method = const Value.absent(),
    this.page = const Value.absent(),
    this.approved = const Value.absent(),
  });
  LabResultsCompanion.insert({
    this.id = const Value.absent(),
    required int documentId,
    required int position,
    required String testName,
    this.value = const Value.absent(),
    this.unit = const Value.absent(),
    this.referenceRange = const Value.absent(),
    this.flag = const Value.absent(),
    this.method = const Value.absent(),
    this.page = const Value.absent(),
    this.approved = const Value.absent(),
  }) : documentId = Value(documentId),
       position = Value(position),
       testName = Value(testName);
  static Insertable<LabResultRow> custom({
    Expression<int>? id,
    Expression<int>? documentId,
    Expression<int>? position,
    Expression<String>? testName,
    Expression<String>? value,
    Expression<String>? unit,
    Expression<String>? referenceRange,
    Expression<String>? flag,
    Expression<String>? method,
    Expression<int>? page,
    Expression<bool>? approved,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (documentId != null) 'document_id': documentId,
      if (position != null) 'position': position,
      if (testName != null) 'test_name': testName,
      if (value != null) 'value': value,
      if (unit != null) 'unit': unit,
      if (referenceRange != null) 'reference_range': referenceRange,
      if (flag != null) 'flag': flag,
      if (method != null) 'method': method,
      if (page != null) 'page': page,
      if (approved != null) 'approved': approved,
    });
  }

  LabResultsCompanion copyWith({
    Value<int>? id,
    Value<int>? documentId,
    Value<int>? position,
    Value<String>? testName,
    Value<String?>? value,
    Value<String?>? unit,
    Value<String?>? referenceRange,
    Value<String?>? flag,
    Value<String?>? method,
    Value<int?>? page,
    Value<bool>? approved,
  }) {
    return LabResultsCompanion(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      position: position ?? this.position,
      testName: testName ?? this.testName,
      value: value ?? this.value,
      unit: unit ?? this.unit,
      referenceRange: referenceRange ?? this.referenceRange,
      flag: flag ?? this.flag,
      method: method ?? this.method,
      page: page ?? this.page,
      approved: approved ?? this.approved,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (documentId.present) {
      map['document_id'] = Variable<int>(documentId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (testName.present) {
      map['test_name'] = Variable<String>(testName.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (referenceRange.present) {
      map['reference_range'] = Variable<String>(referenceRange.value);
    }
    if (flag.present) {
      map['flag'] = Variable<String>(flag.value);
    }
    if (method.present) {
      map['method'] = Variable<String>(method.value);
    }
    if (page.present) {
      map['page'] = Variable<int>(page.value);
    }
    if (approved.present) {
      map['approved'] = Variable<bool>(approved.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LabResultsCompanion(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('position: $position, ')
          ..write('testName: $testName, ')
          ..write('value: $value, ')
          ..write('unit: $unit, ')
          ..write('referenceRange: $referenceRange, ')
          ..write('flag: $flag, ')
          ..write('method: $method, ')
          ..write('page: $page, ')
          ..write('approved: $approved')
          ..write(')'))
        .toString();
  }
}

class $MedicinesTable extends Medicines
    with TableInfo<$MedicinesTable, MedicineRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MedicinesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<int> documentId = GeneratedColumn<int>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES documents (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dosageMeta = const VerificationMeta('dosage');
  @override
  late final GeneratedColumn<String> dosage = GeneratedColumn<String>(
    'dosage',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _frequencyMeta = const VerificationMeta(
    'frequency',
  );
  @override
  late final GeneratedColumn<String> frequency = GeneratedColumn<String>(
    'frequency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMeta = const VerificationMeta(
    'duration',
  );
  @override
  late final GeneratedColumn<String> duration = GeneratedColumn<String>(
    'duration',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _instructionsMeta = const VerificationMeta(
    'instructions',
  );
  @override
  late final GeneratedColumn<String> instructions = GeneratedColumn<String>(
    'instructions',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pageMeta = const VerificationMeta('page');
  @override
  late final GeneratedColumn<int> page = GeneratedColumn<int>(
    'page',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _routeMeta = const VerificationMeta('route');
  @override
  late final GeneratedColumn<String> route = GeneratedColumn<String>(
    'route',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    documentId,
    position,
    name,
    dosage,
    frequency,
    duration,
    instructions,
    page,
    route,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'medicines';
  @override
  VerificationContext validateIntegrity(
    Insertable<MedicineRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_documentIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('dosage')) {
      context.handle(
        _dosageMeta,
        dosage.isAcceptableOrUnknown(data['dosage']!, _dosageMeta),
      );
    }
    if (data.containsKey('frequency')) {
      context.handle(
        _frequencyMeta,
        frequency.isAcceptableOrUnknown(data['frequency']!, _frequencyMeta),
      );
    }
    if (data.containsKey('duration')) {
      context.handle(
        _durationMeta,
        duration.isAcceptableOrUnknown(data['duration']!, _durationMeta),
      );
    }
    if (data.containsKey('instructions')) {
      context.handle(
        _instructionsMeta,
        instructions.isAcceptableOrUnknown(
          data['instructions']!,
          _instructionsMeta,
        ),
      );
    }
    if (data.containsKey('page')) {
      context.handle(
        _pageMeta,
        page.isAcceptableOrUnknown(data['page']!, _pageMeta),
      );
    }
    if (data.containsKey('route')) {
      context.handle(
        _routeMeta,
        route.isAcceptableOrUnknown(data['route']!, _routeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MedicineRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MedicineRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}document_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      dosage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dosage'],
      ),
      frequency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}frequency'],
      ),
      duration: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}duration'],
      ),
      instructions: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}instructions'],
      ),
      page: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page'],
      ),
      route: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}route'],
      ),
    );
  }

  @override
  $MedicinesTable createAlias(String alias) {
    return $MedicinesTable(attachedDatabase, alias);
  }
}

class MedicineRow extends DataClass implements Insertable<MedicineRow> {
  final int id;
  final int documentId;
  final int position;
  final String name;
  final String? dosage;
  final String? frequency;
  final String? duration;
  final String? instructions;

  /// Page of the original document the medicine was read from (1-based);
  /// null when unknown (all rows saved before v11). (v11)
  final int? page;

  /// Route as printed ("Oral", "IV", "SC"); null when not printed. (v19)
  final String? route;
  const MedicineRow({
    required this.id,
    required this.documentId,
    required this.position,
    required this.name,
    this.dosage,
    this.frequency,
    this.duration,
    this.instructions,
    this.page,
    this.route,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['document_id'] = Variable<int>(documentId);
    map['position'] = Variable<int>(position);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || dosage != null) {
      map['dosage'] = Variable<String>(dosage);
    }
    if (!nullToAbsent || frequency != null) {
      map['frequency'] = Variable<String>(frequency);
    }
    if (!nullToAbsent || duration != null) {
      map['duration'] = Variable<String>(duration);
    }
    if (!nullToAbsent || instructions != null) {
      map['instructions'] = Variable<String>(instructions);
    }
    if (!nullToAbsent || page != null) {
      map['page'] = Variable<int>(page);
    }
    if (!nullToAbsent || route != null) {
      map['route'] = Variable<String>(route);
    }
    return map;
  }

  MedicinesCompanion toCompanion(bool nullToAbsent) {
    return MedicinesCompanion(
      id: Value(id),
      documentId: Value(documentId),
      position: Value(position),
      name: Value(name),
      dosage: dosage == null && nullToAbsent
          ? const Value.absent()
          : Value(dosage),
      frequency: frequency == null && nullToAbsent
          ? const Value.absent()
          : Value(frequency),
      duration: duration == null && nullToAbsent
          ? const Value.absent()
          : Value(duration),
      instructions: instructions == null && nullToAbsent
          ? const Value.absent()
          : Value(instructions),
      page: page == null && nullToAbsent ? const Value.absent() : Value(page),
      route: route == null && nullToAbsent
          ? const Value.absent()
          : Value(route),
    );
  }

  factory MedicineRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MedicineRow(
      id: serializer.fromJson<int>(json['id']),
      documentId: serializer.fromJson<int>(json['documentId']),
      position: serializer.fromJson<int>(json['position']),
      name: serializer.fromJson<String>(json['name']),
      dosage: serializer.fromJson<String?>(json['dosage']),
      frequency: serializer.fromJson<String?>(json['frequency']),
      duration: serializer.fromJson<String?>(json['duration']),
      instructions: serializer.fromJson<String?>(json['instructions']),
      page: serializer.fromJson<int?>(json['page']),
      route: serializer.fromJson<String?>(json['route']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'documentId': serializer.toJson<int>(documentId),
      'position': serializer.toJson<int>(position),
      'name': serializer.toJson<String>(name),
      'dosage': serializer.toJson<String?>(dosage),
      'frequency': serializer.toJson<String?>(frequency),
      'duration': serializer.toJson<String?>(duration),
      'instructions': serializer.toJson<String?>(instructions),
      'page': serializer.toJson<int?>(page),
      'route': serializer.toJson<String?>(route),
    };
  }

  MedicineRow copyWith({
    int? id,
    int? documentId,
    int? position,
    String? name,
    Value<String?> dosage = const Value.absent(),
    Value<String?> frequency = const Value.absent(),
    Value<String?> duration = const Value.absent(),
    Value<String?> instructions = const Value.absent(),
    Value<int?> page = const Value.absent(),
    Value<String?> route = const Value.absent(),
  }) => MedicineRow(
    id: id ?? this.id,
    documentId: documentId ?? this.documentId,
    position: position ?? this.position,
    name: name ?? this.name,
    dosage: dosage.present ? dosage.value : this.dosage,
    frequency: frequency.present ? frequency.value : this.frequency,
    duration: duration.present ? duration.value : this.duration,
    instructions: instructions.present ? instructions.value : this.instructions,
    page: page.present ? page.value : this.page,
    route: route.present ? route.value : this.route,
  );
  MedicineRow copyWithCompanion(MedicinesCompanion data) {
    return MedicineRow(
      id: data.id.present ? data.id.value : this.id,
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      position: data.position.present ? data.position.value : this.position,
      name: data.name.present ? data.name.value : this.name,
      dosage: data.dosage.present ? data.dosage.value : this.dosage,
      frequency: data.frequency.present ? data.frequency.value : this.frequency,
      duration: data.duration.present ? data.duration.value : this.duration,
      instructions: data.instructions.present
          ? data.instructions.value
          : this.instructions,
      page: data.page.present ? data.page.value : this.page,
      route: data.route.present ? data.route.value : this.route,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MedicineRow(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('position: $position, ')
          ..write('name: $name, ')
          ..write('dosage: $dosage, ')
          ..write('frequency: $frequency, ')
          ..write('duration: $duration, ')
          ..write('instructions: $instructions, ')
          ..write('page: $page, ')
          ..write('route: $route')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    documentId,
    position,
    name,
    dosage,
    frequency,
    duration,
    instructions,
    page,
    route,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MedicineRow &&
          other.id == this.id &&
          other.documentId == this.documentId &&
          other.position == this.position &&
          other.name == this.name &&
          other.dosage == this.dosage &&
          other.frequency == this.frequency &&
          other.duration == this.duration &&
          other.instructions == this.instructions &&
          other.page == this.page &&
          other.route == this.route);
}

class MedicinesCompanion extends UpdateCompanion<MedicineRow> {
  final Value<int> id;
  final Value<int> documentId;
  final Value<int> position;
  final Value<String> name;
  final Value<String?> dosage;
  final Value<String?> frequency;
  final Value<String?> duration;
  final Value<String?> instructions;
  final Value<int?> page;
  final Value<String?> route;
  const MedicinesCompanion({
    this.id = const Value.absent(),
    this.documentId = const Value.absent(),
    this.position = const Value.absent(),
    this.name = const Value.absent(),
    this.dosage = const Value.absent(),
    this.frequency = const Value.absent(),
    this.duration = const Value.absent(),
    this.instructions = const Value.absent(),
    this.page = const Value.absent(),
    this.route = const Value.absent(),
  });
  MedicinesCompanion.insert({
    this.id = const Value.absent(),
    required int documentId,
    required int position,
    required String name,
    this.dosage = const Value.absent(),
    this.frequency = const Value.absent(),
    this.duration = const Value.absent(),
    this.instructions = const Value.absent(),
    this.page = const Value.absent(),
    this.route = const Value.absent(),
  }) : documentId = Value(documentId),
       position = Value(position),
       name = Value(name);
  static Insertable<MedicineRow> custom({
    Expression<int>? id,
    Expression<int>? documentId,
    Expression<int>? position,
    Expression<String>? name,
    Expression<String>? dosage,
    Expression<String>? frequency,
    Expression<String>? duration,
    Expression<String>? instructions,
    Expression<int>? page,
    Expression<String>? route,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (documentId != null) 'document_id': documentId,
      if (position != null) 'position': position,
      if (name != null) 'name': name,
      if (dosage != null) 'dosage': dosage,
      if (frequency != null) 'frequency': frequency,
      if (duration != null) 'duration': duration,
      if (instructions != null) 'instructions': instructions,
      if (page != null) 'page': page,
      if (route != null) 'route': route,
    });
  }

  MedicinesCompanion copyWith({
    Value<int>? id,
    Value<int>? documentId,
    Value<int>? position,
    Value<String>? name,
    Value<String?>? dosage,
    Value<String?>? frequency,
    Value<String?>? duration,
    Value<String?>? instructions,
    Value<int?>? page,
    Value<String?>? route,
  }) {
    return MedicinesCompanion(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      position: position ?? this.position,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      frequency: frequency ?? this.frequency,
      duration: duration ?? this.duration,
      instructions: instructions ?? this.instructions,
      page: page ?? this.page,
      route: route ?? this.route,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (documentId.present) {
      map['document_id'] = Variable<int>(documentId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (dosage.present) {
      map['dosage'] = Variable<String>(dosage.value);
    }
    if (frequency.present) {
      map['frequency'] = Variable<String>(frequency.value);
    }
    if (duration.present) {
      map['duration'] = Variable<String>(duration.value);
    }
    if (instructions.present) {
      map['instructions'] = Variable<String>(instructions.value);
    }
    if (page.present) {
      map['page'] = Variable<int>(page.value);
    }
    if (route.present) {
      map['route'] = Variable<String>(route.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MedicinesCompanion(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('position: $position, ')
          ..write('name: $name, ')
          ..write('dosage: $dosage, ')
          ..write('frequency: $frequency, ')
          ..write('duration: $duration, ')
          ..write('instructions: $instructions, ')
          ..write('page: $page, ')
          ..write('route: $route')
          ..write(')'))
        .toString();
  }
}

class $ImagingReportsTable extends ImagingReports
    with TableInfo<$ImagingReportsTable, ImagingReportRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ImagingReportsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<int> documentId = GeneratedColumn<int>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES documents (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _scanTypeMeta = const VerificationMeta(
    'scanType',
  );
  @override
  late final GeneratedColumn<String> scanType = GeneratedColumn<String>(
    'scan_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bodyPartMeta = const VerificationMeta(
    'bodyPart',
  );
  @override
  late final GeneratedColumn<String> bodyPart = GeneratedColumn<String>(
    'body_part',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _findingsMeta = const VerificationMeta(
    'findings',
  );
  @override
  late final GeneratedColumn<String> findings = GeneratedColumn<String>(
    'findings',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _impressionMeta = const VerificationMeta(
    'impression',
  );
  @override
  late final GeneratedColumn<String> impression = GeneratedColumn<String>(
    'impression',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    documentId,
    scanType,
    bodyPart,
    findings,
    impression,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'imaging_reports';
  @override
  VerificationContext validateIntegrity(
    Insertable<ImagingReportRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    }
    if (data.containsKey('scan_type')) {
      context.handle(
        _scanTypeMeta,
        scanType.isAcceptableOrUnknown(data['scan_type']!, _scanTypeMeta),
      );
    }
    if (data.containsKey('body_part')) {
      context.handle(
        _bodyPartMeta,
        bodyPart.isAcceptableOrUnknown(data['body_part']!, _bodyPartMeta),
      );
    }
    if (data.containsKey('findings')) {
      context.handle(
        _findingsMeta,
        findings.isAcceptableOrUnknown(data['findings']!, _findingsMeta),
      );
    }
    if (data.containsKey('impression')) {
      context.handle(
        _impressionMeta,
        impression.isAcceptableOrUnknown(data['impression']!, _impressionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {documentId};
  @override
  ImagingReportRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ImagingReportRow(
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}document_id'],
      )!,
      scanType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scan_type'],
      ),
      bodyPart: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body_part'],
      ),
      findings: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}findings'],
      ),
      impression: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}impression'],
      ),
    );
  }

  @override
  $ImagingReportsTable createAlias(String alias) {
    return $ImagingReportsTable(attachedDatabase, alias);
  }
}

class ImagingReportRow extends DataClass
    implements Insertable<ImagingReportRow> {
  final int documentId;
  final String? scanType;
  final String? bodyPart;
  final String? findings;
  final String? impression;
  const ImagingReportRow({
    required this.documentId,
    this.scanType,
    this.bodyPart,
    this.findings,
    this.impression,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['document_id'] = Variable<int>(documentId);
    if (!nullToAbsent || scanType != null) {
      map['scan_type'] = Variable<String>(scanType);
    }
    if (!nullToAbsent || bodyPart != null) {
      map['body_part'] = Variable<String>(bodyPart);
    }
    if (!nullToAbsent || findings != null) {
      map['findings'] = Variable<String>(findings);
    }
    if (!nullToAbsent || impression != null) {
      map['impression'] = Variable<String>(impression);
    }
    return map;
  }

  ImagingReportsCompanion toCompanion(bool nullToAbsent) {
    return ImagingReportsCompanion(
      documentId: Value(documentId),
      scanType: scanType == null && nullToAbsent
          ? const Value.absent()
          : Value(scanType),
      bodyPart: bodyPart == null && nullToAbsent
          ? const Value.absent()
          : Value(bodyPart),
      findings: findings == null && nullToAbsent
          ? const Value.absent()
          : Value(findings),
      impression: impression == null && nullToAbsent
          ? const Value.absent()
          : Value(impression),
    );
  }

  factory ImagingReportRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ImagingReportRow(
      documentId: serializer.fromJson<int>(json['documentId']),
      scanType: serializer.fromJson<String?>(json['scanType']),
      bodyPart: serializer.fromJson<String?>(json['bodyPart']),
      findings: serializer.fromJson<String?>(json['findings']),
      impression: serializer.fromJson<String?>(json['impression']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'documentId': serializer.toJson<int>(documentId),
      'scanType': serializer.toJson<String?>(scanType),
      'bodyPart': serializer.toJson<String?>(bodyPart),
      'findings': serializer.toJson<String?>(findings),
      'impression': serializer.toJson<String?>(impression),
    };
  }

  ImagingReportRow copyWith({
    int? documentId,
    Value<String?> scanType = const Value.absent(),
    Value<String?> bodyPart = const Value.absent(),
    Value<String?> findings = const Value.absent(),
    Value<String?> impression = const Value.absent(),
  }) => ImagingReportRow(
    documentId: documentId ?? this.documentId,
    scanType: scanType.present ? scanType.value : this.scanType,
    bodyPart: bodyPart.present ? bodyPart.value : this.bodyPart,
    findings: findings.present ? findings.value : this.findings,
    impression: impression.present ? impression.value : this.impression,
  );
  ImagingReportRow copyWithCompanion(ImagingReportsCompanion data) {
    return ImagingReportRow(
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      scanType: data.scanType.present ? data.scanType.value : this.scanType,
      bodyPart: data.bodyPart.present ? data.bodyPart.value : this.bodyPart,
      findings: data.findings.present ? data.findings.value : this.findings,
      impression: data.impression.present
          ? data.impression.value
          : this.impression,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ImagingReportRow(')
          ..write('documentId: $documentId, ')
          ..write('scanType: $scanType, ')
          ..write('bodyPart: $bodyPart, ')
          ..write('findings: $findings, ')
          ..write('impression: $impression')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(documentId, scanType, bodyPart, findings, impression);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ImagingReportRow &&
          other.documentId == this.documentId &&
          other.scanType == this.scanType &&
          other.bodyPart == this.bodyPart &&
          other.findings == this.findings &&
          other.impression == this.impression);
}

class ImagingReportsCompanion extends UpdateCompanion<ImagingReportRow> {
  final Value<int> documentId;
  final Value<String?> scanType;
  final Value<String?> bodyPart;
  final Value<String?> findings;
  final Value<String?> impression;
  const ImagingReportsCompanion({
    this.documentId = const Value.absent(),
    this.scanType = const Value.absent(),
    this.bodyPart = const Value.absent(),
    this.findings = const Value.absent(),
    this.impression = const Value.absent(),
  });
  ImagingReportsCompanion.insert({
    this.documentId = const Value.absent(),
    this.scanType = const Value.absent(),
    this.bodyPart = const Value.absent(),
    this.findings = const Value.absent(),
    this.impression = const Value.absent(),
  });
  static Insertable<ImagingReportRow> custom({
    Expression<int>? documentId,
    Expression<String>? scanType,
    Expression<String>? bodyPart,
    Expression<String>? findings,
    Expression<String>? impression,
  }) {
    return RawValuesInsertable({
      if (documentId != null) 'document_id': documentId,
      if (scanType != null) 'scan_type': scanType,
      if (bodyPart != null) 'body_part': bodyPart,
      if (findings != null) 'findings': findings,
      if (impression != null) 'impression': impression,
    });
  }

  ImagingReportsCompanion copyWith({
    Value<int>? documentId,
    Value<String?>? scanType,
    Value<String?>? bodyPart,
    Value<String?>? findings,
    Value<String?>? impression,
  }) {
    return ImagingReportsCompanion(
      documentId: documentId ?? this.documentId,
      scanType: scanType ?? this.scanType,
      bodyPart: bodyPart ?? this.bodyPart,
      findings: findings ?? this.findings,
      impression: impression ?? this.impression,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (documentId.present) {
      map['document_id'] = Variable<int>(documentId.value);
    }
    if (scanType.present) {
      map['scan_type'] = Variable<String>(scanType.value);
    }
    if (bodyPart.present) {
      map['body_part'] = Variable<String>(bodyPart.value);
    }
    if (findings.present) {
      map['findings'] = Variable<String>(findings.value);
    }
    if (impression.present) {
      map['impression'] = Variable<String>(impression.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ImagingReportsCompanion(')
          ..write('documentId: $documentId, ')
          ..write('scanType: $scanType, ')
          ..write('bodyPart: $bodyPart, ')
          ..write('findings: $findings, ')
          ..write('impression: $impression')
          ..write(')'))
        .toString();
  }
}

class $MedicalBillsTable extends MedicalBills
    with TableInfo<$MedicalBillsTable, MedicalBillRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MedicalBillsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<int> documentId = GeneratedColumn<int>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES documents (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _billNumberMeta = const VerificationMeta(
    'billNumber',
  );
  @override
  late final GeneratedColumn<String> billNumber = GeneratedColumn<String>(
    'bill_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalAmountMeta = const VerificationMeta(
    'totalAmount',
  );
  @override
  late final GeneratedColumn<String> totalAmount = GeneratedColumn<String>(
    'total_amount',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [documentId, billNumber, totalAmount];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'medical_bills';
  @override
  VerificationContext validateIntegrity(
    Insertable<MedicalBillRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    }
    if (data.containsKey('bill_number')) {
      context.handle(
        _billNumberMeta,
        billNumber.isAcceptableOrUnknown(data['bill_number']!, _billNumberMeta),
      );
    }
    if (data.containsKey('total_amount')) {
      context.handle(
        _totalAmountMeta,
        totalAmount.isAcceptableOrUnknown(
          data['total_amount']!,
          _totalAmountMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {documentId};
  @override
  MedicalBillRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MedicalBillRow(
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}document_id'],
      )!,
      billNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bill_number'],
      ),
      totalAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}total_amount'],
      ),
    );
  }

  @override
  $MedicalBillsTable createAlias(String alias) {
    return $MedicalBillsTable(attachedDatabase, alias);
  }
}

class MedicalBillRow extends DataClass implements Insertable<MedicalBillRow> {
  final int documentId;
  final String? billNumber;

  /// As printed, e.g. "18,475.00".
  final String? totalAmount;
  const MedicalBillRow({
    required this.documentId,
    this.billNumber,
    this.totalAmount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['document_id'] = Variable<int>(documentId);
    if (!nullToAbsent || billNumber != null) {
      map['bill_number'] = Variable<String>(billNumber);
    }
    if (!nullToAbsent || totalAmount != null) {
      map['total_amount'] = Variable<String>(totalAmount);
    }
    return map;
  }

  MedicalBillsCompanion toCompanion(bool nullToAbsent) {
    return MedicalBillsCompanion(
      documentId: Value(documentId),
      billNumber: billNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(billNumber),
      totalAmount: totalAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(totalAmount),
    );
  }

  factory MedicalBillRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MedicalBillRow(
      documentId: serializer.fromJson<int>(json['documentId']),
      billNumber: serializer.fromJson<String?>(json['billNumber']),
      totalAmount: serializer.fromJson<String?>(json['totalAmount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'documentId': serializer.toJson<int>(documentId),
      'billNumber': serializer.toJson<String?>(billNumber),
      'totalAmount': serializer.toJson<String?>(totalAmount),
    };
  }

  MedicalBillRow copyWith({
    int? documentId,
    Value<String?> billNumber = const Value.absent(),
    Value<String?> totalAmount = const Value.absent(),
  }) => MedicalBillRow(
    documentId: documentId ?? this.documentId,
    billNumber: billNumber.present ? billNumber.value : this.billNumber,
    totalAmount: totalAmount.present ? totalAmount.value : this.totalAmount,
  );
  MedicalBillRow copyWithCompanion(MedicalBillsCompanion data) {
    return MedicalBillRow(
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      billNumber: data.billNumber.present
          ? data.billNumber.value
          : this.billNumber,
      totalAmount: data.totalAmount.present
          ? data.totalAmount.value
          : this.totalAmount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MedicalBillRow(')
          ..write('documentId: $documentId, ')
          ..write('billNumber: $billNumber, ')
          ..write('totalAmount: $totalAmount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(documentId, billNumber, totalAmount);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MedicalBillRow &&
          other.documentId == this.documentId &&
          other.billNumber == this.billNumber &&
          other.totalAmount == this.totalAmount);
}

class MedicalBillsCompanion extends UpdateCompanion<MedicalBillRow> {
  final Value<int> documentId;
  final Value<String?> billNumber;
  final Value<String?> totalAmount;
  const MedicalBillsCompanion({
    this.documentId = const Value.absent(),
    this.billNumber = const Value.absent(),
    this.totalAmount = const Value.absent(),
  });
  MedicalBillsCompanion.insert({
    this.documentId = const Value.absent(),
    this.billNumber = const Value.absent(),
    this.totalAmount = const Value.absent(),
  });
  static Insertable<MedicalBillRow> custom({
    Expression<int>? documentId,
    Expression<String>? billNumber,
    Expression<String>? totalAmount,
  }) {
    return RawValuesInsertable({
      if (documentId != null) 'document_id': documentId,
      if (billNumber != null) 'bill_number': billNumber,
      if (totalAmount != null) 'total_amount': totalAmount,
    });
  }

  MedicalBillsCompanion copyWith({
    Value<int>? documentId,
    Value<String?>? billNumber,
    Value<String?>? totalAmount,
  }) {
    return MedicalBillsCompanion(
      documentId: documentId ?? this.documentId,
      billNumber: billNumber ?? this.billNumber,
      totalAmount: totalAmount ?? this.totalAmount,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (documentId.present) {
      map['document_id'] = Variable<int>(documentId.value);
    }
    if (billNumber.present) {
      map['bill_number'] = Variable<String>(billNumber.value);
    }
    if (totalAmount.present) {
      map['total_amount'] = Variable<String>(totalAmount.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MedicalBillsCompanion(')
          ..write('documentId: $documentId, ')
          ..write('billNumber: $billNumber, ')
          ..write('totalAmount: $totalAmount')
          ..write(')'))
        .toString();
  }
}

class $BillItemsTable extends BillItems
    with TableInfo<$BillItemsTable, BillItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BillItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<int> documentId = GeneratedColumn<int>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES documents (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<String> amount = GeneratedColumn<String>(
    'amount',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    documentId,
    position,
    description,
    amount,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bill_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<BillItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_documentIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BillItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BillItemRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}document_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}amount'],
      ),
    );
  }

  @override
  $BillItemsTable createAlias(String alias) {
    return $BillItemsTable(attachedDatabase, alias);
  }
}

class BillItemRow extends DataClass implements Insertable<BillItemRow> {
  final int id;
  final int documentId;
  final int position;
  final String description;
  final String? amount;
  const BillItemRow({
    required this.id,
    required this.documentId,
    required this.position,
    required this.description,
    this.amount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['document_id'] = Variable<int>(documentId);
    map['position'] = Variable<int>(position);
    map['description'] = Variable<String>(description);
    if (!nullToAbsent || amount != null) {
      map['amount'] = Variable<String>(amount);
    }
    return map;
  }

  BillItemsCompanion toCompanion(bool nullToAbsent) {
    return BillItemsCompanion(
      id: Value(id),
      documentId: Value(documentId),
      position: Value(position),
      description: Value(description),
      amount: amount == null && nullToAbsent
          ? const Value.absent()
          : Value(amount),
    );
  }

  factory BillItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BillItemRow(
      id: serializer.fromJson<int>(json['id']),
      documentId: serializer.fromJson<int>(json['documentId']),
      position: serializer.fromJson<int>(json['position']),
      description: serializer.fromJson<String>(json['description']),
      amount: serializer.fromJson<String?>(json['amount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'documentId': serializer.toJson<int>(documentId),
      'position': serializer.toJson<int>(position),
      'description': serializer.toJson<String>(description),
      'amount': serializer.toJson<String?>(amount),
    };
  }

  BillItemRow copyWith({
    int? id,
    int? documentId,
    int? position,
    String? description,
    Value<String?> amount = const Value.absent(),
  }) => BillItemRow(
    id: id ?? this.id,
    documentId: documentId ?? this.documentId,
    position: position ?? this.position,
    description: description ?? this.description,
    amount: amount.present ? amount.value : this.amount,
  );
  BillItemRow copyWithCompanion(BillItemsCompanion data) {
    return BillItemRow(
      id: data.id.present ? data.id.value : this.id,
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      position: data.position.present ? data.position.value : this.position,
      description: data.description.present
          ? data.description.value
          : this.description,
      amount: data.amount.present ? data.amount.value : this.amount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BillItemRow(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('position: $position, ')
          ..write('description: $description, ')
          ..write('amount: $amount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, documentId, position, description, amount);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BillItemRow &&
          other.id == this.id &&
          other.documentId == this.documentId &&
          other.position == this.position &&
          other.description == this.description &&
          other.amount == this.amount);
}

class BillItemsCompanion extends UpdateCompanion<BillItemRow> {
  final Value<int> id;
  final Value<int> documentId;
  final Value<int> position;
  final Value<String> description;
  final Value<String?> amount;
  const BillItemsCompanion({
    this.id = const Value.absent(),
    this.documentId = const Value.absent(),
    this.position = const Value.absent(),
    this.description = const Value.absent(),
    this.amount = const Value.absent(),
  });
  BillItemsCompanion.insert({
    this.id = const Value.absent(),
    required int documentId,
    required int position,
    required String description,
    this.amount = const Value.absent(),
  }) : documentId = Value(documentId),
       position = Value(position),
       description = Value(description);
  static Insertable<BillItemRow> custom({
    Expression<int>? id,
    Expression<int>? documentId,
    Expression<int>? position,
    Expression<String>? description,
    Expression<String>? amount,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (documentId != null) 'document_id': documentId,
      if (position != null) 'position': position,
      if (description != null) 'description': description,
      if (amount != null) 'amount': amount,
    });
  }

  BillItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? documentId,
    Value<int>? position,
    Value<String>? description,
    Value<String?>? amount,
  }) {
    return BillItemsCompanion(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      position: position ?? this.position,
      description: description ?? this.description,
      amount: amount ?? this.amount,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (documentId.present) {
      map['document_id'] = Variable<int>(documentId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (amount.present) {
      map['amount'] = Variable<String>(amount.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BillItemsCompanion(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('position: $position, ')
          ..write('description: $description, ')
          ..write('amount: $amount')
          ..write(')'))
        .toString();
  }
}

class $DischargeDetailsTable extends DischargeDetails
    with TableInfo<$DischargeDetailsTable, DischargeDetailsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DischargeDetailsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<int> documentId = GeneratedColumn<int>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES documents (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _admissionDateMeta = const VerificationMeta(
    'admissionDate',
  );
  @override
  late final GeneratedColumn<DateTime> admissionDate =
      GeneratedColumn<DateTime>(
        'admission_date',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _dischargeDateMeta = const VerificationMeta(
    'dischargeDate',
  );
  @override
  late final GeneratedColumn<DateTime> dischargeDate =
      GeneratedColumn<DateTime>(
        'discharge_date',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _wardMeta = const VerificationMeta('ward');
  @override
  late final GeneratedColumn<String> ward = GeneratedColumn<String>(
    'ward',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _briefHistoryMeta = const VerificationMeta(
    'briefHistory',
  );
  @override
  late final GeneratedColumn<String> briefHistory = GeneratedColumn<String>(
    'brief_history',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _presentingComplaintsMeta =
      const VerificationMeta('presentingComplaints');
  @override
  late final GeneratedColumn<String> presentingComplaints =
      GeneratedColumn<String>(
        'presenting_complaints',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _pastHistoryMeta = const VerificationMeta(
    'pastHistory',
  );
  @override
  late final GeneratedColumn<String> pastHistory = GeneratedColumn<String>(
    'past_history',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hospitalCourseMeta = const VerificationMeta(
    'hospitalCourse',
  );
  @override
  late final GeneratedColumn<String> hospitalCourse = GeneratedColumn<String>(
    'hospital_course',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _examinationMeta = const VerificationMeta(
    'examination',
  );
  @override
  late final GeneratedColumn<String> examination = GeneratedColumn<String>(
    'examination',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _vitalsMeta = const VerificationMeta('vitals');
  @override
  late final GeneratedColumn<String> vitals = GeneratedColumn<String>(
    'vitals',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dischargeConditionMeta =
      const VerificationMeta('dischargeCondition');
  @override
  late final GeneratedColumn<String> dischargeCondition =
      GeneratedColumn<String>(
        'discharge_condition',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    documentId,
    admissionDate,
    dischargeDate,
    ward,
    briefHistory,
    presentingComplaints,
    pastHistory,
    hospitalCourse,
    examination,
    vitals,
    dischargeCondition,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'discharge_details';
  @override
  VerificationContext validateIntegrity(
    Insertable<DischargeDetailsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    }
    if (data.containsKey('admission_date')) {
      context.handle(
        _admissionDateMeta,
        admissionDate.isAcceptableOrUnknown(
          data['admission_date']!,
          _admissionDateMeta,
        ),
      );
    }
    if (data.containsKey('discharge_date')) {
      context.handle(
        _dischargeDateMeta,
        dischargeDate.isAcceptableOrUnknown(
          data['discharge_date']!,
          _dischargeDateMeta,
        ),
      );
    }
    if (data.containsKey('ward')) {
      context.handle(
        _wardMeta,
        ward.isAcceptableOrUnknown(data['ward']!, _wardMeta),
      );
    }
    if (data.containsKey('brief_history')) {
      context.handle(
        _briefHistoryMeta,
        briefHistory.isAcceptableOrUnknown(
          data['brief_history']!,
          _briefHistoryMeta,
        ),
      );
    }
    if (data.containsKey('presenting_complaints')) {
      context.handle(
        _presentingComplaintsMeta,
        presentingComplaints.isAcceptableOrUnknown(
          data['presenting_complaints']!,
          _presentingComplaintsMeta,
        ),
      );
    }
    if (data.containsKey('past_history')) {
      context.handle(
        _pastHistoryMeta,
        pastHistory.isAcceptableOrUnknown(
          data['past_history']!,
          _pastHistoryMeta,
        ),
      );
    }
    if (data.containsKey('hospital_course')) {
      context.handle(
        _hospitalCourseMeta,
        hospitalCourse.isAcceptableOrUnknown(
          data['hospital_course']!,
          _hospitalCourseMeta,
        ),
      );
    }
    if (data.containsKey('examination')) {
      context.handle(
        _examinationMeta,
        examination.isAcceptableOrUnknown(
          data['examination']!,
          _examinationMeta,
        ),
      );
    }
    if (data.containsKey('vitals')) {
      context.handle(
        _vitalsMeta,
        vitals.isAcceptableOrUnknown(data['vitals']!, _vitalsMeta),
      );
    }
    if (data.containsKey('discharge_condition')) {
      context.handle(
        _dischargeConditionMeta,
        dischargeCondition.isAcceptableOrUnknown(
          data['discharge_condition']!,
          _dischargeConditionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {documentId};
  @override
  DischargeDetailsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DischargeDetailsRow(
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}document_id'],
      )!,
      admissionDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}admission_date'],
      ),
      dischargeDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}discharge_date'],
      ),
      ward: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ward'],
      ),
      briefHistory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}brief_history'],
      ),
      presentingComplaints: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}presenting_complaints'],
      ),
      pastHistory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}past_history'],
      ),
      hospitalCourse: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hospital_course'],
      ),
      examination: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}examination'],
      ),
      vitals: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vitals'],
      ),
      dischargeCondition: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}discharge_condition'],
      ),
    );
  }

  @override
  $DischargeDetailsTable createAlias(String alias) {
    return $DischargeDetailsTable(attachedDatabase, alias);
  }
}

class DischargeDetailsRow extends DataClass
    implements Insertable<DischargeDetailsRow> {
  final int documentId;

  /// "Date of admission" / "DOA" as written (date only).
  final DateTime? admissionDate;

  /// "Date of discharge" / "DOD" as written (date only). The record's
  /// medical event date when set (see relevantDateFor).
  final DateTime? dischargeDate;

  /// Ward as written ("Medical Ward B").
  final String? ward;

  /// The texts below are kept as written, each from its own printed
  /// section: "Brief history" / "History of present illness".
  final String? briefHistory;

  /// "Presenting complaints" / "Chief complaints" / "C/O".
  final String? presentingComplaints;

  /// "Past history" / "Past medical history" / "H/O".
  final String? pastHistory;

  /// "Course in hospital" / "Treatment given".
  final String? hospitalCourse;

  /// "On examination" / "General examination" / "O/E".
  final String? examination;

  /// "Vitals" ("BP 130/80 mmHg, PR 82/min").
  final String? vitals;

  /// "Condition at discharge".
  final String? dischargeCondition;
  const DischargeDetailsRow({
    required this.documentId,
    this.admissionDate,
    this.dischargeDate,
    this.ward,
    this.briefHistory,
    this.presentingComplaints,
    this.pastHistory,
    this.hospitalCourse,
    this.examination,
    this.vitals,
    this.dischargeCondition,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['document_id'] = Variable<int>(documentId);
    if (!nullToAbsent || admissionDate != null) {
      map['admission_date'] = Variable<DateTime>(admissionDate);
    }
    if (!nullToAbsent || dischargeDate != null) {
      map['discharge_date'] = Variable<DateTime>(dischargeDate);
    }
    if (!nullToAbsent || ward != null) {
      map['ward'] = Variable<String>(ward);
    }
    if (!nullToAbsent || briefHistory != null) {
      map['brief_history'] = Variable<String>(briefHistory);
    }
    if (!nullToAbsent || presentingComplaints != null) {
      map['presenting_complaints'] = Variable<String>(presentingComplaints);
    }
    if (!nullToAbsent || pastHistory != null) {
      map['past_history'] = Variable<String>(pastHistory);
    }
    if (!nullToAbsent || hospitalCourse != null) {
      map['hospital_course'] = Variable<String>(hospitalCourse);
    }
    if (!nullToAbsent || examination != null) {
      map['examination'] = Variable<String>(examination);
    }
    if (!nullToAbsent || vitals != null) {
      map['vitals'] = Variable<String>(vitals);
    }
    if (!nullToAbsent || dischargeCondition != null) {
      map['discharge_condition'] = Variable<String>(dischargeCondition);
    }
    return map;
  }

  DischargeDetailsCompanion toCompanion(bool nullToAbsent) {
    return DischargeDetailsCompanion(
      documentId: Value(documentId),
      admissionDate: admissionDate == null && nullToAbsent
          ? const Value.absent()
          : Value(admissionDate),
      dischargeDate: dischargeDate == null && nullToAbsent
          ? const Value.absent()
          : Value(dischargeDate),
      ward: ward == null && nullToAbsent ? const Value.absent() : Value(ward),
      briefHistory: briefHistory == null && nullToAbsent
          ? const Value.absent()
          : Value(briefHistory),
      presentingComplaints: presentingComplaints == null && nullToAbsent
          ? const Value.absent()
          : Value(presentingComplaints),
      pastHistory: pastHistory == null && nullToAbsent
          ? const Value.absent()
          : Value(pastHistory),
      hospitalCourse: hospitalCourse == null && nullToAbsent
          ? const Value.absent()
          : Value(hospitalCourse),
      examination: examination == null && nullToAbsent
          ? const Value.absent()
          : Value(examination),
      vitals: vitals == null && nullToAbsent
          ? const Value.absent()
          : Value(vitals),
      dischargeCondition: dischargeCondition == null && nullToAbsent
          ? const Value.absent()
          : Value(dischargeCondition),
    );
  }

  factory DischargeDetailsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DischargeDetailsRow(
      documentId: serializer.fromJson<int>(json['documentId']),
      admissionDate: serializer.fromJson<DateTime?>(json['admissionDate']),
      dischargeDate: serializer.fromJson<DateTime?>(json['dischargeDate']),
      ward: serializer.fromJson<String?>(json['ward']),
      briefHistory: serializer.fromJson<String?>(json['briefHistory']),
      presentingComplaints: serializer.fromJson<String?>(
        json['presentingComplaints'],
      ),
      pastHistory: serializer.fromJson<String?>(json['pastHistory']),
      hospitalCourse: serializer.fromJson<String?>(json['hospitalCourse']),
      examination: serializer.fromJson<String?>(json['examination']),
      vitals: serializer.fromJson<String?>(json['vitals']),
      dischargeCondition: serializer.fromJson<String?>(
        json['dischargeCondition'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'documentId': serializer.toJson<int>(documentId),
      'admissionDate': serializer.toJson<DateTime?>(admissionDate),
      'dischargeDate': serializer.toJson<DateTime?>(dischargeDate),
      'ward': serializer.toJson<String?>(ward),
      'briefHistory': serializer.toJson<String?>(briefHistory),
      'presentingComplaints': serializer.toJson<String?>(presentingComplaints),
      'pastHistory': serializer.toJson<String?>(pastHistory),
      'hospitalCourse': serializer.toJson<String?>(hospitalCourse),
      'examination': serializer.toJson<String?>(examination),
      'vitals': serializer.toJson<String?>(vitals),
      'dischargeCondition': serializer.toJson<String?>(dischargeCondition),
    };
  }

  DischargeDetailsRow copyWith({
    int? documentId,
    Value<DateTime?> admissionDate = const Value.absent(),
    Value<DateTime?> dischargeDate = const Value.absent(),
    Value<String?> ward = const Value.absent(),
    Value<String?> briefHistory = const Value.absent(),
    Value<String?> presentingComplaints = const Value.absent(),
    Value<String?> pastHistory = const Value.absent(),
    Value<String?> hospitalCourse = const Value.absent(),
    Value<String?> examination = const Value.absent(),
    Value<String?> vitals = const Value.absent(),
    Value<String?> dischargeCondition = const Value.absent(),
  }) => DischargeDetailsRow(
    documentId: documentId ?? this.documentId,
    admissionDate: admissionDate.present
        ? admissionDate.value
        : this.admissionDate,
    dischargeDate: dischargeDate.present
        ? dischargeDate.value
        : this.dischargeDate,
    ward: ward.present ? ward.value : this.ward,
    briefHistory: briefHistory.present ? briefHistory.value : this.briefHistory,
    presentingComplaints: presentingComplaints.present
        ? presentingComplaints.value
        : this.presentingComplaints,
    pastHistory: pastHistory.present ? pastHistory.value : this.pastHistory,
    hospitalCourse: hospitalCourse.present
        ? hospitalCourse.value
        : this.hospitalCourse,
    examination: examination.present ? examination.value : this.examination,
    vitals: vitals.present ? vitals.value : this.vitals,
    dischargeCondition: dischargeCondition.present
        ? dischargeCondition.value
        : this.dischargeCondition,
  );
  DischargeDetailsRow copyWithCompanion(DischargeDetailsCompanion data) {
    return DischargeDetailsRow(
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      admissionDate: data.admissionDate.present
          ? data.admissionDate.value
          : this.admissionDate,
      dischargeDate: data.dischargeDate.present
          ? data.dischargeDate.value
          : this.dischargeDate,
      ward: data.ward.present ? data.ward.value : this.ward,
      briefHistory: data.briefHistory.present
          ? data.briefHistory.value
          : this.briefHistory,
      presentingComplaints: data.presentingComplaints.present
          ? data.presentingComplaints.value
          : this.presentingComplaints,
      pastHistory: data.pastHistory.present
          ? data.pastHistory.value
          : this.pastHistory,
      hospitalCourse: data.hospitalCourse.present
          ? data.hospitalCourse.value
          : this.hospitalCourse,
      examination: data.examination.present
          ? data.examination.value
          : this.examination,
      vitals: data.vitals.present ? data.vitals.value : this.vitals,
      dischargeCondition: data.dischargeCondition.present
          ? data.dischargeCondition.value
          : this.dischargeCondition,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DischargeDetailsRow(')
          ..write('documentId: $documentId, ')
          ..write('admissionDate: $admissionDate, ')
          ..write('dischargeDate: $dischargeDate, ')
          ..write('ward: $ward, ')
          ..write('briefHistory: $briefHistory, ')
          ..write('presentingComplaints: $presentingComplaints, ')
          ..write('pastHistory: $pastHistory, ')
          ..write('hospitalCourse: $hospitalCourse, ')
          ..write('examination: $examination, ')
          ..write('vitals: $vitals, ')
          ..write('dischargeCondition: $dischargeCondition')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    documentId,
    admissionDate,
    dischargeDate,
    ward,
    briefHistory,
    presentingComplaints,
    pastHistory,
    hospitalCourse,
    examination,
    vitals,
    dischargeCondition,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DischargeDetailsRow &&
          other.documentId == this.documentId &&
          other.admissionDate == this.admissionDate &&
          other.dischargeDate == this.dischargeDate &&
          other.ward == this.ward &&
          other.briefHistory == this.briefHistory &&
          other.presentingComplaints == this.presentingComplaints &&
          other.pastHistory == this.pastHistory &&
          other.hospitalCourse == this.hospitalCourse &&
          other.examination == this.examination &&
          other.vitals == this.vitals &&
          other.dischargeCondition == this.dischargeCondition);
}

class DischargeDetailsCompanion extends UpdateCompanion<DischargeDetailsRow> {
  final Value<int> documentId;
  final Value<DateTime?> admissionDate;
  final Value<DateTime?> dischargeDate;
  final Value<String?> ward;
  final Value<String?> briefHistory;
  final Value<String?> presentingComplaints;
  final Value<String?> pastHistory;
  final Value<String?> hospitalCourse;
  final Value<String?> examination;
  final Value<String?> vitals;
  final Value<String?> dischargeCondition;
  const DischargeDetailsCompanion({
    this.documentId = const Value.absent(),
    this.admissionDate = const Value.absent(),
    this.dischargeDate = const Value.absent(),
    this.ward = const Value.absent(),
    this.briefHistory = const Value.absent(),
    this.presentingComplaints = const Value.absent(),
    this.pastHistory = const Value.absent(),
    this.hospitalCourse = const Value.absent(),
    this.examination = const Value.absent(),
    this.vitals = const Value.absent(),
    this.dischargeCondition = const Value.absent(),
  });
  DischargeDetailsCompanion.insert({
    this.documentId = const Value.absent(),
    this.admissionDate = const Value.absent(),
    this.dischargeDate = const Value.absent(),
    this.ward = const Value.absent(),
    this.briefHistory = const Value.absent(),
    this.presentingComplaints = const Value.absent(),
    this.pastHistory = const Value.absent(),
    this.hospitalCourse = const Value.absent(),
    this.examination = const Value.absent(),
    this.vitals = const Value.absent(),
    this.dischargeCondition = const Value.absent(),
  });
  static Insertable<DischargeDetailsRow> custom({
    Expression<int>? documentId,
    Expression<DateTime>? admissionDate,
    Expression<DateTime>? dischargeDate,
    Expression<String>? ward,
    Expression<String>? briefHistory,
    Expression<String>? presentingComplaints,
    Expression<String>? pastHistory,
    Expression<String>? hospitalCourse,
    Expression<String>? examination,
    Expression<String>? vitals,
    Expression<String>? dischargeCondition,
  }) {
    return RawValuesInsertable({
      if (documentId != null) 'document_id': documentId,
      if (admissionDate != null) 'admission_date': admissionDate,
      if (dischargeDate != null) 'discharge_date': dischargeDate,
      if (ward != null) 'ward': ward,
      if (briefHistory != null) 'brief_history': briefHistory,
      if (presentingComplaints != null)
        'presenting_complaints': presentingComplaints,
      if (pastHistory != null) 'past_history': pastHistory,
      if (hospitalCourse != null) 'hospital_course': hospitalCourse,
      if (examination != null) 'examination': examination,
      if (vitals != null) 'vitals': vitals,
      if (dischargeCondition != null) 'discharge_condition': dischargeCondition,
    });
  }

  DischargeDetailsCompanion copyWith({
    Value<int>? documentId,
    Value<DateTime?>? admissionDate,
    Value<DateTime?>? dischargeDate,
    Value<String?>? ward,
    Value<String?>? briefHistory,
    Value<String?>? presentingComplaints,
    Value<String?>? pastHistory,
    Value<String?>? hospitalCourse,
    Value<String?>? examination,
    Value<String?>? vitals,
    Value<String?>? dischargeCondition,
  }) {
    return DischargeDetailsCompanion(
      documentId: documentId ?? this.documentId,
      admissionDate: admissionDate ?? this.admissionDate,
      dischargeDate: dischargeDate ?? this.dischargeDate,
      ward: ward ?? this.ward,
      briefHistory: briefHistory ?? this.briefHistory,
      presentingComplaints: presentingComplaints ?? this.presentingComplaints,
      pastHistory: pastHistory ?? this.pastHistory,
      hospitalCourse: hospitalCourse ?? this.hospitalCourse,
      examination: examination ?? this.examination,
      vitals: vitals ?? this.vitals,
      dischargeCondition: dischargeCondition ?? this.dischargeCondition,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (documentId.present) {
      map['document_id'] = Variable<int>(documentId.value);
    }
    if (admissionDate.present) {
      map['admission_date'] = Variable<DateTime>(admissionDate.value);
    }
    if (dischargeDate.present) {
      map['discharge_date'] = Variable<DateTime>(dischargeDate.value);
    }
    if (ward.present) {
      map['ward'] = Variable<String>(ward.value);
    }
    if (briefHistory.present) {
      map['brief_history'] = Variable<String>(briefHistory.value);
    }
    if (presentingComplaints.present) {
      map['presenting_complaints'] = Variable<String>(
        presentingComplaints.value,
      );
    }
    if (pastHistory.present) {
      map['past_history'] = Variable<String>(pastHistory.value);
    }
    if (hospitalCourse.present) {
      map['hospital_course'] = Variable<String>(hospitalCourse.value);
    }
    if (examination.present) {
      map['examination'] = Variable<String>(examination.value);
    }
    if (vitals.present) {
      map['vitals'] = Variable<String>(vitals.value);
    }
    if (dischargeCondition.present) {
      map['discharge_condition'] = Variable<String>(dischargeCondition.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DischargeDetailsCompanion(')
          ..write('documentId: $documentId, ')
          ..write('admissionDate: $admissionDate, ')
          ..write('dischargeDate: $dischargeDate, ')
          ..write('ward: $ward, ')
          ..write('briefHistory: $briefHistory, ')
          ..write('presentingComplaints: $presentingComplaints, ')
          ..write('pastHistory: $pastHistory, ')
          ..write('hospitalCourse: $hospitalCourse, ')
          ..write('examination: $examination, ')
          ..write('vitals: $vitals, ')
          ..write('dischargeCondition: $dischargeCondition')
          ..write(')'))
        .toString();
  }
}

class $DischargeItemsTable extends DischargeItems
    with TableInfo<$DischargeItemsTable, DischargeItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DischargeItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<int> documentId = GeneratedColumn<int>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES documents (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemTextMeta = const VerificationMeta(
    'itemText',
  );
  @override
  late final GeneratedColumn<String> itemText = GeneratedColumn<String>(
    'item_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detailMeta = const VerificationMeta('detail');
  @override
  late final GeneratedColumn<String> detail = GeneratedColumn<String>(
    'detail',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _itemDateMeta = const VerificationMeta(
    'itemDate',
  );
  @override
  late final GeneratedColumn<DateTime> itemDate = GeneratedColumn<DateTime>(
    'item_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _qualifierMeta = const VerificationMeta(
    'qualifier',
  );
  @override
  late final GeneratedColumn<String> qualifier = GeneratedColumn<String>(
    'qualifier',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pageMeta = const VerificationMeta('page');
  @override
  late final GeneratedColumn<int> page = GeneratedColumn<int>(
    'page',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    documentId,
    kind,
    position,
    itemText,
    detail,
    itemDate,
    qualifier,
    page,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'discharge_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<DischargeItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_documentIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('item_text')) {
      context.handle(
        _itemTextMeta,
        itemText.isAcceptableOrUnknown(data['item_text']!, _itemTextMeta),
      );
    } else if (isInserting) {
      context.missing(_itemTextMeta);
    }
    if (data.containsKey('detail')) {
      context.handle(
        _detailMeta,
        detail.isAcceptableOrUnknown(data['detail']!, _detailMeta),
      );
    }
    if (data.containsKey('item_date')) {
      context.handle(
        _itemDateMeta,
        itemDate.isAcceptableOrUnknown(data['item_date']!, _itemDateMeta),
      );
    }
    if (data.containsKey('qualifier')) {
      context.handle(
        _qualifierMeta,
        qualifier.isAcceptableOrUnknown(data['qualifier']!, _qualifierMeta),
      );
    }
    if (data.containsKey('page')) {
      context.handle(
        _pageMeta,
        page.isAcceptableOrUnknown(data['page']!, _pageMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DischargeItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DischargeItemRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}document_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      itemText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_text'],
      )!,
      detail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail'],
      ),
      itemDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}item_date'],
      ),
      qualifier: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}qualifier'],
      ),
      page: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page'],
      ),
    );
  }

  @override
  $DischargeItemsTable createAlias(String alias) {
    return $DischargeItemsTable(attachedDatabase, alias);
  }
}

class DischargeItemRow extends DataClass
    implements Insertable<DischargeItemRow> {
  final int id;
  final int documentId;

  /// DischargeItemKind.dbValue: diagnosis / procedure / ecg / echo /
  /// investigation / follow_up_instruction / other_detail ("Other details
  /// found": the label in [itemText], the value in [detail]).
  final String kind;

  /// Order within its kind, as printed.
  final int position;

  /// The item as written ("Coronary angiography", "LBBB").
  final String itemText;

  /// Findings written with it ("Minimal CAD; slow flow in LAD and RCA").
  final String? detail;

  /// Date printed with it (procedure / investigation date).
  final DateTime? itemDate;

  /// What the document calls it, when printed: a diagnosis's 'admission' /
  /// 'provisional' / 'final'.
  final String? qualifier;

  /// Page of the original (1-based); null when unknown.
  final int? page;
  const DischargeItemRow({
    required this.id,
    required this.documentId,
    required this.kind,
    required this.position,
    required this.itemText,
    this.detail,
    this.itemDate,
    this.qualifier,
    this.page,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['document_id'] = Variable<int>(documentId);
    map['kind'] = Variable<String>(kind);
    map['position'] = Variable<int>(position);
    map['item_text'] = Variable<String>(itemText);
    if (!nullToAbsent || detail != null) {
      map['detail'] = Variable<String>(detail);
    }
    if (!nullToAbsent || itemDate != null) {
      map['item_date'] = Variable<DateTime>(itemDate);
    }
    if (!nullToAbsent || qualifier != null) {
      map['qualifier'] = Variable<String>(qualifier);
    }
    if (!nullToAbsent || page != null) {
      map['page'] = Variable<int>(page);
    }
    return map;
  }

  DischargeItemsCompanion toCompanion(bool nullToAbsent) {
    return DischargeItemsCompanion(
      id: Value(id),
      documentId: Value(documentId),
      kind: Value(kind),
      position: Value(position),
      itemText: Value(itemText),
      detail: detail == null && nullToAbsent
          ? const Value.absent()
          : Value(detail),
      itemDate: itemDate == null && nullToAbsent
          ? const Value.absent()
          : Value(itemDate),
      qualifier: qualifier == null && nullToAbsent
          ? const Value.absent()
          : Value(qualifier),
      page: page == null && nullToAbsent ? const Value.absent() : Value(page),
    );
  }

  factory DischargeItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DischargeItemRow(
      id: serializer.fromJson<int>(json['id']),
      documentId: serializer.fromJson<int>(json['documentId']),
      kind: serializer.fromJson<String>(json['kind']),
      position: serializer.fromJson<int>(json['position']),
      itemText: serializer.fromJson<String>(json['itemText']),
      detail: serializer.fromJson<String?>(json['detail']),
      itemDate: serializer.fromJson<DateTime?>(json['itemDate']),
      qualifier: serializer.fromJson<String?>(json['qualifier']),
      page: serializer.fromJson<int?>(json['page']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'documentId': serializer.toJson<int>(documentId),
      'kind': serializer.toJson<String>(kind),
      'position': serializer.toJson<int>(position),
      'itemText': serializer.toJson<String>(itemText),
      'detail': serializer.toJson<String?>(detail),
      'itemDate': serializer.toJson<DateTime?>(itemDate),
      'qualifier': serializer.toJson<String?>(qualifier),
      'page': serializer.toJson<int?>(page),
    };
  }

  DischargeItemRow copyWith({
    int? id,
    int? documentId,
    String? kind,
    int? position,
    String? itemText,
    Value<String?> detail = const Value.absent(),
    Value<DateTime?> itemDate = const Value.absent(),
    Value<String?> qualifier = const Value.absent(),
    Value<int?> page = const Value.absent(),
  }) => DischargeItemRow(
    id: id ?? this.id,
    documentId: documentId ?? this.documentId,
    kind: kind ?? this.kind,
    position: position ?? this.position,
    itemText: itemText ?? this.itemText,
    detail: detail.present ? detail.value : this.detail,
    itemDate: itemDate.present ? itemDate.value : this.itemDate,
    qualifier: qualifier.present ? qualifier.value : this.qualifier,
    page: page.present ? page.value : this.page,
  );
  DischargeItemRow copyWithCompanion(DischargeItemsCompanion data) {
    return DischargeItemRow(
      id: data.id.present ? data.id.value : this.id,
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      kind: data.kind.present ? data.kind.value : this.kind,
      position: data.position.present ? data.position.value : this.position,
      itemText: data.itemText.present ? data.itemText.value : this.itemText,
      detail: data.detail.present ? data.detail.value : this.detail,
      itemDate: data.itemDate.present ? data.itemDate.value : this.itemDate,
      qualifier: data.qualifier.present ? data.qualifier.value : this.qualifier,
      page: data.page.present ? data.page.value : this.page,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DischargeItemRow(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('kind: $kind, ')
          ..write('position: $position, ')
          ..write('itemText: $itemText, ')
          ..write('detail: $detail, ')
          ..write('itemDate: $itemDate, ')
          ..write('qualifier: $qualifier, ')
          ..write('page: $page')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    documentId,
    kind,
    position,
    itemText,
    detail,
    itemDate,
    qualifier,
    page,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DischargeItemRow &&
          other.id == this.id &&
          other.documentId == this.documentId &&
          other.kind == this.kind &&
          other.position == this.position &&
          other.itemText == this.itemText &&
          other.detail == this.detail &&
          other.itemDate == this.itemDate &&
          other.qualifier == this.qualifier &&
          other.page == this.page);
}

class DischargeItemsCompanion extends UpdateCompanion<DischargeItemRow> {
  final Value<int> id;
  final Value<int> documentId;
  final Value<String> kind;
  final Value<int> position;
  final Value<String> itemText;
  final Value<String?> detail;
  final Value<DateTime?> itemDate;
  final Value<String?> qualifier;
  final Value<int?> page;
  const DischargeItemsCompanion({
    this.id = const Value.absent(),
    this.documentId = const Value.absent(),
    this.kind = const Value.absent(),
    this.position = const Value.absent(),
    this.itemText = const Value.absent(),
    this.detail = const Value.absent(),
    this.itemDate = const Value.absent(),
    this.qualifier = const Value.absent(),
    this.page = const Value.absent(),
  });
  DischargeItemsCompanion.insert({
    this.id = const Value.absent(),
    required int documentId,
    required String kind,
    required int position,
    required String itemText,
    this.detail = const Value.absent(),
    this.itemDate = const Value.absent(),
    this.qualifier = const Value.absent(),
    this.page = const Value.absent(),
  }) : documentId = Value(documentId),
       kind = Value(kind),
       position = Value(position),
       itemText = Value(itemText);
  static Insertable<DischargeItemRow> custom({
    Expression<int>? id,
    Expression<int>? documentId,
    Expression<String>? kind,
    Expression<int>? position,
    Expression<String>? itemText,
    Expression<String>? detail,
    Expression<DateTime>? itemDate,
    Expression<String>? qualifier,
    Expression<int>? page,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (documentId != null) 'document_id': documentId,
      if (kind != null) 'kind': kind,
      if (position != null) 'position': position,
      if (itemText != null) 'item_text': itemText,
      if (detail != null) 'detail': detail,
      if (itemDate != null) 'item_date': itemDate,
      if (qualifier != null) 'qualifier': qualifier,
      if (page != null) 'page': page,
    });
  }

  DischargeItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? documentId,
    Value<String>? kind,
    Value<int>? position,
    Value<String>? itemText,
    Value<String?>? detail,
    Value<DateTime?>? itemDate,
    Value<String?>? qualifier,
    Value<int?>? page,
  }) {
    return DischargeItemsCompanion(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      kind: kind ?? this.kind,
      position: position ?? this.position,
      itemText: itemText ?? this.itemText,
      detail: detail ?? this.detail,
      itemDate: itemDate ?? this.itemDate,
      qualifier: qualifier ?? this.qualifier,
      page: page ?? this.page,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (documentId.present) {
      map['document_id'] = Variable<int>(documentId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (itemText.present) {
      map['item_text'] = Variable<String>(itemText.value);
    }
    if (detail.present) {
      map['detail'] = Variable<String>(detail.value);
    }
    if (itemDate.present) {
      map['item_date'] = Variable<DateTime>(itemDate.value);
    }
    if (qualifier.present) {
      map['qualifier'] = Variable<String>(qualifier.value);
    }
    if (page.present) {
      map['page'] = Variable<int>(page.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DischargeItemsCompanion(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('kind: $kind, ')
          ..write('position: $position, ')
          ..write('itemText: $itemText, ')
          ..write('detail: $detail, ')
          ..write('itemDate: $itemDate, ')
          ..write('qualifier: $qualifier, ')
          ..write('page: $page')
          ..write(')'))
        .toString();
  }
}

class $MedicationPlansTable extends MedicationPlans
    with TableInfo<$MedicationPlansTable, MedicationPlanRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MedicationPlansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<int> personId = GeneratedColumn<int>(
    'person_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES people (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<int> documentId = GeneratedColumn<int>(
    'document_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES documents (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _medicineNameMeta = const VerificationMeta(
    'medicineName',
  );
  @override
  late final GeneratedColumn<String> medicineName = GeneratedColumn<String>(
    'medicine_name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 200,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dosageMeta = const VerificationMeta('dosage');
  @override
  late final GeneratedColumn<String> dosage = GeneratedColumn<String>(
    'dosage',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _instructionsMeta = const VerificationMeta(
    'instructions',
  );
  @override
  late final GeneratedColumn<String> instructions = GeneratedColumn<String>(
    'instructions',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  @override
  late final GeneratedColumn<DateTime> startDate = GeneratedColumn<DateTime>(
    'start_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endDateMeta = const VerificationMeta(
    'endDate',
  );
  @override
  late final GeneratedColumn<DateTime> endDate = GeneratedColumn<DateTime>(
    'end_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timesMeta = const VerificationMeta('times');
  @override
  late final GeneratedColumn<String> times = GeneratedColumn<String>(
    'times',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _asNeededMeta = const VerificationMeta(
    'asNeeded',
  );
  @override
  late final GeneratedColumn<bool> asNeeded = GeneratedColumn<bool>(
    'as_needed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("as_needed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _doseLogFromMeta = const VerificationMeta(
    'doseLogFrom',
  );
  @override
  late final GeneratedColumn<DateTime> doseLogFrom = GeneratedColumn<DateTime>(
    'dose_log_from',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    personId,
    documentId,
    medicineName,
    dosage,
    instructions,
    startDate,
    endDate,
    times,
    asNeeded,
    active,
    createdAt,
    doseLogFrom,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'medication_plans';
  @override
  VerificationContext validateIntegrity(
    Insertable<MedicationPlanRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    }
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    }
    if (data.containsKey('medicine_name')) {
      context.handle(
        _medicineNameMeta,
        medicineName.isAcceptableOrUnknown(
          data['medicine_name']!,
          _medicineNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_medicineNameMeta);
    }
    if (data.containsKey('dosage')) {
      context.handle(
        _dosageMeta,
        dosage.isAcceptableOrUnknown(data['dosage']!, _dosageMeta),
      );
    }
    if (data.containsKey('instructions')) {
      context.handle(
        _instructionsMeta,
        instructions.isAcceptableOrUnknown(
          data['instructions']!,
          _instructionsMeta,
        ),
      );
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    } else if (isInserting) {
      context.missing(_startDateMeta);
    }
    if (data.containsKey('end_date')) {
      context.handle(
        _endDateMeta,
        endDate.isAcceptableOrUnknown(data['end_date']!, _endDateMeta),
      );
    }
    if (data.containsKey('times')) {
      context.handle(
        _timesMeta,
        times.isAcceptableOrUnknown(data['times']!, _timesMeta),
      );
    }
    if (data.containsKey('as_needed')) {
      context.handle(
        _asNeededMeta,
        asNeeded.isAcceptableOrUnknown(data['as_needed']!, _asNeededMeta),
      );
    }
    if (data.containsKey('active')) {
      context.handle(
        _activeMeta,
        active.isAcceptableOrUnknown(data['active']!, _activeMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('dose_log_from')) {
      context.handle(
        _doseLogFromMeta,
        doseLogFrom.isAcceptableOrUnknown(
          data['dose_log_from']!,
          _doseLogFromMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MedicationPlanRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MedicationPlanRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}person_id'],
      ),
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}document_id'],
      ),
      medicineName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}medicine_name'],
      )!,
      dosage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dosage'],
      ),
      instructions: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}instructions'],
      ),
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_date'],
      )!,
      endDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end_date'],
      ),
      times: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}times'],
      )!,
      asNeeded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}as_needed'],
      )!,
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      doseLogFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}dose_log_from'],
      ),
    );
  }

  @override
  $MedicationPlansTable createAlias(String alias) {
    return $MedicationPlansTable(attachedDatabase, alias);
  }
}

class MedicationPlanRow extends DataClass
    implements Insertable<MedicationPlanRow> {
  final int id;

  /// Deleting the person keeps the plan (it becomes unassigned).
  final int? personId;

  /// The prescription it came from; null for a medicine added by hand or
  /// when that record was deleted.
  final int? documentId;
  final String medicineName;
  final String? dosage;
  final String? instructions;
  final DateTime startDate;

  /// Last day of reminders; null = no end date (the user decides).
  final DateTime? endDate;

  /// Reminder times as "HH:mm" separated by commas, e.g. "08:00,21:00".
  /// Empty when there are no reminders.
  final String times;

  /// Taken only when needed (SOS / PRN): never reminded.
  final bool asNeeded;

  /// False while paused or after "Course finished".
  final bool active;
  final DateTime createdAt;

  /// Doses planned before this time are never shown as missed (v13): the
  /// time the plan was added, last resumed after a pause, or (for plans
  /// that existed before the dose log) the upgrade to v13. Null = use
  /// [createdAt].
  final DateTime? doseLogFrom;
  const MedicationPlanRow({
    required this.id,
    this.personId,
    this.documentId,
    required this.medicineName,
    this.dosage,
    this.instructions,
    required this.startDate,
    this.endDate,
    required this.times,
    required this.asNeeded,
    required this.active,
    required this.createdAt,
    this.doseLogFrom,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || personId != null) {
      map['person_id'] = Variable<int>(personId);
    }
    if (!nullToAbsent || documentId != null) {
      map['document_id'] = Variable<int>(documentId);
    }
    map['medicine_name'] = Variable<String>(medicineName);
    if (!nullToAbsent || dosage != null) {
      map['dosage'] = Variable<String>(dosage);
    }
    if (!nullToAbsent || instructions != null) {
      map['instructions'] = Variable<String>(instructions);
    }
    map['start_date'] = Variable<DateTime>(startDate);
    if (!nullToAbsent || endDate != null) {
      map['end_date'] = Variable<DateTime>(endDate);
    }
    map['times'] = Variable<String>(times);
    map['as_needed'] = Variable<bool>(asNeeded);
    map['active'] = Variable<bool>(active);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || doseLogFrom != null) {
      map['dose_log_from'] = Variable<DateTime>(doseLogFrom);
    }
    return map;
  }

  MedicationPlansCompanion toCompanion(bool nullToAbsent) {
    return MedicationPlansCompanion(
      id: Value(id),
      personId: personId == null && nullToAbsent
          ? const Value.absent()
          : Value(personId),
      documentId: documentId == null && nullToAbsent
          ? const Value.absent()
          : Value(documentId),
      medicineName: Value(medicineName),
      dosage: dosage == null && nullToAbsent
          ? const Value.absent()
          : Value(dosage),
      instructions: instructions == null && nullToAbsent
          ? const Value.absent()
          : Value(instructions),
      startDate: Value(startDate),
      endDate: endDate == null && nullToAbsent
          ? const Value.absent()
          : Value(endDate),
      times: Value(times),
      asNeeded: Value(asNeeded),
      active: Value(active),
      createdAt: Value(createdAt),
      doseLogFrom: doseLogFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(doseLogFrom),
    );
  }

  factory MedicationPlanRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MedicationPlanRow(
      id: serializer.fromJson<int>(json['id']),
      personId: serializer.fromJson<int?>(json['personId']),
      documentId: serializer.fromJson<int?>(json['documentId']),
      medicineName: serializer.fromJson<String>(json['medicineName']),
      dosage: serializer.fromJson<String?>(json['dosage']),
      instructions: serializer.fromJson<String?>(json['instructions']),
      startDate: serializer.fromJson<DateTime>(json['startDate']),
      endDate: serializer.fromJson<DateTime?>(json['endDate']),
      times: serializer.fromJson<String>(json['times']),
      asNeeded: serializer.fromJson<bool>(json['asNeeded']),
      active: serializer.fromJson<bool>(json['active']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      doseLogFrom: serializer.fromJson<DateTime?>(json['doseLogFrom']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'personId': serializer.toJson<int?>(personId),
      'documentId': serializer.toJson<int?>(documentId),
      'medicineName': serializer.toJson<String>(medicineName),
      'dosage': serializer.toJson<String?>(dosage),
      'instructions': serializer.toJson<String?>(instructions),
      'startDate': serializer.toJson<DateTime>(startDate),
      'endDate': serializer.toJson<DateTime?>(endDate),
      'times': serializer.toJson<String>(times),
      'asNeeded': serializer.toJson<bool>(asNeeded),
      'active': serializer.toJson<bool>(active),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'doseLogFrom': serializer.toJson<DateTime?>(doseLogFrom),
    };
  }

  MedicationPlanRow copyWith({
    int? id,
    Value<int?> personId = const Value.absent(),
    Value<int?> documentId = const Value.absent(),
    String? medicineName,
    Value<String?> dosage = const Value.absent(),
    Value<String?> instructions = const Value.absent(),
    DateTime? startDate,
    Value<DateTime?> endDate = const Value.absent(),
    String? times,
    bool? asNeeded,
    bool? active,
    DateTime? createdAt,
    Value<DateTime?> doseLogFrom = const Value.absent(),
  }) => MedicationPlanRow(
    id: id ?? this.id,
    personId: personId.present ? personId.value : this.personId,
    documentId: documentId.present ? documentId.value : this.documentId,
    medicineName: medicineName ?? this.medicineName,
    dosage: dosage.present ? dosage.value : this.dosage,
    instructions: instructions.present ? instructions.value : this.instructions,
    startDate: startDate ?? this.startDate,
    endDate: endDate.present ? endDate.value : this.endDate,
    times: times ?? this.times,
    asNeeded: asNeeded ?? this.asNeeded,
    active: active ?? this.active,
    createdAt: createdAt ?? this.createdAt,
    doseLogFrom: doseLogFrom.present ? doseLogFrom.value : this.doseLogFrom,
  );
  MedicationPlanRow copyWithCompanion(MedicationPlansCompanion data) {
    return MedicationPlanRow(
      id: data.id.present ? data.id.value : this.id,
      personId: data.personId.present ? data.personId.value : this.personId,
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      medicineName: data.medicineName.present
          ? data.medicineName.value
          : this.medicineName,
      dosage: data.dosage.present ? data.dosage.value : this.dosage,
      instructions: data.instructions.present
          ? data.instructions.value
          : this.instructions,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      times: data.times.present ? data.times.value : this.times,
      asNeeded: data.asNeeded.present ? data.asNeeded.value : this.asNeeded,
      active: data.active.present ? data.active.value : this.active,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      doseLogFrom: data.doseLogFrom.present
          ? data.doseLogFrom.value
          : this.doseLogFrom,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MedicationPlanRow(')
          ..write('id: $id, ')
          ..write('personId: $personId, ')
          ..write('documentId: $documentId, ')
          ..write('medicineName: $medicineName, ')
          ..write('dosage: $dosage, ')
          ..write('instructions: $instructions, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('times: $times, ')
          ..write('asNeeded: $asNeeded, ')
          ..write('active: $active, ')
          ..write('createdAt: $createdAt, ')
          ..write('doseLogFrom: $doseLogFrom')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    personId,
    documentId,
    medicineName,
    dosage,
    instructions,
    startDate,
    endDate,
    times,
    asNeeded,
    active,
    createdAt,
    doseLogFrom,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MedicationPlanRow &&
          other.id == this.id &&
          other.personId == this.personId &&
          other.documentId == this.documentId &&
          other.medicineName == this.medicineName &&
          other.dosage == this.dosage &&
          other.instructions == this.instructions &&
          other.startDate == this.startDate &&
          other.endDate == this.endDate &&
          other.times == this.times &&
          other.asNeeded == this.asNeeded &&
          other.active == this.active &&
          other.createdAt == this.createdAt &&
          other.doseLogFrom == this.doseLogFrom);
}

class MedicationPlansCompanion extends UpdateCompanion<MedicationPlanRow> {
  final Value<int> id;
  final Value<int?> personId;
  final Value<int?> documentId;
  final Value<String> medicineName;
  final Value<String?> dosage;
  final Value<String?> instructions;
  final Value<DateTime> startDate;
  final Value<DateTime?> endDate;
  final Value<String> times;
  final Value<bool> asNeeded;
  final Value<bool> active;
  final Value<DateTime> createdAt;
  final Value<DateTime?> doseLogFrom;
  const MedicationPlansCompanion({
    this.id = const Value.absent(),
    this.personId = const Value.absent(),
    this.documentId = const Value.absent(),
    this.medicineName = const Value.absent(),
    this.dosage = const Value.absent(),
    this.instructions = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.times = const Value.absent(),
    this.asNeeded = const Value.absent(),
    this.active = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.doseLogFrom = const Value.absent(),
  });
  MedicationPlansCompanion.insert({
    this.id = const Value.absent(),
    this.personId = const Value.absent(),
    this.documentId = const Value.absent(),
    required String medicineName,
    this.dosage = const Value.absent(),
    this.instructions = const Value.absent(),
    required DateTime startDate,
    this.endDate = const Value.absent(),
    this.times = const Value.absent(),
    this.asNeeded = const Value.absent(),
    this.active = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.doseLogFrom = const Value.absent(),
  }) : medicineName = Value(medicineName),
       startDate = Value(startDate);
  static Insertable<MedicationPlanRow> custom({
    Expression<int>? id,
    Expression<int>? personId,
    Expression<int>? documentId,
    Expression<String>? medicineName,
    Expression<String>? dosage,
    Expression<String>? instructions,
    Expression<DateTime>? startDate,
    Expression<DateTime>? endDate,
    Expression<String>? times,
    Expression<bool>? asNeeded,
    Expression<bool>? active,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? doseLogFrom,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (personId != null) 'person_id': personId,
      if (documentId != null) 'document_id': documentId,
      if (medicineName != null) 'medicine_name': medicineName,
      if (dosage != null) 'dosage': dosage,
      if (instructions != null) 'instructions': instructions,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (times != null) 'times': times,
      if (asNeeded != null) 'as_needed': asNeeded,
      if (active != null) 'active': active,
      if (createdAt != null) 'created_at': createdAt,
      if (doseLogFrom != null) 'dose_log_from': doseLogFrom,
    });
  }

  MedicationPlansCompanion copyWith({
    Value<int>? id,
    Value<int?>? personId,
    Value<int?>? documentId,
    Value<String>? medicineName,
    Value<String?>? dosage,
    Value<String?>? instructions,
    Value<DateTime>? startDate,
    Value<DateTime?>? endDate,
    Value<String>? times,
    Value<bool>? asNeeded,
    Value<bool>? active,
    Value<DateTime>? createdAt,
    Value<DateTime?>? doseLogFrom,
  }) {
    return MedicationPlansCompanion(
      id: id ?? this.id,
      personId: personId ?? this.personId,
      documentId: documentId ?? this.documentId,
      medicineName: medicineName ?? this.medicineName,
      dosage: dosage ?? this.dosage,
      instructions: instructions ?? this.instructions,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      times: times ?? this.times,
      asNeeded: asNeeded ?? this.asNeeded,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
      doseLogFrom: doseLogFrom ?? this.doseLogFrom,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<int>(personId.value);
    }
    if (documentId.present) {
      map['document_id'] = Variable<int>(documentId.value);
    }
    if (medicineName.present) {
      map['medicine_name'] = Variable<String>(medicineName.value);
    }
    if (dosage.present) {
      map['dosage'] = Variable<String>(dosage.value);
    }
    if (instructions.present) {
      map['instructions'] = Variable<String>(instructions.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<DateTime>(startDate.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<DateTime>(endDate.value);
    }
    if (times.present) {
      map['times'] = Variable<String>(times.value);
    }
    if (asNeeded.present) {
      map['as_needed'] = Variable<bool>(asNeeded.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (doseLogFrom.present) {
      map['dose_log_from'] = Variable<DateTime>(doseLogFrom.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MedicationPlansCompanion(')
          ..write('id: $id, ')
          ..write('personId: $personId, ')
          ..write('documentId: $documentId, ')
          ..write('medicineName: $medicineName, ')
          ..write('dosage: $dosage, ')
          ..write('instructions: $instructions, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('times: $times, ')
          ..write('asNeeded: $asNeeded, ')
          ..write('active: $active, ')
          ..write('createdAt: $createdAt, ')
          ..write('doseLogFrom: $doseLogFrom')
          ..write(')'))
        .toString();
  }
}

class $RemindersTable extends Reminders
    with TableInfo<$RemindersTable, ReminderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RemindersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<int> personId = GeneratedColumn<int>(
    'person_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES people (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<int> documentId = GeneratedColumn<int>(
    'document_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES documents (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 200,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueAtMeta = const VerificationMeta('dueAt');
  @override
  late final GeneratedColumn<DateTime> dueAt = GeneratedColumn<DateTime>(
    'due_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notifyMeta = const VerificationMeta('notify');
  @override
  late final GeneratedColumn<bool> notify = GeneratedColumn<bool>(
    'notify',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("notify" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _doneMeta = const VerificationMeta('done');
  @override
  late final GeneratedColumn<bool> done = GeneratedColumn<bool>(
    'done',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("done" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hasTimeMeta = const VerificationMeta(
    'hasTime',
  );
  @override
  late final GeneratedColumn<bool> hasTime = GeneratedColumn<bool>(
    'has_time',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_time" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _hospitalIdMeta = const VerificationMeta(
    'hospitalId',
  );
  @override
  late final GeneratedColumn<int> hospitalId = GeneratedColumn<int>(
    'hospital_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES hospitals (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _snoozedUntilMeta = const VerificationMeta(
    'snoozedUntil',
  );
  @override
  late final GeneratedColumn<DateTime> snoozedUntil = GeneratedColumn<DateTime>(
    'snoozed_until',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    personId,
    documentId,
    kind,
    title,
    dueAt,
    notify,
    done,
    createdAt,
    description,
    hasTime,
    hospitalId,
    snoozedUntil,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminders';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    }
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('due_at')) {
      context.handle(
        _dueAtMeta,
        dueAt.isAcceptableOrUnknown(data['due_at']!, _dueAtMeta),
      );
    } else if (isInserting) {
      context.missing(_dueAtMeta);
    }
    if (data.containsKey('notify')) {
      context.handle(
        _notifyMeta,
        notify.isAcceptableOrUnknown(data['notify']!, _notifyMeta),
      );
    }
    if (data.containsKey('done')) {
      context.handle(
        _doneMeta,
        done.isAcceptableOrUnknown(data['done']!, _doneMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('has_time')) {
      context.handle(
        _hasTimeMeta,
        hasTime.isAcceptableOrUnknown(data['has_time']!, _hasTimeMeta),
      );
    }
    if (data.containsKey('hospital_id')) {
      context.handle(
        _hospitalIdMeta,
        hospitalId.isAcceptableOrUnknown(data['hospital_id']!, _hospitalIdMeta),
      );
    }
    if (data.containsKey('snoozed_until')) {
      context.handle(
        _snoozedUntilMeta,
        snoozedUntil.isAcceptableOrUnknown(
          data['snoozed_until']!,
          _snoozedUntilMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReminderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}person_id'],
      ),
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}document_id'],
      ),
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      dueAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_at'],
      )!,
      notify: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}notify'],
      )!,
      done: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}done'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      hasTime: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_time'],
      )!,
      hospitalId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hospital_id'],
      ),
      snoozedUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}snoozed_until'],
      ),
    );
  }

  @override
  $RemindersTable createAlias(String alias) {
    return $RemindersTable(attachedDatabase, alias);
  }
}

class ReminderRow extends DataClass implements Insertable<ReminderRow> {
  final int id;
  final int? personId;
  final int? documentId;

  /// ReminderKind.dbValue: 'follow_up' (appointment) | 'repeat_test'
  /// (lab test) | 'document' | 'custom' (other).
  final String kind;
  final String title;

  /// The due date and, with [hasTime], the time. Without a time it is the
  /// start of the due day.
  final DateTime dueAt;

  /// Show a phone notification at [dueAt].
  final bool notify;
  final bool done;
  final DateTime createdAt;

  /// Optional details written by the user (v16).
  final String? description;

  /// False when the user gave only a date (v16). Reminders saved before
  /// v16 always had a time.
  final bool hasTime;

  /// Optional hospital or clinic (v16). Deleting it keeps the reminder.
  final int? hospitalId;

  /// "Snooze": the notification fires at this time instead (v16). The due
  /// date is not changed. Cleared when the due date/time is edited or the
  /// reminder is completed.
  final DateTime? snoozedUntil;
  const ReminderRow({
    required this.id,
    this.personId,
    this.documentId,
    required this.kind,
    required this.title,
    required this.dueAt,
    required this.notify,
    required this.done,
    required this.createdAt,
    this.description,
    required this.hasTime,
    this.hospitalId,
    this.snoozedUntil,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || personId != null) {
      map['person_id'] = Variable<int>(personId);
    }
    if (!nullToAbsent || documentId != null) {
      map['document_id'] = Variable<int>(documentId);
    }
    map['kind'] = Variable<String>(kind);
    map['title'] = Variable<String>(title);
    map['due_at'] = Variable<DateTime>(dueAt);
    map['notify'] = Variable<bool>(notify);
    map['done'] = Variable<bool>(done);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['has_time'] = Variable<bool>(hasTime);
    if (!nullToAbsent || hospitalId != null) {
      map['hospital_id'] = Variable<int>(hospitalId);
    }
    if (!nullToAbsent || snoozedUntil != null) {
      map['snoozed_until'] = Variable<DateTime>(snoozedUntil);
    }
    return map;
  }

  RemindersCompanion toCompanion(bool nullToAbsent) {
    return RemindersCompanion(
      id: Value(id),
      personId: personId == null && nullToAbsent
          ? const Value.absent()
          : Value(personId),
      documentId: documentId == null && nullToAbsent
          ? const Value.absent()
          : Value(documentId),
      kind: Value(kind),
      title: Value(title),
      dueAt: Value(dueAt),
      notify: Value(notify),
      done: Value(done),
      createdAt: Value(createdAt),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      hasTime: Value(hasTime),
      hospitalId: hospitalId == null && nullToAbsent
          ? const Value.absent()
          : Value(hospitalId),
      snoozedUntil: snoozedUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(snoozedUntil),
    );
  }

  factory ReminderRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderRow(
      id: serializer.fromJson<int>(json['id']),
      personId: serializer.fromJson<int?>(json['personId']),
      documentId: serializer.fromJson<int?>(json['documentId']),
      kind: serializer.fromJson<String>(json['kind']),
      title: serializer.fromJson<String>(json['title']),
      dueAt: serializer.fromJson<DateTime>(json['dueAt']),
      notify: serializer.fromJson<bool>(json['notify']),
      done: serializer.fromJson<bool>(json['done']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      description: serializer.fromJson<String?>(json['description']),
      hasTime: serializer.fromJson<bool>(json['hasTime']),
      hospitalId: serializer.fromJson<int?>(json['hospitalId']),
      snoozedUntil: serializer.fromJson<DateTime?>(json['snoozedUntil']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'personId': serializer.toJson<int?>(personId),
      'documentId': serializer.toJson<int?>(documentId),
      'kind': serializer.toJson<String>(kind),
      'title': serializer.toJson<String>(title),
      'dueAt': serializer.toJson<DateTime>(dueAt),
      'notify': serializer.toJson<bool>(notify),
      'done': serializer.toJson<bool>(done),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'description': serializer.toJson<String?>(description),
      'hasTime': serializer.toJson<bool>(hasTime),
      'hospitalId': serializer.toJson<int?>(hospitalId),
      'snoozedUntil': serializer.toJson<DateTime?>(snoozedUntil),
    };
  }

  ReminderRow copyWith({
    int? id,
    Value<int?> personId = const Value.absent(),
    Value<int?> documentId = const Value.absent(),
    String? kind,
    String? title,
    DateTime? dueAt,
    bool? notify,
    bool? done,
    DateTime? createdAt,
    Value<String?> description = const Value.absent(),
    bool? hasTime,
    Value<int?> hospitalId = const Value.absent(),
    Value<DateTime?> snoozedUntil = const Value.absent(),
  }) => ReminderRow(
    id: id ?? this.id,
    personId: personId.present ? personId.value : this.personId,
    documentId: documentId.present ? documentId.value : this.documentId,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    dueAt: dueAt ?? this.dueAt,
    notify: notify ?? this.notify,
    done: done ?? this.done,
    createdAt: createdAt ?? this.createdAt,
    description: description.present ? description.value : this.description,
    hasTime: hasTime ?? this.hasTime,
    hospitalId: hospitalId.present ? hospitalId.value : this.hospitalId,
    snoozedUntil: snoozedUntil.present ? snoozedUntil.value : this.snoozedUntil,
  );
  ReminderRow copyWithCompanion(RemindersCompanion data) {
    return ReminderRow(
      id: data.id.present ? data.id.value : this.id,
      personId: data.personId.present ? data.personId.value : this.personId,
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      kind: data.kind.present ? data.kind.value : this.kind,
      title: data.title.present ? data.title.value : this.title,
      dueAt: data.dueAt.present ? data.dueAt.value : this.dueAt,
      notify: data.notify.present ? data.notify.value : this.notify,
      done: data.done.present ? data.done.value : this.done,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      description: data.description.present
          ? data.description.value
          : this.description,
      hasTime: data.hasTime.present ? data.hasTime.value : this.hasTime,
      hospitalId: data.hospitalId.present
          ? data.hospitalId.value
          : this.hospitalId,
      snoozedUntil: data.snoozedUntil.present
          ? data.snoozedUntil.value
          : this.snoozedUntil,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderRow(')
          ..write('id: $id, ')
          ..write('personId: $personId, ')
          ..write('documentId: $documentId, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('dueAt: $dueAt, ')
          ..write('notify: $notify, ')
          ..write('done: $done, ')
          ..write('createdAt: $createdAt, ')
          ..write('description: $description, ')
          ..write('hasTime: $hasTime, ')
          ..write('hospitalId: $hospitalId, ')
          ..write('snoozedUntil: $snoozedUntil')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    personId,
    documentId,
    kind,
    title,
    dueAt,
    notify,
    done,
    createdAt,
    description,
    hasTime,
    hospitalId,
    snoozedUntil,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderRow &&
          other.id == this.id &&
          other.personId == this.personId &&
          other.documentId == this.documentId &&
          other.kind == this.kind &&
          other.title == this.title &&
          other.dueAt == this.dueAt &&
          other.notify == this.notify &&
          other.done == this.done &&
          other.createdAt == this.createdAt &&
          other.description == this.description &&
          other.hasTime == this.hasTime &&
          other.hospitalId == this.hospitalId &&
          other.snoozedUntil == this.snoozedUntil);
}

class RemindersCompanion extends UpdateCompanion<ReminderRow> {
  final Value<int> id;
  final Value<int?> personId;
  final Value<int?> documentId;
  final Value<String> kind;
  final Value<String> title;
  final Value<DateTime> dueAt;
  final Value<bool> notify;
  final Value<bool> done;
  final Value<DateTime> createdAt;
  final Value<String?> description;
  final Value<bool> hasTime;
  final Value<int?> hospitalId;
  final Value<DateTime?> snoozedUntil;
  const RemindersCompanion({
    this.id = const Value.absent(),
    this.personId = const Value.absent(),
    this.documentId = const Value.absent(),
    this.kind = const Value.absent(),
    this.title = const Value.absent(),
    this.dueAt = const Value.absent(),
    this.notify = const Value.absent(),
    this.done = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.description = const Value.absent(),
    this.hasTime = const Value.absent(),
    this.hospitalId = const Value.absent(),
    this.snoozedUntil = const Value.absent(),
  });
  RemindersCompanion.insert({
    this.id = const Value.absent(),
    this.personId = const Value.absent(),
    this.documentId = const Value.absent(),
    required String kind,
    required String title,
    required DateTime dueAt,
    this.notify = const Value.absent(),
    this.done = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.description = const Value.absent(),
    this.hasTime = const Value.absent(),
    this.hospitalId = const Value.absent(),
    this.snoozedUntil = const Value.absent(),
  }) : kind = Value(kind),
       title = Value(title),
       dueAt = Value(dueAt);
  static Insertable<ReminderRow> custom({
    Expression<int>? id,
    Expression<int>? personId,
    Expression<int>? documentId,
    Expression<String>? kind,
    Expression<String>? title,
    Expression<DateTime>? dueAt,
    Expression<bool>? notify,
    Expression<bool>? done,
    Expression<DateTime>? createdAt,
    Expression<String>? description,
    Expression<bool>? hasTime,
    Expression<int>? hospitalId,
    Expression<DateTime>? snoozedUntil,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (personId != null) 'person_id': personId,
      if (documentId != null) 'document_id': documentId,
      if (kind != null) 'kind': kind,
      if (title != null) 'title': title,
      if (dueAt != null) 'due_at': dueAt,
      if (notify != null) 'notify': notify,
      if (done != null) 'done': done,
      if (createdAt != null) 'created_at': createdAt,
      if (description != null) 'description': description,
      if (hasTime != null) 'has_time': hasTime,
      if (hospitalId != null) 'hospital_id': hospitalId,
      if (snoozedUntil != null) 'snoozed_until': snoozedUntil,
    });
  }

  RemindersCompanion copyWith({
    Value<int>? id,
    Value<int?>? personId,
    Value<int?>? documentId,
    Value<String>? kind,
    Value<String>? title,
    Value<DateTime>? dueAt,
    Value<bool>? notify,
    Value<bool>? done,
    Value<DateTime>? createdAt,
    Value<String?>? description,
    Value<bool>? hasTime,
    Value<int?>? hospitalId,
    Value<DateTime?>? snoozedUntil,
  }) {
    return RemindersCompanion(
      id: id ?? this.id,
      personId: personId ?? this.personId,
      documentId: documentId ?? this.documentId,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      dueAt: dueAt ?? this.dueAt,
      notify: notify ?? this.notify,
      done: done ?? this.done,
      createdAt: createdAt ?? this.createdAt,
      description: description ?? this.description,
      hasTime: hasTime ?? this.hasTime,
      hospitalId: hospitalId ?? this.hospitalId,
      snoozedUntil: snoozedUntil ?? this.snoozedUntil,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<int>(personId.value);
    }
    if (documentId.present) {
      map['document_id'] = Variable<int>(documentId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (dueAt.present) {
      map['due_at'] = Variable<DateTime>(dueAt.value);
    }
    if (notify.present) {
      map['notify'] = Variable<bool>(notify.value);
    }
    if (done.present) {
      map['done'] = Variable<bool>(done.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (hasTime.present) {
      map['has_time'] = Variable<bool>(hasTime.value);
    }
    if (hospitalId.present) {
      map['hospital_id'] = Variable<int>(hospitalId.value);
    }
    if (snoozedUntil.present) {
      map['snoozed_until'] = Variable<DateTime>(snoozedUntil.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RemindersCompanion(')
          ..write('id: $id, ')
          ..write('personId: $personId, ')
          ..write('documentId: $documentId, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('dueAt: $dueAt, ')
          ..write('notify: $notify, ')
          ..write('done: $done, ')
          ..write('createdAt: $createdAt, ')
          ..write('description: $description, ')
          ..write('hasTime: $hasTime, ')
          ..write('hospitalId: $hospitalId, ')
          ..write('snoozedUntil: $snoozedUntil')
          ..write(')'))
        .toString();
  }
}

class $EmergencyInfoTable extends EmergencyInfo
    with TableInfo<$EmergencyInfoTable, EmergencyInfoRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EmergencyInfoTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<int> personId = GeneratedColumn<int>(
    'person_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES people (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _bloodGroupMeta = const VerificationMeta(
    'bloodGroup',
  );
  @override
  late final GeneratedColumn<String> bloodGroup = GeneratedColumn<String>(
    'blood_group',
    aliasedName,
    true,
    check: () => bloodGroup.isIn(const [
      'A+',
      'A-',
      'B+',
      'B-',
      'AB+',
      'AB-',
      'O+',
      'O-',
      'Unknown',
    ]),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _allergiesMeta = const VerificationMeta(
    'allergies',
  );
  @override
  late final GeneratedColumn<String> allergies = GeneratedColumn<String>(
    'allergies',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _conditionsMeta = const VerificationMeta(
    'conditions',
  );
  @override
  late final GeneratedColumn<String> conditions = GeneratedColumn<String>(
    'conditions',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _implantsDevicesMeta = const VerificationMeta(
    'implantsDevices',
  );
  @override
  late final GeneratedColumn<String> implantsDevices = GeneratedColumn<String>(
    'implants_devices',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _emergencyContact1NameMeta =
      const VerificationMeta('emergencyContact1Name');
  @override
  late final GeneratedColumn<String> emergencyContact1Name =
      GeneratedColumn<String>(
        'emergency_contact_1_name',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _emergencyContact1PhoneMeta =
      const VerificationMeta('emergencyContact1Phone');
  @override
  late final GeneratedColumn<String> emergencyContact1Phone =
      GeneratedColumn<String>(
        'emergency_contact_1_phone',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _emergencyContact1RelationMeta =
      const VerificationMeta('emergencyContact1Relation');
  @override
  late final GeneratedColumn<String> emergencyContact1Relation =
      GeneratedColumn<String>(
        'emergency_contact_1_relation',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _emergencyContact2NameMeta =
      const VerificationMeta('emergencyContact2Name');
  @override
  late final GeneratedColumn<String> emergencyContact2Name =
      GeneratedColumn<String>(
        'emergency_contact_2_name',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _emergencyContact2PhoneMeta =
      const VerificationMeta('emergencyContact2Phone');
  @override
  late final GeneratedColumn<String> emergencyContact2Phone =
      GeneratedColumn<String>(
        'emergency_contact_2_phone',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _emergencyContact2RelationMeta =
      const VerificationMeta('emergencyContact2Relation');
  @override
  late final GeneratedColumn<String> emergencyContact2Relation =
      GeneratedColumn<String>(
        'emergency_contact_2_relation',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _doctorNameMeta = const VerificationMeta(
    'doctorName',
  );
  @override
  late final GeneratedColumn<String> doctorName = GeneratedColumn<String>(
    'doctor_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _doctorPhoneMeta = const VerificationMeta(
    'doctorPhone',
  );
  @override
  late final GeneratedColumn<String> doctorPhone = GeneratedColumn<String>(
    'doctor_phone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    personId,
    bloodGroup,
    allergies,
    conditions,
    implantsDevices,
    emergencyContact1Name,
    emergencyContact1Phone,
    emergencyContact1Relation,
    emergencyContact2Name,
    emergencyContact2Phone,
    emergencyContact2Relation,
    doctorName,
    doctorPhone,
    notes,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'emergency_info';
  @override
  VerificationContext validateIntegrity(
    Insertable<EmergencyInfoRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    }
    if (data.containsKey('blood_group')) {
      context.handle(
        _bloodGroupMeta,
        bloodGroup.isAcceptableOrUnknown(data['blood_group']!, _bloodGroupMeta),
      );
    }
    if (data.containsKey('allergies')) {
      context.handle(
        _allergiesMeta,
        allergies.isAcceptableOrUnknown(data['allergies']!, _allergiesMeta),
      );
    }
    if (data.containsKey('conditions')) {
      context.handle(
        _conditionsMeta,
        conditions.isAcceptableOrUnknown(data['conditions']!, _conditionsMeta),
      );
    }
    if (data.containsKey('implants_devices')) {
      context.handle(
        _implantsDevicesMeta,
        implantsDevices.isAcceptableOrUnknown(
          data['implants_devices']!,
          _implantsDevicesMeta,
        ),
      );
    }
    if (data.containsKey('emergency_contact_1_name')) {
      context.handle(
        _emergencyContact1NameMeta,
        emergencyContact1Name.isAcceptableOrUnknown(
          data['emergency_contact_1_name']!,
          _emergencyContact1NameMeta,
        ),
      );
    }
    if (data.containsKey('emergency_contact_1_phone')) {
      context.handle(
        _emergencyContact1PhoneMeta,
        emergencyContact1Phone.isAcceptableOrUnknown(
          data['emergency_contact_1_phone']!,
          _emergencyContact1PhoneMeta,
        ),
      );
    }
    if (data.containsKey('emergency_contact_1_relation')) {
      context.handle(
        _emergencyContact1RelationMeta,
        emergencyContact1Relation.isAcceptableOrUnknown(
          data['emergency_contact_1_relation']!,
          _emergencyContact1RelationMeta,
        ),
      );
    }
    if (data.containsKey('emergency_contact_2_name')) {
      context.handle(
        _emergencyContact2NameMeta,
        emergencyContact2Name.isAcceptableOrUnknown(
          data['emergency_contact_2_name']!,
          _emergencyContact2NameMeta,
        ),
      );
    }
    if (data.containsKey('emergency_contact_2_phone')) {
      context.handle(
        _emergencyContact2PhoneMeta,
        emergencyContact2Phone.isAcceptableOrUnknown(
          data['emergency_contact_2_phone']!,
          _emergencyContact2PhoneMeta,
        ),
      );
    }
    if (data.containsKey('emergency_contact_2_relation')) {
      context.handle(
        _emergencyContact2RelationMeta,
        emergencyContact2Relation.isAcceptableOrUnknown(
          data['emergency_contact_2_relation']!,
          _emergencyContact2RelationMeta,
        ),
      );
    }
    if (data.containsKey('doctor_name')) {
      context.handle(
        _doctorNameMeta,
        doctorName.isAcceptableOrUnknown(data['doctor_name']!, _doctorNameMeta),
      );
    }
    if (data.containsKey('doctor_phone')) {
      context.handle(
        _doctorPhoneMeta,
        doctorPhone.isAcceptableOrUnknown(
          data['doctor_phone']!,
          _doctorPhoneMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {personId};
  @override
  EmergencyInfoRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EmergencyInfoRow(
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}person_id'],
      )!,
      bloodGroup: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}blood_group'],
      ),
      allergies: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}allergies'],
      ),
      conditions: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conditions'],
      ),
      implantsDevices: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}implants_devices'],
      ),
      emergencyContact1Name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}emergency_contact_1_name'],
      ),
      emergencyContact1Phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}emergency_contact_1_phone'],
      ),
      emergencyContact1Relation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}emergency_contact_1_relation'],
      ),
      emergencyContact2Name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}emergency_contact_2_name'],
      ),
      emergencyContact2Phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}emergency_contact_2_phone'],
      ),
      emergencyContact2Relation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}emergency_contact_2_relation'],
      ),
      doctorName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}doctor_name'],
      ),
      doctorPhone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}doctor_phone'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $EmergencyInfoTable createAlias(String alias) {
    return $EmergencyInfoTable(attachedDatabase, alias);
  }
}

class EmergencyInfoRow extends DataClass
    implements Insertable<EmergencyInfoRow> {
  /// Deleting the person deletes their card.
  final int personId;

  /// BloodGroup.label: A+, A-, B+, B-, AB+, AB-, O+, O- or Unknown.
  final String? bloodGroup;
  final String? allergies;

  /// The user's own list, e.g. "Type 2 diabetes".
  final String? conditions;
  final String? implantsDevices;
  final String? emergencyContact1Name;
  final String? emergencyContact1Phone;
  final String? emergencyContact1Relation;
  final String? emergencyContact2Name;
  final String? emergencyContact2Phone;
  final String? emergencyContact2Relation;
  final String? doctorName;
  final String? doctorPhone;
  final String? notes;
  final DateTime updatedAt;
  const EmergencyInfoRow({
    required this.personId,
    this.bloodGroup,
    this.allergies,
    this.conditions,
    this.implantsDevices,
    this.emergencyContact1Name,
    this.emergencyContact1Phone,
    this.emergencyContact1Relation,
    this.emergencyContact2Name,
    this.emergencyContact2Phone,
    this.emergencyContact2Relation,
    this.doctorName,
    this.doctorPhone,
    this.notes,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['person_id'] = Variable<int>(personId);
    if (!nullToAbsent || bloodGroup != null) {
      map['blood_group'] = Variable<String>(bloodGroup);
    }
    if (!nullToAbsent || allergies != null) {
      map['allergies'] = Variable<String>(allergies);
    }
    if (!nullToAbsent || conditions != null) {
      map['conditions'] = Variable<String>(conditions);
    }
    if (!nullToAbsent || implantsDevices != null) {
      map['implants_devices'] = Variable<String>(implantsDevices);
    }
    if (!nullToAbsent || emergencyContact1Name != null) {
      map['emergency_contact_1_name'] = Variable<String>(emergencyContact1Name);
    }
    if (!nullToAbsent || emergencyContact1Phone != null) {
      map['emergency_contact_1_phone'] = Variable<String>(
        emergencyContact1Phone,
      );
    }
    if (!nullToAbsent || emergencyContact1Relation != null) {
      map['emergency_contact_1_relation'] = Variable<String>(
        emergencyContact1Relation,
      );
    }
    if (!nullToAbsent || emergencyContact2Name != null) {
      map['emergency_contact_2_name'] = Variable<String>(emergencyContact2Name);
    }
    if (!nullToAbsent || emergencyContact2Phone != null) {
      map['emergency_contact_2_phone'] = Variable<String>(
        emergencyContact2Phone,
      );
    }
    if (!nullToAbsent || emergencyContact2Relation != null) {
      map['emergency_contact_2_relation'] = Variable<String>(
        emergencyContact2Relation,
      );
    }
    if (!nullToAbsent || doctorName != null) {
      map['doctor_name'] = Variable<String>(doctorName);
    }
    if (!nullToAbsent || doctorPhone != null) {
      map['doctor_phone'] = Variable<String>(doctorPhone);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  EmergencyInfoCompanion toCompanion(bool nullToAbsent) {
    return EmergencyInfoCompanion(
      personId: Value(personId),
      bloodGroup: bloodGroup == null && nullToAbsent
          ? const Value.absent()
          : Value(bloodGroup),
      allergies: allergies == null && nullToAbsent
          ? const Value.absent()
          : Value(allergies),
      conditions: conditions == null && nullToAbsent
          ? const Value.absent()
          : Value(conditions),
      implantsDevices: implantsDevices == null && nullToAbsent
          ? const Value.absent()
          : Value(implantsDevices),
      emergencyContact1Name: emergencyContact1Name == null && nullToAbsent
          ? const Value.absent()
          : Value(emergencyContact1Name),
      emergencyContact1Phone: emergencyContact1Phone == null && nullToAbsent
          ? const Value.absent()
          : Value(emergencyContact1Phone),
      emergencyContact1Relation:
          emergencyContact1Relation == null && nullToAbsent
          ? const Value.absent()
          : Value(emergencyContact1Relation),
      emergencyContact2Name: emergencyContact2Name == null && nullToAbsent
          ? const Value.absent()
          : Value(emergencyContact2Name),
      emergencyContact2Phone: emergencyContact2Phone == null && nullToAbsent
          ? const Value.absent()
          : Value(emergencyContact2Phone),
      emergencyContact2Relation:
          emergencyContact2Relation == null && nullToAbsent
          ? const Value.absent()
          : Value(emergencyContact2Relation),
      doctorName: doctorName == null && nullToAbsent
          ? const Value.absent()
          : Value(doctorName),
      doctorPhone: doctorPhone == null && nullToAbsent
          ? const Value.absent()
          : Value(doctorPhone),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      updatedAt: Value(updatedAt),
    );
  }

  factory EmergencyInfoRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EmergencyInfoRow(
      personId: serializer.fromJson<int>(json['personId']),
      bloodGroup: serializer.fromJson<String?>(json['bloodGroup']),
      allergies: serializer.fromJson<String?>(json['allergies']),
      conditions: serializer.fromJson<String?>(json['conditions']),
      implantsDevices: serializer.fromJson<String?>(json['implantsDevices']),
      emergencyContact1Name: serializer.fromJson<String?>(
        json['emergencyContact1Name'],
      ),
      emergencyContact1Phone: serializer.fromJson<String?>(
        json['emergencyContact1Phone'],
      ),
      emergencyContact1Relation: serializer.fromJson<String?>(
        json['emergencyContact1Relation'],
      ),
      emergencyContact2Name: serializer.fromJson<String?>(
        json['emergencyContact2Name'],
      ),
      emergencyContact2Phone: serializer.fromJson<String?>(
        json['emergencyContact2Phone'],
      ),
      emergencyContact2Relation: serializer.fromJson<String?>(
        json['emergencyContact2Relation'],
      ),
      doctorName: serializer.fromJson<String?>(json['doctorName']),
      doctorPhone: serializer.fromJson<String?>(json['doctorPhone']),
      notes: serializer.fromJson<String?>(json['notes']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'personId': serializer.toJson<int>(personId),
      'bloodGroup': serializer.toJson<String?>(bloodGroup),
      'allergies': serializer.toJson<String?>(allergies),
      'conditions': serializer.toJson<String?>(conditions),
      'implantsDevices': serializer.toJson<String?>(implantsDevices),
      'emergencyContact1Name': serializer.toJson<String?>(
        emergencyContact1Name,
      ),
      'emergencyContact1Phone': serializer.toJson<String?>(
        emergencyContact1Phone,
      ),
      'emergencyContact1Relation': serializer.toJson<String?>(
        emergencyContact1Relation,
      ),
      'emergencyContact2Name': serializer.toJson<String?>(
        emergencyContact2Name,
      ),
      'emergencyContact2Phone': serializer.toJson<String?>(
        emergencyContact2Phone,
      ),
      'emergencyContact2Relation': serializer.toJson<String?>(
        emergencyContact2Relation,
      ),
      'doctorName': serializer.toJson<String?>(doctorName),
      'doctorPhone': serializer.toJson<String?>(doctorPhone),
      'notes': serializer.toJson<String?>(notes),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  EmergencyInfoRow copyWith({
    int? personId,
    Value<String?> bloodGroup = const Value.absent(),
    Value<String?> allergies = const Value.absent(),
    Value<String?> conditions = const Value.absent(),
    Value<String?> implantsDevices = const Value.absent(),
    Value<String?> emergencyContact1Name = const Value.absent(),
    Value<String?> emergencyContact1Phone = const Value.absent(),
    Value<String?> emergencyContact1Relation = const Value.absent(),
    Value<String?> emergencyContact2Name = const Value.absent(),
    Value<String?> emergencyContact2Phone = const Value.absent(),
    Value<String?> emergencyContact2Relation = const Value.absent(),
    Value<String?> doctorName = const Value.absent(),
    Value<String?> doctorPhone = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    DateTime? updatedAt,
  }) => EmergencyInfoRow(
    personId: personId ?? this.personId,
    bloodGroup: bloodGroup.present ? bloodGroup.value : this.bloodGroup,
    allergies: allergies.present ? allergies.value : this.allergies,
    conditions: conditions.present ? conditions.value : this.conditions,
    implantsDevices: implantsDevices.present
        ? implantsDevices.value
        : this.implantsDevices,
    emergencyContact1Name: emergencyContact1Name.present
        ? emergencyContact1Name.value
        : this.emergencyContact1Name,
    emergencyContact1Phone: emergencyContact1Phone.present
        ? emergencyContact1Phone.value
        : this.emergencyContact1Phone,
    emergencyContact1Relation: emergencyContact1Relation.present
        ? emergencyContact1Relation.value
        : this.emergencyContact1Relation,
    emergencyContact2Name: emergencyContact2Name.present
        ? emergencyContact2Name.value
        : this.emergencyContact2Name,
    emergencyContact2Phone: emergencyContact2Phone.present
        ? emergencyContact2Phone.value
        : this.emergencyContact2Phone,
    emergencyContact2Relation: emergencyContact2Relation.present
        ? emergencyContact2Relation.value
        : this.emergencyContact2Relation,
    doctorName: doctorName.present ? doctorName.value : this.doctorName,
    doctorPhone: doctorPhone.present ? doctorPhone.value : this.doctorPhone,
    notes: notes.present ? notes.value : this.notes,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  EmergencyInfoRow copyWithCompanion(EmergencyInfoCompanion data) {
    return EmergencyInfoRow(
      personId: data.personId.present ? data.personId.value : this.personId,
      bloodGroup: data.bloodGroup.present
          ? data.bloodGroup.value
          : this.bloodGroup,
      allergies: data.allergies.present ? data.allergies.value : this.allergies,
      conditions: data.conditions.present
          ? data.conditions.value
          : this.conditions,
      implantsDevices: data.implantsDevices.present
          ? data.implantsDevices.value
          : this.implantsDevices,
      emergencyContact1Name: data.emergencyContact1Name.present
          ? data.emergencyContact1Name.value
          : this.emergencyContact1Name,
      emergencyContact1Phone: data.emergencyContact1Phone.present
          ? data.emergencyContact1Phone.value
          : this.emergencyContact1Phone,
      emergencyContact1Relation: data.emergencyContact1Relation.present
          ? data.emergencyContact1Relation.value
          : this.emergencyContact1Relation,
      emergencyContact2Name: data.emergencyContact2Name.present
          ? data.emergencyContact2Name.value
          : this.emergencyContact2Name,
      emergencyContact2Phone: data.emergencyContact2Phone.present
          ? data.emergencyContact2Phone.value
          : this.emergencyContact2Phone,
      emergencyContact2Relation: data.emergencyContact2Relation.present
          ? data.emergencyContact2Relation.value
          : this.emergencyContact2Relation,
      doctorName: data.doctorName.present
          ? data.doctorName.value
          : this.doctorName,
      doctorPhone: data.doctorPhone.present
          ? data.doctorPhone.value
          : this.doctorPhone,
      notes: data.notes.present ? data.notes.value : this.notes,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EmergencyInfoRow(')
          ..write('personId: $personId, ')
          ..write('bloodGroup: $bloodGroup, ')
          ..write('allergies: $allergies, ')
          ..write('conditions: $conditions, ')
          ..write('implantsDevices: $implantsDevices, ')
          ..write('emergencyContact1Name: $emergencyContact1Name, ')
          ..write('emergencyContact1Phone: $emergencyContact1Phone, ')
          ..write('emergencyContact1Relation: $emergencyContact1Relation, ')
          ..write('emergencyContact2Name: $emergencyContact2Name, ')
          ..write('emergencyContact2Phone: $emergencyContact2Phone, ')
          ..write('emergencyContact2Relation: $emergencyContact2Relation, ')
          ..write('doctorName: $doctorName, ')
          ..write('doctorPhone: $doctorPhone, ')
          ..write('notes: $notes, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    personId,
    bloodGroup,
    allergies,
    conditions,
    implantsDevices,
    emergencyContact1Name,
    emergencyContact1Phone,
    emergencyContact1Relation,
    emergencyContact2Name,
    emergencyContact2Phone,
    emergencyContact2Relation,
    doctorName,
    doctorPhone,
    notes,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EmergencyInfoRow &&
          other.personId == this.personId &&
          other.bloodGroup == this.bloodGroup &&
          other.allergies == this.allergies &&
          other.conditions == this.conditions &&
          other.implantsDevices == this.implantsDevices &&
          other.emergencyContact1Name == this.emergencyContact1Name &&
          other.emergencyContact1Phone == this.emergencyContact1Phone &&
          other.emergencyContact1Relation == this.emergencyContact1Relation &&
          other.emergencyContact2Name == this.emergencyContact2Name &&
          other.emergencyContact2Phone == this.emergencyContact2Phone &&
          other.emergencyContact2Relation == this.emergencyContact2Relation &&
          other.doctorName == this.doctorName &&
          other.doctorPhone == this.doctorPhone &&
          other.notes == this.notes &&
          other.updatedAt == this.updatedAt);
}

class EmergencyInfoCompanion extends UpdateCompanion<EmergencyInfoRow> {
  final Value<int> personId;
  final Value<String?> bloodGroup;
  final Value<String?> allergies;
  final Value<String?> conditions;
  final Value<String?> implantsDevices;
  final Value<String?> emergencyContact1Name;
  final Value<String?> emergencyContact1Phone;
  final Value<String?> emergencyContact1Relation;
  final Value<String?> emergencyContact2Name;
  final Value<String?> emergencyContact2Phone;
  final Value<String?> emergencyContact2Relation;
  final Value<String?> doctorName;
  final Value<String?> doctorPhone;
  final Value<String?> notes;
  final Value<DateTime> updatedAt;
  const EmergencyInfoCompanion({
    this.personId = const Value.absent(),
    this.bloodGroup = const Value.absent(),
    this.allergies = const Value.absent(),
    this.conditions = const Value.absent(),
    this.implantsDevices = const Value.absent(),
    this.emergencyContact1Name = const Value.absent(),
    this.emergencyContact1Phone = const Value.absent(),
    this.emergencyContact1Relation = const Value.absent(),
    this.emergencyContact2Name = const Value.absent(),
    this.emergencyContact2Phone = const Value.absent(),
    this.emergencyContact2Relation = const Value.absent(),
    this.doctorName = const Value.absent(),
    this.doctorPhone = const Value.absent(),
    this.notes = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  EmergencyInfoCompanion.insert({
    this.personId = const Value.absent(),
    this.bloodGroup = const Value.absent(),
    this.allergies = const Value.absent(),
    this.conditions = const Value.absent(),
    this.implantsDevices = const Value.absent(),
    this.emergencyContact1Name = const Value.absent(),
    this.emergencyContact1Phone = const Value.absent(),
    this.emergencyContact1Relation = const Value.absent(),
    this.emergencyContact2Name = const Value.absent(),
    this.emergencyContact2Phone = const Value.absent(),
    this.emergencyContact2Relation = const Value.absent(),
    this.doctorName = const Value.absent(),
    this.doctorPhone = const Value.absent(),
    this.notes = const Value.absent(),
    required DateTime updatedAt,
  }) : updatedAt = Value(updatedAt);
  static Insertable<EmergencyInfoRow> custom({
    Expression<int>? personId,
    Expression<String>? bloodGroup,
    Expression<String>? allergies,
    Expression<String>? conditions,
    Expression<String>? implantsDevices,
    Expression<String>? emergencyContact1Name,
    Expression<String>? emergencyContact1Phone,
    Expression<String>? emergencyContact1Relation,
    Expression<String>? emergencyContact2Name,
    Expression<String>? emergencyContact2Phone,
    Expression<String>? emergencyContact2Relation,
    Expression<String>? doctorName,
    Expression<String>? doctorPhone,
    Expression<String>? notes,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (personId != null) 'person_id': personId,
      if (bloodGroup != null) 'blood_group': bloodGroup,
      if (allergies != null) 'allergies': allergies,
      if (conditions != null) 'conditions': conditions,
      if (implantsDevices != null) 'implants_devices': implantsDevices,
      if (emergencyContact1Name != null)
        'emergency_contact_1_name': emergencyContact1Name,
      if (emergencyContact1Phone != null)
        'emergency_contact_1_phone': emergencyContact1Phone,
      if (emergencyContact1Relation != null)
        'emergency_contact_1_relation': emergencyContact1Relation,
      if (emergencyContact2Name != null)
        'emergency_contact_2_name': emergencyContact2Name,
      if (emergencyContact2Phone != null)
        'emergency_contact_2_phone': emergencyContact2Phone,
      if (emergencyContact2Relation != null)
        'emergency_contact_2_relation': emergencyContact2Relation,
      if (doctorName != null) 'doctor_name': doctorName,
      if (doctorPhone != null) 'doctor_phone': doctorPhone,
      if (notes != null) 'notes': notes,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  EmergencyInfoCompanion copyWith({
    Value<int>? personId,
    Value<String?>? bloodGroup,
    Value<String?>? allergies,
    Value<String?>? conditions,
    Value<String?>? implantsDevices,
    Value<String?>? emergencyContact1Name,
    Value<String?>? emergencyContact1Phone,
    Value<String?>? emergencyContact1Relation,
    Value<String?>? emergencyContact2Name,
    Value<String?>? emergencyContact2Phone,
    Value<String?>? emergencyContact2Relation,
    Value<String?>? doctorName,
    Value<String?>? doctorPhone,
    Value<String?>? notes,
    Value<DateTime>? updatedAt,
  }) {
    return EmergencyInfoCompanion(
      personId: personId ?? this.personId,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      allergies: allergies ?? this.allergies,
      conditions: conditions ?? this.conditions,
      implantsDevices: implantsDevices ?? this.implantsDevices,
      emergencyContact1Name:
          emergencyContact1Name ?? this.emergencyContact1Name,
      emergencyContact1Phone:
          emergencyContact1Phone ?? this.emergencyContact1Phone,
      emergencyContact1Relation:
          emergencyContact1Relation ?? this.emergencyContact1Relation,
      emergencyContact2Name:
          emergencyContact2Name ?? this.emergencyContact2Name,
      emergencyContact2Phone:
          emergencyContact2Phone ?? this.emergencyContact2Phone,
      emergencyContact2Relation:
          emergencyContact2Relation ?? this.emergencyContact2Relation,
      doctorName: doctorName ?? this.doctorName,
      doctorPhone: doctorPhone ?? this.doctorPhone,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (personId.present) {
      map['person_id'] = Variable<int>(personId.value);
    }
    if (bloodGroup.present) {
      map['blood_group'] = Variable<String>(bloodGroup.value);
    }
    if (allergies.present) {
      map['allergies'] = Variable<String>(allergies.value);
    }
    if (conditions.present) {
      map['conditions'] = Variable<String>(conditions.value);
    }
    if (implantsDevices.present) {
      map['implants_devices'] = Variable<String>(implantsDevices.value);
    }
    if (emergencyContact1Name.present) {
      map['emergency_contact_1_name'] = Variable<String>(
        emergencyContact1Name.value,
      );
    }
    if (emergencyContact1Phone.present) {
      map['emergency_contact_1_phone'] = Variable<String>(
        emergencyContact1Phone.value,
      );
    }
    if (emergencyContact1Relation.present) {
      map['emergency_contact_1_relation'] = Variable<String>(
        emergencyContact1Relation.value,
      );
    }
    if (emergencyContact2Name.present) {
      map['emergency_contact_2_name'] = Variable<String>(
        emergencyContact2Name.value,
      );
    }
    if (emergencyContact2Phone.present) {
      map['emergency_contact_2_phone'] = Variable<String>(
        emergencyContact2Phone.value,
      );
    }
    if (emergencyContact2Relation.present) {
      map['emergency_contact_2_relation'] = Variable<String>(
        emergencyContact2Relation.value,
      );
    }
    if (doctorName.present) {
      map['doctor_name'] = Variable<String>(doctorName.value);
    }
    if (doctorPhone.present) {
      map['doctor_phone'] = Variable<String>(doctorPhone.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EmergencyInfoCompanion(')
          ..write('personId: $personId, ')
          ..write('bloodGroup: $bloodGroup, ')
          ..write('allergies: $allergies, ')
          ..write('conditions: $conditions, ')
          ..write('implantsDevices: $implantsDevices, ')
          ..write('emergencyContact1Name: $emergencyContact1Name, ')
          ..write('emergencyContact1Phone: $emergencyContact1Phone, ')
          ..write('emergencyContact1Relation: $emergencyContact1Relation, ')
          ..write('emergencyContact2Name: $emergencyContact2Name, ')
          ..write('emergencyContact2Phone: $emergencyContact2Phone, ')
          ..write('emergencyContact2Relation: $emergencyContact2Relation, ')
          ..write('doctorName: $doctorName, ')
          ..write('doctorPhone: $doctorPhone, ')
          ..write('notes: $notes, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $AppointmentsTable extends Appointments
    with TableInfo<$AppointmentsTable, AppointmentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppointmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<int> personId = GeneratedColumn<int>(
    'person_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES people (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  @override
  late final GeneratedColumn<String> time = GeneratedColumn<String>(
    'time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _doctorMeta = const VerificationMeta('doctor');
  @override
  late final GeneratedColumn<String> doctor = GeneratedColumn<String>(
    'doctor',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hospitalMeta = const VerificationMeta(
    'hospital',
  );
  @override
  late final GeneratedColumn<String> hospital = GeneratedColumn<String>(
    'hospital',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceDocumentIdMeta = const VerificationMeta(
    'sourceDocumentId',
  );
  @override
  late final GeneratedColumn<int> sourceDocumentId = GeneratedColumn<int>(
    'source_document_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES documents (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _sourceDocumentLabelMeta =
      const VerificationMeta('sourceDocumentLabel');
  @override
  late final GeneratedColumn<String> sourceDocumentLabel =
      GeneratedColumn<String>(
        'source_document_label',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _reminderEnabledMeta = const VerificationMeta(
    'reminderEnabled',
  );
  @override
  late final GeneratedColumn<bool> reminderEnabled = GeneratedColumn<bool>(
    'reminder_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("reminder_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _reminderOffsetMeta = const VerificationMeta(
    'reminderOffset',
  );
  @override
  late final GeneratedColumn<String> reminderOffset = GeneratedColumn<String>(
    'reminder_offset',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reminderTimeMeta = const VerificationMeta(
    'reminderTime',
  );
  @override
  late final GeneratedColumn<String> reminderTime = GeneratedColumn<String>(
    'reminder_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reminderAtMeta = const VerificationMeta(
    'reminderAt',
  );
  @override
  late final GeneratedColumn<DateTime> reminderAt = GeneratedColumn<DateTime>(
    'reminder_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _dateOriginMeta = const VerificationMeta(
    'dateOrigin',
  );
  @override
  late final GeneratedColumn<String> dateOrigin = GeneratedColumn<String>(
    'date_origin',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reminderMorningOfMeta = const VerificationMeta(
    'reminderMorningOf',
  );
  @override
  late final GeneratedColumn<bool> reminderMorningOf = GeneratedColumn<bool>(
    'reminder_morning_of',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("reminder_morning_of" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hospitalIdMeta = const VerificationMeta(
    'hospitalId',
  );
  @override
  late final GeneratedColumn<int> hospitalId = GeneratedColumn<int>(
    'hospital_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES hospitals (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _hospitalVisitIdMeta = const VerificationMeta(
    'hospitalVisitId',
  );
  @override
  late final GeneratedColumn<int> hospitalVisitId = GeneratedColumn<int>(
    'hospital_visit_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES hospital_visits (id) ON DELETE SET NULL',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    personId,
    date,
    time,
    doctor,
    hospital,
    notes,
    sourceDocumentId,
    sourceDocumentLabel,
    reminderEnabled,
    reminderOffset,
    reminderTime,
    reminderAt,
    createdAt,
    updatedAt,
    dateOrigin,
    reminderMorningOf,
    hospitalId,
    hospitalVisitId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'appointments';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppointmentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    }
    if (data.containsKey('doctor')) {
      context.handle(
        _doctorMeta,
        doctor.isAcceptableOrUnknown(data['doctor']!, _doctorMeta),
      );
    }
    if (data.containsKey('hospital')) {
      context.handle(
        _hospitalMeta,
        hospital.isAcceptableOrUnknown(data['hospital']!, _hospitalMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('source_document_id')) {
      context.handle(
        _sourceDocumentIdMeta,
        sourceDocumentId.isAcceptableOrUnknown(
          data['source_document_id']!,
          _sourceDocumentIdMeta,
        ),
      );
    }
    if (data.containsKey('source_document_label')) {
      context.handle(
        _sourceDocumentLabelMeta,
        sourceDocumentLabel.isAcceptableOrUnknown(
          data['source_document_label']!,
          _sourceDocumentLabelMeta,
        ),
      );
    }
    if (data.containsKey('reminder_enabled')) {
      context.handle(
        _reminderEnabledMeta,
        reminderEnabled.isAcceptableOrUnknown(
          data['reminder_enabled']!,
          _reminderEnabledMeta,
        ),
      );
    }
    if (data.containsKey('reminder_offset')) {
      context.handle(
        _reminderOffsetMeta,
        reminderOffset.isAcceptableOrUnknown(
          data['reminder_offset']!,
          _reminderOffsetMeta,
        ),
      );
    }
    if (data.containsKey('reminder_time')) {
      context.handle(
        _reminderTimeMeta,
        reminderTime.isAcceptableOrUnknown(
          data['reminder_time']!,
          _reminderTimeMeta,
        ),
      );
    }
    if (data.containsKey('reminder_at')) {
      context.handle(
        _reminderAtMeta,
        reminderAt.isAcceptableOrUnknown(data['reminder_at']!, _reminderAtMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('date_origin')) {
      context.handle(
        _dateOriginMeta,
        dateOrigin.isAcceptableOrUnknown(data['date_origin']!, _dateOriginMeta),
      );
    }
    if (data.containsKey('reminder_morning_of')) {
      context.handle(
        _reminderMorningOfMeta,
        reminderMorningOf.isAcceptableOrUnknown(
          data['reminder_morning_of']!,
          _reminderMorningOfMeta,
        ),
      );
    }
    if (data.containsKey('hospital_id')) {
      context.handle(
        _hospitalIdMeta,
        hospitalId.isAcceptableOrUnknown(data['hospital_id']!, _hospitalIdMeta),
      );
    }
    if (data.containsKey('hospital_visit_id')) {
      context.handle(
        _hospitalVisitIdMeta,
        hospitalVisitId.isAcceptableOrUnknown(
          data['hospital_visit_id']!,
          _hospitalVisitIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppointmentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppointmentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}person_id'],
      ),
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}date'],
      )!,
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time'],
      ),
      doctor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}doctor'],
      ),
      hospital: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hospital'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      sourceDocumentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}source_document_id'],
      ),
      sourceDocumentLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_document_label'],
      ),
      reminderEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}reminder_enabled'],
      )!,
      reminderOffset: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reminder_offset'],
      ),
      reminderTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reminder_time'],
      ),
      reminderAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}reminder_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      dateOrigin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_origin'],
      ),
      reminderMorningOf: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}reminder_morning_of'],
      )!,
      hospitalId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hospital_id'],
      ),
      hospitalVisitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hospital_visit_id'],
      ),
    );
  }

  @override
  $AppointmentsTable createAlias(String alias) {
    return $AppointmentsTable(attachedDatabase, alias);
  }
}

class AppointmentRow extends DataClass implements Insertable<AppointmentRow> {
  final int id;

  /// The family member; deleting the person keeps the appointment.
  final int? personId;

  /// Day of the appointment (midnight, local).
  final DateTime date;

  /// "HH:mm" (24-hour); null = time not set.
  final String? time;
  final String? doctor;
  final String? hospital;
  final String? notes;

  /// The document it was scheduled from. Deleting that document keeps the
  /// appointment (the link becomes NULL).
  final int? sourceDocumentId;

  /// How that document was named when scheduling ("Prescription — 15 Sep
  /// 2026"), so the app can say "Source document deleted" once the link
  /// is gone. Null for a manual appointment.
  final String? sourceDocumentLabel;

  /// Off unless the user turned it on.
  final bool reminderEnabled;

  /// ReminderOffset.dbValue: same_day / day_before / custom.
  final String? reminderOffset;

  /// Alert time of day ("HH:mm") for same_day / day_before.
  final String? reminderTime;

  /// Alert date and time for custom.
  final DateTime? reminderAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Where the DATE came from (v14), AppointmentDateOrigin.dbValue:
  /// document_exact (written on the linked record), document_suggested
  /// (worked out from its "review after 4 weeks" and kept unchanged) or
  /// user (picked by the user). Null only for appointments saved before
  /// v14 that are linked to a since-deleted document, where it cannot be
  /// told; nothing is guessed then.
  final String? dateOrigin;

  /// A second alert on the morning of the appointment day (8:00 AM), on
  /// top of [reminderOffset] (v14). Off unless the user turns it on.
  final bool reminderMorningOf;

  /// v15: the hospital matched from [hospital] (kept as typed); null =
  /// unknown hospital.
  final int? hospitalId;

  /// v15: the hospital visit (same person) it belongs to; set by the user.
  final int? hospitalVisitId;
  const AppointmentRow({
    required this.id,
    this.personId,
    required this.date,
    this.time,
    this.doctor,
    this.hospital,
    this.notes,
    this.sourceDocumentId,
    this.sourceDocumentLabel,
    required this.reminderEnabled,
    this.reminderOffset,
    this.reminderTime,
    this.reminderAt,
    required this.createdAt,
    required this.updatedAt,
    this.dateOrigin,
    required this.reminderMorningOf,
    this.hospitalId,
    this.hospitalVisitId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || personId != null) {
      map['person_id'] = Variable<int>(personId);
    }
    map['date'] = Variable<DateTime>(date);
    if (!nullToAbsent || time != null) {
      map['time'] = Variable<String>(time);
    }
    if (!nullToAbsent || doctor != null) {
      map['doctor'] = Variable<String>(doctor);
    }
    if (!nullToAbsent || hospital != null) {
      map['hospital'] = Variable<String>(hospital);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || sourceDocumentId != null) {
      map['source_document_id'] = Variable<int>(sourceDocumentId);
    }
    if (!nullToAbsent || sourceDocumentLabel != null) {
      map['source_document_label'] = Variable<String>(sourceDocumentLabel);
    }
    map['reminder_enabled'] = Variable<bool>(reminderEnabled);
    if (!nullToAbsent || reminderOffset != null) {
      map['reminder_offset'] = Variable<String>(reminderOffset);
    }
    if (!nullToAbsent || reminderTime != null) {
      map['reminder_time'] = Variable<String>(reminderTime);
    }
    if (!nullToAbsent || reminderAt != null) {
      map['reminder_at'] = Variable<DateTime>(reminderAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || dateOrigin != null) {
      map['date_origin'] = Variable<String>(dateOrigin);
    }
    map['reminder_morning_of'] = Variable<bool>(reminderMorningOf);
    if (!nullToAbsent || hospitalId != null) {
      map['hospital_id'] = Variable<int>(hospitalId);
    }
    if (!nullToAbsent || hospitalVisitId != null) {
      map['hospital_visit_id'] = Variable<int>(hospitalVisitId);
    }
    return map;
  }

  AppointmentsCompanion toCompanion(bool nullToAbsent) {
    return AppointmentsCompanion(
      id: Value(id),
      personId: personId == null && nullToAbsent
          ? const Value.absent()
          : Value(personId),
      date: Value(date),
      time: time == null && nullToAbsent ? const Value.absent() : Value(time),
      doctor: doctor == null && nullToAbsent
          ? const Value.absent()
          : Value(doctor),
      hospital: hospital == null && nullToAbsent
          ? const Value.absent()
          : Value(hospital),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      sourceDocumentId: sourceDocumentId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceDocumentId),
      sourceDocumentLabel: sourceDocumentLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceDocumentLabel),
      reminderEnabled: Value(reminderEnabled),
      reminderOffset: reminderOffset == null && nullToAbsent
          ? const Value.absent()
          : Value(reminderOffset),
      reminderTime: reminderTime == null && nullToAbsent
          ? const Value.absent()
          : Value(reminderTime),
      reminderAt: reminderAt == null && nullToAbsent
          ? const Value.absent()
          : Value(reminderAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      dateOrigin: dateOrigin == null && nullToAbsent
          ? const Value.absent()
          : Value(dateOrigin),
      reminderMorningOf: Value(reminderMorningOf),
      hospitalId: hospitalId == null && nullToAbsent
          ? const Value.absent()
          : Value(hospitalId),
      hospitalVisitId: hospitalVisitId == null && nullToAbsent
          ? const Value.absent()
          : Value(hospitalVisitId),
    );
  }

  factory AppointmentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppointmentRow(
      id: serializer.fromJson<int>(json['id']),
      personId: serializer.fromJson<int?>(json['personId']),
      date: serializer.fromJson<DateTime>(json['date']),
      time: serializer.fromJson<String?>(json['time']),
      doctor: serializer.fromJson<String?>(json['doctor']),
      hospital: serializer.fromJson<String?>(json['hospital']),
      notes: serializer.fromJson<String?>(json['notes']),
      sourceDocumentId: serializer.fromJson<int?>(json['sourceDocumentId']),
      sourceDocumentLabel: serializer.fromJson<String?>(
        json['sourceDocumentLabel'],
      ),
      reminderEnabled: serializer.fromJson<bool>(json['reminderEnabled']),
      reminderOffset: serializer.fromJson<String?>(json['reminderOffset']),
      reminderTime: serializer.fromJson<String?>(json['reminderTime']),
      reminderAt: serializer.fromJson<DateTime?>(json['reminderAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      dateOrigin: serializer.fromJson<String?>(json['dateOrigin']),
      reminderMorningOf: serializer.fromJson<bool>(json['reminderMorningOf']),
      hospitalId: serializer.fromJson<int?>(json['hospitalId']),
      hospitalVisitId: serializer.fromJson<int?>(json['hospitalVisitId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'personId': serializer.toJson<int?>(personId),
      'date': serializer.toJson<DateTime>(date),
      'time': serializer.toJson<String?>(time),
      'doctor': serializer.toJson<String?>(doctor),
      'hospital': serializer.toJson<String?>(hospital),
      'notes': serializer.toJson<String?>(notes),
      'sourceDocumentId': serializer.toJson<int?>(sourceDocumentId),
      'sourceDocumentLabel': serializer.toJson<String?>(sourceDocumentLabel),
      'reminderEnabled': serializer.toJson<bool>(reminderEnabled),
      'reminderOffset': serializer.toJson<String?>(reminderOffset),
      'reminderTime': serializer.toJson<String?>(reminderTime),
      'reminderAt': serializer.toJson<DateTime?>(reminderAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'dateOrigin': serializer.toJson<String?>(dateOrigin),
      'reminderMorningOf': serializer.toJson<bool>(reminderMorningOf),
      'hospitalId': serializer.toJson<int?>(hospitalId),
      'hospitalVisitId': serializer.toJson<int?>(hospitalVisitId),
    };
  }

  AppointmentRow copyWith({
    int? id,
    Value<int?> personId = const Value.absent(),
    DateTime? date,
    Value<String?> time = const Value.absent(),
    Value<String?> doctor = const Value.absent(),
    Value<String?> hospital = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<int?> sourceDocumentId = const Value.absent(),
    Value<String?> sourceDocumentLabel = const Value.absent(),
    bool? reminderEnabled,
    Value<String?> reminderOffset = const Value.absent(),
    Value<String?> reminderTime = const Value.absent(),
    Value<DateTime?> reminderAt = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<String?> dateOrigin = const Value.absent(),
    bool? reminderMorningOf,
    Value<int?> hospitalId = const Value.absent(),
    Value<int?> hospitalVisitId = const Value.absent(),
  }) => AppointmentRow(
    id: id ?? this.id,
    personId: personId.present ? personId.value : this.personId,
    date: date ?? this.date,
    time: time.present ? time.value : this.time,
    doctor: doctor.present ? doctor.value : this.doctor,
    hospital: hospital.present ? hospital.value : this.hospital,
    notes: notes.present ? notes.value : this.notes,
    sourceDocumentId: sourceDocumentId.present
        ? sourceDocumentId.value
        : this.sourceDocumentId,
    sourceDocumentLabel: sourceDocumentLabel.present
        ? sourceDocumentLabel.value
        : this.sourceDocumentLabel,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    reminderOffset: reminderOffset.present
        ? reminderOffset.value
        : this.reminderOffset,
    reminderTime: reminderTime.present ? reminderTime.value : this.reminderTime,
    reminderAt: reminderAt.present ? reminderAt.value : this.reminderAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    dateOrigin: dateOrigin.present ? dateOrigin.value : this.dateOrigin,
    reminderMorningOf: reminderMorningOf ?? this.reminderMorningOf,
    hospitalId: hospitalId.present ? hospitalId.value : this.hospitalId,
    hospitalVisitId: hospitalVisitId.present
        ? hospitalVisitId.value
        : this.hospitalVisitId,
  );
  AppointmentRow copyWithCompanion(AppointmentsCompanion data) {
    return AppointmentRow(
      id: data.id.present ? data.id.value : this.id,
      personId: data.personId.present ? data.personId.value : this.personId,
      date: data.date.present ? data.date.value : this.date,
      time: data.time.present ? data.time.value : this.time,
      doctor: data.doctor.present ? data.doctor.value : this.doctor,
      hospital: data.hospital.present ? data.hospital.value : this.hospital,
      notes: data.notes.present ? data.notes.value : this.notes,
      sourceDocumentId: data.sourceDocumentId.present
          ? data.sourceDocumentId.value
          : this.sourceDocumentId,
      sourceDocumentLabel: data.sourceDocumentLabel.present
          ? data.sourceDocumentLabel.value
          : this.sourceDocumentLabel,
      reminderEnabled: data.reminderEnabled.present
          ? data.reminderEnabled.value
          : this.reminderEnabled,
      reminderOffset: data.reminderOffset.present
          ? data.reminderOffset.value
          : this.reminderOffset,
      reminderTime: data.reminderTime.present
          ? data.reminderTime.value
          : this.reminderTime,
      reminderAt: data.reminderAt.present
          ? data.reminderAt.value
          : this.reminderAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      dateOrigin: data.dateOrigin.present
          ? data.dateOrigin.value
          : this.dateOrigin,
      reminderMorningOf: data.reminderMorningOf.present
          ? data.reminderMorningOf.value
          : this.reminderMorningOf,
      hospitalId: data.hospitalId.present
          ? data.hospitalId.value
          : this.hospitalId,
      hospitalVisitId: data.hospitalVisitId.present
          ? data.hospitalVisitId.value
          : this.hospitalVisitId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppointmentRow(')
          ..write('id: $id, ')
          ..write('personId: $personId, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('doctor: $doctor, ')
          ..write('hospital: $hospital, ')
          ..write('notes: $notes, ')
          ..write('sourceDocumentId: $sourceDocumentId, ')
          ..write('sourceDocumentLabel: $sourceDocumentLabel, ')
          ..write('reminderEnabled: $reminderEnabled, ')
          ..write('reminderOffset: $reminderOffset, ')
          ..write('reminderTime: $reminderTime, ')
          ..write('reminderAt: $reminderAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('dateOrigin: $dateOrigin, ')
          ..write('reminderMorningOf: $reminderMorningOf, ')
          ..write('hospitalId: $hospitalId, ')
          ..write('hospitalVisitId: $hospitalVisitId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    personId,
    date,
    time,
    doctor,
    hospital,
    notes,
    sourceDocumentId,
    sourceDocumentLabel,
    reminderEnabled,
    reminderOffset,
    reminderTime,
    reminderAt,
    createdAt,
    updatedAt,
    dateOrigin,
    reminderMorningOf,
    hospitalId,
    hospitalVisitId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppointmentRow &&
          other.id == this.id &&
          other.personId == this.personId &&
          other.date == this.date &&
          other.time == this.time &&
          other.doctor == this.doctor &&
          other.hospital == this.hospital &&
          other.notes == this.notes &&
          other.sourceDocumentId == this.sourceDocumentId &&
          other.sourceDocumentLabel == this.sourceDocumentLabel &&
          other.reminderEnabled == this.reminderEnabled &&
          other.reminderOffset == this.reminderOffset &&
          other.reminderTime == this.reminderTime &&
          other.reminderAt == this.reminderAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.dateOrigin == this.dateOrigin &&
          other.reminderMorningOf == this.reminderMorningOf &&
          other.hospitalId == this.hospitalId &&
          other.hospitalVisitId == this.hospitalVisitId);
}

class AppointmentsCompanion extends UpdateCompanion<AppointmentRow> {
  final Value<int> id;
  final Value<int?> personId;
  final Value<DateTime> date;
  final Value<String?> time;
  final Value<String?> doctor;
  final Value<String?> hospital;
  final Value<String?> notes;
  final Value<int?> sourceDocumentId;
  final Value<String?> sourceDocumentLabel;
  final Value<bool> reminderEnabled;
  final Value<String?> reminderOffset;
  final Value<String?> reminderTime;
  final Value<DateTime?> reminderAt;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String?> dateOrigin;
  final Value<bool> reminderMorningOf;
  final Value<int?> hospitalId;
  final Value<int?> hospitalVisitId;
  const AppointmentsCompanion({
    this.id = const Value.absent(),
    this.personId = const Value.absent(),
    this.date = const Value.absent(),
    this.time = const Value.absent(),
    this.doctor = const Value.absent(),
    this.hospital = const Value.absent(),
    this.notes = const Value.absent(),
    this.sourceDocumentId = const Value.absent(),
    this.sourceDocumentLabel = const Value.absent(),
    this.reminderEnabled = const Value.absent(),
    this.reminderOffset = const Value.absent(),
    this.reminderTime = const Value.absent(),
    this.reminderAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.dateOrigin = const Value.absent(),
    this.reminderMorningOf = const Value.absent(),
    this.hospitalId = const Value.absent(),
    this.hospitalVisitId = const Value.absent(),
  });
  AppointmentsCompanion.insert({
    this.id = const Value.absent(),
    this.personId = const Value.absent(),
    required DateTime date,
    this.time = const Value.absent(),
    this.doctor = const Value.absent(),
    this.hospital = const Value.absent(),
    this.notes = const Value.absent(),
    this.sourceDocumentId = const Value.absent(),
    this.sourceDocumentLabel = const Value.absent(),
    this.reminderEnabled = const Value.absent(),
    this.reminderOffset = const Value.absent(),
    this.reminderTime = const Value.absent(),
    this.reminderAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.dateOrigin = const Value.absent(),
    this.reminderMorningOf = const Value.absent(),
    this.hospitalId = const Value.absent(),
    this.hospitalVisitId = const Value.absent(),
  }) : date = Value(date);
  static Insertable<AppointmentRow> custom({
    Expression<int>? id,
    Expression<int>? personId,
    Expression<DateTime>? date,
    Expression<String>? time,
    Expression<String>? doctor,
    Expression<String>? hospital,
    Expression<String>? notes,
    Expression<int>? sourceDocumentId,
    Expression<String>? sourceDocumentLabel,
    Expression<bool>? reminderEnabled,
    Expression<String>? reminderOffset,
    Expression<String>? reminderTime,
    Expression<DateTime>? reminderAt,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? dateOrigin,
    Expression<bool>? reminderMorningOf,
    Expression<int>? hospitalId,
    Expression<int>? hospitalVisitId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (personId != null) 'person_id': personId,
      if (date != null) 'date': date,
      if (time != null) 'time': time,
      if (doctor != null) 'doctor': doctor,
      if (hospital != null) 'hospital': hospital,
      if (notes != null) 'notes': notes,
      if (sourceDocumentId != null) 'source_document_id': sourceDocumentId,
      if (sourceDocumentLabel != null)
        'source_document_label': sourceDocumentLabel,
      if (reminderEnabled != null) 'reminder_enabled': reminderEnabled,
      if (reminderOffset != null) 'reminder_offset': reminderOffset,
      if (reminderTime != null) 'reminder_time': reminderTime,
      if (reminderAt != null) 'reminder_at': reminderAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (dateOrigin != null) 'date_origin': dateOrigin,
      if (reminderMorningOf != null) 'reminder_morning_of': reminderMorningOf,
      if (hospitalId != null) 'hospital_id': hospitalId,
      if (hospitalVisitId != null) 'hospital_visit_id': hospitalVisitId,
    });
  }

  AppointmentsCompanion copyWith({
    Value<int>? id,
    Value<int?>? personId,
    Value<DateTime>? date,
    Value<String?>? time,
    Value<String?>? doctor,
    Value<String?>? hospital,
    Value<String?>? notes,
    Value<int?>? sourceDocumentId,
    Value<String?>? sourceDocumentLabel,
    Value<bool>? reminderEnabled,
    Value<String?>? reminderOffset,
    Value<String?>? reminderTime,
    Value<DateTime?>? reminderAt,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<String?>? dateOrigin,
    Value<bool>? reminderMorningOf,
    Value<int?>? hospitalId,
    Value<int?>? hospitalVisitId,
  }) {
    return AppointmentsCompanion(
      id: id ?? this.id,
      personId: personId ?? this.personId,
      date: date ?? this.date,
      time: time ?? this.time,
      doctor: doctor ?? this.doctor,
      hospital: hospital ?? this.hospital,
      notes: notes ?? this.notes,
      sourceDocumentId: sourceDocumentId ?? this.sourceDocumentId,
      sourceDocumentLabel: sourceDocumentLabel ?? this.sourceDocumentLabel,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderOffset: reminderOffset ?? this.reminderOffset,
      reminderTime: reminderTime ?? this.reminderTime,
      reminderAt: reminderAt ?? this.reminderAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      dateOrigin: dateOrigin ?? this.dateOrigin,
      reminderMorningOf: reminderMorningOf ?? this.reminderMorningOf,
      hospitalId: hospitalId ?? this.hospitalId,
      hospitalVisitId: hospitalVisitId ?? this.hospitalVisitId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<int>(personId.value);
    }
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (time.present) {
      map['time'] = Variable<String>(time.value);
    }
    if (doctor.present) {
      map['doctor'] = Variable<String>(doctor.value);
    }
    if (hospital.present) {
      map['hospital'] = Variable<String>(hospital.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (sourceDocumentId.present) {
      map['source_document_id'] = Variable<int>(sourceDocumentId.value);
    }
    if (sourceDocumentLabel.present) {
      map['source_document_label'] = Variable<String>(
        sourceDocumentLabel.value,
      );
    }
    if (reminderEnabled.present) {
      map['reminder_enabled'] = Variable<bool>(reminderEnabled.value);
    }
    if (reminderOffset.present) {
      map['reminder_offset'] = Variable<String>(reminderOffset.value);
    }
    if (reminderTime.present) {
      map['reminder_time'] = Variable<String>(reminderTime.value);
    }
    if (reminderAt.present) {
      map['reminder_at'] = Variable<DateTime>(reminderAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (dateOrigin.present) {
      map['date_origin'] = Variable<String>(dateOrigin.value);
    }
    if (reminderMorningOf.present) {
      map['reminder_morning_of'] = Variable<bool>(reminderMorningOf.value);
    }
    if (hospitalId.present) {
      map['hospital_id'] = Variable<int>(hospitalId.value);
    }
    if (hospitalVisitId.present) {
      map['hospital_visit_id'] = Variable<int>(hospitalVisitId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppointmentsCompanion(')
          ..write('id: $id, ')
          ..write('personId: $personId, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('doctor: $doctor, ')
          ..write('hospital: $hospital, ')
          ..write('notes: $notes, ')
          ..write('sourceDocumentId: $sourceDocumentId, ')
          ..write('sourceDocumentLabel: $sourceDocumentLabel, ')
          ..write('reminderEnabled: $reminderEnabled, ')
          ..write('reminderOffset: $reminderOffset, ')
          ..write('reminderTime: $reminderTime, ')
          ..write('reminderAt: $reminderAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('dateOrigin: $dateOrigin, ')
          ..write('reminderMorningOf: $reminderMorningOf, ')
          ..write('hospitalId: $hospitalId, ')
          ..write('hospitalVisitId: $hospitalVisitId')
          ..write(')'))
        .toString();
  }
}

class $DoseLogTable extends DoseLog with TableInfo<$DoseLogTable, DoseLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DoseLogTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _planIdMeta = const VerificationMeta('planId');
  @override
  late final GeneratedColumn<int> planId = GeneratedColumn<int>(
    'plan_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES medication_plans (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<int> personId = GeneratedColumn<int>(
    'person_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES people (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _scheduledAtMeta = const VerificationMeta(
    'scheduledAt',
  );
  @override
  late final GeneratedColumn<DateTime> scheduledAt = GeneratedColumn<DateTime>(
    'scheduled_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    check: () => status.isIn(const ['taken', 'skipped', 'missed']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actedAtMeta = const VerificationMeta(
    'actedAt',
  );
  @override
  late final GeneratedColumn<DateTime> actedAt = GeneratedColumn<DateTime>(
    'acted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    planId,
    personId,
    scheduledAt,
    status,
    actedAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dose_log';
  @override
  VerificationContext validateIntegrity(
    Insertable<DoseLogRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('plan_id')) {
      context.handle(
        _planIdMeta,
        planId.isAcceptableOrUnknown(data['plan_id']!, _planIdMeta),
      );
    } else if (isInserting) {
      context.missing(_planIdMeta);
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    }
    if (data.containsKey('scheduled_at')) {
      context.handle(
        _scheduledAtMeta,
        scheduledAt.isAcceptableOrUnknown(
          data['scheduled_at']!,
          _scheduledAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('acted_at')) {
      context.handle(
        _actedAtMeta,
        actedAt.isAcceptableOrUnknown(data['acted_at']!, _actedAtMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {planId, scheduledAt},
  ];
  @override
  DoseLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DoseLogRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      planId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}plan_id'],
      )!,
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}person_id'],
      ),
      scheduledAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}scheduled_at'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      actedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}acted_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $DoseLogTable createAlias(String alias) {
    return $DoseLogTable(attachedDatabase, alias);
  }
}

class DoseLogRow extends DataClass implements Insertable<DoseLogRow> {
  final int id;

  /// Deleting the plan deletes its dose history.
  final int planId;

  /// The plan's person when the dose was marked.
  final int? personId;

  /// The planned date and time of the dose (local wall-clock time).
  final DateTime scheduledAt;

  /// 'taken' | 'skipped' | 'missed'.
  final String status;

  /// When the user marked it.
  final DateTime? actedAt;
  final DateTime createdAt;
  const DoseLogRow({
    required this.id,
    required this.planId,
    this.personId,
    required this.scheduledAt,
    required this.status,
    this.actedAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['plan_id'] = Variable<int>(planId);
    if (!nullToAbsent || personId != null) {
      map['person_id'] = Variable<int>(personId);
    }
    map['scheduled_at'] = Variable<DateTime>(scheduledAt);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || actedAt != null) {
      map['acted_at'] = Variable<DateTime>(actedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  DoseLogCompanion toCompanion(bool nullToAbsent) {
    return DoseLogCompanion(
      id: Value(id),
      planId: Value(planId),
      personId: personId == null && nullToAbsent
          ? const Value.absent()
          : Value(personId),
      scheduledAt: Value(scheduledAt),
      status: Value(status),
      actedAt: actedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(actedAt),
      createdAt: Value(createdAt),
    );
  }

  factory DoseLogRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DoseLogRow(
      id: serializer.fromJson<int>(json['id']),
      planId: serializer.fromJson<int>(json['planId']),
      personId: serializer.fromJson<int?>(json['personId']),
      scheduledAt: serializer.fromJson<DateTime>(json['scheduledAt']),
      status: serializer.fromJson<String>(json['status']),
      actedAt: serializer.fromJson<DateTime?>(json['actedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'planId': serializer.toJson<int>(planId),
      'personId': serializer.toJson<int?>(personId),
      'scheduledAt': serializer.toJson<DateTime>(scheduledAt),
      'status': serializer.toJson<String>(status),
      'actedAt': serializer.toJson<DateTime?>(actedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  DoseLogRow copyWith({
    int? id,
    int? planId,
    Value<int?> personId = const Value.absent(),
    DateTime? scheduledAt,
    String? status,
    Value<DateTime?> actedAt = const Value.absent(),
    DateTime? createdAt,
  }) => DoseLogRow(
    id: id ?? this.id,
    planId: planId ?? this.planId,
    personId: personId.present ? personId.value : this.personId,
    scheduledAt: scheduledAt ?? this.scheduledAt,
    status: status ?? this.status,
    actedAt: actedAt.present ? actedAt.value : this.actedAt,
    createdAt: createdAt ?? this.createdAt,
  );
  DoseLogRow copyWithCompanion(DoseLogCompanion data) {
    return DoseLogRow(
      id: data.id.present ? data.id.value : this.id,
      planId: data.planId.present ? data.planId.value : this.planId,
      personId: data.personId.present ? data.personId.value : this.personId,
      scheduledAt: data.scheduledAt.present
          ? data.scheduledAt.value
          : this.scheduledAt,
      status: data.status.present ? data.status.value : this.status,
      actedAt: data.actedAt.present ? data.actedAt.value : this.actedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DoseLogRow(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('personId: $personId, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('status: $status, ')
          ..write('actedAt: $actedAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    planId,
    personId,
    scheduledAt,
    status,
    actedAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DoseLogRow &&
          other.id == this.id &&
          other.planId == this.planId &&
          other.personId == this.personId &&
          other.scheduledAt == this.scheduledAt &&
          other.status == this.status &&
          other.actedAt == this.actedAt &&
          other.createdAt == this.createdAt);
}

class DoseLogCompanion extends UpdateCompanion<DoseLogRow> {
  final Value<int> id;
  final Value<int> planId;
  final Value<int?> personId;
  final Value<DateTime> scheduledAt;
  final Value<String> status;
  final Value<DateTime?> actedAt;
  final Value<DateTime> createdAt;
  const DoseLogCompanion({
    this.id = const Value.absent(),
    this.planId = const Value.absent(),
    this.personId = const Value.absent(),
    this.scheduledAt = const Value.absent(),
    this.status = const Value.absent(),
    this.actedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  DoseLogCompanion.insert({
    this.id = const Value.absent(),
    required int planId,
    this.personId = const Value.absent(),
    required DateTime scheduledAt,
    required String status,
    this.actedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : planId = Value(planId),
       scheduledAt = Value(scheduledAt),
       status = Value(status);
  static Insertable<DoseLogRow> custom({
    Expression<int>? id,
    Expression<int>? planId,
    Expression<int>? personId,
    Expression<DateTime>? scheduledAt,
    Expression<String>? status,
    Expression<DateTime>? actedAt,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (planId != null) 'plan_id': planId,
      if (personId != null) 'person_id': personId,
      if (scheduledAt != null) 'scheduled_at': scheduledAt,
      if (status != null) 'status': status,
      if (actedAt != null) 'acted_at': actedAt,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  DoseLogCompanion copyWith({
    Value<int>? id,
    Value<int>? planId,
    Value<int?>? personId,
    Value<DateTime>? scheduledAt,
    Value<String>? status,
    Value<DateTime?>? actedAt,
    Value<DateTime>? createdAt,
  }) {
    return DoseLogCompanion(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      personId: personId ?? this.personId,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      status: status ?? this.status,
      actedAt: actedAt ?? this.actedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (planId.present) {
      map['plan_id'] = Variable<int>(planId.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<int>(personId.value);
    }
    if (scheduledAt.present) {
      map['scheduled_at'] = Variable<DateTime>(scheduledAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (actedAt.present) {
      map['acted_at'] = Variable<DateTime>(actedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DoseLogCompanion(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('personId: $personId, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('status: $status, ')
          ..write('actedAt: $actedAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $DocumentPagesTable extends DocumentPages
    with TableInfo<$DocumentPagesTable, DocumentPageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DocumentPagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<int> documentId = GeneratedColumn<int>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES documents (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _fileKindMeta = const VerificationMeta(
    'fileKind',
  );
  @override
  late final GeneratedColumn<String> fileKind = GeneratedColumn<String>(
    'file_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rotationMeta = const VerificationMeta(
    'rotation',
  );
  @override
  late final GeneratedColumn<int> rotation = GeneratedColumn<int>(
    'rotation',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _contentHashMeta = const VerificationMeta(
    'contentHash',
  );
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    documentId,
    position,
    filePath,
    fileKind,
    rotation,
    contentHash,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'document_pages';
  @override
  VerificationContext validateIntegrity(
    Insertable<DocumentPageRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_documentIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('file_kind')) {
      context.handle(
        _fileKindMeta,
        fileKind.isAcceptableOrUnknown(data['file_kind']!, _fileKindMeta),
      );
    } else if (isInserting) {
      context.missing(_fileKindMeta);
    }
    if (data.containsKey('rotation')) {
      context.handle(
        _rotationMeta,
        rotation.isAcceptableOrUnknown(data['rotation']!, _rotationMeta),
      );
    }
    if (data.containsKey('content_hash')) {
      context.handle(
        _contentHashMeta,
        contentHash.isAcceptableOrUnknown(
          data['content_hash']!,
          _contentHashMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DocumentPageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DocumentPageRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}document_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      fileKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_kind'],
      )!,
      rotation: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rotation'],
      )!,
      contentHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_hash'],
      ),
    );
  }

  @override
  $DocumentPagesTable createAlias(String alias) {
    return $DocumentPagesTable(attachedDatabase, alias);
  }
}

class DocumentPageRow extends DataClass implements Insertable<DocumentPageRow> {
  final int id;
  final int documentId;

  /// Order in the record (0 = page 1).
  final int position;

  /// Opaque DocumentFileStore reference, like [Documents.filePath].
  final String filePath;

  /// DocumentFileKind.name
  final String fileKind;

  /// Quarter turns clockwise the user rotated the page for viewing (0-3).
  /// The stored file is never changed.
  final int rotation;

  /// SHA-256 of this page's file; null when unknown.
  final String? contentHash;
  const DocumentPageRow({
    required this.id,
    required this.documentId,
    required this.position,
    required this.filePath,
    required this.fileKind,
    required this.rotation,
    this.contentHash,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['document_id'] = Variable<int>(documentId);
    map['position'] = Variable<int>(position);
    map['file_path'] = Variable<String>(filePath);
    map['file_kind'] = Variable<String>(fileKind);
    map['rotation'] = Variable<int>(rotation);
    if (!nullToAbsent || contentHash != null) {
      map['content_hash'] = Variable<String>(contentHash);
    }
    return map;
  }

  DocumentPagesCompanion toCompanion(bool nullToAbsent) {
    return DocumentPagesCompanion(
      id: Value(id),
      documentId: Value(documentId),
      position: Value(position),
      filePath: Value(filePath),
      fileKind: Value(fileKind),
      rotation: Value(rotation),
      contentHash: contentHash == null && nullToAbsent
          ? const Value.absent()
          : Value(contentHash),
    );
  }

  factory DocumentPageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DocumentPageRow(
      id: serializer.fromJson<int>(json['id']),
      documentId: serializer.fromJson<int>(json['documentId']),
      position: serializer.fromJson<int>(json['position']),
      filePath: serializer.fromJson<String>(json['filePath']),
      fileKind: serializer.fromJson<String>(json['fileKind']),
      rotation: serializer.fromJson<int>(json['rotation']),
      contentHash: serializer.fromJson<String?>(json['contentHash']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'documentId': serializer.toJson<int>(documentId),
      'position': serializer.toJson<int>(position),
      'filePath': serializer.toJson<String>(filePath),
      'fileKind': serializer.toJson<String>(fileKind),
      'rotation': serializer.toJson<int>(rotation),
      'contentHash': serializer.toJson<String?>(contentHash),
    };
  }

  DocumentPageRow copyWith({
    int? id,
    int? documentId,
    int? position,
    String? filePath,
    String? fileKind,
    int? rotation,
    Value<String?> contentHash = const Value.absent(),
  }) => DocumentPageRow(
    id: id ?? this.id,
    documentId: documentId ?? this.documentId,
    position: position ?? this.position,
    filePath: filePath ?? this.filePath,
    fileKind: fileKind ?? this.fileKind,
    rotation: rotation ?? this.rotation,
    contentHash: contentHash.present ? contentHash.value : this.contentHash,
  );
  DocumentPageRow copyWithCompanion(DocumentPagesCompanion data) {
    return DocumentPageRow(
      id: data.id.present ? data.id.value : this.id,
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      position: data.position.present ? data.position.value : this.position,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      fileKind: data.fileKind.present ? data.fileKind.value : this.fileKind,
      rotation: data.rotation.present ? data.rotation.value : this.rotation,
      contentHash: data.contentHash.present
          ? data.contentHash.value
          : this.contentHash,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DocumentPageRow(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('position: $position, ')
          ..write('filePath: $filePath, ')
          ..write('fileKind: $fileKind, ')
          ..write('rotation: $rotation, ')
          ..write('contentHash: $contentHash')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    documentId,
    position,
    filePath,
    fileKind,
    rotation,
    contentHash,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DocumentPageRow &&
          other.id == this.id &&
          other.documentId == this.documentId &&
          other.position == this.position &&
          other.filePath == this.filePath &&
          other.fileKind == this.fileKind &&
          other.rotation == this.rotation &&
          other.contentHash == this.contentHash);
}

class DocumentPagesCompanion extends UpdateCompanion<DocumentPageRow> {
  final Value<int> id;
  final Value<int> documentId;
  final Value<int> position;
  final Value<String> filePath;
  final Value<String> fileKind;
  final Value<int> rotation;
  final Value<String?> contentHash;
  const DocumentPagesCompanion({
    this.id = const Value.absent(),
    this.documentId = const Value.absent(),
    this.position = const Value.absent(),
    this.filePath = const Value.absent(),
    this.fileKind = const Value.absent(),
    this.rotation = const Value.absent(),
    this.contentHash = const Value.absent(),
  });
  DocumentPagesCompanion.insert({
    this.id = const Value.absent(),
    required int documentId,
    required int position,
    required String filePath,
    required String fileKind,
    this.rotation = const Value.absent(),
    this.contentHash = const Value.absent(),
  }) : documentId = Value(documentId),
       position = Value(position),
       filePath = Value(filePath),
       fileKind = Value(fileKind);
  static Insertable<DocumentPageRow> custom({
    Expression<int>? id,
    Expression<int>? documentId,
    Expression<int>? position,
    Expression<String>? filePath,
    Expression<String>? fileKind,
    Expression<int>? rotation,
    Expression<String>? contentHash,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (documentId != null) 'document_id': documentId,
      if (position != null) 'position': position,
      if (filePath != null) 'file_path': filePath,
      if (fileKind != null) 'file_kind': fileKind,
      if (rotation != null) 'rotation': rotation,
      if (contentHash != null) 'content_hash': contentHash,
    });
  }

  DocumentPagesCompanion copyWith({
    Value<int>? id,
    Value<int>? documentId,
    Value<int>? position,
    Value<String>? filePath,
    Value<String>? fileKind,
    Value<int>? rotation,
    Value<String?>? contentHash,
  }) {
    return DocumentPagesCompanion(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      position: position ?? this.position,
      filePath: filePath ?? this.filePath,
      fileKind: fileKind ?? this.fileKind,
      rotation: rotation ?? this.rotation,
      contentHash: contentHash ?? this.contentHash,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (documentId.present) {
      map['document_id'] = Variable<int>(documentId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (fileKind.present) {
      map['file_kind'] = Variable<String>(fileKind.value);
    }
    if (rotation.present) {
      map['rotation'] = Variable<int>(rotation.value);
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DocumentPagesCompanion(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('position: $position, ')
          ..write('filePath: $filePath, ')
          ..write('fileKind: $fileKind, ')
          ..write('rotation: $rotation, ')
          ..write('contentHash: $contentHash')
          ..write(')'))
        .toString();
  }
}

class $FieldReviewsTable extends FieldReviews
    with TableInfo<$FieldReviewsTable, FieldReviewRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FieldReviewsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<int> documentId = GeneratedColumn<int>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES documents (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _fieldKeyMeta = const VerificationMeta(
    'fieldKey',
  );
  @override
  late final GeneratedColumn<String> fieldKey = GeneratedColumn<String>(
    'field_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _originalValueMeta = const VerificationMeta(
    'originalValue',
  );
  @override
  late final GeneratedColumn<String> originalValue = GeneratedColumn<String>(
    'original_value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _suggestedValueMeta = const VerificationMeta(
    'suggestedValue',
  );
  @override
  late final GeneratedColumn<String> suggestedValue = GeneratedColumn<String>(
    'suggested_value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _suggestionSourceMeta = const VerificationMeta(
    'suggestionSource',
  );
  @override
  late final GeneratedColumn<String> suggestionSource = GeneratedColumn<String>(
    'suggestion_source',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _finalValueMeta = const VerificationMeta(
    'finalValue',
  );
  @override
  late final GeneratedColumn<String> finalValue = GeneratedColumn<String>(
    'final_value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _evidenceTextMeta = const VerificationMeta(
    'evidenceText',
  );
  @override
  late final GeneratedColumn<String> evidenceText = GeneratedColumn<String>(
    'evidence_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pageMeta = const VerificationMeta('page');
  @override
  late final GeneratedColumn<int> page = GeneratedColumn<int>(
    'page',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _methodMeta = const VerificationMeta('method');
  @override
  late final GeneratedColumn<String> method = GeneratedColumn<String>(
    'method',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userActionMeta = const VerificationMeta(
    'userAction',
  );
  @override
  late final GeneratedColumn<String> userAction = GeneratedColumn<String>(
    'user_action',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _decidedAtMeta = const VerificationMeta(
    'decidedAt',
  );
  @override
  late final GeneratedColumn<DateTime> decidedAt = GeneratedColumn<DateTime>(
    'decided_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _regionMeta = const VerificationMeta('region');
  @override
  late final GeneratedColumn<String> region = GeneratedColumn<String>(
    'region',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    documentId,
    fieldKey,
    status,
    originalValue,
    suggestedValue,
    suggestionSource,
    finalValue,
    evidenceText,
    page,
    reason,
    method,
    userAction,
    decidedAt,
    createdAt,
    region,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'field_reviews';
  @override
  VerificationContext validateIntegrity(
    Insertable<FieldReviewRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_documentIdMeta);
    }
    if (data.containsKey('field_key')) {
      context.handle(
        _fieldKeyMeta,
        fieldKey.isAcceptableOrUnknown(data['field_key']!, _fieldKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_fieldKeyMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('original_value')) {
      context.handle(
        _originalValueMeta,
        originalValue.isAcceptableOrUnknown(
          data['original_value']!,
          _originalValueMeta,
        ),
      );
    }
    if (data.containsKey('suggested_value')) {
      context.handle(
        _suggestedValueMeta,
        suggestedValue.isAcceptableOrUnknown(
          data['suggested_value']!,
          _suggestedValueMeta,
        ),
      );
    }
    if (data.containsKey('suggestion_source')) {
      context.handle(
        _suggestionSourceMeta,
        suggestionSource.isAcceptableOrUnknown(
          data['suggestion_source']!,
          _suggestionSourceMeta,
        ),
      );
    }
    if (data.containsKey('final_value')) {
      context.handle(
        _finalValueMeta,
        finalValue.isAcceptableOrUnknown(data['final_value']!, _finalValueMeta),
      );
    }
    if (data.containsKey('evidence_text')) {
      context.handle(
        _evidenceTextMeta,
        evidenceText.isAcceptableOrUnknown(
          data['evidence_text']!,
          _evidenceTextMeta,
        ),
      );
    }
    if (data.containsKey('page')) {
      context.handle(
        _pageMeta,
        page.isAcceptableOrUnknown(data['page']!, _pageMeta),
      );
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    if (data.containsKey('method')) {
      context.handle(
        _methodMeta,
        method.isAcceptableOrUnknown(data['method']!, _methodMeta),
      );
    }
    if (data.containsKey('user_action')) {
      context.handle(
        _userActionMeta,
        userAction.isAcceptableOrUnknown(data['user_action']!, _userActionMeta),
      );
    }
    if (data.containsKey('decided_at')) {
      context.handle(
        _decidedAtMeta,
        decidedAt.isAcceptableOrUnknown(data['decided_at']!, _decidedAtMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('region')) {
      context.handle(
        _regionMeta,
        region.isAcceptableOrUnknown(data['region']!, _regionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {documentId, fieldKey},
  ];
  @override
  FieldReviewRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FieldReviewRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}document_id'],
      )!,
      fieldKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}field_key'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      originalValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_value'],
      ),
      suggestedValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}suggested_value'],
      ),
      suggestionSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}suggestion_source'],
      ),
      finalValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}final_value'],
      ),
      evidenceText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}evidence_text'],
      ),
      page: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page'],
      ),
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
      method: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}method'],
      ),
      userAction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_action'],
      ),
      decidedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}decided_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      region: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}region'],
      ),
    );
  }

  @override
  $FieldReviewsTable createAlias(String alias) {
    return $FieldReviewsTable(attachedDatabase, alias);
  }
}

class FieldReviewRow extends DataClass implements Insertable<FieldReviewRow> {
  final int id;
  final int documentId;

  /// Stable key of the value: 'doc.date', 'lab:3.value', 'lab:3.row' (lab
  /// rows by printed position, as row ids change on every edit).
  final String fieldKey;

  /// FieldReviewStatus.dbValue
  final String status;

  /// As first read; never changed after the row is created.
  final String? originalValue;
  final String? suggestedValue;

  /// 'rules' / 'cloud' / null.
  final String? suggestionSource;
  final String? finalValue;

  /// The line of the document the value (or suggestion) was read from.
  final String? evidenceText;
  final int? page;

  /// Short, value-free reason code or text ("swapped_rows", "conflict").
  final String? reason;

  /// How the value was produced (engine and rule id).
  final String? method;

  /// FieldReviewAction.dbValue; null when no user action yet.
  final String? userAction;
  final DateTime? decidedAt;
  final DateTime createdAt;

  /// Where the value (or the cloud's reading) is on its page:
  /// {"page": n, "box": [x0, y0, x1, y1]} in 0-1000 (v22); null if unknown.
  final String? region;
  const FieldReviewRow({
    required this.id,
    required this.documentId,
    required this.fieldKey,
    required this.status,
    this.originalValue,
    this.suggestedValue,
    this.suggestionSource,
    this.finalValue,
    this.evidenceText,
    this.page,
    this.reason,
    this.method,
    this.userAction,
    this.decidedAt,
    required this.createdAt,
    this.region,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['document_id'] = Variable<int>(documentId);
    map['field_key'] = Variable<String>(fieldKey);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || originalValue != null) {
      map['original_value'] = Variable<String>(originalValue);
    }
    if (!nullToAbsent || suggestedValue != null) {
      map['suggested_value'] = Variable<String>(suggestedValue);
    }
    if (!nullToAbsent || suggestionSource != null) {
      map['suggestion_source'] = Variable<String>(suggestionSource);
    }
    if (!nullToAbsent || finalValue != null) {
      map['final_value'] = Variable<String>(finalValue);
    }
    if (!nullToAbsent || evidenceText != null) {
      map['evidence_text'] = Variable<String>(evidenceText);
    }
    if (!nullToAbsent || page != null) {
      map['page'] = Variable<int>(page);
    }
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    if (!nullToAbsent || method != null) {
      map['method'] = Variable<String>(method);
    }
    if (!nullToAbsent || userAction != null) {
      map['user_action'] = Variable<String>(userAction);
    }
    if (!nullToAbsent || decidedAt != null) {
      map['decided_at'] = Variable<DateTime>(decidedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || region != null) {
      map['region'] = Variable<String>(region);
    }
    return map;
  }

  FieldReviewsCompanion toCompanion(bool nullToAbsent) {
    return FieldReviewsCompanion(
      id: Value(id),
      documentId: Value(documentId),
      fieldKey: Value(fieldKey),
      status: Value(status),
      originalValue: originalValue == null && nullToAbsent
          ? const Value.absent()
          : Value(originalValue),
      suggestedValue: suggestedValue == null && nullToAbsent
          ? const Value.absent()
          : Value(suggestedValue),
      suggestionSource: suggestionSource == null && nullToAbsent
          ? const Value.absent()
          : Value(suggestionSource),
      finalValue: finalValue == null && nullToAbsent
          ? const Value.absent()
          : Value(finalValue),
      evidenceText: evidenceText == null && nullToAbsent
          ? const Value.absent()
          : Value(evidenceText),
      page: page == null && nullToAbsent ? const Value.absent() : Value(page),
      reason: reason == null && nullToAbsent
          ? const Value.absent()
          : Value(reason),
      method: method == null && nullToAbsent
          ? const Value.absent()
          : Value(method),
      userAction: userAction == null && nullToAbsent
          ? const Value.absent()
          : Value(userAction),
      decidedAt: decidedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(decidedAt),
      createdAt: Value(createdAt),
      region: region == null && nullToAbsent
          ? const Value.absent()
          : Value(region),
    );
  }

  factory FieldReviewRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FieldReviewRow(
      id: serializer.fromJson<int>(json['id']),
      documentId: serializer.fromJson<int>(json['documentId']),
      fieldKey: serializer.fromJson<String>(json['fieldKey']),
      status: serializer.fromJson<String>(json['status']),
      originalValue: serializer.fromJson<String?>(json['originalValue']),
      suggestedValue: serializer.fromJson<String?>(json['suggestedValue']),
      suggestionSource: serializer.fromJson<String?>(json['suggestionSource']),
      finalValue: serializer.fromJson<String?>(json['finalValue']),
      evidenceText: serializer.fromJson<String?>(json['evidenceText']),
      page: serializer.fromJson<int?>(json['page']),
      reason: serializer.fromJson<String?>(json['reason']),
      method: serializer.fromJson<String?>(json['method']),
      userAction: serializer.fromJson<String?>(json['userAction']),
      decidedAt: serializer.fromJson<DateTime?>(json['decidedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      region: serializer.fromJson<String?>(json['region']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'documentId': serializer.toJson<int>(documentId),
      'fieldKey': serializer.toJson<String>(fieldKey),
      'status': serializer.toJson<String>(status),
      'originalValue': serializer.toJson<String?>(originalValue),
      'suggestedValue': serializer.toJson<String?>(suggestedValue),
      'suggestionSource': serializer.toJson<String?>(suggestionSource),
      'finalValue': serializer.toJson<String?>(finalValue),
      'evidenceText': serializer.toJson<String?>(evidenceText),
      'page': serializer.toJson<int?>(page),
      'reason': serializer.toJson<String?>(reason),
      'method': serializer.toJson<String?>(method),
      'userAction': serializer.toJson<String?>(userAction),
      'decidedAt': serializer.toJson<DateTime?>(decidedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'region': serializer.toJson<String?>(region),
    };
  }

  FieldReviewRow copyWith({
    int? id,
    int? documentId,
    String? fieldKey,
    String? status,
    Value<String?> originalValue = const Value.absent(),
    Value<String?> suggestedValue = const Value.absent(),
    Value<String?> suggestionSource = const Value.absent(),
    Value<String?> finalValue = const Value.absent(),
    Value<String?> evidenceText = const Value.absent(),
    Value<int?> page = const Value.absent(),
    Value<String?> reason = const Value.absent(),
    Value<String?> method = const Value.absent(),
    Value<String?> userAction = const Value.absent(),
    Value<DateTime?> decidedAt = const Value.absent(),
    DateTime? createdAt,
    Value<String?> region = const Value.absent(),
  }) => FieldReviewRow(
    id: id ?? this.id,
    documentId: documentId ?? this.documentId,
    fieldKey: fieldKey ?? this.fieldKey,
    status: status ?? this.status,
    originalValue: originalValue.present
        ? originalValue.value
        : this.originalValue,
    suggestedValue: suggestedValue.present
        ? suggestedValue.value
        : this.suggestedValue,
    suggestionSource: suggestionSource.present
        ? suggestionSource.value
        : this.suggestionSource,
    finalValue: finalValue.present ? finalValue.value : this.finalValue,
    evidenceText: evidenceText.present ? evidenceText.value : this.evidenceText,
    page: page.present ? page.value : this.page,
    reason: reason.present ? reason.value : this.reason,
    method: method.present ? method.value : this.method,
    userAction: userAction.present ? userAction.value : this.userAction,
    decidedAt: decidedAt.present ? decidedAt.value : this.decidedAt,
    createdAt: createdAt ?? this.createdAt,
    region: region.present ? region.value : this.region,
  );
  FieldReviewRow copyWithCompanion(FieldReviewsCompanion data) {
    return FieldReviewRow(
      id: data.id.present ? data.id.value : this.id,
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      fieldKey: data.fieldKey.present ? data.fieldKey.value : this.fieldKey,
      status: data.status.present ? data.status.value : this.status,
      originalValue: data.originalValue.present
          ? data.originalValue.value
          : this.originalValue,
      suggestedValue: data.suggestedValue.present
          ? data.suggestedValue.value
          : this.suggestedValue,
      suggestionSource: data.suggestionSource.present
          ? data.suggestionSource.value
          : this.suggestionSource,
      finalValue: data.finalValue.present
          ? data.finalValue.value
          : this.finalValue,
      evidenceText: data.evidenceText.present
          ? data.evidenceText.value
          : this.evidenceText,
      page: data.page.present ? data.page.value : this.page,
      reason: data.reason.present ? data.reason.value : this.reason,
      method: data.method.present ? data.method.value : this.method,
      userAction: data.userAction.present
          ? data.userAction.value
          : this.userAction,
      decidedAt: data.decidedAt.present ? data.decidedAt.value : this.decidedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      region: data.region.present ? data.region.value : this.region,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FieldReviewRow(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('fieldKey: $fieldKey, ')
          ..write('status: $status, ')
          ..write('originalValue: $originalValue, ')
          ..write('suggestedValue: $suggestedValue, ')
          ..write('suggestionSource: $suggestionSource, ')
          ..write('finalValue: $finalValue, ')
          ..write('evidenceText: $evidenceText, ')
          ..write('page: $page, ')
          ..write('reason: $reason, ')
          ..write('method: $method, ')
          ..write('userAction: $userAction, ')
          ..write('decidedAt: $decidedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('region: $region')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    documentId,
    fieldKey,
    status,
    originalValue,
    suggestedValue,
    suggestionSource,
    finalValue,
    evidenceText,
    page,
    reason,
    method,
    userAction,
    decidedAt,
    createdAt,
    region,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FieldReviewRow &&
          other.id == this.id &&
          other.documentId == this.documentId &&
          other.fieldKey == this.fieldKey &&
          other.status == this.status &&
          other.originalValue == this.originalValue &&
          other.suggestedValue == this.suggestedValue &&
          other.suggestionSource == this.suggestionSource &&
          other.finalValue == this.finalValue &&
          other.evidenceText == this.evidenceText &&
          other.page == this.page &&
          other.reason == this.reason &&
          other.method == this.method &&
          other.userAction == this.userAction &&
          other.decidedAt == this.decidedAt &&
          other.createdAt == this.createdAt &&
          other.region == this.region);
}

class FieldReviewsCompanion extends UpdateCompanion<FieldReviewRow> {
  final Value<int> id;
  final Value<int> documentId;
  final Value<String> fieldKey;
  final Value<String> status;
  final Value<String?> originalValue;
  final Value<String?> suggestedValue;
  final Value<String?> suggestionSource;
  final Value<String?> finalValue;
  final Value<String?> evidenceText;
  final Value<int?> page;
  final Value<String?> reason;
  final Value<String?> method;
  final Value<String?> userAction;
  final Value<DateTime?> decidedAt;
  final Value<DateTime> createdAt;
  final Value<String?> region;
  const FieldReviewsCompanion({
    this.id = const Value.absent(),
    this.documentId = const Value.absent(),
    this.fieldKey = const Value.absent(),
    this.status = const Value.absent(),
    this.originalValue = const Value.absent(),
    this.suggestedValue = const Value.absent(),
    this.suggestionSource = const Value.absent(),
    this.finalValue = const Value.absent(),
    this.evidenceText = const Value.absent(),
    this.page = const Value.absent(),
    this.reason = const Value.absent(),
    this.method = const Value.absent(),
    this.userAction = const Value.absent(),
    this.decidedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.region = const Value.absent(),
  });
  FieldReviewsCompanion.insert({
    this.id = const Value.absent(),
    required int documentId,
    required String fieldKey,
    required String status,
    this.originalValue = const Value.absent(),
    this.suggestedValue = const Value.absent(),
    this.suggestionSource = const Value.absent(),
    this.finalValue = const Value.absent(),
    this.evidenceText = const Value.absent(),
    this.page = const Value.absent(),
    this.reason = const Value.absent(),
    this.method = const Value.absent(),
    this.userAction = const Value.absent(),
    this.decidedAt = const Value.absent(),
    required DateTime createdAt,
    this.region = const Value.absent(),
  }) : documentId = Value(documentId),
       fieldKey = Value(fieldKey),
       status = Value(status),
       createdAt = Value(createdAt);
  static Insertable<FieldReviewRow> custom({
    Expression<int>? id,
    Expression<int>? documentId,
    Expression<String>? fieldKey,
    Expression<String>? status,
    Expression<String>? originalValue,
    Expression<String>? suggestedValue,
    Expression<String>? suggestionSource,
    Expression<String>? finalValue,
    Expression<String>? evidenceText,
    Expression<int>? page,
    Expression<String>? reason,
    Expression<String>? method,
    Expression<String>? userAction,
    Expression<DateTime>? decidedAt,
    Expression<DateTime>? createdAt,
    Expression<String>? region,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (documentId != null) 'document_id': documentId,
      if (fieldKey != null) 'field_key': fieldKey,
      if (status != null) 'status': status,
      if (originalValue != null) 'original_value': originalValue,
      if (suggestedValue != null) 'suggested_value': suggestedValue,
      if (suggestionSource != null) 'suggestion_source': suggestionSource,
      if (finalValue != null) 'final_value': finalValue,
      if (evidenceText != null) 'evidence_text': evidenceText,
      if (page != null) 'page': page,
      if (reason != null) 'reason': reason,
      if (method != null) 'method': method,
      if (userAction != null) 'user_action': userAction,
      if (decidedAt != null) 'decided_at': decidedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (region != null) 'region': region,
    });
  }

  FieldReviewsCompanion copyWith({
    Value<int>? id,
    Value<int>? documentId,
    Value<String>? fieldKey,
    Value<String>? status,
    Value<String?>? originalValue,
    Value<String?>? suggestedValue,
    Value<String?>? suggestionSource,
    Value<String?>? finalValue,
    Value<String?>? evidenceText,
    Value<int?>? page,
    Value<String?>? reason,
    Value<String?>? method,
    Value<String?>? userAction,
    Value<DateTime?>? decidedAt,
    Value<DateTime>? createdAt,
    Value<String?>? region,
  }) {
    return FieldReviewsCompanion(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      fieldKey: fieldKey ?? this.fieldKey,
      status: status ?? this.status,
      originalValue: originalValue ?? this.originalValue,
      suggestedValue: suggestedValue ?? this.suggestedValue,
      suggestionSource: suggestionSource ?? this.suggestionSource,
      finalValue: finalValue ?? this.finalValue,
      evidenceText: evidenceText ?? this.evidenceText,
      page: page ?? this.page,
      reason: reason ?? this.reason,
      method: method ?? this.method,
      userAction: userAction ?? this.userAction,
      decidedAt: decidedAt ?? this.decidedAt,
      createdAt: createdAt ?? this.createdAt,
      region: region ?? this.region,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (documentId.present) {
      map['document_id'] = Variable<int>(documentId.value);
    }
    if (fieldKey.present) {
      map['field_key'] = Variable<String>(fieldKey.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (originalValue.present) {
      map['original_value'] = Variable<String>(originalValue.value);
    }
    if (suggestedValue.present) {
      map['suggested_value'] = Variable<String>(suggestedValue.value);
    }
    if (suggestionSource.present) {
      map['suggestion_source'] = Variable<String>(suggestionSource.value);
    }
    if (finalValue.present) {
      map['final_value'] = Variable<String>(finalValue.value);
    }
    if (evidenceText.present) {
      map['evidence_text'] = Variable<String>(evidenceText.value);
    }
    if (page.present) {
      map['page'] = Variable<int>(page.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (method.present) {
      map['method'] = Variable<String>(method.value);
    }
    if (userAction.present) {
      map['user_action'] = Variable<String>(userAction.value);
    }
    if (decidedAt.present) {
      map['decided_at'] = Variable<DateTime>(decidedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (region.present) {
      map['region'] = Variable<String>(region.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FieldReviewsCompanion(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('fieldKey: $fieldKey, ')
          ..write('status: $status, ')
          ..write('originalValue: $originalValue, ')
          ..write('suggestedValue: $suggestedValue, ')
          ..write('suggestionSource: $suggestionSource, ')
          ..write('finalValue: $finalValue, ')
          ..write('evidenceText: $evidenceText, ')
          ..write('page: $page, ')
          ..write('reason: $reason, ')
          ..write('method: $method, ')
          ..write('userAction: $userAction, ')
          ..write('decidedAt: $decidedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('region: $region')
          ..write(')'))
        .toString();
  }
}

class $PageVerificationsTable extends PageVerifications
    with TableInfo<$PageVerificationsTable, PageVerificationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PageVerificationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<int> documentId = GeneratedColumn<int>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES documents (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _pageMeta = const VerificationMeta('page');
  @override
  late final GeneratedColumn<int> page = GeneratedColumn<int>(
    'page',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageHashMeta = const VerificationMeta(
    'pageHash',
  );
  @override
  late final GeneratedColumn<String> pageHash = GeneratedColumn<String>(
    'page_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pipelineVersionMeta = const VerificationMeta(
    'pipelineVersion',
  );
  @override
  late final GeneratedColumn<int> pipelineVersion = GeneratedColumn<int>(
    'pipeline_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  @override
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _errorCodeMeta = const VerificationMeta(
    'errorCode',
  );
  @override
  late final GeneratedColumn<String> errorCode = GeneratedColumn<String>(
    'error_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _modelMeta = const VerificationMeta('model');
  @override
  late final GeneratedColumn<String> model = GeneratedColumn<String>(
    'model',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _resultJsonMeta = const VerificationMeta(
    'resultJson',
  );
  @override
  late final GeneratedColumn<String> resultJson = GeneratedColumn<String>(
    'result_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetsJsonMeta = const VerificationMeta(
    'targetsJson',
  );
  @override
  late final GeneratedColumn<String> targetsJson = GeneratedColumn<String>(
    'targets_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    documentId,
    page,
    pageHash,
    pipelineVersion,
    scope,
    mode,
    status,
    attempts,
    errorCode,
    model,
    resultJson,
    targetsJson,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'page_verifications';
  @override
  VerificationContext validateIntegrity(
    Insertable<PageVerificationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_documentIdMeta);
    }
    if (data.containsKey('page')) {
      context.handle(
        _pageMeta,
        page.isAcceptableOrUnknown(data['page']!, _pageMeta),
      );
    } else if (isInserting) {
      context.missing(_pageMeta);
    }
    if (data.containsKey('page_hash')) {
      context.handle(
        _pageHashMeta,
        pageHash.isAcceptableOrUnknown(data['page_hash']!, _pageHashMeta),
      );
    } else if (isInserting) {
      context.missing(_pageHashMeta);
    }
    if (data.containsKey('pipeline_version')) {
      context.handle(
        _pipelineVersionMeta,
        pipelineVersion.isAcceptableOrUnknown(
          data['pipeline_version']!,
          _pipelineVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_pipelineVersionMeta);
    }
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('mode')) {
      context.handle(
        _modeMeta,
        mode.isAcceptableOrUnknown(data['mode']!, _modeMeta),
      );
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('error_code')) {
      context.handle(
        _errorCodeMeta,
        errorCode.isAcceptableOrUnknown(data['error_code']!, _errorCodeMeta),
      );
    }
    if (data.containsKey('model')) {
      context.handle(
        _modelMeta,
        model.isAcceptableOrUnknown(data['model']!, _modelMeta),
      );
    }
    if (data.containsKey('result_json')) {
      context.handle(
        _resultJsonMeta,
        resultJson.isAcceptableOrUnknown(data['result_json']!, _resultJsonMeta),
      );
    }
    if (data.containsKey('targets_json')) {
      context.handle(
        _targetsJsonMeta,
        targetsJson.isAcceptableOrUnknown(
          data['targets_json']!,
          _targetsJsonMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {documentId, page, pipelineVersion, scope},
  ];
  @override
  PageVerificationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PageVerificationRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}document_id'],
      )!,
      page: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page'],
      )!,
      pageHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}page_hash'],
      )!,
      pipelineVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pipeline_version'],
      )!,
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      errorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_code'],
      ),
      model: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model'],
      ),
      resultJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}result_json'],
      ),
      targetsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}targets_json'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PageVerificationsTable createAlias(String alias) {
    return $PageVerificationsTable(attachedDatabase, alias);
  }
}

class PageVerificationRow extends DataClass
    implements Insertable<PageVerificationRow> {
  final int id;
  final int documentId;

  /// 1-based page of the record.
  final int page;

  /// SHA-256 of the page's source (the photo file, or the PDF file plus
  /// page number).
  final String pageHash;
  final int pipelineVersion;

  /// 'page', or 'regions:<what was asked>' (PagePlan.signature).
  final String scope;

  /// VerificationMode.dbValue the plan was made with.
  final String mode;

  /// pending / running / done / failed.
  final String status;
  final int attempts;

  /// VerificationFailure.code of the last failure (value-free).
  final String? errorCode;

  /// Model id the service reported.
  final String? model;

  /// PageCheck JSON once done.
  final String? resultJson;

  /// What was asked (PagePlan targets JSON), so a pending page can be
  /// sent later without planning again.
  final String? targetsJson;
  final DateTime createdAt;
  final DateTime updatedAt;
  const PageVerificationRow({
    required this.id,
    required this.documentId,
    required this.page,
    required this.pageHash,
    required this.pipelineVersion,
    required this.scope,
    required this.mode,
    required this.status,
    required this.attempts,
    this.errorCode,
    this.model,
    this.resultJson,
    this.targetsJson,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['document_id'] = Variable<int>(documentId);
    map['page'] = Variable<int>(page);
    map['page_hash'] = Variable<String>(pageHash);
    map['pipeline_version'] = Variable<int>(pipelineVersion);
    map['scope'] = Variable<String>(scope);
    map['mode'] = Variable<String>(mode);
    map['status'] = Variable<String>(status);
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || errorCode != null) {
      map['error_code'] = Variable<String>(errorCode);
    }
    if (!nullToAbsent || model != null) {
      map['model'] = Variable<String>(model);
    }
    if (!nullToAbsent || resultJson != null) {
      map['result_json'] = Variable<String>(resultJson);
    }
    if (!nullToAbsent || targetsJson != null) {
      map['targets_json'] = Variable<String>(targetsJson);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PageVerificationsCompanion toCompanion(bool nullToAbsent) {
    return PageVerificationsCompanion(
      id: Value(id),
      documentId: Value(documentId),
      page: Value(page),
      pageHash: Value(pageHash),
      pipelineVersion: Value(pipelineVersion),
      scope: Value(scope),
      mode: Value(mode),
      status: Value(status),
      attempts: Value(attempts),
      errorCode: errorCode == null && nullToAbsent
          ? const Value.absent()
          : Value(errorCode),
      model: model == null && nullToAbsent
          ? const Value.absent()
          : Value(model),
      resultJson: resultJson == null && nullToAbsent
          ? const Value.absent()
          : Value(resultJson),
      targetsJson: targetsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(targetsJson),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory PageVerificationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PageVerificationRow(
      id: serializer.fromJson<int>(json['id']),
      documentId: serializer.fromJson<int>(json['documentId']),
      page: serializer.fromJson<int>(json['page']),
      pageHash: serializer.fromJson<String>(json['pageHash']),
      pipelineVersion: serializer.fromJson<int>(json['pipelineVersion']),
      scope: serializer.fromJson<String>(json['scope']),
      mode: serializer.fromJson<String>(json['mode']),
      status: serializer.fromJson<String>(json['status']),
      attempts: serializer.fromJson<int>(json['attempts']),
      errorCode: serializer.fromJson<String?>(json['errorCode']),
      model: serializer.fromJson<String?>(json['model']),
      resultJson: serializer.fromJson<String?>(json['resultJson']),
      targetsJson: serializer.fromJson<String?>(json['targetsJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'documentId': serializer.toJson<int>(documentId),
      'page': serializer.toJson<int>(page),
      'pageHash': serializer.toJson<String>(pageHash),
      'pipelineVersion': serializer.toJson<int>(pipelineVersion),
      'scope': serializer.toJson<String>(scope),
      'mode': serializer.toJson<String>(mode),
      'status': serializer.toJson<String>(status),
      'attempts': serializer.toJson<int>(attempts),
      'errorCode': serializer.toJson<String?>(errorCode),
      'model': serializer.toJson<String?>(model),
      'resultJson': serializer.toJson<String?>(resultJson),
      'targetsJson': serializer.toJson<String?>(targetsJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PageVerificationRow copyWith({
    int? id,
    int? documentId,
    int? page,
    String? pageHash,
    int? pipelineVersion,
    String? scope,
    String? mode,
    String? status,
    int? attempts,
    Value<String?> errorCode = const Value.absent(),
    Value<String?> model = const Value.absent(),
    Value<String?> resultJson = const Value.absent(),
    Value<String?> targetsJson = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => PageVerificationRow(
    id: id ?? this.id,
    documentId: documentId ?? this.documentId,
    page: page ?? this.page,
    pageHash: pageHash ?? this.pageHash,
    pipelineVersion: pipelineVersion ?? this.pipelineVersion,
    scope: scope ?? this.scope,
    mode: mode ?? this.mode,
    status: status ?? this.status,
    attempts: attempts ?? this.attempts,
    errorCode: errorCode.present ? errorCode.value : this.errorCode,
    model: model.present ? model.value : this.model,
    resultJson: resultJson.present ? resultJson.value : this.resultJson,
    targetsJson: targetsJson.present ? targetsJson.value : this.targetsJson,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PageVerificationRow copyWithCompanion(PageVerificationsCompanion data) {
    return PageVerificationRow(
      id: data.id.present ? data.id.value : this.id,
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      page: data.page.present ? data.page.value : this.page,
      pageHash: data.pageHash.present ? data.pageHash.value : this.pageHash,
      pipelineVersion: data.pipelineVersion.present
          ? data.pipelineVersion.value
          : this.pipelineVersion,
      scope: data.scope.present ? data.scope.value : this.scope,
      mode: data.mode.present ? data.mode.value : this.mode,
      status: data.status.present ? data.status.value : this.status,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      errorCode: data.errorCode.present ? data.errorCode.value : this.errorCode,
      model: data.model.present ? data.model.value : this.model,
      resultJson: data.resultJson.present
          ? data.resultJson.value
          : this.resultJson,
      targetsJson: data.targetsJson.present
          ? data.targetsJson.value
          : this.targetsJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PageVerificationRow(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('page: $page, ')
          ..write('pageHash: $pageHash, ')
          ..write('pipelineVersion: $pipelineVersion, ')
          ..write('scope: $scope, ')
          ..write('mode: $mode, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('errorCode: $errorCode, ')
          ..write('model: $model, ')
          ..write('resultJson: $resultJson, ')
          ..write('targetsJson: $targetsJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    documentId,
    page,
    pageHash,
    pipelineVersion,
    scope,
    mode,
    status,
    attempts,
    errorCode,
    model,
    resultJson,
    targetsJson,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PageVerificationRow &&
          other.id == this.id &&
          other.documentId == this.documentId &&
          other.page == this.page &&
          other.pageHash == this.pageHash &&
          other.pipelineVersion == this.pipelineVersion &&
          other.scope == this.scope &&
          other.mode == this.mode &&
          other.status == this.status &&
          other.attempts == this.attempts &&
          other.errorCode == this.errorCode &&
          other.model == this.model &&
          other.resultJson == this.resultJson &&
          other.targetsJson == this.targetsJson &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class PageVerificationsCompanion extends UpdateCompanion<PageVerificationRow> {
  final Value<int> id;
  final Value<int> documentId;
  final Value<int> page;
  final Value<String> pageHash;
  final Value<int> pipelineVersion;
  final Value<String> scope;
  final Value<String> mode;
  final Value<String> status;
  final Value<int> attempts;
  final Value<String?> errorCode;
  final Value<String?> model;
  final Value<String?> resultJson;
  final Value<String?> targetsJson;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const PageVerificationsCompanion({
    this.id = const Value.absent(),
    this.documentId = const Value.absent(),
    this.page = const Value.absent(),
    this.pageHash = const Value.absent(),
    this.pipelineVersion = const Value.absent(),
    this.scope = const Value.absent(),
    this.mode = const Value.absent(),
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.errorCode = const Value.absent(),
    this.model = const Value.absent(),
    this.resultJson = const Value.absent(),
    this.targetsJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  PageVerificationsCompanion.insert({
    this.id = const Value.absent(),
    required int documentId,
    required int page,
    required String pageHash,
    required int pipelineVersion,
    required String scope,
    required String mode,
    required String status,
    this.attempts = const Value.absent(),
    this.errorCode = const Value.absent(),
    this.model = const Value.absent(),
    this.resultJson = const Value.absent(),
    this.targetsJson = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : documentId = Value(documentId),
       page = Value(page),
       pageHash = Value(pageHash),
       pipelineVersion = Value(pipelineVersion),
       scope = Value(scope),
       mode = Value(mode),
       status = Value(status),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<PageVerificationRow> custom({
    Expression<int>? id,
    Expression<int>? documentId,
    Expression<int>? page,
    Expression<String>? pageHash,
    Expression<int>? pipelineVersion,
    Expression<String>? scope,
    Expression<String>? mode,
    Expression<String>? status,
    Expression<int>? attempts,
    Expression<String>? errorCode,
    Expression<String>? model,
    Expression<String>? resultJson,
    Expression<String>? targetsJson,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (documentId != null) 'document_id': documentId,
      if (page != null) 'page': page,
      if (pageHash != null) 'page_hash': pageHash,
      if (pipelineVersion != null) 'pipeline_version': pipelineVersion,
      if (scope != null) 'scope': scope,
      if (mode != null) 'mode': mode,
      if (status != null) 'status': status,
      if (attempts != null) 'attempts': attempts,
      if (errorCode != null) 'error_code': errorCode,
      if (model != null) 'model': model,
      if (resultJson != null) 'result_json': resultJson,
      if (targetsJson != null) 'targets_json': targetsJson,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  PageVerificationsCompanion copyWith({
    Value<int>? id,
    Value<int>? documentId,
    Value<int>? page,
    Value<String>? pageHash,
    Value<int>? pipelineVersion,
    Value<String>? scope,
    Value<String>? mode,
    Value<String>? status,
    Value<int>? attempts,
    Value<String?>? errorCode,
    Value<String?>? model,
    Value<String?>? resultJson,
    Value<String?>? targetsJson,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return PageVerificationsCompanion(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      page: page ?? this.page,
      pageHash: pageHash ?? this.pageHash,
      pipelineVersion: pipelineVersion ?? this.pipelineVersion,
      scope: scope ?? this.scope,
      mode: mode ?? this.mode,
      status: status ?? this.status,
      attempts: attempts ?? this.attempts,
      errorCode: errorCode ?? this.errorCode,
      model: model ?? this.model,
      resultJson: resultJson ?? this.resultJson,
      targetsJson: targetsJson ?? this.targetsJson,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (documentId.present) {
      map['document_id'] = Variable<int>(documentId.value);
    }
    if (page.present) {
      map['page'] = Variable<int>(page.value);
    }
    if (pageHash.present) {
      map['page_hash'] = Variable<String>(pageHash.value);
    }
    if (pipelineVersion.present) {
      map['pipeline_version'] = Variable<int>(pipelineVersion.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (errorCode.present) {
      map['error_code'] = Variable<String>(errorCode.value);
    }
    if (model.present) {
      map['model'] = Variable<String>(model.value);
    }
    if (resultJson.present) {
      map['result_json'] = Variable<String>(resultJson.value);
    }
    if (targetsJson.present) {
      map['targets_json'] = Variable<String>(targetsJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PageVerificationsCompanion(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('page: $page, ')
          ..write('pageHash: $pageHash, ')
          ..write('pipelineVersion: $pipelineVersion, ')
          ..write('scope: $scope, ')
          ..write('mode: $mode, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('errorCode: $errorCode, ')
          ..write('model: $model, ')
          ..write('resultJson: $resultJson, ')
          ..write('targetsJson: $targetsJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $PeopleTable people = $PeopleTable(this);
  late final $HospitalsTable hospitals = $HospitalsTable(this);
  late final $HospitalVisitsTable hospitalVisits = $HospitalVisitsTable(this);
  late final $DocumentsTable documents = $DocumentsTable(this);
  late final $ReferenceSectionsTable referenceSections =
      $ReferenceSectionsTable(this);
  late final $LabResultsTable labResults = $LabResultsTable(this);
  late final $MedicinesTable medicines = $MedicinesTable(this);
  late final $ImagingReportsTable imagingReports = $ImagingReportsTable(this);
  late final $MedicalBillsTable medicalBills = $MedicalBillsTable(this);
  late final $BillItemsTable billItems = $BillItemsTable(this);
  late final $DischargeDetailsTable dischargeDetails = $DischargeDetailsTable(
    this,
  );
  late final $DischargeItemsTable dischargeItems = $DischargeItemsTable(this);
  late final $MedicationPlansTable medicationPlans = $MedicationPlansTable(
    this,
  );
  late final $RemindersTable reminders = $RemindersTable(this);
  late final $EmergencyInfoTable emergencyInfo = $EmergencyInfoTable(this);
  late final $AppointmentsTable appointments = $AppointmentsTable(this);
  late final $DoseLogTable doseLog = $DoseLogTable(this);
  late final $DocumentPagesTable documentPages = $DocumentPagesTable(this);
  late final $FieldReviewsTable fieldReviews = $FieldReviewsTable(this);
  late final $PageVerificationsTable pageVerifications =
      $PageVerificationsTable(this);
  late final Index hospitalVisitsPersonIdIdx = Index(
    'hospital_visits_person_id_idx',
    'CREATE INDEX hospital_visits_person_id_idx ON hospital_visits (person_id)',
  );
  late final Index hospitalVisitsHospitalIdIdx = Index(
    'hospital_visits_hospital_id_idx',
    'CREATE INDEX hospital_visits_hospital_id_idx ON hospital_visits (hospital_id)',
  );
  late final Index hospitalVisitsPersonDateIdx = Index(
    'hospital_visits_person_date_idx',
    'CREATE INDEX hospital_visits_person_date_idx ON hospital_visits (person_id, visit_date)',
  );
  late final Index documentsTimelineIdx = Index(
    'documents_timeline_idx',
    'CREATE INDEX documents_timeline_idx ON documents (document_date, created_at)',
  );
  late final Index documentsContentHashIdx = Index(
    'documents_content_hash_idx',
    'CREATE INDEX documents_content_hash_idx ON documents (content_hash)',
  );
  late final Index documentsPersonIdIdx = Index(
    'documents_person_id_idx',
    'CREATE INDEX documents_person_id_idx ON documents (person_id)',
  );
  late final Index documentsHospitalIdIdx = Index(
    'documents_hospital_id_idx',
    'CREATE INDEX documents_hospital_id_idx ON documents (hospital_id)',
  );
  late final Index documentsHospitalVisitIdIdx = Index(
    'documents_hospital_visit_id_idx',
    'CREATE INDEX documents_hospital_visit_id_idx ON documents (hospital_visit_id)',
  );
  late final Index referenceSectionsDocumentIdIdx = Index(
    'reference_sections_document_id_idx',
    'CREATE INDEX reference_sections_document_id_idx ON reference_sections (document_id)',
  );
  late final Index labResultsDocumentIdIdx = Index(
    'lab_results_document_id_idx',
    'CREATE INDEX lab_results_document_id_idx ON lab_results (document_id)',
  );
  late final Index medicinesDocumentIdIdx = Index(
    'medicines_document_id_idx',
    'CREATE INDEX medicines_document_id_idx ON medicines (document_id)',
  );
  late final Index billItemsDocumentIdIdx = Index(
    'bill_items_document_id_idx',
    'CREATE INDEX bill_items_document_id_idx ON bill_items (document_id)',
  );
  late final Index dischargeItemsDocumentIdIdx = Index(
    'discharge_items_document_id_idx',
    'CREATE INDEX discharge_items_document_id_idx ON discharge_items (document_id)',
  );
  late final Index medicationPlansPersonIdIdx = Index(
    'medication_plans_person_id_idx',
    'CREATE INDEX medication_plans_person_id_idx ON medication_plans (person_id)',
  );
  late final Index medicationPlansDocumentIdIdx = Index(
    'medication_plans_document_id_idx',
    'CREATE INDEX medication_plans_document_id_idx ON medication_plans (document_id)',
  );
  late final Index remindersPersonIdIdx = Index(
    'reminders_person_id_idx',
    'CREATE INDEX reminders_person_id_idx ON reminders (person_id)',
  );
  late final Index remindersDocumentIdIdx = Index(
    'reminders_document_id_idx',
    'CREATE INDEX reminders_document_id_idx ON reminders (document_id)',
  );
  late final Index appointmentsDateIdx = Index(
    'appointments_date_idx',
    'CREATE INDEX appointments_date_idx ON appointments (date)',
  );
  late final Index appointmentsPersonIdIdx = Index(
    'appointments_person_id_idx',
    'CREATE INDEX appointments_person_id_idx ON appointments (person_id)',
  );
  late final Index appointmentsSourceDocumentIdIdx = Index(
    'appointments_source_document_id_idx',
    'CREATE INDEX appointments_source_document_id_idx ON appointments (source_document_id)',
  );
  late final Index appointmentsHospitalIdIdx = Index(
    'appointments_hospital_id_idx',
    'CREATE INDEX appointments_hospital_id_idx ON appointments (hospital_id)',
  );
  late final Index appointmentsHospitalVisitIdIdx = Index(
    'appointments_hospital_visit_id_idx',
    'CREATE INDEX appointments_hospital_visit_id_idx ON appointments (hospital_visit_id)',
  );
  late final Index doseLogScheduledAtIdx = Index(
    'dose_log_scheduled_at_idx',
    'CREATE INDEX dose_log_scheduled_at_idx ON dose_log (scheduled_at)',
  );
  late final Index doseLogPersonIdIdx = Index(
    'dose_log_person_id_idx',
    'CREATE INDEX dose_log_person_id_idx ON dose_log (person_id)',
  );
  late final Index documentPagesDocumentIdIdx = Index(
    'document_pages_document_id_idx',
    'CREATE INDEX document_pages_document_id_idx ON document_pages (document_id, position)',
  );
  late final Index fieldReviewsDocumentIdIdx = Index(
    'field_reviews_document_id_idx',
    'CREATE INDEX field_reviews_document_id_idx ON field_reviews (document_id)',
  );
  late final Index pageVerificationsDocumentIdIdx = Index(
    'page_verifications_document_id_idx',
    'CREATE INDEX page_verifications_document_id_idx ON page_verifications (document_id)',
  );
  late final Index pageVerificationsCacheIdx = Index(
    'page_verifications_cache_idx',
    'CREATE INDEX page_verifications_cache_idx ON page_verifications (page_hash, pipeline_version)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    people,
    hospitals,
    hospitalVisits,
    documents,
    referenceSections,
    labResults,
    medicines,
    imagingReports,
    medicalBills,
    billItems,
    dischargeDetails,
    dischargeItems,
    medicationPlans,
    reminders,
    emergencyInfo,
    appointments,
    doseLog,
    documentPages,
    fieldReviews,
    pageVerifications,
    hospitalVisitsPersonIdIdx,
    hospitalVisitsHospitalIdIdx,
    hospitalVisitsPersonDateIdx,
    documentsTimelineIdx,
    documentsContentHashIdx,
    documentsPersonIdIdx,
    documentsHospitalIdIdx,
    documentsHospitalVisitIdIdx,
    referenceSectionsDocumentIdIdx,
    labResultsDocumentIdIdx,
    medicinesDocumentIdIdx,
    billItemsDocumentIdIdx,
    dischargeItemsDocumentIdIdx,
    medicationPlansPersonIdIdx,
    medicationPlansDocumentIdIdx,
    remindersPersonIdIdx,
    remindersDocumentIdIdx,
    appointmentsDateIdx,
    appointmentsPersonIdIdx,
    appointmentsSourceDocumentIdIdx,
    appointmentsHospitalIdIdx,
    appointmentsHospitalVisitIdIdx,
    doseLogScheduledAtIdx,
    doseLogPersonIdIdx,
    documentPagesDocumentIdIdx,
    fieldReviewsDocumentIdIdx,
    pageVerificationsDocumentIdIdx,
    pageVerificationsCacheIdx,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'people',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('hospital_visits', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'hospitals',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('hospital_visits', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'people',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('documents', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'hospitals',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('documents', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'hospital_visits',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('documents', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'documents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('reference_sections', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'documents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('lab_results', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'documents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('medicines', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'documents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('imaging_reports', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'documents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('medical_bills', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'documents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('bill_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'documents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('discharge_details', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'documents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('discharge_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'people',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('medication_plans', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'documents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('medication_plans', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'people',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('reminders', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'documents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('reminders', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'hospitals',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('reminders', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'people',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('emergency_info', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'people',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('appointments', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'documents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('appointments', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'hospitals',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('appointments', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'hospital_visits',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('appointments', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'medication_plans',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('dose_log', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'people',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('dose_log', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'documents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('document_pages', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'documents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('field_reviews', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'documents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('page_verifications', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$PeopleTableCreateCompanionBuilder = PeopleCompanion Function({
  Value<int> id,
  required String name,
  Value<String?> relation,
  Value<DateTime> createdAt,
});
typedef $$PeopleTableUpdateCompanionBuilder = PeopleCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String?> relation,
  Value<DateTime> createdAt,
});

final class $$PeopleTableReferences
    extends BaseReferences<_$AppDatabase, $PeopleTable, PersonRow> {
  $$PeopleTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$HospitalVisitsTable, List<HospitalVisitRow>>
  _hospitalVisitsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.hospitalVisits,
    aliasName: 'people__id__hospital_visits__person_id',
  );

  $$HospitalVisitsTableProcessedTableManager get hospitalVisitsRefs {
    final manager = $$HospitalVisitsTableTableManager(
      $_db,
      $_db.hospitalVisits,
    ).filter((f) => f.personId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_hospitalVisitsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$DocumentsTable, List<DocumentRow>>
  _documentsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.documents,
    aliasName: 'people__id__documents__person_id',
  );

  $$DocumentsTableProcessedTableManager get documentsRefs {
    final manager = $$DocumentsTableTableManager(
      $_db,
      $_db.documents,
    ).filter((f) => f.personId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_documentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MedicationPlansTable, List<MedicationPlanRow>>
  _medicationPlansRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.medicationPlans,
    aliasName: 'people__id__medication_plans__person_id',
  );

  $$MedicationPlansTableProcessedTableManager get medicationPlansRefs {
    final manager = $$MedicationPlansTableTableManager(
      $_db,
      $_db.medicationPlans,
    ).filter((f) => f.personId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _medicationPlansRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RemindersTable, List<ReminderRow>>
  _remindersRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.reminders,
    aliasName: 'people__id__reminders__person_id',
  );

  $$RemindersTableProcessedTableManager get remindersRefs {
    final manager = $$RemindersTableTableManager(
      $_db,
      $_db.reminders,
    ).filter((f) => f.personId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_remindersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$EmergencyInfoTable, List<EmergencyInfoRow>>
  _emergencyInfoRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.emergencyInfo,
    aliasName: 'people__id__emergency_info__person_id',
  );

  $$EmergencyInfoTableProcessedTableManager get emergencyInfoRefs {
    final manager = $$EmergencyInfoTableTableManager(
      $_db,
      $_db.emergencyInfo,
    ).filter((f) => f.personId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_emergencyInfoRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AppointmentsTable, List<AppointmentRow>>
  _appointmentsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.appointments,
    aliasName: 'people__id__appointments__person_id',
  );

  $$AppointmentsTableProcessedTableManager get appointmentsRefs {
    final manager = $$AppointmentsTableTableManager(
      $_db,
      $_db.appointments,
    ).filter((f) => f.personId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_appointmentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$DoseLogTable, List<DoseLogRow>> _doseLogRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.doseLog,
    aliasName: 'people__id__dose_log__person_id',
  );

  $$DoseLogTableProcessedTableManager get doseLogRefs {
    final manager = $$DoseLogTableTableManager(
      $_db,
      $_db.doseLog,
    ).filter((f) => f.personId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_doseLogRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PeopleTableFilterComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get relation => $composableBuilder(
    column: $table.relation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> hospitalVisitsRefs(
    Expression<bool> Function($$HospitalVisitsTableFilterComposer f) f,
  ) {
    final $$HospitalVisitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.hospitalVisits,
      getReferencedColumn: (t) => t.personId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalVisitsTableFilterComposer(
            $db: $db,
            $table: $db.hospitalVisits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> documentsRefs(
    Expression<bool> Function($$DocumentsTableFilterComposer f) f,
  ) {
    final $$DocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.personId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableFilterComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> medicationPlansRefs(
    Expression<bool> Function($$MedicationPlansTableFilterComposer f) f,
  ) {
    final $$MedicationPlansTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.medicationPlans,
      getReferencedColumn: (t) => t.personId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicationPlansTableFilterComposer(
            $db: $db,
            $table: $db.medicationPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> remindersRefs(
    Expression<bool> Function($$RemindersTableFilterComposer f) f,
  ) {
    final $$RemindersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reminders,
      getReferencedColumn: (t) => t.personId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RemindersTableFilterComposer(
            $db: $db,
            $table: $db.reminders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> emergencyInfoRefs(
    Expression<bool> Function($$EmergencyInfoTableFilterComposer f) f,
  ) {
    final $$EmergencyInfoTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.emergencyInfo,
      getReferencedColumn: (t) => t.personId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EmergencyInfoTableFilterComposer(
            $db: $db,
            $table: $db.emergencyInfo,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> appointmentsRefs(
    Expression<bool> Function($$AppointmentsTableFilterComposer f) f,
  ) {
    final $$AppointmentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.appointments,
      getReferencedColumn: (t) => t.personId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AppointmentsTableFilterComposer(
            $db: $db,
            $table: $db.appointments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> doseLogRefs(
    Expression<bool> Function($$DoseLogTableFilterComposer f) f,
  ) {
    final $$DoseLogTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.doseLog,
      getReferencedColumn: (t) => t.personId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseLogTableFilterComposer(
            $db: $db,
            $table: $db.doseLog,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PeopleTableOrderingComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get relation => $composableBuilder(
    column: $table.relation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PeopleTableAnnotationComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get relation =>
      $composableBuilder(column: $table.relation, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> hospitalVisitsRefs<T extends Object>(
    Expression<T> Function($$HospitalVisitsTableAnnotationComposer a) f,
  ) {
    final $$HospitalVisitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.hospitalVisits,
      getReferencedColumn: (t) => t.personId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalVisitsTableAnnotationComposer(
            $db: $db,
            $table: $db.hospitalVisits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> documentsRefs<T extends Object>(
    Expression<T> Function($$DocumentsTableAnnotationComposer a) f,
  ) {
    final $$DocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.personId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> medicationPlansRefs<T extends Object>(
    Expression<T> Function($$MedicationPlansTableAnnotationComposer a) f,
  ) {
    final $$MedicationPlansTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.medicationPlans,
      getReferencedColumn: (t) => t.personId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicationPlansTableAnnotationComposer(
            $db: $db,
            $table: $db.medicationPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> remindersRefs<T extends Object>(
    Expression<T> Function($$RemindersTableAnnotationComposer a) f,
  ) {
    final $$RemindersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reminders,
      getReferencedColumn: (t) => t.personId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RemindersTableAnnotationComposer(
            $db: $db,
            $table: $db.reminders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> emergencyInfoRefs<T extends Object>(
    Expression<T> Function($$EmergencyInfoTableAnnotationComposer a) f,
  ) {
    final $$EmergencyInfoTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.emergencyInfo,
      getReferencedColumn: (t) => t.personId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EmergencyInfoTableAnnotationComposer(
            $db: $db,
            $table: $db.emergencyInfo,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> appointmentsRefs<T extends Object>(
    Expression<T> Function($$AppointmentsTableAnnotationComposer a) f,
  ) {
    final $$AppointmentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.appointments,
      getReferencedColumn: (t) => t.personId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AppointmentsTableAnnotationComposer(
            $db: $db,
            $table: $db.appointments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> doseLogRefs<T extends Object>(
    Expression<T> Function($$DoseLogTableAnnotationComposer a) f,
  ) {
    final $$DoseLogTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.doseLog,
      getReferencedColumn: (t) => t.personId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseLogTableAnnotationComposer(
            $db: $db,
            $table: $db.doseLog,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PeopleTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PeopleTable,
          PersonRow,
          $$PeopleTableFilterComposer,
          $$PeopleTableOrderingComposer,
          $$PeopleTableAnnotationComposer,
          $$PeopleTableCreateCompanionBuilder,
          $$PeopleTableUpdateCompanionBuilder,
          (PersonRow, $$PeopleTableReferences),
          PersonRow,
          PrefetchHooks Function({
            bool hospitalVisitsRefs,
            bool documentsRefs,
            bool medicationPlansRefs,
            bool remindersRefs,
            bool emergencyInfoRefs,
            bool appointmentsRefs,
            bool doseLogRefs,
          })
        > {
  $$PeopleTableTableManager(_$AppDatabase db, $PeopleTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PeopleTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PeopleTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PeopleTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> relation = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => PeopleCompanion(
                id: id,
                name: name,
                relation: relation,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String?> relation = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => PeopleCompanion.insert(
                id: id,
                name: name,
                relation: relation,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PeopleTable, PersonRow>(table),
                  $$PeopleTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                hospitalVisitsRefs = false,
                documentsRefs = false,
                medicationPlansRefs = false,
                remindersRefs = false,
                emergencyInfoRefs = false,
                appointmentsRefs = false,
                doseLogRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (hospitalVisitsRefs) db.hospitalVisits,
                    if (documentsRefs) db.documents,
                    if (medicationPlansRefs) db.medicationPlans,
                    if (remindersRefs) db.reminders,
                    if (emergencyInfoRefs) db.emergencyInfo,
                    if (appointmentsRefs) db.appointments,
                    if (doseLogRefs) db.doseLog,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (hospitalVisitsRefs)
                        await $_getPrefetchedData<
                          PersonRow,
                          $PeopleTable,
                          HospitalVisitRow
                        >(
                          currentTable: table,
                          referencedTable: $$PeopleTableReferences
                              ._hospitalVisitsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PeopleTableReferences(
                                db,
                                table,
                                p0,
                              ).hospitalVisitsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.personId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (documentsRefs)
                        await $_getPrefetchedData<
                          PersonRow,
                          $PeopleTable,
                          DocumentRow
                        >(
                          currentTable: table,
                          referencedTable: $$PeopleTableReferences
                              ._documentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PeopleTableReferences(
                                db,
                                table,
                                p0,
                              ).documentsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.personId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (medicationPlansRefs)
                        await $_getPrefetchedData<
                          PersonRow,
                          $PeopleTable,
                          MedicationPlanRow
                        >(
                          currentTable: table,
                          referencedTable: $$PeopleTableReferences
                              ._medicationPlansRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PeopleTableReferences(
                                db,
                                table,
                                p0,
                              ).medicationPlansRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.personId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (remindersRefs)
                        await $_getPrefetchedData<
                          PersonRow,
                          $PeopleTable,
                          ReminderRow
                        >(
                          currentTable: table,
                          referencedTable: $$PeopleTableReferences
                              ._remindersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PeopleTableReferences(
                                db,
                                table,
                                p0,
                              ).remindersRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.personId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (emergencyInfoRefs)
                        await $_getPrefetchedData<
                          PersonRow,
                          $PeopleTable,
                          EmergencyInfoRow
                        >(
                          currentTable: table,
                          referencedTable: $$PeopleTableReferences
                              ._emergencyInfoRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PeopleTableReferences(
                                db,
                                table,
                                p0,
                              ).emergencyInfoRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.personId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (appointmentsRefs)
                        await $_getPrefetchedData<
                          PersonRow,
                          $PeopleTable,
                          AppointmentRow
                        >(
                          currentTable: table,
                          referencedTable: $$PeopleTableReferences
                              ._appointmentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PeopleTableReferences(
                                db,
                                table,
                                p0,
                              ).appointmentsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.personId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (doseLogRefs)
                        await $_getPrefetchedData<
                          PersonRow,
                          $PeopleTable,
                          DoseLogRow
                        >(
                          currentTable: table,
                          referencedTable: $$PeopleTableReferences
                              ._doseLogRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PeopleTableReferences(
                                db,
                                table,
                                p0,
                              ).doseLogRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.personId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$PeopleTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PeopleTable,
      PersonRow,
      $$PeopleTableFilterComposer,
      $$PeopleTableOrderingComposer,
      $$PeopleTableAnnotationComposer,
      $$PeopleTableCreateCompanionBuilder,
      $$PeopleTableUpdateCompanionBuilder,
      (PersonRow, $$PeopleTableReferences),
      PersonRow,
      PrefetchHooks Function({
        bool hospitalVisitsRefs,
        bool documentsRefs,
        bool medicationPlansRefs,
        bool remindersRefs,
        bool emergencyInfoRefs,
        bool appointmentsRefs,
        bool doseLogRefs,
      })
    >;
typedef $$HospitalsTableCreateCompanionBuilder = HospitalsCompanion Function({
  Value<int> id,
  required String name,
  Value<String?> location,
  required String matchKey,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});
typedef $$HospitalsTableUpdateCompanionBuilder = HospitalsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String?> location,
  Value<String> matchKey,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});

final class $$HospitalsTableReferences
    extends BaseReferences<_$AppDatabase, $HospitalsTable, HospitalRow> {
  $$HospitalsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$HospitalVisitsTable, List<HospitalVisitRow>>
  _hospitalVisitsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.hospitalVisits,
    aliasName: 'hospitals__id__hospital_visits__hospital_id',
  );

  $$HospitalVisitsTableProcessedTableManager get hospitalVisitsRefs {
    final manager = $$HospitalVisitsTableTableManager(
      $_db,
      $_db.hospitalVisits,
    ).filter((f) => f.hospitalId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_hospitalVisitsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$DocumentsTable, List<DocumentRow>>
  _documentsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.documents,
    aliasName: 'hospitals__id__documents__hospital_id',
  );

  $$DocumentsTableProcessedTableManager get documentsRefs {
    final manager = $$DocumentsTableTableManager(
      $_db,
      $_db.documents,
    ).filter((f) => f.hospitalId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_documentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RemindersTable, List<ReminderRow>>
  _remindersRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.reminders,
    aliasName: 'hospitals__id__reminders__hospital_id',
  );

  $$RemindersTableProcessedTableManager get remindersRefs {
    final manager = $$RemindersTableTableManager(
      $_db,
      $_db.reminders,
    ).filter((f) => f.hospitalId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_remindersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AppointmentsTable, List<AppointmentRow>>
  _appointmentsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.appointments,
    aliasName: 'hospitals__id__appointments__hospital_id',
  );

  $$AppointmentsTableProcessedTableManager get appointmentsRefs {
    final manager = $$AppointmentsTableTableManager(
      $_db,
      $_db.appointments,
    ).filter((f) => f.hospitalId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_appointmentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$HospitalsTableFilterComposer
    extends Composer<_$AppDatabase, $HospitalsTable> {
  $$HospitalsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get location => $composableBuilder(
    column: $table.location,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get matchKey => $composableBuilder(
    column: $table.matchKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> hospitalVisitsRefs(
    Expression<bool> Function($$HospitalVisitsTableFilterComposer f) f,
  ) {
    final $$HospitalVisitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.hospitalVisits,
      getReferencedColumn: (t) => t.hospitalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalVisitsTableFilterComposer(
            $db: $db,
            $table: $db.hospitalVisits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> documentsRefs(
    Expression<bool> Function($$DocumentsTableFilterComposer f) f,
  ) {
    final $$DocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.hospitalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableFilterComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> remindersRefs(
    Expression<bool> Function($$RemindersTableFilterComposer f) f,
  ) {
    final $$RemindersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reminders,
      getReferencedColumn: (t) => t.hospitalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RemindersTableFilterComposer(
            $db: $db,
            $table: $db.reminders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> appointmentsRefs(
    Expression<bool> Function($$AppointmentsTableFilterComposer f) f,
  ) {
    final $$AppointmentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.appointments,
      getReferencedColumn: (t) => t.hospitalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AppointmentsTableFilterComposer(
            $db: $db,
            $table: $db.appointments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$HospitalsTableOrderingComposer
    extends Composer<_$AppDatabase, $HospitalsTable> {
  $$HospitalsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get location => $composableBuilder(
    column: $table.location,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get matchKey => $composableBuilder(
    column: $table.matchKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HospitalsTableAnnotationComposer
    extends Composer<_$AppDatabase, $HospitalsTable> {
  $$HospitalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get location =>
      $composableBuilder(column: $table.location, builder: (column) => column);

  GeneratedColumn<String> get matchKey =>
      $composableBuilder(column: $table.matchKey, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> hospitalVisitsRefs<T extends Object>(
    Expression<T> Function($$HospitalVisitsTableAnnotationComposer a) f,
  ) {
    final $$HospitalVisitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.hospitalVisits,
      getReferencedColumn: (t) => t.hospitalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalVisitsTableAnnotationComposer(
            $db: $db,
            $table: $db.hospitalVisits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> documentsRefs<T extends Object>(
    Expression<T> Function($$DocumentsTableAnnotationComposer a) f,
  ) {
    final $$DocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.hospitalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> remindersRefs<T extends Object>(
    Expression<T> Function($$RemindersTableAnnotationComposer a) f,
  ) {
    final $$RemindersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reminders,
      getReferencedColumn: (t) => t.hospitalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RemindersTableAnnotationComposer(
            $db: $db,
            $table: $db.reminders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> appointmentsRefs<T extends Object>(
    Expression<T> Function($$AppointmentsTableAnnotationComposer a) f,
  ) {
    final $$AppointmentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.appointments,
      getReferencedColumn: (t) => t.hospitalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AppointmentsTableAnnotationComposer(
            $db: $db,
            $table: $db.appointments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$HospitalsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HospitalsTable,
          HospitalRow,
          $$HospitalsTableFilterComposer,
          $$HospitalsTableOrderingComposer,
          $$HospitalsTableAnnotationComposer,
          $$HospitalsTableCreateCompanionBuilder,
          $$HospitalsTableUpdateCompanionBuilder,
          (HospitalRow, $$HospitalsTableReferences),
          HospitalRow,
          PrefetchHooks Function({
            bool hospitalVisitsRefs,
            bool documentsRefs,
            bool remindersRefs,
            bool appointmentsRefs,
          })
        > {
  $$HospitalsTableTableManager(_$AppDatabase db, $HospitalsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HospitalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HospitalsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HospitalsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> location = const Value.absent(),
                Value<String> matchKey = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => HospitalsCompanion(
                id: id,
                name: name,
                location: location,
                matchKey: matchKey,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String?> location = const Value.absent(),
                required String matchKey,
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => HospitalsCompanion.insert(
                id: id,
                name: name,
                location: location,
                matchKey: matchKey,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$HospitalsTable, HospitalRow>(table),
                  $$HospitalsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                hospitalVisitsRefs = false,
                documentsRefs = false,
                remindersRefs = false,
                appointmentsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (hospitalVisitsRefs) db.hospitalVisits,
                    if (documentsRefs) db.documents,
                    if (remindersRefs) db.reminders,
                    if (appointmentsRefs) db.appointments,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (hospitalVisitsRefs)
                        await $_getPrefetchedData<
                          HospitalRow,
                          $HospitalsTable,
                          HospitalVisitRow
                        >(
                          currentTable: table,
                          referencedTable: $$HospitalsTableReferences
                              ._hospitalVisitsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$HospitalsTableReferences(
                                db,
                                table,
                                p0,
                              ).hospitalVisitsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.hospitalId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (documentsRefs)
                        await $_getPrefetchedData<
                          HospitalRow,
                          $HospitalsTable,
                          DocumentRow
                        >(
                          currentTable: table,
                          referencedTable: $$HospitalsTableReferences
                              ._documentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$HospitalsTableReferences(
                                db,
                                table,
                                p0,
                              ).documentsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.hospitalId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (remindersRefs)
                        await $_getPrefetchedData<
                          HospitalRow,
                          $HospitalsTable,
                          ReminderRow
                        >(
                          currentTable: table,
                          referencedTable: $$HospitalsTableReferences
                              ._remindersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$HospitalsTableReferences(
                                db,
                                table,
                                p0,
                              ).remindersRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.hospitalId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (appointmentsRefs)
                        await $_getPrefetchedData<
                          HospitalRow,
                          $HospitalsTable,
                          AppointmentRow
                        >(
                          currentTable: table,
                          referencedTable: $$HospitalsTableReferences
                              ._appointmentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$HospitalsTableReferences(
                                db,
                                table,
                                p0,
                              ).appointmentsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.hospitalId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$HospitalsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HospitalsTable,
      HospitalRow,
      $$HospitalsTableFilterComposer,
      $$HospitalsTableOrderingComposer,
      $$HospitalsTableAnnotationComposer,
      $$HospitalsTableCreateCompanionBuilder,
      $$HospitalsTableUpdateCompanionBuilder,
      (HospitalRow, $$HospitalsTableReferences),
      HospitalRow,
      PrefetchHooks Function({
        bool hospitalVisitsRefs,
        bool documentsRefs,
        bool remindersRefs,
        bool appointmentsRefs,
      })
    >;
typedef $$HospitalVisitsTableCreateCompanionBuilder =
    HospitalVisitsCompanion Function({
      Value<int> id,
      required int personId,
      Value<int?> hospitalId,
      Value<DateTime?> visitDate,
      Value<String?> notes,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });
typedef $$HospitalVisitsTableUpdateCompanionBuilder =
    HospitalVisitsCompanion Function({
      Value<int> id,
      Value<int> personId,
      Value<int?> hospitalId,
      Value<DateTime?> visitDate,
      Value<String?> notes,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });

final class $$HospitalVisitsTableReferences
    extends
        BaseReferences<_$AppDatabase, $HospitalVisitsTable, HospitalVisitRow> {
  $$HospitalVisitsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PeopleTable _personIdTable(_$AppDatabase db) =>
      db.people.createAlias('hospital_visits__person_id__people__id');

  $$PeopleTableProcessedTableManager get personId {
    final $_column = $_itemColumn<int>('person_id')!;

    final manager = $$PeopleTableTableManager(
      $_db,
      $_db.people,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_personIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $HospitalsTable _hospitalIdTable(_$AppDatabase db) =>
      db.hospitals.createAlias('hospital_visits__hospital_id__hospitals__id');

  $$HospitalsTableProcessedTableManager? get hospitalId {
    final $_column = $_itemColumn<int>('hospital_id');
    if ($_column == null) return null;
    final manager = $$HospitalsTableTableManager(
      $_db,
      $_db.hospitals,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_hospitalIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$DocumentsTable, List<DocumentRow>>
  _documentsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.documents,
    aliasName: 'hospital_visits__id__documents__hospital_visit_id',
  );

  $$DocumentsTableProcessedTableManager get documentsRefs {
    final manager = $$DocumentsTableTableManager(
      $_db,
      $_db.documents,
    ).filter((f) => f.hospitalVisitId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_documentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AppointmentsTable, List<AppointmentRow>>
  _appointmentsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.appointments,
    aliasName: 'hospital_visits__id__appointments__hospital_visit_id',
  );

  $$AppointmentsTableProcessedTableManager get appointmentsRefs {
    final manager = $$AppointmentsTableTableManager(
      $_db,
      $_db.appointments,
    ).filter((f) => f.hospitalVisitId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_appointmentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$HospitalVisitsTableFilterComposer
    extends Composer<_$AppDatabase, $HospitalVisitsTable> {
  $$HospitalVisitsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get visitDate => $composableBuilder(
    column: $table.visitDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$PeopleTableFilterComposer get personId {
    final $$PeopleTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableFilterComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalsTableFilterComposer get hospitalId {
    final $$HospitalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalId,
      referencedTable: $db.hospitals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalsTableFilterComposer(
            $db: $db,
            $table: $db.hospitals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> documentsRefs(
    Expression<bool> Function($$DocumentsTableFilterComposer f) f,
  ) {
    final $$DocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.hospitalVisitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableFilterComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> appointmentsRefs(
    Expression<bool> Function($$AppointmentsTableFilterComposer f) f,
  ) {
    final $$AppointmentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.appointments,
      getReferencedColumn: (t) => t.hospitalVisitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AppointmentsTableFilterComposer(
            $db: $db,
            $table: $db.appointments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$HospitalVisitsTableOrderingComposer
    extends Composer<_$AppDatabase, $HospitalVisitsTable> {
  $$HospitalVisitsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get visitDate => $composableBuilder(
    column: $table.visitDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$PeopleTableOrderingComposer get personId {
    final $$PeopleTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableOrderingComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalsTableOrderingComposer get hospitalId {
    final $$HospitalsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalId,
      referencedTable: $db.hospitals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalsTableOrderingComposer(
            $db: $db,
            $table: $db.hospitals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$HospitalVisitsTableAnnotationComposer
    extends Composer<_$AppDatabase, $HospitalVisitsTable> {
  $$HospitalVisitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get visitDate =>
      $composableBuilder(column: $table.visitDate, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$PeopleTableAnnotationComposer get personId {
    final $$PeopleTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableAnnotationComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalsTableAnnotationComposer get hospitalId {
    final $$HospitalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalId,
      referencedTable: $db.hospitals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalsTableAnnotationComposer(
            $db: $db,
            $table: $db.hospitals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> documentsRefs<T extends Object>(
    Expression<T> Function($$DocumentsTableAnnotationComposer a) f,
  ) {
    final $$DocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.hospitalVisitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> appointmentsRefs<T extends Object>(
    Expression<T> Function($$AppointmentsTableAnnotationComposer a) f,
  ) {
    final $$AppointmentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.appointments,
      getReferencedColumn: (t) => t.hospitalVisitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AppointmentsTableAnnotationComposer(
            $db: $db,
            $table: $db.appointments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$HospitalVisitsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HospitalVisitsTable,
          HospitalVisitRow,
          $$HospitalVisitsTableFilterComposer,
          $$HospitalVisitsTableOrderingComposer,
          $$HospitalVisitsTableAnnotationComposer,
          $$HospitalVisitsTableCreateCompanionBuilder,
          $$HospitalVisitsTableUpdateCompanionBuilder,
          (HospitalVisitRow, $$HospitalVisitsTableReferences),
          HospitalVisitRow,
          PrefetchHooks Function({
            bool personId,
            bool hospitalId,
            bool documentsRefs,
            bool appointmentsRefs,
          })
        > {
  $$HospitalVisitsTableTableManager(
    _$AppDatabase db,
    $HospitalVisitsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HospitalVisitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HospitalVisitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HospitalVisitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> personId = const Value.absent(),
                Value<int?> hospitalId = const Value.absent(),
                Value<DateTime?> visitDate = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => HospitalVisitsCompanion(
                id: id,
                personId: personId,
                hospitalId: hospitalId,
                visitDate: visitDate,
                notes: notes,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int personId,
                Value<int?> hospitalId = const Value.absent(),
                Value<DateTime?> visitDate = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => HospitalVisitsCompanion.insert(
                id: id,
                personId: personId,
                hospitalId: hospitalId,
                visitDate: visitDate,
                notes: notes,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$HospitalVisitsTable, HospitalVisitRow>(table),
                  $$HospitalVisitsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                personId = false,
                hospitalId = false,
                documentsRefs = false,
                appointmentsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (documentsRefs) db.documents,
                    if (appointmentsRefs) db.appointments,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (personId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.personId,
                            referencedTable: $$HospitalVisitsTableReferences
                                ._personIdTable(db),
                            referencedColumn: $$HospitalVisitsTableReferences
                                ._personIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (hospitalId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.hospitalId,
                            referencedTable: $$HospitalVisitsTableReferences
                                ._hospitalIdTable(db),
                            referencedColumn: $$HospitalVisitsTableReferences
                                ._hospitalIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (documentsRefs)
                        await $_getPrefetchedData<
                          HospitalVisitRow,
                          $HospitalVisitsTable,
                          DocumentRow
                        >(
                          currentTable: table,
                          referencedTable: $$HospitalVisitsTableReferences
                              ._documentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$HospitalVisitsTableReferences(
                                db,
                                table,
                                p0,
                              ).documentsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.hospitalVisitId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (appointmentsRefs)
                        await $_getPrefetchedData<
                          HospitalVisitRow,
                          $HospitalVisitsTable,
                          AppointmentRow
                        >(
                          currentTable: table,
                          referencedTable: $$HospitalVisitsTableReferences
                              ._appointmentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$HospitalVisitsTableReferences(
                                db,
                                table,
                                p0,
                              ).appointmentsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.hospitalVisitId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$HospitalVisitsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HospitalVisitsTable,
      HospitalVisitRow,
      $$HospitalVisitsTableFilterComposer,
      $$HospitalVisitsTableOrderingComposer,
      $$HospitalVisitsTableAnnotationComposer,
      $$HospitalVisitsTableCreateCompanionBuilder,
      $$HospitalVisitsTableUpdateCompanionBuilder,
      (HospitalVisitRow, $$HospitalVisitsTableReferences),
      HospitalVisitRow,
      PrefetchHooks Function({
        bool personId,
        bool hospitalId,
        bool documentsRefs,
        bool appointmentsRefs,
      })
    >;
typedef $$DocumentsTableCreateCompanionBuilder = DocumentsCompanion Function({
  Value<int> id,
  required String documentType,
  required String title,
  Value<DateTime?> documentDate,
  Value<String?> doctor,
  Value<String?> hospital,
  required String filePath,
  required String fileKind,
  Value<DateTime> createdAt,
  Value<String?> patientName,
  Value<String?> department,
  Value<String?> diagnosis,
  Value<String?> notes,
  Value<DateTime?> followUpDate,
  Value<String?> followUpInstructions,
  Value<String?> testsOrdered,
  Value<String?> extractedText,
  Value<String?> extractionSource,
  Value<String?> contentHash,
  Value<String?> extractionEngine,
  Value<String?> patientAge,
  Value<String?> patientSex,
  Value<String?> facilityLocation,
  Value<DateTime?> reportDate,
  Value<String?> patientIdNumber,
  Value<String?> visitId,
  Value<String?> doctorRole,
  Value<String?> doctorSourceLabel,
  Value<int?> personId,
  Value<String?> followUpTime,
  Value<String?> followUpKind,
  Value<int?> followUpIntervalValue,
  Value<String?> followUpIntervalUnit,
  Value<int?> hospitalId,
  Value<int?> hospitalVisitId,
  Value<String?> documentDateKind,
  Value<String?> verificationStatus,
  Value<DateTime?> verifiedAt,
});
typedef $$DocumentsTableUpdateCompanionBuilder = DocumentsCompanion Function({
  Value<int> id,
  Value<String> documentType,
  Value<String> title,
  Value<DateTime?> documentDate,
  Value<String?> doctor,
  Value<String?> hospital,
  Value<String> filePath,
  Value<String> fileKind,
  Value<DateTime> createdAt,
  Value<String?> patientName,
  Value<String?> department,
  Value<String?> diagnosis,
  Value<String?> notes,
  Value<DateTime?> followUpDate,
  Value<String?> followUpInstructions,
  Value<String?> testsOrdered,
  Value<String?> extractedText,
  Value<String?> extractionSource,
  Value<String?> contentHash,
  Value<String?> extractionEngine,
  Value<String?> patientAge,
  Value<String?> patientSex,
  Value<String?> facilityLocation,
  Value<DateTime?> reportDate,
  Value<String?> patientIdNumber,
  Value<String?> visitId,
  Value<String?> doctorRole,
  Value<String?> doctorSourceLabel,
  Value<int?> personId,
  Value<String?> followUpTime,
  Value<String?> followUpKind,
  Value<int?> followUpIntervalValue,
  Value<String?> followUpIntervalUnit,
  Value<int?> hospitalId,
  Value<int?> hospitalVisitId,
  Value<String?> documentDateKind,
  Value<String?> verificationStatus,
  Value<DateTime?> verifiedAt,
});

final class $$DocumentsTableReferences
    extends BaseReferences<_$AppDatabase, $DocumentsTable, DocumentRow> {
  $$DocumentsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PeopleTable _personIdTable(_$AppDatabase db) =>
      db.people.createAlias('documents__person_id__people__id');

  $$PeopleTableProcessedTableManager? get personId {
    final $_column = $_itemColumn<int>('person_id');
    if ($_column == null) return null;
    final manager = $$PeopleTableTableManager(
      $_db,
      $_db.people,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_personIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $HospitalsTable _hospitalIdTable(_$AppDatabase db) =>
      db.hospitals.createAlias('documents__hospital_id__hospitals__id');

  $$HospitalsTableProcessedTableManager? get hospitalId {
    final $_column = $_itemColumn<int>('hospital_id');
    if ($_column == null) return null;
    final manager = $$HospitalsTableTableManager(
      $_db,
      $_db.hospitals,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_hospitalIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $HospitalVisitsTable _hospitalVisitIdTable(_$AppDatabase db) => db
      .hospitalVisits
      .createAlias('documents__hospital_visit_id__hospital_visits__id');

  $$HospitalVisitsTableProcessedTableManager? get hospitalVisitId {
    final $_column = $_itemColumn<int>('hospital_visit_id');
    if ($_column == null) return null;
    final manager = $$HospitalVisitsTableTableManager(
      $_db,
      $_db.hospitalVisits,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_hospitalVisitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ReferenceSectionsTable, List<ReferenceSectionRow>>
  _referenceSectionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.referenceSections,
        aliasName: 'documents__id__reference_sections__document_id',
      );

  $$ReferenceSectionsTableProcessedTableManager get referenceSectionsRefs {
    final manager = $$ReferenceSectionsTableTableManager(
      $_db,
      $_db.referenceSections,
    ).filter((f) => f.documentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _referenceSectionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LabResultsTable, List<LabResultRow>>
  _labResultsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.labResults,
    aliasName: 'documents__id__lab_results__document_id',
  );

  $$LabResultsTableProcessedTableManager get labResultsRefs {
    final manager = $$LabResultsTableTableManager(
      $_db,
      $_db.labResults,
    ).filter((f) => f.documentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_labResultsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MedicinesTable, List<MedicineRow>>
  _medicinesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.medicines,
    aliasName: 'documents__id__medicines__document_id',
  );

  $$MedicinesTableProcessedTableManager get medicinesRefs {
    final manager = $$MedicinesTableTableManager(
      $_db,
      $_db.medicines,
    ).filter((f) => f.documentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_medicinesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ImagingReportsTable, List<ImagingReportRow>>
  _imagingReportsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.imagingReports,
    aliasName: 'documents__id__imaging_reports__document_id',
  );

  $$ImagingReportsTableProcessedTableManager get imagingReportsRefs {
    final manager = $$ImagingReportsTableTableManager(
      $_db,
      $_db.imagingReports,
    ).filter((f) => f.documentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_imagingReportsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MedicalBillsTable, List<MedicalBillRow>>
  _medicalBillsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.medicalBills,
    aliasName: 'documents__id__medical_bills__document_id',
  );

  $$MedicalBillsTableProcessedTableManager get medicalBillsRefs {
    final manager = $$MedicalBillsTableTableManager(
      $_db,
      $_db.medicalBills,
    ).filter((f) => f.documentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_medicalBillsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$BillItemsTable, List<BillItemRow>>
  _billItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.billItems,
    aliasName: 'documents__id__bill_items__document_id',
  );

  $$BillItemsTableProcessedTableManager get billItemsRefs {
    final manager = $$BillItemsTableTableManager(
      $_db,
      $_db.billItems,
    ).filter((f) => f.documentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_billItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$DischargeDetailsTable, List<DischargeDetailsRow>>
  _dischargeDetailsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.dischargeDetails,
    aliasName: 'documents__id__discharge_details__document_id',
  );

  $$DischargeDetailsTableProcessedTableManager get dischargeDetailsRefs {
    final manager = $$DischargeDetailsTableTableManager(
      $_db,
      $_db.dischargeDetails,
    ).filter((f) => f.documentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _dischargeDetailsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$DischargeItemsTable, List<DischargeItemRow>>
  _dischargeItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.dischargeItems,
    aliasName: 'documents__id__discharge_items__document_id',
  );

  $$DischargeItemsTableProcessedTableManager get dischargeItemsRefs {
    final manager = $$DischargeItemsTableTableManager(
      $_db,
      $_db.dischargeItems,
    ).filter((f) => f.documentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_dischargeItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MedicationPlansTable, List<MedicationPlanRow>>
  _medicationPlansRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.medicationPlans,
    aliasName: 'documents__id__medication_plans__document_id',
  );

  $$MedicationPlansTableProcessedTableManager get medicationPlansRefs {
    final manager = $$MedicationPlansTableTableManager(
      $_db,
      $_db.medicationPlans,
    ).filter((f) => f.documentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _medicationPlansRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RemindersTable, List<ReminderRow>>
  _remindersRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.reminders,
    aliasName: 'documents__id__reminders__document_id',
  );

  $$RemindersTableProcessedTableManager get remindersRefs {
    final manager = $$RemindersTableTableManager(
      $_db,
      $_db.reminders,
    ).filter((f) => f.documentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_remindersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AppointmentsTable, List<AppointmentRow>>
  _appointmentsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.appointments,
    aliasName: 'documents__id__appointments__source_document_id',
  );

  $$AppointmentsTableProcessedTableManager get appointmentsRefs {
    final manager = $$AppointmentsTableTableManager(
      $_db,
      $_db.appointments,
    ).filter((f) => f.sourceDocumentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_appointmentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$DocumentPagesTable, List<DocumentPageRow>>
  _documentPagesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.documentPages,
    aliasName: 'documents__id__document_pages__document_id',
  );

  $$DocumentPagesTableProcessedTableManager get documentPagesRefs {
    final manager = $$DocumentPagesTableTableManager(
      $_db,
      $_db.documentPages,
    ).filter((f) => f.documentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_documentPagesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$FieldReviewsTable, List<FieldReviewRow>>
  _fieldReviewsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.fieldReviews,
    aliasName: 'documents__id__field_reviews__document_id',
  );

  $$FieldReviewsTableProcessedTableManager get fieldReviewsRefs {
    final manager = $$FieldReviewsTableTableManager(
      $_db,
      $_db.fieldReviews,
    ).filter((f) => f.documentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_fieldReviewsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PageVerificationsTable, List<PageVerificationRow>>
  _pageVerificationsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.pageVerifications,
        aliasName: 'documents__id__page_verifications__document_id',
      );

  $$PageVerificationsTableProcessedTableManager get pageVerificationsRefs {
    final manager = $$PageVerificationsTableTableManager(
      $_db,
      $_db.pageVerifications,
    ).filter((f) => f.documentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _pageVerificationsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DocumentsTableFilterComposer
    extends Composer<_$AppDatabase, $DocumentsTable> {
  $$DocumentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get documentType => $composableBuilder(
    column: $table.documentType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get documentDate => $composableBuilder(
    column: $table.documentDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get doctor => $composableBuilder(
    column: $table.doctor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hospital => $composableBuilder(
    column: $table.hospital,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileKind => $composableBuilder(
    column: $table.fileKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get patientName => $composableBuilder(
    column: $table.patientName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get department => $composableBuilder(
    column: $table.department,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get diagnosis => $composableBuilder(
    column: $table.diagnosis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get followUpDate => $composableBuilder(
    column: $table.followUpDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get followUpInstructions => $composableBuilder(
    column: $table.followUpInstructions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get testsOrdered => $composableBuilder(
    column: $table.testsOrdered,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get extractedText => $composableBuilder(
    column: $table.extractedText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get extractionSource => $composableBuilder(
    column: $table.extractionSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get extractionEngine => $composableBuilder(
    column: $table.extractionEngine,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get patientAge => $composableBuilder(
    column: $table.patientAge,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get patientSex => $composableBuilder(
    column: $table.patientSex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get facilityLocation => $composableBuilder(
    column: $table.facilityLocation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get reportDate => $composableBuilder(
    column: $table.reportDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get patientIdNumber => $composableBuilder(
    column: $table.patientIdNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get visitId => $composableBuilder(
    column: $table.visitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get doctorRole => $composableBuilder(
    column: $table.doctorRole,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get doctorSourceLabel => $composableBuilder(
    column: $table.doctorSourceLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get followUpTime => $composableBuilder(
    column: $table.followUpTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get followUpKind => $composableBuilder(
    column: $table.followUpKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get followUpIntervalValue => $composableBuilder(
    column: $table.followUpIntervalValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get followUpIntervalUnit => $composableBuilder(
    column: $table.followUpIntervalUnit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get documentDateKind => $composableBuilder(
    column: $table.documentDateKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get verificationStatus => $composableBuilder(
    column: $table.verificationStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get verifiedAt => $composableBuilder(
    column: $table.verifiedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$PeopleTableFilterComposer get personId {
    final $$PeopleTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableFilterComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalsTableFilterComposer get hospitalId {
    final $$HospitalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalId,
      referencedTable: $db.hospitals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalsTableFilterComposer(
            $db: $db,
            $table: $db.hospitals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalVisitsTableFilterComposer get hospitalVisitId {
    final $$HospitalVisitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalVisitId,
      referencedTable: $db.hospitalVisits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalVisitsTableFilterComposer(
            $db: $db,
            $table: $db.hospitalVisits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> referenceSectionsRefs(
    Expression<bool> Function($$ReferenceSectionsTableFilterComposer f) f,
  ) {
    final $$ReferenceSectionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.referenceSections,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReferenceSectionsTableFilterComposer(
            $db: $db,
            $table: $db.referenceSections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> labResultsRefs(
    Expression<bool> Function($$LabResultsTableFilterComposer f) f,
  ) {
    final $$LabResultsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.labResults,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LabResultsTableFilterComposer(
            $db: $db,
            $table: $db.labResults,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> medicinesRefs(
    Expression<bool> Function($$MedicinesTableFilterComposer f) f,
  ) {
    final $$MedicinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.medicines,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicinesTableFilterComposer(
            $db: $db,
            $table: $db.medicines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> imagingReportsRefs(
    Expression<bool> Function($$ImagingReportsTableFilterComposer f) f,
  ) {
    final $$ImagingReportsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.imagingReports,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImagingReportsTableFilterComposer(
            $db: $db,
            $table: $db.imagingReports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> medicalBillsRefs(
    Expression<bool> Function($$MedicalBillsTableFilterComposer f) f,
  ) {
    final $$MedicalBillsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.medicalBills,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicalBillsTableFilterComposer(
            $db: $db,
            $table: $db.medicalBills,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> billItemsRefs(
    Expression<bool> Function($$BillItemsTableFilterComposer f) f,
  ) {
    final $$BillItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.billItems,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BillItemsTableFilterComposer(
            $db: $db,
            $table: $db.billItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> dischargeDetailsRefs(
    Expression<bool> Function($$DischargeDetailsTableFilterComposer f) f,
  ) {
    final $$DischargeDetailsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dischargeDetails,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DischargeDetailsTableFilterComposer(
            $db: $db,
            $table: $db.dischargeDetails,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> dischargeItemsRefs(
    Expression<bool> Function($$DischargeItemsTableFilterComposer f) f,
  ) {
    final $$DischargeItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dischargeItems,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DischargeItemsTableFilterComposer(
            $db: $db,
            $table: $db.dischargeItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> medicationPlansRefs(
    Expression<bool> Function($$MedicationPlansTableFilterComposer f) f,
  ) {
    final $$MedicationPlansTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.medicationPlans,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicationPlansTableFilterComposer(
            $db: $db,
            $table: $db.medicationPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> remindersRefs(
    Expression<bool> Function($$RemindersTableFilterComposer f) f,
  ) {
    final $$RemindersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reminders,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RemindersTableFilterComposer(
            $db: $db,
            $table: $db.reminders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> appointmentsRefs(
    Expression<bool> Function($$AppointmentsTableFilterComposer f) f,
  ) {
    final $$AppointmentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.appointments,
      getReferencedColumn: (t) => t.sourceDocumentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AppointmentsTableFilterComposer(
            $db: $db,
            $table: $db.appointments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> documentPagesRefs(
    Expression<bool> Function($$DocumentPagesTableFilterComposer f) f,
  ) {
    final $$DocumentPagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.documentPages,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentPagesTableFilterComposer(
            $db: $db,
            $table: $db.documentPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> fieldReviewsRefs(
    Expression<bool> Function($$FieldReviewsTableFilterComposer f) f,
  ) {
    final $$FieldReviewsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.fieldReviews,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FieldReviewsTableFilterComposer(
            $db: $db,
            $table: $db.fieldReviews,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> pageVerificationsRefs(
    Expression<bool> Function($$PageVerificationsTableFilterComposer f) f,
  ) {
    final $$PageVerificationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pageVerifications,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PageVerificationsTableFilterComposer(
            $db: $db,
            $table: $db.pageVerifications,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DocumentsTableOrderingComposer
    extends Composer<_$AppDatabase, $DocumentsTable> {
  $$DocumentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get documentType => $composableBuilder(
    column: $table.documentType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get documentDate => $composableBuilder(
    column: $table.documentDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get doctor => $composableBuilder(
    column: $table.doctor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hospital => $composableBuilder(
    column: $table.hospital,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileKind => $composableBuilder(
    column: $table.fileKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get patientName => $composableBuilder(
    column: $table.patientName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get department => $composableBuilder(
    column: $table.department,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get diagnosis => $composableBuilder(
    column: $table.diagnosis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get followUpDate => $composableBuilder(
    column: $table.followUpDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get followUpInstructions => $composableBuilder(
    column: $table.followUpInstructions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get testsOrdered => $composableBuilder(
    column: $table.testsOrdered,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get extractedText => $composableBuilder(
    column: $table.extractedText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get extractionSource => $composableBuilder(
    column: $table.extractionSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get extractionEngine => $composableBuilder(
    column: $table.extractionEngine,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get patientAge => $composableBuilder(
    column: $table.patientAge,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get patientSex => $composableBuilder(
    column: $table.patientSex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get facilityLocation => $composableBuilder(
    column: $table.facilityLocation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get reportDate => $composableBuilder(
    column: $table.reportDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get patientIdNumber => $composableBuilder(
    column: $table.patientIdNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get visitId => $composableBuilder(
    column: $table.visitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get doctorRole => $composableBuilder(
    column: $table.doctorRole,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get doctorSourceLabel => $composableBuilder(
    column: $table.doctorSourceLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get followUpTime => $composableBuilder(
    column: $table.followUpTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get followUpKind => $composableBuilder(
    column: $table.followUpKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get followUpIntervalValue => $composableBuilder(
    column: $table.followUpIntervalValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get followUpIntervalUnit => $composableBuilder(
    column: $table.followUpIntervalUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get documentDateKind => $composableBuilder(
    column: $table.documentDateKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verificationStatus => $composableBuilder(
    column: $table.verificationStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get verifiedAt => $composableBuilder(
    column: $table.verifiedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$PeopleTableOrderingComposer get personId {
    final $$PeopleTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableOrderingComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalsTableOrderingComposer get hospitalId {
    final $$HospitalsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalId,
      referencedTable: $db.hospitals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalsTableOrderingComposer(
            $db: $db,
            $table: $db.hospitals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalVisitsTableOrderingComposer get hospitalVisitId {
    final $$HospitalVisitsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalVisitId,
      referencedTable: $db.hospitalVisits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalVisitsTableOrderingComposer(
            $db: $db,
            $table: $db.hospitalVisits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DocumentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DocumentsTable> {
  $$DocumentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get documentType => $composableBuilder(
    column: $table.documentType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<DateTime> get documentDate => $composableBuilder(
    column: $table.documentDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get doctor =>
      $composableBuilder(column: $table.doctor, builder: (column) => column);

  GeneratedColumn<String> get hospital =>
      $composableBuilder(column: $table.hospital, builder: (column) => column);

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<String> get fileKind =>
      $composableBuilder(column: $table.fileKind, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get patientName => $composableBuilder(
    column: $table.patientName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get department => $composableBuilder(
    column: $table.department,
    builder: (column) => column,
  );

  GeneratedColumn<String> get diagnosis =>
      $composableBuilder(column: $table.diagnosis, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get followUpDate => $composableBuilder(
    column: $table.followUpDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get followUpInstructions => $composableBuilder(
    column: $table.followUpInstructions,
    builder: (column) => column,
  );

  GeneratedColumn<String> get testsOrdered => $composableBuilder(
    column: $table.testsOrdered,
    builder: (column) => column,
  );

  GeneratedColumn<String> get extractedText => $composableBuilder(
    column: $table.extractedText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get extractionSource => $composableBuilder(
    column: $table.extractionSource,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => column,
  );

  GeneratedColumn<String> get extractionEngine => $composableBuilder(
    column: $table.extractionEngine,
    builder: (column) => column,
  );

  GeneratedColumn<String> get patientAge => $composableBuilder(
    column: $table.patientAge,
    builder: (column) => column,
  );

  GeneratedColumn<String> get patientSex => $composableBuilder(
    column: $table.patientSex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get facilityLocation => $composableBuilder(
    column: $table.facilityLocation,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get reportDate => $composableBuilder(
    column: $table.reportDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get patientIdNumber => $composableBuilder(
    column: $table.patientIdNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get visitId =>
      $composableBuilder(column: $table.visitId, builder: (column) => column);

  GeneratedColumn<String> get doctorRole => $composableBuilder(
    column: $table.doctorRole,
    builder: (column) => column,
  );

  GeneratedColumn<String> get doctorSourceLabel => $composableBuilder(
    column: $table.doctorSourceLabel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get followUpTime => $composableBuilder(
    column: $table.followUpTime,
    builder: (column) => column,
  );

  GeneratedColumn<String> get followUpKind => $composableBuilder(
    column: $table.followUpKind,
    builder: (column) => column,
  );

  GeneratedColumn<int> get followUpIntervalValue => $composableBuilder(
    column: $table.followUpIntervalValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get followUpIntervalUnit => $composableBuilder(
    column: $table.followUpIntervalUnit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get documentDateKind => $composableBuilder(
    column: $table.documentDateKind,
    builder: (column) => column,
  );

  GeneratedColumn<String> get verificationStatus => $composableBuilder(
    column: $table.verificationStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get verifiedAt => $composableBuilder(
    column: $table.verifiedAt,
    builder: (column) => column,
  );

  $$PeopleTableAnnotationComposer get personId {
    final $$PeopleTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableAnnotationComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalsTableAnnotationComposer get hospitalId {
    final $$HospitalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalId,
      referencedTable: $db.hospitals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalsTableAnnotationComposer(
            $db: $db,
            $table: $db.hospitals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalVisitsTableAnnotationComposer get hospitalVisitId {
    final $$HospitalVisitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalVisitId,
      referencedTable: $db.hospitalVisits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalVisitsTableAnnotationComposer(
            $db: $db,
            $table: $db.hospitalVisits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> referenceSectionsRefs<T extends Object>(
    Expression<T> Function($$ReferenceSectionsTableAnnotationComposer a) f,
  ) {
    final $$ReferenceSectionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.referenceSections,
          getReferencedColumn: (t) => t.documentId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ReferenceSectionsTableAnnotationComposer(
                $db: $db,
                $table: $db.referenceSections,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> labResultsRefs<T extends Object>(
    Expression<T> Function($$LabResultsTableAnnotationComposer a) f,
  ) {
    final $$LabResultsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.labResults,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LabResultsTableAnnotationComposer(
            $db: $db,
            $table: $db.labResults,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> medicinesRefs<T extends Object>(
    Expression<T> Function($$MedicinesTableAnnotationComposer a) f,
  ) {
    final $$MedicinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.medicines,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicinesTableAnnotationComposer(
            $db: $db,
            $table: $db.medicines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> imagingReportsRefs<T extends Object>(
    Expression<T> Function($$ImagingReportsTableAnnotationComposer a) f,
  ) {
    final $$ImagingReportsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.imagingReports,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImagingReportsTableAnnotationComposer(
            $db: $db,
            $table: $db.imagingReports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> medicalBillsRefs<T extends Object>(
    Expression<T> Function($$MedicalBillsTableAnnotationComposer a) f,
  ) {
    final $$MedicalBillsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.medicalBills,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicalBillsTableAnnotationComposer(
            $db: $db,
            $table: $db.medicalBills,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> billItemsRefs<T extends Object>(
    Expression<T> Function($$BillItemsTableAnnotationComposer a) f,
  ) {
    final $$BillItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.billItems,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BillItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.billItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> dischargeDetailsRefs<T extends Object>(
    Expression<T> Function($$DischargeDetailsTableAnnotationComposer a) f,
  ) {
    final $$DischargeDetailsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dischargeDetails,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DischargeDetailsTableAnnotationComposer(
            $db: $db,
            $table: $db.dischargeDetails,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> dischargeItemsRefs<T extends Object>(
    Expression<T> Function($$DischargeItemsTableAnnotationComposer a) f,
  ) {
    final $$DischargeItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dischargeItems,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DischargeItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.dischargeItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> medicationPlansRefs<T extends Object>(
    Expression<T> Function($$MedicationPlansTableAnnotationComposer a) f,
  ) {
    final $$MedicationPlansTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.medicationPlans,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicationPlansTableAnnotationComposer(
            $db: $db,
            $table: $db.medicationPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> remindersRefs<T extends Object>(
    Expression<T> Function($$RemindersTableAnnotationComposer a) f,
  ) {
    final $$RemindersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reminders,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RemindersTableAnnotationComposer(
            $db: $db,
            $table: $db.reminders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> appointmentsRefs<T extends Object>(
    Expression<T> Function($$AppointmentsTableAnnotationComposer a) f,
  ) {
    final $$AppointmentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.appointments,
      getReferencedColumn: (t) => t.sourceDocumentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AppointmentsTableAnnotationComposer(
            $db: $db,
            $table: $db.appointments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> documentPagesRefs<T extends Object>(
    Expression<T> Function($$DocumentPagesTableAnnotationComposer a) f,
  ) {
    final $$DocumentPagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.documentPages,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentPagesTableAnnotationComposer(
            $db: $db,
            $table: $db.documentPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> fieldReviewsRefs<T extends Object>(
    Expression<T> Function($$FieldReviewsTableAnnotationComposer a) f,
  ) {
    final $$FieldReviewsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.fieldReviews,
      getReferencedColumn: (t) => t.documentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FieldReviewsTableAnnotationComposer(
            $db: $db,
            $table: $db.fieldReviews,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> pageVerificationsRefs<T extends Object>(
    Expression<T> Function($$PageVerificationsTableAnnotationComposer a) f,
  ) {
    final $$PageVerificationsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.pageVerifications,
          getReferencedColumn: (t) => t.documentId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$PageVerificationsTableAnnotationComposer(
                $db: $db,
                $table: $db.pageVerifications,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$DocumentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DocumentsTable,
          DocumentRow,
          $$DocumentsTableFilterComposer,
          $$DocumentsTableOrderingComposer,
          $$DocumentsTableAnnotationComposer,
          $$DocumentsTableCreateCompanionBuilder,
          $$DocumentsTableUpdateCompanionBuilder,
          (DocumentRow, $$DocumentsTableReferences),
          DocumentRow,
          PrefetchHooks Function({
            bool personId,
            bool hospitalId,
            bool hospitalVisitId,
            bool referenceSectionsRefs,
            bool labResultsRefs,
            bool medicinesRefs,
            bool imagingReportsRefs,
            bool medicalBillsRefs,
            bool billItemsRefs,
            bool dischargeDetailsRefs,
            bool dischargeItemsRefs,
            bool medicationPlansRefs,
            bool remindersRefs,
            bool appointmentsRefs,
            bool documentPagesRefs,
            bool fieldReviewsRefs,
            bool pageVerificationsRefs,
          })
        > {
  $$DocumentsTableTableManager(_$AppDatabase db, $DocumentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DocumentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DocumentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DocumentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> documentType = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<DateTime?> documentDate = const Value.absent(),
                Value<String?> doctor = const Value.absent(),
                Value<String?> hospital = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<String> fileKind = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> patientName = const Value.absent(),
                Value<String?> department = const Value.absent(),
                Value<String?> diagnosis = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime?> followUpDate = const Value.absent(),
                Value<String?> followUpInstructions = const Value.absent(),
                Value<String?> testsOrdered = const Value.absent(),
                Value<String?> extractedText = const Value.absent(),
                Value<String?> extractionSource = const Value.absent(),
                Value<String?> contentHash = const Value.absent(),
                Value<String?> extractionEngine = const Value.absent(),
                Value<String?> patientAge = const Value.absent(),
                Value<String?> patientSex = const Value.absent(),
                Value<String?> facilityLocation = const Value.absent(),
                Value<DateTime?> reportDate = const Value.absent(),
                Value<String?> patientIdNumber = const Value.absent(),
                Value<String?> visitId = const Value.absent(),
                Value<String?> doctorRole = const Value.absent(),
                Value<String?> doctorSourceLabel = const Value.absent(),
                Value<int?> personId = const Value.absent(),
                Value<String?> followUpTime = const Value.absent(),
                Value<String?> followUpKind = const Value.absent(),
                Value<int?> followUpIntervalValue = const Value.absent(),
                Value<String?> followUpIntervalUnit = const Value.absent(),
                Value<int?> hospitalId = const Value.absent(),
                Value<int?> hospitalVisitId = const Value.absent(),
                Value<String?> documentDateKind = const Value.absent(),
                Value<String?> verificationStatus = const Value.absent(),
                Value<DateTime?> verifiedAt = const Value.absent(),
              }) => DocumentsCompanion(
                id: id,
                documentType: documentType,
                title: title,
                documentDate: documentDate,
                doctor: doctor,
                hospital: hospital,
                filePath: filePath,
                fileKind: fileKind,
                createdAt: createdAt,
                patientName: patientName,
                department: department,
                diagnosis: diagnosis,
                notes: notes,
                followUpDate: followUpDate,
                followUpInstructions: followUpInstructions,
                testsOrdered: testsOrdered,
                extractedText: extractedText,
                extractionSource: extractionSource,
                contentHash: contentHash,
                extractionEngine: extractionEngine,
                patientAge: patientAge,
                patientSex: patientSex,
                facilityLocation: facilityLocation,
                reportDate: reportDate,
                patientIdNumber: patientIdNumber,
                visitId: visitId,
                doctorRole: doctorRole,
                doctorSourceLabel: doctorSourceLabel,
                personId: personId,
                followUpTime: followUpTime,
                followUpKind: followUpKind,
                followUpIntervalValue: followUpIntervalValue,
                followUpIntervalUnit: followUpIntervalUnit,
                hospitalId: hospitalId,
                hospitalVisitId: hospitalVisitId,
                documentDateKind: documentDateKind,
                verificationStatus: verificationStatus,
                verifiedAt: verifiedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String documentType,
                required String title,
                Value<DateTime?> documentDate = const Value.absent(),
                Value<String?> doctor = const Value.absent(),
                Value<String?> hospital = const Value.absent(),
                required String filePath,
                required String fileKind,
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> patientName = const Value.absent(),
                Value<String?> department = const Value.absent(),
                Value<String?> diagnosis = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime?> followUpDate = const Value.absent(),
                Value<String?> followUpInstructions = const Value.absent(),
                Value<String?> testsOrdered = const Value.absent(),
                Value<String?> extractedText = const Value.absent(),
                Value<String?> extractionSource = const Value.absent(),
                Value<String?> contentHash = const Value.absent(),
                Value<String?> extractionEngine = const Value.absent(),
                Value<String?> patientAge = const Value.absent(),
                Value<String?> patientSex = const Value.absent(),
                Value<String?> facilityLocation = const Value.absent(),
                Value<DateTime?> reportDate = const Value.absent(),
                Value<String?> patientIdNumber = const Value.absent(),
                Value<String?> visitId = const Value.absent(),
                Value<String?> doctorRole = const Value.absent(),
                Value<String?> doctorSourceLabel = const Value.absent(),
                Value<int?> personId = const Value.absent(),
                Value<String?> followUpTime = const Value.absent(),
                Value<String?> followUpKind = const Value.absent(),
                Value<int?> followUpIntervalValue = const Value.absent(),
                Value<String?> followUpIntervalUnit = const Value.absent(),
                Value<int?> hospitalId = const Value.absent(),
                Value<int?> hospitalVisitId = const Value.absent(),
                Value<String?> documentDateKind = const Value.absent(),
                Value<String?> verificationStatus = const Value.absent(),
                Value<DateTime?> verifiedAt = const Value.absent(),
              }) => DocumentsCompanion.insert(
                id: id,
                documentType: documentType,
                title: title,
                documentDate: documentDate,
                doctor: doctor,
                hospital: hospital,
                filePath: filePath,
                fileKind: fileKind,
                createdAt: createdAt,
                patientName: patientName,
                department: department,
                diagnosis: diagnosis,
                notes: notes,
                followUpDate: followUpDate,
                followUpInstructions: followUpInstructions,
                testsOrdered: testsOrdered,
                extractedText: extractedText,
                extractionSource: extractionSource,
                contentHash: contentHash,
                extractionEngine: extractionEngine,
                patientAge: patientAge,
                patientSex: patientSex,
                facilityLocation: facilityLocation,
                reportDate: reportDate,
                patientIdNumber: patientIdNumber,
                visitId: visitId,
                doctorRole: doctorRole,
                doctorSourceLabel: doctorSourceLabel,
                personId: personId,
                followUpTime: followUpTime,
                followUpKind: followUpKind,
                followUpIntervalValue: followUpIntervalValue,
                followUpIntervalUnit: followUpIntervalUnit,
                hospitalId: hospitalId,
                hospitalVisitId: hospitalVisitId,
                documentDateKind: documentDateKind,
                verificationStatus: verificationStatus,
                verifiedAt: verifiedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DocumentsTable, DocumentRow>(table),
                  $$DocumentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                personId = false,
                hospitalId = false,
                hospitalVisitId = false,
                referenceSectionsRefs = false,
                labResultsRefs = false,
                medicinesRefs = false,
                imagingReportsRefs = false,
                medicalBillsRefs = false,
                billItemsRefs = false,
                dischargeDetailsRefs = false,
                dischargeItemsRefs = false,
                medicationPlansRefs = false,
                remindersRefs = false,
                appointmentsRefs = false,
                documentPagesRefs = false,
                fieldReviewsRefs = false,
                pageVerificationsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (referenceSectionsRefs) db.referenceSections,
                    if (labResultsRefs) db.labResults,
                    if (medicinesRefs) db.medicines,
                    if (imagingReportsRefs) db.imagingReports,
                    if (medicalBillsRefs) db.medicalBills,
                    if (billItemsRefs) db.billItems,
                    if (dischargeDetailsRefs) db.dischargeDetails,
                    if (dischargeItemsRefs) db.dischargeItems,
                    if (medicationPlansRefs) db.medicationPlans,
                    if (remindersRefs) db.reminders,
                    if (appointmentsRefs) db.appointments,
                    if (documentPagesRefs) db.documentPages,
                    if (fieldReviewsRefs) db.fieldReviews,
                    if (pageVerificationsRefs) db.pageVerifications,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (personId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.personId,
                            referencedTable: $$DocumentsTableReferences
                                ._personIdTable(db),
                            referencedColumn: $$DocumentsTableReferences
                                ._personIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (hospitalId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.hospitalId,
                            referencedTable: $$DocumentsTableReferences
                                ._hospitalIdTable(db),
                            referencedColumn: $$DocumentsTableReferences
                                ._hospitalIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (hospitalVisitId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.hospitalVisitId,
                            referencedTable: $$DocumentsTableReferences
                                ._hospitalVisitIdTable(db),
                            referencedColumn: $$DocumentsTableReferences
                                ._hospitalVisitIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (referenceSectionsRefs)
                        await $_getPrefetchedData<
                          DocumentRow,
                          $DocumentsTable,
                          ReferenceSectionRow
                        >(
                          currentTable: table,
                          referencedTable: $$DocumentsTableReferences
                              ._referenceSectionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DocumentsTableReferences(
                                db,
                                table,
                                p0,
                              ).referenceSectionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.documentId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (labResultsRefs)
                        await $_getPrefetchedData<
                          DocumentRow,
                          $DocumentsTable,
                          LabResultRow
                        >(
                          currentTable: table,
                          referencedTable: $$DocumentsTableReferences
                              ._labResultsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DocumentsTableReferences(
                                db,
                                table,
                                p0,
                              ).labResultsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.documentId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (medicinesRefs)
                        await $_getPrefetchedData<
                          DocumentRow,
                          $DocumentsTable,
                          MedicineRow
                        >(
                          currentTable: table,
                          referencedTable: $$DocumentsTableReferences
                              ._medicinesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DocumentsTableReferences(
                                db,
                                table,
                                p0,
                              ).medicinesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.documentId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (imagingReportsRefs)
                        await $_getPrefetchedData<
                          DocumentRow,
                          $DocumentsTable,
                          ImagingReportRow
                        >(
                          currentTable: table,
                          referencedTable: $$DocumentsTableReferences
                              ._imagingReportsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DocumentsTableReferences(
                                db,
                                table,
                                p0,
                              ).imagingReportsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.documentId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (medicalBillsRefs)
                        await $_getPrefetchedData<
                          DocumentRow,
                          $DocumentsTable,
                          MedicalBillRow
                        >(
                          currentTable: table,
                          referencedTable: $$DocumentsTableReferences
                              ._medicalBillsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DocumentsTableReferences(
                                db,
                                table,
                                p0,
                              ).medicalBillsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.documentId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (billItemsRefs)
                        await $_getPrefetchedData<
                          DocumentRow,
                          $DocumentsTable,
                          BillItemRow
                        >(
                          currentTable: table,
                          referencedTable: $$DocumentsTableReferences
                              ._billItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DocumentsTableReferences(
                                db,
                                table,
                                p0,
                              ).billItemsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.documentId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (dischargeDetailsRefs)
                        await $_getPrefetchedData<
                          DocumentRow,
                          $DocumentsTable,
                          DischargeDetailsRow
                        >(
                          currentTable: table,
                          referencedTable: $$DocumentsTableReferences
                              ._dischargeDetailsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DocumentsTableReferences(
                                db,
                                table,
                                p0,
                              ).dischargeDetailsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.documentId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (dischargeItemsRefs)
                        await $_getPrefetchedData<
                          DocumentRow,
                          $DocumentsTable,
                          DischargeItemRow
                        >(
                          currentTable: table,
                          referencedTable: $$DocumentsTableReferences
                              ._dischargeItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DocumentsTableReferences(
                                db,
                                table,
                                p0,
                              ).dischargeItemsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.documentId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (medicationPlansRefs)
                        await $_getPrefetchedData<
                          DocumentRow,
                          $DocumentsTable,
                          MedicationPlanRow
                        >(
                          currentTable: table,
                          referencedTable: $$DocumentsTableReferences
                              ._medicationPlansRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DocumentsTableReferences(
                                db,
                                table,
                                p0,
                              ).medicationPlansRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.documentId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (remindersRefs)
                        await $_getPrefetchedData<
                          DocumentRow,
                          $DocumentsTable,
                          ReminderRow
                        >(
                          currentTable: table,
                          referencedTable: $$DocumentsTableReferences
                              ._remindersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DocumentsTableReferences(
                                db,
                                table,
                                p0,
                              ).remindersRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.documentId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (appointmentsRefs)
                        await $_getPrefetchedData<
                          DocumentRow,
                          $DocumentsTable,
                          AppointmentRow
                        >(
                          currentTable: table,
                          referencedTable: $$DocumentsTableReferences
                              ._appointmentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DocumentsTableReferences(
                                db,
                                table,
                                p0,
                              ).appointmentsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.sourceDocumentId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (documentPagesRefs)
                        await $_getPrefetchedData<
                          DocumentRow,
                          $DocumentsTable,
                          DocumentPageRow
                        >(
                          currentTable: table,
                          referencedTable: $$DocumentsTableReferences
                              ._documentPagesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DocumentsTableReferences(
                                db,
                                table,
                                p0,
                              ).documentPagesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.documentId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (fieldReviewsRefs)
                        await $_getPrefetchedData<
                          DocumentRow,
                          $DocumentsTable,
                          FieldReviewRow
                        >(
                          currentTable: table,
                          referencedTable: $$DocumentsTableReferences
                              ._fieldReviewsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DocumentsTableReferences(
                                db,
                                table,
                                p0,
                              ).fieldReviewsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.documentId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (pageVerificationsRefs)
                        await $_getPrefetchedData<
                          DocumentRow,
                          $DocumentsTable,
                          PageVerificationRow
                        >(
                          currentTable: table,
                          referencedTable: $$DocumentsTableReferences
                              ._pageVerificationsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DocumentsTableReferences(
                                db,
                                table,
                                p0,
                              ).pageVerificationsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.documentId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$DocumentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DocumentsTable,
      DocumentRow,
      $$DocumentsTableFilterComposer,
      $$DocumentsTableOrderingComposer,
      $$DocumentsTableAnnotationComposer,
      $$DocumentsTableCreateCompanionBuilder,
      $$DocumentsTableUpdateCompanionBuilder,
      (DocumentRow, $$DocumentsTableReferences),
      DocumentRow,
      PrefetchHooks Function({
        bool personId,
        bool hospitalId,
        bool hospitalVisitId,
        bool referenceSectionsRefs,
        bool labResultsRefs,
        bool medicinesRefs,
        bool imagingReportsRefs,
        bool medicalBillsRefs,
        bool billItemsRefs,
        bool dischargeDetailsRefs,
        bool dischargeItemsRefs,
        bool medicationPlansRefs,
        bool remindersRefs,
        bool appointmentsRefs,
        bool documentPagesRefs,
        bool fieldReviewsRefs,
        bool pageVerificationsRefs,
      })
    >;
typedef $$ReferenceSectionsTableCreateCompanionBuilder =
    ReferenceSectionsCompanion Function({
      Value<int> id,
      required int documentId,
      required int position,
      Value<String> kind,
      Value<String?> title,
      required String body,
      Value<int?> page,
      Value<int?> firstLine,
    });
typedef $$ReferenceSectionsTableUpdateCompanionBuilder =
    ReferenceSectionsCompanion Function({
      Value<int> id,
      Value<int> documentId,
      Value<int> position,
      Value<String> kind,
      Value<String?> title,
      Value<String> body,
      Value<int?> page,
      Value<int?> firstLine,
    });

final class $$ReferenceSectionsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ReferenceSectionsTable,
          ReferenceSectionRow
        > {
  $$ReferenceSectionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $DocumentsTable _documentIdTable(_$AppDatabase db) => db.documents
      .createAlias('reference_sections__document_id__documents__id');

  $$DocumentsTableProcessedTableManager get documentId {
    final $_column = $_itemColumn<int>('document_id')!;

    final manager = $$DocumentsTableTableManager(
      $_db,
      $_db.documents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_documentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ReferenceSectionsTableFilterComposer
    extends Composer<_$AppDatabase, $ReferenceSectionsTable> {
  $$ReferenceSectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get firstLine => $composableBuilder(
    column: $table.firstLine,
    builder: (column) => ColumnFilters(column),
  );

  $$DocumentsTableFilterComposer get documentId {
    final $$DocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableFilterComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReferenceSectionsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReferenceSectionsTable> {
  $$ReferenceSectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get firstLine => $composableBuilder(
    column: $table.firstLine,
    builder: (column) => ColumnOrderings(column),
  );

  $$DocumentsTableOrderingComposer get documentId {
    final $$DocumentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableOrderingComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReferenceSectionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReferenceSectionsTable> {
  $$ReferenceSectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<int> get page =>
      $composableBuilder(column: $table.page, builder: (column) => column);

  GeneratedColumn<int> get firstLine =>
      $composableBuilder(column: $table.firstLine, builder: (column) => column);

  $$DocumentsTableAnnotationComposer get documentId {
    final $$DocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReferenceSectionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReferenceSectionsTable,
          ReferenceSectionRow,
          $$ReferenceSectionsTableFilterComposer,
          $$ReferenceSectionsTableOrderingComposer,
          $$ReferenceSectionsTableAnnotationComposer,
          $$ReferenceSectionsTableCreateCompanionBuilder,
          $$ReferenceSectionsTableUpdateCompanionBuilder,
          (ReferenceSectionRow, $$ReferenceSectionsTableReferences),
          ReferenceSectionRow,
          PrefetchHooks Function({bool documentId})
        > {
  $$ReferenceSectionsTableTableManager(
    _$AppDatabase db,
    $ReferenceSectionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReferenceSectionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReferenceSectionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReferenceSectionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> documentId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<int?> page = const Value.absent(),
                Value<int?> firstLine = const Value.absent(),
              }) => ReferenceSectionsCompanion(
                id: id,
                documentId: documentId,
                position: position,
                kind: kind,
                title: title,
                body: body,
                page: page,
                firstLine: firstLine,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int documentId,
                required int position,
                Value<String> kind = const Value.absent(),
                Value<String?> title = const Value.absent(),
                required String body,
                Value<int?> page = const Value.absent(),
                Value<int?> firstLine = const Value.absent(),
              }) => ReferenceSectionsCompanion.insert(
                id: id,
                documentId: documentId,
                position: position,
                kind: kind,
                title: title,
                body: body,
                page: page,
                firstLine: firstLine,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReferenceSectionsTable, ReferenceSectionRow>(
                    table,
                  ),
                  $$ReferenceSectionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({documentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (documentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.documentId,
                        referencedTable: $$ReferenceSectionsTableReferences
                            ._documentIdTable(db),
                        referencedColumn: $$ReferenceSectionsTableReferences
                            ._documentIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ReferenceSectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReferenceSectionsTable,
      ReferenceSectionRow,
      $$ReferenceSectionsTableFilterComposer,
      $$ReferenceSectionsTableOrderingComposer,
      $$ReferenceSectionsTableAnnotationComposer,
      $$ReferenceSectionsTableCreateCompanionBuilder,
      $$ReferenceSectionsTableUpdateCompanionBuilder,
      (ReferenceSectionRow, $$ReferenceSectionsTableReferences),
      ReferenceSectionRow,
      PrefetchHooks Function({bool documentId})
    >;
typedef $$LabResultsTableCreateCompanionBuilder = LabResultsCompanion Function({
  Value<int> id,
  required int documentId,
  required int position,
  required String testName,
  Value<String?> value,
  Value<String?> unit,
  Value<String?> referenceRange,
  Value<String?> flag,
  Value<String?> method,
  Value<int?> page,
  Value<bool> approved,
});
typedef $$LabResultsTableUpdateCompanionBuilder = LabResultsCompanion Function({
  Value<int> id,
  Value<int> documentId,
  Value<int> position,
  Value<String> testName,
  Value<String?> value,
  Value<String?> unit,
  Value<String?> referenceRange,
  Value<String?> flag,
  Value<String?> method,
  Value<int?> page,
  Value<bool> approved,
});

final class $$LabResultsTableReferences
    extends BaseReferences<_$AppDatabase, $LabResultsTable, LabResultRow> {
  $$LabResultsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DocumentsTable _documentIdTable(_$AppDatabase db) =>
      db.documents.createAlias('lab_results__document_id__documents__id');

  $$DocumentsTableProcessedTableManager get documentId {
    final $_column = $_itemColumn<int>('document_id')!;

    final manager = $$DocumentsTableTableManager(
      $_db,
      $_db.documents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_documentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LabResultsTableFilterComposer
    extends Composer<_$AppDatabase, $LabResultsTable> {
  $$LabResultsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get testName => $composableBuilder(
    column: $table.testName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get referenceRange => $composableBuilder(
    column: $table.referenceRange,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flag => $composableBuilder(
    column: $table.flag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get approved => $composableBuilder(
    column: $table.approved,
    builder: (column) => ColumnFilters(column),
  );

  $$DocumentsTableFilterComposer get documentId {
    final $$DocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableFilterComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LabResultsTableOrderingComposer
    extends Composer<_$AppDatabase, $LabResultsTable> {
  $$LabResultsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get testName => $composableBuilder(
    column: $table.testName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get referenceRange => $composableBuilder(
    column: $table.referenceRange,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flag => $composableBuilder(
    column: $table.flag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get approved => $composableBuilder(
    column: $table.approved,
    builder: (column) => ColumnOrderings(column),
  );

  $$DocumentsTableOrderingComposer get documentId {
    final $$DocumentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableOrderingComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LabResultsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LabResultsTable> {
  $$LabResultsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get testName =>
      $composableBuilder(column: $table.testName, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<String> get referenceRange => $composableBuilder(
    column: $table.referenceRange,
    builder: (column) => column,
  );

  GeneratedColumn<String> get flag =>
      $composableBuilder(column: $table.flag, builder: (column) => column);

  GeneratedColumn<String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => column);

  GeneratedColumn<int> get page =>
      $composableBuilder(column: $table.page, builder: (column) => column);

  GeneratedColumn<bool> get approved =>
      $composableBuilder(column: $table.approved, builder: (column) => column);

  $$DocumentsTableAnnotationComposer get documentId {
    final $$DocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LabResultsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LabResultsTable,
          LabResultRow,
          $$LabResultsTableFilterComposer,
          $$LabResultsTableOrderingComposer,
          $$LabResultsTableAnnotationComposer,
          $$LabResultsTableCreateCompanionBuilder,
          $$LabResultsTableUpdateCompanionBuilder,
          (LabResultRow, $$LabResultsTableReferences),
          LabResultRow,
          PrefetchHooks Function({bool documentId})
        > {
  $$LabResultsTableTableManager(_$AppDatabase db, $LabResultsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LabResultsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LabResultsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LabResultsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> documentId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> testName = const Value.absent(),
                Value<String?> value = const Value.absent(),
                Value<String?> unit = const Value.absent(),
                Value<String?> referenceRange = const Value.absent(),
                Value<String?> flag = const Value.absent(),
                Value<String?> method = const Value.absent(),
                Value<int?> page = const Value.absent(),
                Value<bool> approved = const Value.absent(),
              }) => LabResultsCompanion(
                id: id,
                documentId: documentId,
                position: position,
                testName: testName,
                value: value,
                unit: unit,
                referenceRange: referenceRange,
                flag: flag,
                method: method,
                page: page,
                approved: approved,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int documentId,
                required int position,
                required String testName,
                Value<String?> value = const Value.absent(),
                Value<String?> unit = const Value.absent(),
                Value<String?> referenceRange = const Value.absent(),
                Value<String?> flag = const Value.absent(),
                Value<String?> method = const Value.absent(),
                Value<int?> page = const Value.absent(),
                Value<bool> approved = const Value.absent(),
              }) => LabResultsCompanion.insert(
                id: id,
                documentId: documentId,
                position: position,
                testName: testName,
                value: value,
                unit: unit,
                referenceRange: referenceRange,
                flag: flag,
                method: method,
                page: page,
                approved: approved,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LabResultsTable, LabResultRow>(table),
                  $$LabResultsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({documentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (documentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.documentId,
                        referencedTable: $$LabResultsTableReferences
                            ._documentIdTable(db),
                        referencedColumn: $$LabResultsTableReferences
                            ._documentIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LabResultsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LabResultsTable,
      LabResultRow,
      $$LabResultsTableFilterComposer,
      $$LabResultsTableOrderingComposer,
      $$LabResultsTableAnnotationComposer,
      $$LabResultsTableCreateCompanionBuilder,
      $$LabResultsTableUpdateCompanionBuilder,
      (LabResultRow, $$LabResultsTableReferences),
      LabResultRow,
      PrefetchHooks Function({bool documentId})
    >;
typedef $$MedicinesTableCreateCompanionBuilder = MedicinesCompanion Function({
  Value<int> id,
  required int documentId,
  required int position,
  required String name,
  Value<String?> dosage,
  Value<String?> frequency,
  Value<String?> duration,
  Value<String?> instructions,
  Value<int?> page,
  Value<String?> route,
});
typedef $$MedicinesTableUpdateCompanionBuilder = MedicinesCompanion Function({
  Value<int> id,
  Value<int> documentId,
  Value<int> position,
  Value<String> name,
  Value<String?> dosage,
  Value<String?> frequency,
  Value<String?> duration,
  Value<String?> instructions,
  Value<int?> page,
  Value<String?> route,
});

final class $$MedicinesTableReferences
    extends BaseReferences<_$AppDatabase, $MedicinesTable, MedicineRow> {
  $$MedicinesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DocumentsTable _documentIdTable(_$AppDatabase db) =>
      db.documents.createAlias('medicines__document_id__documents__id');

  $$DocumentsTableProcessedTableManager get documentId {
    final $_column = $_itemColumn<int>('document_id')!;

    final manager = $$DocumentsTableTableManager(
      $_db,
      $_db.documents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_documentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MedicinesTableFilterComposer
    extends Composer<_$AppDatabase, $MedicinesTable> {
  $$MedicinesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dosage => $composableBuilder(
    column: $table.dosage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get duration => $composableBuilder(
    column: $table.duration,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get route => $composableBuilder(
    column: $table.route,
    builder: (column) => ColumnFilters(column),
  );

  $$DocumentsTableFilterComposer get documentId {
    final $$DocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableFilterComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MedicinesTableOrderingComposer
    extends Composer<_$AppDatabase, $MedicinesTable> {
  $$MedicinesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dosage => $composableBuilder(
    column: $table.dosage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get duration => $composableBuilder(
    column: $table.duration,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get route => $composableBuilder(
    column: $table.route,
    builder: (column) => ColumnOrderings(column),
  );

  $$DocumentsTableOrderingComposer get documentId {
    final $$DocumentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableOrderingComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MedicinesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MedicinesTable> {
  $$MedicinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get dosage =>
      $composableBuilder(column: $table.dosage, builder: (column) => column);

  GeneratedColumn<String> get frequency =>
      $composableBuilder(column: $table.frequency, builder: (column) => column);

  GeneratedColumn<String> get duration =>
      $composableBuilder(column: $table.duration, builder: (column) => column);

  GeneratedColumn<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => column,
  );

  GeneratedColumn<int> get page =>
      $composableBuilder(column: $table.page, builder: (column) => column);

  GeneratedColumn<String> get route =>
      $composableBuilder(column: $table.route, builder: (column) => column);

  $$DocumentsTableAnnotationComposer get documentId {
    final $$DocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MedicinesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MedicinesTable,
          MedicineRow,
          $$MedicinesTableFilterComposer,
          $$MedicinesTableOrderingComposer,
          $$MedicinesTableAnnotationComposer,
          $$MedicinesTableCreateCompanionBuilder,
          $$MedicinesTableUpdateCompanionBuilder,
          (MedicineRow, $$MedicinesTableReferences),
          MedicineRow,
          PrefetchHooks Function({bool documentId})
        > {
  $$MedicinesTableTableManager(_$AppDatabase db, $MedicinesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MedicinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MedicinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MedicinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> documentId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> dosage = const Value.absent(),
                Value<String?> frequency = const Value.absent(),
                Value<String?> duration = const Value.absent(),
                Value<String?> instructions = const Value.absent(),
                Value<int?> page = const Value.absent(),
                Value<String?> route = const Value.absent(),
              }) => MedicinesCompanion(
                id: id,
                documentId: documentId,
                position: position,
                name: name,
                dosage: dosage,
                frequency: frequency,
                duration: duration,
                instructions: instructions,
                page: page,
                route: route,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int documentId,
                required int position,
                required String name,
                Value<String?> dosage = const Value.absent(),
                Value<String?> frequency = const Value.absent(),
                Value<String?> duration = const Value.absent(),
                Value<String?> instructions = const Value.absent(),
                Value<int?> page = const Value.absent(),
                Value<String?> route = const Value.absent(),
              }) => MedicinesCompanion.insert(
                id: id,
                documentId: documentId,
                position: position,
                name: name,
                dosage: dosage,
                frequency: frequency,
                duration: duration,
                instructions: instructions,
                page: page,
                route: route,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MedicinesTable, MedicineRow>(table),
                  $$MedicinesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({documentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (documentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.documentId,
                        referencedTable: $$MedicinesTableReferences
                            ._documentIdTable(db),
                        referencedColumn: $$MedicinesTableReferences
                            ._documentIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MedicinesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MedicinesTable,
      MedicineRow,
      $$MedicinesTableFilterComposer,
      $$MedicinesTableOrderingComposer,
      $$MedicinesTableAnnotationComposer,
      $$MedicinesTableCreateCompanionBuilder,
      $$MedicinesTableUpdateCompanionBuilder,
      (MedicineRow, $$MedicinesTableReferences),
      MedicineRow,
      PrefetchHooks Function({bool documentId})
    >;
typedef $$ImagingReportsTableCreateCompanionBuilder =
    ImagingReportsCompanion Function({
      Value<int> documentId,
      Value<String?> scanType,
      Value<String?> bodyPart,
      Value<String?> findings,
      Value<String?> impression,
    });
typedef $$ImagingReportsTableUpdateCompanionBuilder =
    ImagingReportsCompanion Function({
      Value<int> documentId,
      Value<String?> scanType,
      Value<String?> bodyPart,
      Value<String?> findings,
      Value<String?> impression,
    });

final class $$ImagingReportsTableReferences
    extends
        BaseReferences<_$AppDatabase, $ImagingReportsTable, ImagingReportRow> {
  $$ImagingReportsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $DocumentsTable _documentIdTable(_$AppDatabase db) =>
      db.documents.createAlias('imaging_reports__document_id__documents__id');

  $$DocumentsTableProcessedTableManager get documentId {
    final $_column = $_itemColumn<int>('document_id')!;

    final manager = $$DocumentsTableTableManager(
      $_db,
      $_db.documents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_documentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ImagingReportsTableFilterComposer
    extends Composer<_$AppDatabase, $ImagingReportsTable> {
  $$ImagingReportsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scanType => $composableBuilder(
    column: $table.scanType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bodyPart => $composableBuilder(
    column: $table.bodyPart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get findings => $composableBuilder(
    column: $table.findings,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get impression => $composableBuilder(
    column: $table.impression,
    builder: (column) => ColumnFilters(column),
  );

  $$DocumentsTableFilterComposer get documentId {
    final $$DocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableFilterComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ImagingReportsTableOrderingComposer
    extends Composer<_$AppDatabase, $ImagingReportsTable> {
  $$ImagingReportsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scanType => $composableBuilder(
    column: $table.scanType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bodyPart => $composableBuilder(
    column: $table.bodyPart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get findings => $composableBuilder(
    column: $table.findings,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get impression => $composableBuilder(
    column: $table.impression,
    builder: (column) => ColumnOrderings(column),
  );

  $$DocumentsTableOrderingComposer get documentId {
    final $$DocumentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableOrderingComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ImagingReportsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ImagingReportsTable> {
  $$ImagingReportsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scanType =>
      $composableBuilder(column: $table.scanType, builder: (column) => column);

  GeneratedColumn<String> get bodyPart =>
      $composableBuilder(column: $table.bodyPart, builder: (column) => column);

  GeneratedColumn<String> get findings =>
      $composableBuilder(column: $table.findings, builder: (column) => column);

  GeneratedColumn<String> get impression => $composableBuilder(
    column: $table.impression,
    builder: (column) => column,
  );

  $$DocumentsTableAnnotationComposer get documentId {
    final $$DocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ImagingReportsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ImagingReportsTable,
          ImagingReportRow,
          $$ImagingReportsTableFilterComposer,
          $$ImagingReportsTableOrderingComposer,
          $$ImagingReportsTableAnnotationComposer,
          $$ImagingReportsTableCreateCompanionBuilder,
          $$ImagingReportsTableUpdateCompanionBuilder,
          (ImagingReportRow, $$ImagingReportsTableReferences),
          ImagingReportRow,
          PrefetchHooks Function({bool documentId})
        > {
  $$ImagingReportsTableTableManager(
    _$AppDatabase db,
    $ImagingReportsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ImagingReportsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ImagingReportsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ImagingReportsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> documentId = const Value.absent(),
                Value<String?> scanType = const Value.absent(),
                Value<String?> bodyPart = const Value.absent(),
                Value<String?> findings = const Value.absent(),
                Value<String?> impression = const Value.absent(),
              }) => ImagingReportsCompanion(
                documentId: documentId,
                scanType: scanType,
                bodyPart: bodyPart,
                findings: findings,
                impression: impression,
              ),
          createCompanionCallback:
              ({
                Value<int> documentId = const Value.absent(),
                Value<String?> scanType = const Value.absent(),
                Value<String?> bodyPart = const Value.absent(),
                Value<String?> findings = const Value.absent(),
                Value<String?> impression = const Value.absent(),
              }) => ImagingReportsCompanion.insert(
                documentId: documentId,
                scanType: scanType,
                bodyPart: bodyPart,
                findings: findings,
                impression: impression,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ImagingReportsTable, ImagingReportRow>(table),
                  $$ImagingReportsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({documentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (documentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.documentId,
                        referencedTable: $$ImagingReportsTableReferences
                            ._documentIdTable(db),
                        referencedColumn: $$ImagingReportsTableReferences
                            ._documentIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ImagingReportsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ImagingReportsTable,
      ImagingReportRow,
      $$ImagingReportsTableFilterComposer,
      $$ImagingReportsTableOrderingComposer,
      $$ImagingReportsTableAnnotationComposer,
      $$ImagingReportsTableCreateCompanionBuilder,
      $$ImagingReportsTableUpdateCompanionBuilder,
      (ImagingReportRow, $$ImagingReportsTableReferences),
      ImagingReportRow,
      PrefetchHooks Function({bool documentId})
    >;
typedef $$MedicalBillsTableCreateCompanionBuilder =
    MedicalBillsCompanion Function({
      Value<int> documentId,
      Value<String?> billNumber,
      Value<String?> totalAmount,
    });
typedef $$MedicalBillsTableUpdateCompanionBuilder =
    MedicalBillsCompanion Function({
      Value<int> documentId,
      Value<String?> billNumber,
      Value<String?> totalAmount,
    });

final class $$MedicalBillsTableReferences
    extends BaseReferences<_$AppDatabase, $MedicalBillsTable, MedicalBillRow> {
  $$MedicalBillsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DocumentsTable _documentIdTable(_$AppDatabase db) =>
      db.documents.createAlias('medical_bills__document_id__documents__id');

  $$DocumentsTableProcessedTableManager get documentId {
    final $_column = $_itemColumn<int>('document_id')!;

    final manager = $$DocumentsTableTableManager(
      $_db,
      $_db.documents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_documentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MedicalBillsTableFilterComposer
    extends Composer<_$AppDatabase, $MedicalBillsTable> {
  $$MedicalBillsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get billNumber => $composableBuilder(
    column: $table.billNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get totalAmount => $composableBuilder(
    column: $table.totalAmount,
    builder: (column) => ColumnFilters(column),
  );

  $$DocumentsTableFilterComposer get documentId {
    final $$DocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableFilterComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MedicalBillsTableOrderingComposer
    extends Composer<_$AppDatabase, $MedicalBillsTable> {
  $$MedicalBillsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get billNumber => $composableBuilder(
    column: $table.billNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get totalAmount => $composableBuilder(
    column: $table.totalAmount,
    builder: (column) => ColumnOrderings(column),
  );

  $$DocumentsTableOrderingComposer get documentId {
    final $$DocumentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableOrderingComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MedicalBillsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MedicalBillsTable> {
  $$MedicalBillsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get billNumber => $composableBuilder(
    column: $table.billNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get totalAmount => $composableBuilder(
    column: $table.totalAmount,
    builder: (column) => column,
  );

  $$DocumentsTableAnnotationComposer get documentId {
    final $$DocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MedicalBillsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MedicalBillsTable,
          MedicalBillRow,
          $$MedicalBillsTableFilterComposer,
          $$MedicalBillsTableOrderingComposer,
          $$MedicalBillsTableAnnotationComposer,
          $$MedicalBillsTableCreateCompanionBuilder,
          $$MedicalBillsTableUpdateCompanionBuilder,
          (MedicalBillRow, $$MedicalBillsTableReferences),
          MedicalBillRow,
          PrefetchHooks Function({bool documentId})
        > {
  $$MedicalBillsTableTableManager(_$AppDatabase db, $MedicalBillsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MedicalBillsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MedicalBillsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MedicalBillsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> documentId = const Value.absent(),
                Value<String?> billNumber = const Value.absent(),
                Value<String?> totalAmount = const Value.absent(),
              }) => MedicalBillsCompanion(
                documentId: documentId,
                billNumber: billNumber,
                totalAmount: totalAmount,
              ),
          createCompanionCallback:
              ({
                Value<int> documentId = const Value.absent(),
                Value<String?> billNumber = const Value.absent(),
                Value<String?> totalAmount = const Value.absent(),
              }) => MedicalBillsCompanion.insert(
                documentId: documentId,
                billNumber: billNumber,
                totalAmount: totalAmount,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MedicalBillsTable, MedicalBillRow>(table),
                  $$MedicalBillsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({documentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (documentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.documentId,
                        referencedTable: $$MedicalBillsTableReferences
                            ._documentIdTable(db),
                        referencedColumn: $$MedicalBillsTableReferences
                            ._documentIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MedicalBillsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MedicalBillsTable,
      MedicalBillRow,
      $$MedicalBillsTableFilterComposer,
      $$MedicalBillsTableOrderingComposer,
      $$MedicalBillsTableAnnotationComposer,
      $$MedicalBillsTableCreateCompanionBuilder,
      $$MedicalBillsTableUpdateCompanionBuilder,
      (MedicalBillRow, $$MedicalBillsTableReferences),
      MedicalBillRow,
      PrefetchHooks Function({bool documentId})
    >;
typedef $$BillItemsTableCreateCompanionBuilder = BillItemsCompanion Function({
  Value<int> id,
  required int documentId,
  required int position,
  required String description,
  Value<String?> amount,
});
typedef $$BillItemsTableUpdateCompanionBuilder = BillItemsCompanion Function({
  Value<int> id,
  Value<int> documentId,
  Value<int> position,
  Value<String> description,
  Value<String?> amount,
});

final class $$BillItemsTableReferences
    extends BaseReferences<_$AppDatabase, $BillItemsTable, BillItemRow> {
  $$BillItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DocumentsTable _documentIdTable(_$AppDatabase db) =>
      db.documents.createAlias('bill_items__document_id__documents__id');

  $$DocumentsTableProcessedTableManager get documentId {
    final $_column = $_itemColumn<int>('document_id')!;

    final manager = $$DocumentsTableTableManager(
      $_db,
      $_db.documents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_documentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$BillItemsTableFilterComposer
    extends Composer<_$AppDatabase, $BillItemsTable> {
  $$BillItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  $$DocumentsTableFilterComposer get documentId {
    final $$DocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableFilterComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BillItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $BillItemsTable> {
  $$BillItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  $$DocumentsTableOrderingComposer get documentId {
    final $$DocumentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableOrderingComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BillItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BillItemsTable> {
  $$BillItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  $$DocumentsTableAnnotationComposer get documentId {
    final $$DocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BillItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BillItemsTable,
          BillItemRow,
          $$BillItemsTableFilterComposer,
          $$BillItemsTableOrderingComposer,
          $$BillItemsTableAnnotationComposer,
          $$BillItemsTableCreateCompanionBuilder,
          $$BillItemsTableUpdateCompanionBuilder,
          (BillItemRow, $$BillItemsTableReferences),
          BillItemRow,
          PrefetchHooks Function({bool documentId})
        > {
  $$BillItemsTableTableManager(_$AppDatabase db, $BillItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BillItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BillItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BillItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> documentId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String?> amount = const Value.absent(),
              }) => BillItemsCompanion(
                id: id,
                documentId: documentId,
                position: position,
                description: description,
                amount: amount,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int documentId,
                required int position,
                required String description,
                Value<String?> amount = const Value.absent(),
              }) => BillItemsCompanion.insert(
                id: id,
                documentId: documentId,
                position: position,
                description: description,
                amount: amount,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BillItemsTable, BillItemRow>(table),
                  $$BillItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({documentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (documentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.documentId,
                        referencedTable: $$BillItemsTableReferences
                            ._documentIdTable(db),
                        referencedColumn: $$BillItemsTableReferences
                            ._documentIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$BillItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BillItemsTable,
      BillItemRow,
      $$BillItemsTableFilterComposer,
      $$BillItemsTableOrderingComposer,
      $$BillItemsTableAnnotationComposer,
      $$BillItemsTableCreateCompanionBuilder,
      $$BillItemsTableUpdateCompanionBuilder,
      (BillItemRow, $$BillItemsTableReferences),
      BillItemRow,
      PrefetchHooks Function({bool documentId})
    >;
typedef $$DischargeDetailsTableCreateCompanionBuilder =
    DischargeDetailsCompanion Function({
      Value<int> documentId,
      Value<DateTime?> admissionDate,
      Value<DateTime?> dischargeDate,
      Value<String?> ward,
      Value<String?> briefHistory,
      Value<String?> presentingComplaints,
      Value<String?> pastHistory,
      Value<String?> hospitalCourse,
      Value<String?> examination,
      Value<String?> vitals,
      Value<String?> dischargeCondition,
    });
typedef $$DischargeDetailsTableUpdateCompanionBuilder =
    DischargeDetailsCompanion Function({
      Value<int> documentId,
      Value<DateTime?> admissionDate,
      Value<DateTime?> dischargeDate,
      Value<String?> ward,
      Value<String?> briefHistory,
      Value<String?> presentingComplaints,
      Value<String?> pastHistory,
      Value<String?> hospitalCourse,
      Value<String?> examination,
      Value<String?> vitals,
      Value<String?> dischargeCondition,
    });

final class $$DischargeDetailsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $DischargeDetailsTable,
          DischargeDetailsRow
        > {
  $$DischargeDetailsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $DocumentsTable _documentIdTable(_$AppDatabase db) =>
      db.documents.createAlias('discharge_details__document_id__documents__id');

  $$DocumentsTableProcessedTableManager get documentId {
    final $_column = $_itemColumn<int>('document_id')!;

    final manager = $$DocumentsTableTableManager(
      $_db,
      $_db.documents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_documentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DischargeDetailsTableFilterComposer
    extends Composer<_$AppDatabase, $DischargeDetailsTable> {
  $$DischargeDetailsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get admissionDate => $composableBuilder(
    column: $table.admissionDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dischargeDate => $composableBuilder(
    column: $table.dischargeDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ward => $composableBuilder(
    column: $table.ward,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get briefHistory => $composableBuilder(
    column: $table.briefHistory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get presentingComplaints => $composableBuilder(
    column: $table.presentingComplaints,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pastHistory => $composableBuilder(
    column: $table.pastHistory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hospitalCourse => $composableBuilder(
    column: $table.hospitalCourse,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get examination => $composableBuilder(
    column: $table.examination,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vitals => $composableBuilder(
    column: $table.vitals,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dischargeCondition => $composableBuilder(
    column: $table.dischargeCondition,
    builder: (column) => ColumnFilters(column),
  );

  $$DocumentsTableFilterComposer get documentId {
    final $$DocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableFilterComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DischargeDetailsTableOrderingComposer
    extends Composer<_$AppDatabase, $DischargeDetailsTable> {
  $$DischargeDetailsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get admissionDate => $composableBuilder(
    column: $table.admissionDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dischargeDate => $composableBuilder(
    column: $table.dischargeDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ward => $composableBuilder(
    column: $table.ward,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get briefHistory => $composableBuilder(
    column: $table.briefHistory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get presentingComplaints => $composableBuilder(
    column: $table.presentingComplaints,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pastHistory => $composableBuilder(
    column: $table.pastHistory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hospitalCourse => $composableBuilder(
    column: $table.hospitalCourse,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get examination => $composableBuilder(
    column: $table.examination,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vitals => $composableBuilder(
    column: $table.vitals,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dischargeCondition => $composableBuilder(
    column: $table.dischargeCondition,
    builder: (column) => ColumnOrderings(column),
  );

  $$DocumentsTableOrderingComposer get documentId {
    final $$DocumentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableOrderingComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DischargeDetailsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DischargeDetailsTable> {
  $$DischargeDetailsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get admissionDate => $composableBuilder(
    column: $table.admissionDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get dischargeDate => $composableBuilder(
    column: $table.dischargeDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ward =>
      $composableBuilder(column: $table.ward, builder: (column) => column);

  GeneratedColumn<String> get briefHistory => $composableBuilder(
    column: $table.briefHistory,
    builder: (column) => column,
  );

  GeneratedColumn<String> get presentingComplaints => $composableBuilder(
    column: $table.presentingComplaints,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pastHistory => $composableBuilder(
    column: $table.pastHistory,
    builder: (column) => column,
  );

  GeneratedColumn<String> get hospitalCourse => $composableBuilder(
    column: $table.hospitalCourse,
    builder: (column) => column,
  );

  GeneratedColumn<String> get examination => $composableBuilder(
    column: $table.examination,
    builder: (column) => column,
  );

  GeneratedColumn<String> get vitals =>
      $composableBuilder(column: $table.vitals, builder: (column) => column);

  GeneratedColumn<String> get dischargeCondition => $composableBuilder(
    column: $table.dischargeCondition,
    builder: (column) => column,
  );

  $$DocumentsTableAnnotationComposer get documentId {
    final $$DocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DischargeDetailsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DischargeDetailsTable,
          DischargeDetailsRow,
          $$DischargeDetailsTableFilterComposer,
          $$DischargeDetailsTableOrderingComposer,
          $$DischargeDetailsTableAnnotationComposer,
          $$DischargeDetailsTableCreateCompanionBuilder,
          $$DischargeDetailsTableUpdateCompanionBuilder,
          (DischargeDetailsRow, $$DischargeDetailsTableReferences),
          DischargeDetailsRow,
          PrefetchHooks Function({bool documentId})
        > {
  $$DischargeDetailsTableTableManager(
    _$AppDatabase db,
    $DischargeDetailsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DischargeDetailsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DischargeDetailsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DischargeDetailsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> documentId = const Value.absent(),
                Value<DateTime?> admissionDate = const Value.absent(),
                Value<DateTime?> dischargeDate = const Value.absent(),
                Value<String?> ward = const Value.absent(),
                Value<String?> briefHistory = const Value.absent(),
                Value<String?> presentingComplaints = const Value.absent(),
                Value<String?> pastHistory = const Value.absent(),
                Value<String?> hospitalCourse = const Value.absent(),
                Value<String?> examination = const Value.absent(),
                Value<String?> vitals = const Value.absent(),
                Value<String?> dischargeCondition = const Value.absent(),
              }) => DischargeDetailsCompanion(
                documentId: documentId,
                admissionDate: admissionDate,
                dischargeDate: dischargeDate,
                ward: ward,
                briefHistory: briefHistory,
                presentingComplaints: presentingComplaints,
                pastHistory: pastHistory,
                hospitalCourse: hospitalCourse,
                examination: examination,
                vitals: vitals,
                dischargeCondition: dischargeCondition,
              ),
          createCompanionCallback:
              ({
                Value<int> documentId = const Value.absent(),
                Value<DateTime?> admissionDate = const Value.absent(),
                Value<DateTime?> dischargeDate = const Value.absent(),
                Value<String?> ward = const Value.absent(),
                Value<String?> briefHistory = const Value.absent(),
                Value<String?> presentingComplaints = const Value.absent(),
                Value<String?> pastHistory = const Value.absent(),
                Value<String?> hospitalCourse = const Value.absent(),
                Value<String?> examination = const Value.absent(),
                Value<String?> vitals = const Value.absent(),
                Value<String?> dischargeCondition = const Value.absent(),
              }) => DischargeDetailsCompanion.insert(
                documentId: documentId,
                admissionDate: admissionDate,
                dischargeDate: dischargeDate,
                ward: ward,
                briefHistory: briefHistory,
                presentingComplaints: presentingComplaints,
                pastHistory: pastHistory,
                hospitalCourse: hospitalCourse,
                examination: examination,
                vitals: vitals,
                dischargeCondition: dischargeCondition,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DischargeDetailsTable, DischargeDetailsRow>(
                    table,
                  ),
                  $$DischargeDetailsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({documentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (documentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.documentId,
                        referencedTable: $$DischargeDetailsTableReferences
                            ._documentIdTable(db),
                        referencedColumn: $$DischargeDetailsTableReferences
                            ._documentIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DischargeDetailsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DischargeDetailsTable,
      DischargeDetailsRow,
      $$DischargeDetailsTableFilterComposer,
      $$DischargeDetailsTableOrderingComposer,
      $$DischargeDetailsTableAnnotationComposer,
      $$DischargeDetailsTableCreateCompanionBuilder,
      $$DischargeDetailsTableUpdateCompanionBuilder,
      (DischargeDetailsRow, $$DischargeDetailsTableReferences),
      DischargeDetailsRow,
      PrefetchHooks Function({bool documentId})
    >;
typedef $$DischargeItemsTableCreateCompanionBuilder =
    DischargeItemsCompanion Function({
      Value<int> id,
      required int documentId,
      required String kind,
      required int position,
      required String itemText,
      Value<String?> detail,
      Value<DateTime?> itemDate,
      Value<String?> qualifier,
      Value<int?> page,
    });
typedef $$DischargeItemsTableUpdateCompanionBuilder =
    DischargeItemsCompanion Function({
      Value<int> id,
      Value<int> documentId,
      Value<String> kind,
      Value<int> position,
      Value<String> itemText,
      Value<String?> detail,
      Value<DateTime?> itemDate,
      Value<String?> qualifier,
      Value<int?> page,
    });

final class $$DischargeItemsTableReferences
    extends
        BaseReferences<_$AppDatabase, $DischargeItemsTable, DischargeItemRow> {
  $$DischargeItemsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $DocumentsTable _documentIdTable(_$AppDatabase db) =>
      db.documents.createAlias('discharge_items__document_id__documents__id');

  $$DocumentsTableProcessedTableManager get documentId {
    final $_column = $_itemColumn<int>('document_id')!;

    final manager = $$DocumentsTableTableManager(
      $_db,
      $_db.documents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_documentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DischargeItemsTableFilterComposer
    extends Composer<_$AppDatabase, $DischargeItemsTable> {
  $$DischargeItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemText => $composableBuilder(
    column: $table.itemText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get itemDate => $composableBuilder(
    column: $table.itemDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get qualifier => $composableBuilder(
    column: $table.qualifier,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnFilters(column),
  );

  $$DocumentsTableFilterComposer get documentId {
    final $$DocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableFilterComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DischargeItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $DischargeItemsTable> {
  $$DischargeItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemText => $composableBuilder(
    column: $table.itemText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get itemDate => $composableBuilder(
    column: $table.itemDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get qualifier => $composableBuilder(
    column: $table.qualifier,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnOrderings(column),
  );

  $$DocumentsTableOrderingComposer get documentId {
    final $$DocumentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableOrderingComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DischargeItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DischargeItemsTable> {
  $$DischargeItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get itemText =>
      $composableBuilder(column: $table.itemText, builder: (column) => column);

  GeneratedColumn<String> get detail =>
      $composableBuilder(column: $table.detail, builder: (column) => column);

  GeneratedColumn<DateTime> get itemDate =>
      $composableBuilder(column: $table.itemDate, builder: (column) => column);

  GeneratedColumn<String> get qualifier =>
      $composableBuilder(column: $table.qualifier, builder: (column) => column);

  GeneratedColumn<int> get page =>
      $composableBuilder(column: $table.page, builder: (column) => column);

  $$DocumentsTableAnnotationComposer get documentId {
    final $$DocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DischargeItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DischargeItemsTable,
          DischargeItemRow,
          $$DischargeItemsTableFilterComposer,
          $$DischargeItemsTableOrderingComposer,
          $$DischargeItemsTableAnnotationComposer,
          $$DischargeItemsTableCreateCompanionBuilder,
          $$DischargeItemsTableUpdateCompanionBuilder,
          (DischargeItemRow, $$DischargeItemsTableReferences),
          DischargeItemRow,
          PrefetchHooks Function({bool documentId})
        > {
  $$DischargeItemsTableTableManager(
    _$AppDatabase db,
    $DischargeItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DischargeItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DischargeItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DischargeItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> documentId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> itemText = const Value.absent(),
                Value<String?> detail = const Value.absent(),
                Value<DateTime?> itemDate = const Value.absent(),
                Value<String?> qualifier = const Value.absent(),
                Value<int?> page = const Value.absent(),
              }) => DischargeItemsCompanion(
                id: id,
                documentId: documentId,
                kind: kind,
                position: position,
                itemText: itemText,
                detail: detail,
                itemDate: itemDate,
                qualifier: qualifier,
                page: page,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int documentId,
                required String kind,
                required int position,
                required String itemText,
                Value<String?> detail = const Value.absent(),
                Value<DateTime?> itemDate = const Value.absent(),
                Value<String?> qualifier = const Value.absent(),
                Value<int?> page = const Value.absent(),
              }) => DischargeItemsCompanion.insert(
                id: id,
                documentId: documentId,
                kind: kind,
                position: position,
                itemText: itemText,
                detail: detail,
                itemDate: itemDate,
                qualifier: qualifier,
                page: page,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DischargeItemsTable, DischargeItemRow>(table),
                  $$DischargeItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({documentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (documentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.documentId,
                        referencedTable: $$DischargeItemsTableReferences
                            ._documentIdTable(db),
                        referencedColumn: $$DischargeItemsTableReferences
                            ._documentIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DischargeItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DischargeItemsTable,
      DischargeItemRow,
      $$DischargeItemsTableFilterComposer,
      $$DischargeItemsTableOrderingComposer,
      $$DischargeItemsTableAnnotationComposer,
      $$DischargeItemsTableCreateCompanionBuilder,
      $$DischargeItemsTableUpdateCompanionBuilder,
      (DischargeItemRow, $$DischargeItemsTableReferences),
      DischargeItemRow,
      PrefetchHooks Function({bool documentId})
    >;
typedef $$MedicationPlansTableCreateCompanionBuilder =
    MedicationPlansCompanion Function({
      Value<int> id,
      Value<int?> personId,
      Value<int?> documentId,
      required String medicineName,
      Value<String?> dosage,
      Value<String?> instructions,
      required DateTime startDate,
      Value<DateTime?> endDate,
      Value<String> times,
      Value<bool> asNeeded,
      Value<bool> active,
      Value<DateTime> createdAt,
      Value<DateTime?> doseLogFrom,
    });
typedef $$MedicationPlansTableUpdateCompanionBuilder =
    MedicationPlansCompanion Function({
      Value<int> id,
      Value<int?> personId,
      Value<int?> documentId,
      Value<String> medicineName,
      Value<String?> dosage,
      Value<String?> instructions,
      Value<DateTime> startDate,
      Value<DateTime?> endDate,
      Value<String> times,
      Value<bool> asNeeded,
      Value<bool> active,
      Value<DateTime> createdAt,
      Value<DateTime?> doseLogFrom,
    });

final class $$MedicationPlansTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $MedicationPlansTable,
          MedicationPlanRow
        > {
  $$MedicationPlansTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PeopleTable _personIdTable(_$AppDatabase db) =>
      db.people.createAlias('medication_plans__person_id__people__id');

  $$PeopleTableProcessedTableManager? get personId {
    final $_column = $_itemColumn<int>('person_id');
    if ($_column == null) return null;
    final manager = $$PeopleTableTableManager(
      $_db,
      $_db.people,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_personIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $DocumentsTable _documentIdTable(_$AppDatabase db) =>
      db.documents.createAlias('medication_plans__document_id__documents__id');

  $$DocumentsTableProcessedTableManager? get documentId {
    final $_column = $_itemColumn<int>('document_id');
    if ($_column == null) return null;
    final manager = $$DocumentsTableTableManager(
      $_db,
      $_db.documents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_documentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$DoseLogTable, List<DoseLogRow>> _doseLogRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.doseLog,
    aliasName: 'medication_plans__id__dose_log__plan_id',
  );

  $$DoseLogTableProcessedTableManager get doseLogRefs {
    final manager = $$DoseLogTableTableManager(
      $_db,
      $_db.doseLog,
    ).filter((f) => f.planId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_doseLogRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$MedicationPlansTableFilterComposer
    extends Composer<_$AppDatabase, $MedicationPlansTable> {
  $$MedicationPlansTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get medicineName => $composableBuilder(
    column: $table.medicineName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dosage => $composableBuilder(
    column: $table.dosage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get times => $composableBuilder(
    column: $table.times,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get asNeeded => $composableBuilder(
    column: $table.asNeeded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get doseLogFrom => $composableBuilder(
    column: $table.doseLogFrom,
    builder: (column) => ColumnFilters(column),
  );

  $$PeopleTableFilterComposer get personId {
    final $$PeopleTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableFilterComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DocumentsTableFilterComposer get documentId {
    final $$DocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableFilterComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> doseLogRefs(
    Expression<bool> Function($$DoseLogTableFilterComposer f) f,
  ) {
    final $$DoseLogTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.doseLog,
      getReferencedColumn: (t) => t.planId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseLogTableFilterComposer(
            $db: $db,
            $table: $db.doseLog,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MedicationPlansTableOrderingComposer
    extends Composer<_$AppDatabase, $MedicationPlansTable> {
  $$MedicationPlansTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get medicineName => $composableBuilder(
    column: $table.medicineName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dosage => $composableBuilder(
    column: $table.dosage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get times => $composableBuilder(
    column: $table.times,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get asNeeded => $composableBuilder(
    column: $table.asNeeded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get doseLogFrom => $composableBuilder(
    column: $table.doseLogFrom,
    builder: (column) => ColumnOrderings(column),
  );

  $$PeopleTableOrderingComposer get personId {
    final $$PeopleTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableOrderingComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DocumentsTableOrderingComposer get documentId {
    final $$DocumentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableOrderingComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MedicationPlansTableAnnotationComposer
    extends Composer<_$AppDatabase, $MedicationPlansTable> {
  $$MedicationPlansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get medicineName => $composableBuilder(
    column: $table.medicineName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dosage =>
      $composableBuilder(column: $table.dosage, builder: (column) => column);

  GeneratedColumn<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<DateTime> get endDate =>
      $composableBuilder(column: $table.endDate, builder: (column) => column);

  GeneratedColumn<String> get times =>
      $composableBuilder(column: $table.times, builder: (column) => column);

  GeneratedColumn<bool> get asNeeded =>
      $composableBuilder(column: $table.asNeeded, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get doseLogFrom => $composableBuilder(
    column: $table.doseLogFrom,
    builder: (column) => column,
  );

  $$PeopleTableAnnotationComposer get personId {
    final $$PeopleTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableAnnotationComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DocumentsTableAnnotationComposer get documentId {
    final $$DocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> doseLogRefs<T extends Object>(
    Expression<T> Function($$DoseLogTableAnnotationComposer a) f,
  ) {
    final $$DoseLogTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.doseLog,
      getReferencedColumn: (t) => t.planId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseLogTableAnnotationComposer(
            $db: $db,
            $table: $db.doseLog,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MedicationPlansTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MedicationPlansTable,
          MedicationPlanRow,
          $$MedicationPlansTableFilterComposer,
          $$MedicationPlansTableOrderingComposer,
          $$MedicationPlansTableAnnotationComposer,
          $$MedicationPlansTableCreateCompanionBuilder,
          $$MedicationPlansTableUpdateCompanionBuilder,
          (MedicationPlanRow, $$MedicationPlansTableReferences),
          MedicationPlanRow,
          PrefetchHooks Function({
            bool personId,
            bool documentId,
            bool doseLogRefs,
          })
        > {
  $$MedicationPlansTableTableManager(
    _$AppDatabase db,
    $MedicationPlansTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MedicationPlansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MedicationPlansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MedicationPlansTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> personId = const Value.absent(),
                Value<int?> documentId = const Value.absent(),
                Value<String> medicineName = const Value.absent(),
                Value<String?> dosage = const Value.absent(),
                Value<String?> instructions = const Value.absent(),
                Value<DateTime> startDate = const Value.absent(),
                Value<DateTime?> endDate = const Value.absent(),
                Value<String> times = const Value.absent(),
                Value<bool> asNeeded = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> doseLogFrom = const Value.absent(),
              }) => MedicationPlansCompanion(
                id: id,
                personId: personId,
                documentId: documentId,
                medicineName: medicineName,
                dosage: dosage,
                instructions: instructions,
                startDate: startDate,
                endDate: endDate,
                times: times,
                asNeeded: asNeeded,
                active: active,
                createdAt: createdAt,
                doseLogFrom: doseLogFrom,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> personId = const Value.absent(),
                Value<int?> documentId = const Value.absent(),
                required String medicineName,
                Value<String?> dosage = const Value.absent(),
                Value<String?> instructions = const Value.absent(),
                required DateTime startDate,
                Value<DateTime?> endDate = const Value.absent(),
                Value<String> times = const Value.absent(),
                Value<bool> asNeeded = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> doseLogFrom = const Value.absent(),
              }) => MedicationPlansCompanion.insert(
                id: id,
                personId: personId,
                documentId: documentId,
                medicineName: medicineName,
                dosage: dosage,
                instructions: instructions,
                startDate: startDate,
                endDate: endDate,
                times: times,
                asNeeded: asNeeded,
                active: active,
                createdAt: createdAt,
                doseLogFrom: doseLogFrom,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MedicationPlansTable, MedicationPlanRow>(table),
                  $$MedicationPlansTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({personId = false, documentId = false, doseLogRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [if (doseLogRefs) db.doseLog],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (personId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.personId,
                            referencedTable: $$MedicationPlansTableReferences
                                ._personIdTable(db),
                            referencedColumn: $$MedicationPlansTableReferences
                                ._personIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (documentId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.documentId,
                            referencedTable: $$MedicationPlansTableReferences
                                ._documentIdTable(db),
                            referencedColumn: $$MedicationPlansTableReferences
                                ._documentIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (doseLogRefs)
                        await $_getPrefetchedData<
                          MedicationPlanRow,
                          $MedicationPlansTable,
                          DoseLogRow
                        >(
                          currentTable: table,
                          referencedTable: $$MedicationPlansTableReferences
                              ._doseLogRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MedicationPlansTableReferences(
                                db,
                                table,
                                p0,
                              ).doseLogRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.planId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$MedicationPlansTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MedicationPlansTable,
      MedicationPlanRow,
      $$MedicationPlansTableFilterComposer,
      $$MedicationPlansTableOrderingComposer,
      $$MedicationPlansTableAnnotationComposer,
      $$MedicationPlansTableCreateCompanionBuilder,
      $$MedicationPlansTableUpdateCompanionBuilder,
      (MedicationPlanRow, $$MedicationPlansTableReferences),
      MedicationPlanRow,
      PrefetchHooks Function({bool personId, bool documentId, bool doseLogRefs})
    >;
typedef $$RemindersTableCreateCompanionBuilder = RemindersCompanion Function({
  Value<int> id,
  Value<int?> personId,
  Value<int?> documentId,
  required String kind,
  required String title,
  required DateTime dueAt,
  Value<bool> notify,
  Value<bool> done,
  Value<DateTime> createdAt,
  Value<String?> description,
  Value<bool> hasTime,
  Value<int?> hospitalId,
  Value<DateTime?> snoozedUntil,
});
typedef $$RemindersTableUpdateCompanionBuilder = RemindersCompanion Function({
  Value<int> id,
  Value<int?> personId,
  Value<int?> documentId,
  Value<String> kind,
  Value<String> title,
  Value<DateTime> dueAt,
  Value<bool> notify,
  Value<bool> done,
  Value<DateTime> createdAt,
  Value<String?> description,
  Value<bool> hasTime,
  Value<int?> hospitalId,
  Value<DateTime?> snoozedUntil,
});

final class $$RemindersTableReferences
    extends BaseReferences<_$AppDatabase, $RemindersTable, ReminderRow> {
  $$RemindersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PeopleTable _personIdTable(_$AppDatabase db) =>
      db.people.createAlias('reminders__person_id__people__id');

  $$PeopleTableProcessedTableManager? get personId {
    final $_column = $_itemColumn<int>('person_id');
    if ($_column == null) return null;
    final manager = $$PeopleTableTableManager(
      $_db,
      $_db.people,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_personIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $DocumentsTable _documentIdTable(_$AppDatabase db) =>
      db.documents.createAlias('reminders__document_id__documents__id');

  $$DocumentsTableProcessedTableManager? get documentId {
    final $_column = $_itemColumn<int>('document_id');
    if ($_column == null) return null;
    final manager = $$DocumentsTableTableManager(
      $_db,
      $_db.documents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_documentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $HospitalsTable _hospitalIdTable(_$AppDatabase db) =>
      db.hospitals.createAlias('reminders__hospital_id__hospitals__id');

  $$HospitalsTableProcessedTableManager? get hospitalId {
    final $_column = $_itemColumn<int>('hospital_id');
    if ($_column == null) return null;
    final manager = $$HospitalsTableTableManager(
      $_db,
      $_db.hospitals,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_hospitalIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RemindersTableFilterComposer
    extends Composer<_$AppDatabase, $RemindersTable> {
  $$RemindersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get notify => $composableBuilder(
    column: $table.notify,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasTime => $composableBuilder(
    column: $table.hasTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get snoozedUntil => $composableBuilder(
    column: $table.snoozedUntil,
    builder: (column) => ColumnFilters(column),
  );

  $$PeopleTableFilterComposer get personId {
    final $$PeopleTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableFilterComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DocumentsTableFilterComposer get documentId {
    final $$DocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableFilterComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalsTableFilterComposer get hospitalId {
    final $$HospitalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalId,
      referencedTable: $db.hospitals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalsTableFilterComposer(
            $db: $db,
            $table: $db.hospitals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RemindersTableOrderingComposer
    extends Composer<_$AppDatabase, $RemindersTable> {
  $$RemindersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get notify => $composableBuilder(
    column: $table.notify,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasTime => $composableBuilder(
    column: $table.hasTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get snoozedUntil => $composableBuilder(
    column: $table.snoozedUntil,
    builder: (column) => ColumnOrderings(column),
  );

  $$PeopleTableOrderingComposer get personId {
    final $$PeopleTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableOrderingComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DocumentsTableOrderingComposer get documentId {
    final $$DocumentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableOrderingComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalsTableOrderingComposer get hospitalId {
    final $$HospitalsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalId,
      referencedTable: $db.hospitals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalsTableOrderingComposer(
            $db: $db,
            $table: $db.hospitals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RemindersTableAnnotationComposer
    extends Composer<_$AppDatabase, $RemindersTable> {
  $$RemindersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<DateTime> get dueAt =>
      $composableBuilder(column: $table.dueAt, builder: (column) => column);

  GeneratedColumn<bool> get notify =>
      $composableBuilder(column: $table.notify, builder: (column) => column);

  GeneratedColumn<bool> get done =>
      $composableBuilder(column: $table.done, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasTime =>
      $composableBuilder(column: $table.hasTime, builder: (column) => column);

  GeneratedColumn<DateTime> get snoozedUntil => $composableBuilder(
    column: $table.snoozedUntil,
    builder: (column) => column,
  );

  $$PeopleTableAnnotationComposer get personId {
    final $$PeopleTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableAnnotationComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DocumentsTableAnnotationComposer get documentId {
    final $$DocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalsTableAnnotationComposer get hospitalId {
    final $$HospitalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalId,
      referencedTable: $db.hospitals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalsTableAnnotationComposer(
            $db: $db,
            $table: $db.hospitals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RemindersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RemindersTable,
          ReminderRow,
          $$RemindersTableFilterComposer,
          $$RemindersTableOrderingComposer,
          $$RemindersTableAnnotationComposer,
          $$RemindersTableCreateCompanionBuilder,
          $$RemindersTableUpdateCompanionBuilder,
          (ReminderRow, $$RemindersTableReferences),
          ReminderRow,
          PrefetchHooks Function({
            bool personId,
            bool documentId,
            bool hospitalId,
          })
        > {
  $$RemindersTableTableManager(_$AppDatabase db, $RemindersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RemindersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RemindersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RemindersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> personId = const Value.absent(),
                Value<int?> documentId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<DateTime> dueAt = const Value.absent(),
                Value<bool> notify = const Value.absent(),
                Value<bool> done = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<bool> hasTime = const Value.absent(),
                Value<int?> hospitalId = const Value.absent(),
                Value<DateTime?> snoozedUntil = const Value.absent(),
              }) => RemindersCompanion(
                id: id,
                personId: personId,
                documentId: documentId,
                kind: kind,
                title: title,
                dueAt: dueAt,
                notify: notify,
                done: done,
                createdAt: createdAt,
                description: description,
                hasTime: hasTime,
                hospitalId: hospitalId,
                snoozedUntil: snoozedUntil,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> personId = const Value.absent(),
                Value<int?> documentId = const Value.absent(),
                required String kind,
                required String title,
                required DateTime dueAt,
                Value<bool> notify = const Value.absent(),
                Value<bool> done = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<bool> hasTime = const Value.absent(),
                Value<int?> hospitalId = const Value.absent(),
                Value<DateTime?> snoozedUntil = const Value.absent(),
              }) => RemindersCompanion.insert(
                id: id,
                personId: personId,
                documentId: documentId,
                kind: kind,
                title: title,
                dueAt: dueAt,
                notify: notify,
                done: done,
                createdAt: createdAt,
                description: description,
                hasTime: hasTime,
                hospitalId: hospitalId,
                snoozedUntil: snoozedUntil,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RemindersTable, ReminderRow>(table),
                  $$RemindersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({personId = false, documentId = false, hospitalId = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (personId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.personId,
                            referencedTable: $$RemindersTableReferences
                                ._personIdTable(db),
                            referencedColumn: $$RemindersTableReferences
                                ._personIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (documentId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.documentId,
                            referencedTable: $$RemindersTableReferences
                                ._documentIdTable(db),
                            referencedColumn: $$RemindersTableReferences
                                ._documentIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (hospitalId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.hospitalId,
                            referencedTable: $$RemindersTableReferences
                                ._hospitalIdTable(db),
                            referencedColumn: $$RemindersTableReferences
                                ._hospitalIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$RemindersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RemindersTable,
      ReminderRow,
      $$RemindersTableFilterComposer,
      $$RemindersTableOrderingComposer,
      $$RemindersTableAnnotationComposer,
      $$RemindersTableCreateCompanionBuilder,
      $$RemindersTableUpdateCompanionBuilder,
      (ReminderRow, $$RemindersTableReferences),
      ReminderRow,
      PrefetchHooks Function({bool personId, bool documentId, bool hospitalId})
    >;
typedef $$EmergencyInfoTableCreateCompanionBuilder =
    EmergencyInfoCompanion Function({
      Value<int> personId,
      Value<String?> bloodGroup,
      Value<String?> allergies,
      Value<String?> conditions,
      Value<String?> implantsDevices,
      Value<String?> emergencyContact1Name,
      Value<String?> emergencyContact1Phone,
      Value<String?> emergencyContact1Relation,
      Value<String?> emergencyContact2Name,
      Value<String?> emergencyContact2Phone,
      Value<String?> emergencyContact2Relation,
      Value<String?> doctorName,
      Value<String?> doctorPhone,
      Value<String?> notes,
      required DateTime updatedAt,
    });
typedef $$EmergencyInfoTableUpdateCompanionBuilder =
    EmergencyInfoCompanion Function({
      Value<int> personId,
      Value<String?> bloodGroup,
      Value<String?> allergies,
      Value<String?> conditions,
      Value<String?> implantsDevices,
      Value<String?> emergencyContact1Name,
      Value<String?> emergencyContact1Phone,
      Value<String?> emergencyContact1Relation,
      Value<String?> emergencyContact2Name,
      Value<String?> emergencyContact2Phone,
      Value<String?> emergencyContact2Relation,
      Value<String?> doctorName,
      Value<String?> doctorPhone,
      Value<String?> notes,
      Value<DateTime> updatedAt,
    });

final class $$EmergencyInfoTableReferences
    extends
        BaseReferences<_$AppDatabase, $EmergencyInfoTable, EmergencyInfoRow> {
  $$EmergencyInfoTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PeopleTable _personIdTable(_$AppDatabase db) =>
      db.people.createAlias('emergency_info__person_id__people__id');

  $$PeopleTableProcessedTableManager get personId {
    final $_column = $_itemColumn<int>('person_id')!;

    final manager = $$PeopleTableTableManager(
      $_db,
      $_db.people,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_personIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$EmergencyInfoTableFilterComposer
    extends Composer<_$AppDatabase, $EmergencyInfoTable> {
  $$EmergencyInfoTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get bloodGroup => $composableBuilder(
    column: $table.bloodGroup,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get allergies => $composableBuilder(
    column: $table.allergies,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get conditions => $composableBuilder(
    column: $table.conditions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get implantsDevices => $composableBuilder(
    column: $table.implantsDevices,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get emergencyContact1Name => $composableBuilder(
    column: $table.emergencyContact1Name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get emergencyContact1Phone => $composableBuilder(
    column: $table.emergencyContact1Phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get emergencyContact1Relation => $composableBuilder(
    column: $table.emergencyContact1Relation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get emergencyContact2Name => $composableBuilder(
    column: $table.emergencyContact2Name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get emergencyContact2Phone => $composableBuilder(
    column: $table.emergencyContact2Phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get emergencyContact2Relation => $composableBuilder(
    column: $table.emergencyContact2Relation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get doctorName => $composableBuilder(
    column: $table.doctorName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get doctorPhone => $composableBuilder(
    column: $table.doctorPhone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$PeopleTableFilterComposer get personId {
    final $$PeopleTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableFilterComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EmergencyInfoTableOrderingComposer
    extends Composer<_$AppDatabase, $EmergencyInfoTable> {
  $$EmergencyInfoTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get bloodGroup => $composableBuilder(
    column: $table.bloodGroup,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get allergies => $composableBuilder(
    column: $table.allergies,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get conditions => $composableBuilder(
    column: $table.conditions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get implantsDevices => $composableBuilder(
    column: $table.implantsDevices,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get emergencyContact1Name => $composableBuilder(
    column: $table.emergencyContact1Name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get emergencyContact1Phone => $composableBuilder(
    column: $table.emergencyContact1Phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get emergencyContact1Relation => $composableBuilder(
    column: $table.emergencyContact1Relation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get emergencyContact2Name => $composableBuilder(
    column: $table.emergencyContact2Name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get emergencyContact2Phone => $composableBuilder(
    column: $table.emergencyContact2Phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get emergencyContact2Relation => $composableBuilder(
    column: $table.emergencyContact2Relation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get doctorName => $composableBuilder(
    column: $table.doctorName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get doctorPhone => $composableBuilder(
    column: $table.doctorPhone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$PeopleTableOrderingComposer get personId {
    final $$PeopleTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableOrderingComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EmergencyInfoTableAnnotationComposer
    extends Composer<_$AppDatabase, $EmergencyInfoTable> {
  $$EmergencyInfoTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get bloodGroup => $composableBuilder(
    column: $table.bloodGroup,
    builder: (column) => column,
  );

  GeneratedColumn<String> get allergies =>
      $composableBuilder(column: $table.allergies, builder: (column) => column);

  GeneratedColumn<String> get conditions => $composableBuilder(
    column: $table.conditions,
    builder: (column) => column,
  );

  GeneratedColumn<String> get implantsDevices => $composableBuilder(
    column: $table.implantsDevices,
    builder: (column) => column,
  );

  GeneratedColumn<String> get emergencyContact1Name => $composableBuilder(
    column: $table.emergencyContact1Name,
    builder: (column) => column,
  );

  GeneratedColumn<String> get emergencyContact1Phone => $composableBuilder(
    column: $table.emergencyContact1Phone,
    builder: (column) => column,
  );

  GeneratedColumn<String> get emergencyContact1Relation => $composableBuilder(
    column: $table.emergencyContact1Relation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get emergencyContact2Name => $composableBuilder(
    column: $table.emergencyContact2Name,
    builder: (column) => column,
  );

  GeneratedColumn<String> get emergencyContact2Phone => $composableBuilder(
    column: $table.emergencyContact2Phone,
    builder: (column) => column,
  );

  GeneratedColumn<String> get emergencyContact2Relation => $composableBuilder(
    column: $table.emergencyContact2Relation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get doctorName => $composableBuilder(
    column: $table.doctorName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get doctorPhone => $composableBuilder(
    column: $table.doctorPhone,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$PeopleTableAnnotationComposer get personId {
    final $$PeopleTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableAnnotationComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EmergencyInfoTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EmergencyInfoTable,
          EmergencyInfoRow,
          $$EmergencyInfoTableFilterComposer,
          $$EmergencyInfoTableOrderingComposer,
          $$EmergencyInfoTableAnnotationComposer,
          $$EmergencyInfoTableCreateCompanionBuilder,
          $$EmergencyInfoTableUpdateCompanionBuilder,
          (EmergencyInfoRow, $$EmergencyInfoTableReferences),
          EmergencyInfoRow,
          PrefetchHooks Function({bool personId})
        > {
  $$EmergencyInfoTableTableManager(_$AppDatabase db, $EmergencyInfoTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EmergencyInfoTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EmergencyInfoTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EmergencyInfoTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> personId = const Value.absent(),
                Value<String?> bloodGroup = const Value.absent(),
                Value<String?> allergies = const Value.absent(),
                Value<String?> conditions = const Value.absent(),
                Value<String?> implantsDevices = const Value.absent(),
                Value<String?> emergencyContact1Name = const Value.absent(),
                Value<String?> emergencyContact1Phone = const Value.absent(),
                Value<String?> emergencyContact1Relation = const Value.absent(),
                Value<String?> emergencyContact2Name = const Value.absent(),
                Value<String?> emergencyContact2Phone = const Value.absent(),
                Value<String?> emergencyContact2Relation = const Value.absent(),
                Value<String?> doctorName = const Value.absent(),
                Value<String?> doctorPhone = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => EmergencyInfoCompanion(
                personId: personId,
                bloodGroup: bloodGroup,
                allergies: allergies,
                conditions: conditions,
                implantsDevices: implantsDevices,
                emergencyContact1Name: emergencyContact1Name,
                emergencyContact1Phone: emergencyContact1Phone,
                emergencyContact1Relation: emergencyContact1Relation,
                emergencyContact2Name: emergencyContact2Name,
                emergencyContact2Phone: emergencyContact2Phone,
                emergencyContact2Relation: emergencyContact2Relation,
                doctorName: doctorName,
                doctorPhone: doctorPhone,
                notes: notes,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> personId = const Value.absent(),
                Value<String?> bloodGroup = const Value.absent(),
                Value<String?> allergies = const Value.absent(),
                Value<String?> conditions = const Value.absent(),
                Value<String?> implantsDevices = const Value.absent(),
                Value<String?> emergencyContact1Name = const Value.absent(),
                Value<String?> emergencyContact1Phone = const Value.absent(),
                Value<String?> emergencyContact1Relation = const Value.absent(),
                Value<String?> emergencyContact2Name = const Value.absent(),
                Value<String?> emergencyContact2Phone = const Value.absent(),
                Value<String?> emergencyContact2Relation = const Value.absent(),
                Value<String?> doctorName = const Value.absent(),
                Value<String?> doctorPhone = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                required DateTime updatedAt,
              }) => EmergencyInfoCompanion.insert(
                personId: personId,
                bloodGroup: bloodGroup,
                allergies: allergies,
                conditions: conditions,
                implantsDevices: implantsDevices,
                emergencyContact1Name: emergencyContact1Name,
                emergencyContact1Phone: emergencyContact1Phone,
                emergencyContact1Relation: emergencyContact1Relation,
                emergencyContact2Name: emergencyContact2Name,
                emergencyContact2Phone: emergencyContact2Phone,
                emergencyContact2Relation: emergencyContact2Relation,
                doctorName: doctorName,
                doctorPhone: doctorPhone,
                notes: notes,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EmergencyInfoTable, EmergencyInfoRow>(table),
                  $$EmergencyInfoTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({personId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (personId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.personId,
                        referencedTable: $$EmergencyInfoTableReferences
                            ._personIdTable(db),
                        referencedColumn: $$EmergencyInfoTableReferences
                            ._personIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$EmergencyInfoTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EmergencyInfoTable,
      EmergencyInfoRow,
      $$EmergencyInfoTableFilterComposer,
      $$EmergencyInfoTableOrderingComposer,
      $$EmergencyInfoTableAnnotationComposer,
      $$EmergencyInfoTableCreateCompanionBuilder,
      $$EmergencyInfoTableUpdateCompanionBuilder,
      (EmergencyInfoRow, $$EmergencyInfoTableReferences),
      EmergencyInfoRow,
      PrefetchHooks Function({bool personId})
    >;
typedef $$AppointmentsTableCreateCompanionBuilder =
    AppointmentsCompanion Function({
      Value<int> id,
      Value<int?> personId,
      required DateTime date,
      Value<String?> time,
      Value<String?> doctor,
      Value<String?> hospital,
      Value<String?> notes,
      Value<int?> sourceDocumentId,
      Value<String?> sourceDocumentLabel,
      Value<bool> reminderEnabled,
      Value<String?> reminderOffset,
      Value<String?> reminderTime,
      Value<DateTime?> reminderAt,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String?> dateOrigin,
      Value<bool> reminderMorningOf,
      Value<int?> hospitalId,
      Value<int?> hospitalVisitId,
    });
typedef $$AppointmentsTableUpdateCompanionBuilder =
    AppointmentsCompanion Function({
      Value<int> id,
      Value<int?> personId,
      Value<DateTime> date,
      Value<String?> time,
      Value<String?> doctor,
      Value<String?> hospital,
      Value<String?> notes,
      Value<int?> sourceDocumentId,
      Value<String?> sourceDocumentLabel,
      Value<bool> reminderEnabled,
      Value<String?> reminderOffset,
      Value<String?> reminderTime,
      Value<DateTime?> reminderAt,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String?> dateOrigin,
      Value<bool> reminderMorningOf,
      Value<int?> hospitalId,
      Value<int?> hospitalVisitId,
    });

final class $$AppointmentsTableReferences
    extends BaseReferences<_$AppDatabase, $AppointmentsTable, AppointmentRow> {
  $$AppointmentsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PeopleTable _personIdTable(_$AppDatabase db) =>
      db.people.createAlias('appointments__person_id__people__id');

  $$PeopleTableProcessedTableManager? get personId {
    final $_column = $_itemColumn<int>('person_id');
    if ($_column == null) return null;
    final manager = $$PeopleTableTableManager(
      $_db,
      $_db.people,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_personIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $DocumentsTable _sourceDocumentIdTable(_$AppDatabase db) => db
      .documents
      .createAlias('appointments__source_document_id__documents__id');

  $$DocumentsTableProcessedTableManager? get sourceDocumentId {
    final $_column = $_itemColumn<int>('source_document_id');
    if ($_column == null) return null;
    final manager = $$DocumentsTableTableManager(
      $_db,
      $_db.documents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sourceDocumentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $HospitalsTable _hospitalIdTable(_$AppDatabase db) =>
      db.hospitals.createAlias('appointments__hospital_id__hospitals__id');

  $$HospitalsTableProcessedTableManager? get hospitalId {
    final $_column = $_itemColumn<int>('hospital_id');
    if ($_column == null) return null;
    final manager = $$HospitalsTableTableManager(
      $_db,
      $_db.hospitals,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_hospitalIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $HospitalVisitsTable _hospitalVisitIdTable(_$AppDatabase db) => db
      .hospitalVisits
      .createAlias('appointments__hospital_visit_id__hospital_visits__id');

  $$HospitalVisitsTableProcessedTableManager? get hospitalVisitId {
    final $_column = $_itemColumn<int>('hospital_visit_id');
    if ($_column == null) return null;
    final manager = $$HospitalVisitsTableTableManager(
      $_db,
      $_db.hospitalVisits,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_hospitalVisitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$AppointmentsTableFilterComposer
    extends Composer<_$AppDatabase, $AppointmentsTable> {
  $$AppointmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get doctor => $composableBuilder(
    column: $table.doctor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hospital => $composableBuilder(
    column: $table.hospital,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceDocumentLabel => $composableBuilder(
    column: $table.sourceDocumentLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get reminderEnabled => $composableBuilder(
    column: $table.reminderEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reminderOffset => $composableBuilder(
    column: $table.reminderOffset,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reminderTime => $composableBuilder(
    column: $table.reminderTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get reminderAt => $composableBuilder(
    column: $table.reminderAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dateOrigin => $composableBuilder(
    column: $table.dateOrigin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get reminderMorningOf => $composableBuilder(
    column: $table.reminderMorningOf,
    builder: (column) => ColumnFilters(column),
  );

  $$PeopleTableFilterComposer get personId {
    final $$PeopleTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableFilterComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DocumentsTableFilterComposer get sourceDocumentId {
    final $$DocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceDocumentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableFilterComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalsTableFilterComposer get hospitalId {
    final $$HospitalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalId,
      referencedTable: $db.hospitals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalsTableFilterComposer(
            $db: $db,
            $table: $db.hospitals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalVisitsTableFilterComposer get hospitalVisitId {
    final $$HospitalVisitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalVisitId,
      referencedTable: $db.hospitalVisits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalVisitsTableFilterComposer(
            $db: $db,
            $table: $db.hospitalVisits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AppointmentsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppointmentsTable> {
  $$AppointmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get doctor => $composableBuilder(
    column: $table.doctor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hospital => $composableBuilder(
    column: $table.hospital,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceDocumentLabel => $composableBuilder(
    column: $table.sourceDocumentLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get reminderEnabled => $composableBuilder(
    column: $table.reminderEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reminderOffset => $composableBuilder(
    column: $table.reminderOffset,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reminderTime => $composableBuilder(
    column: $table.reminderTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get reminderAt => $composableBuilder(
    column: $table.reminderAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dateOrigin => $composableBuilder(
    column: $table.dateOrigin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get reminderMorningOf => $composableBuilder(
    column: $table.reminderMorningOf,
    builder: (column) => ColumnOrderings(column),
  );

  $$PeopleTableOrderingComposer get personId {
    final $$PeopleTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableOrderingComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DocumentsTableOrderingComposer get sourceDocumentId {
    final $$DocumentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceDocumentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableOrderingComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalsTableOrderingComposer get hospitalId {
    final $$HospitalsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalId,
      referencedTable: $db.hospitals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalsTableOrderingComposer(
            $db: $db,
            $table: $db.hospitals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalVisitsTableOrderingComposer get hospitalVisitId {
    final $$HospitalVisitsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalVisitId,
      referencedTable: $db.hospitalVisits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalVisitsTableOrderingComposer(
            $db: $db,
            $table: $db.hospitalVisits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AppointmentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppointmentsTable> {
  $$AppointmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<String> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  GeneratedColumn<String> get doctor =>
      $composableBuilder(column: $table.doctor, builder: (column) => column);

  GeneratedColumn<String> get hospital =>
      $composableBuilder(column: $table.hospital, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get sourceDocumentLabel => $composableBuilder(
    column: $table.sourceDocumentLabel,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get reminderEnabled => $composableBuilder(
    column: $table.reminderEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reminderOffset => $composableBuilder(
    column: $table.reminderOffset,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reminderTime => $composableBuilder(
    column: $table.reminderTime,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get reminderAt => $composableBuilder(
    column: $table.reminderAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get dateOrigin => $composableBuilder(
    column: $table.dateOrigin,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get reminderMorningOf => $composableBuilder(
    column: $table.reminderMorningOf,
    builder: (column) => column,
  );

  $$PeopleTableAnnotationComposer get personId {
    final $$PeopleTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableAnnotationComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DocumentsTableAnnotationComposer get sourceDocumentId {
    final $$DocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceDocumentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalsTableAnnotationComposer get hospitalId {
    final $$HospitalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalId,
      referencedTable: $db.hospitals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalsTableAnnotationComposer(
            $db: $db,
            $table: $db.hospitals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HospitalVisitsTableAnnotationComposer get hospitalVisitId {
    final $$HospitalVisitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.hospitalVisitId,
      referencedTable: $db.hospitalVisits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HospitalVisitsTableAnnotationComposer(
            $db: $db,
            $table: $db.hospitalVisits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AppointmentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppointmentsTable,
          AppointmentRow,
          $$AppointmentsTableFilterComposer,
          $$AppointmentsTableOrderingComposer,
          $$AppointmentsTableAnnotationComposer,
          $$AppointmentsTableCreateCompanionBuilder,
          $$AppointmentsTableUpdateCompanionBuilder,
          (AppointmentRow, $$AppointmentsTableReferences),
          AppointmentRow,
          PrefetchHooks Function({
            bool personId,
            bool sourceDocumentId,
            bool hospitalId,
            bool hospitalVisitId,
          })
        > {
  $$AppointmentsTableTableManager(_$AppDatabase db, $AppointmentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppointmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppointmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppointmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> personId = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<String?> time = const Value.absent(),
                Value<String?> doctor = const Value.absent(),
                Value<String?> hospital = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<int?> sourceDocumentId = const Value.absent(),
                Value<String?> sourceDocumentLabel = const Value.absent(),
                Value<bool> reminderEnabled = const Value.absent(),
                Value<String?> reminderOffset = const Value.absent(),
                Value<String?> reminderTime = const Value.absent(),
                Value<DateTime?> reminderAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> dateOrigin = const Value.absent(),
                Value<bool> reminderMorningOf = const Value.absent(),
                Value<int?> hospitalId = const Value.absent(),
                Value<int?> hospitalVisitId = const Value.absent(),
              }) => AppointmentsCompanion(
                id: id,
                personId: personId,
                date: date,
                time: time,
                doctor: doctor,
                hospital: hospital,
                notes: notes,
                sourceDocumentId: sourceDocumentId,
                sourceDocumentLabel: sourceDocumentLabel,
                reminderEnabled: reminderEnabled,
                reminderOffset: reminderOffset,
                reminderTime: reminderTime,
                reminderAt: reminderAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                dateOrigin: dateOrigin,
                reminderMorningOf: reminderMorningOf,
                hospitalId: hospitalId,
                hospitalVisitId: hospitalVisitId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> personId = const Value.absent(),
                required DateTime date,
                Value<String?> time = const Value.absent(),
                Value<String?> doctor = const Value.absent(),
                Value<String?> hospital = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<int?> sourceDocumentId = const Value.absent(),
                Value<String?> sourceDocumentLabel = const Value.absent(),
                Value<bool> reminderEnabled = const Value.absent(),
                Value<String?> reminderOffset = const Value.absent(),
                Value<String?> reminderTime = const Value.absent(),
                Value<DateTime?> reminderAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> dateOrigin = const Value.absent(),
                Value<bool> reminderMorningOf = const Value.absent(),
                Value<int?> hospitalId = const Value.absent(),
                Value<int?> hospitalVisitId = const Value.absent(),
              }) => AppointmentsCompanion.insert(
                id: id,
                personId: personId,
                date: date,
                time: time,
                doctor: doctor,
                hospital: hospital,
                notes: notes,
                sourceDocumentId: sourceDocumentId,
                sourceDocumentLabel: sourceDocumentLabel,
                reminderEnabled: reminderEnabled,
                reminderOffset: reminderOffset,
                reminderTime: reminderTime,
                reminderAt: reminderAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                dateOrigin: dateOrigin,
                reminderMorningOf: reminderMorningOf,
                hospitalId: hospitalId,
                hospitalVisitId: hospitalVisitId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppointmentsTable, AppointmentRow>(table),
                  $$AppointmentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                personId = false,
                sourceDocumentId = false,
                hospitalId = false,
                hospitalVisitId = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (personId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.personId,
                            referencedTable: $$AppointmentsTableReferences
                                ._personIdTable(db),
                            referencedColumn: $$AppointmentsTableReferences
                                ._personIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (sourceDocumentId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.sourceDocumentId,
                            referencedTable: $$AppointmentsTableReferences
                                ._sourceDocumentIdTable(db),
                            referencedColumn: $$AppointmentsTableReferences
                                ._sourceDocumentIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (hospitalId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.hospitalId,
                            referencedTable: $$AppointmentsTableReferences
                                ._hospitalIdTable(db),
                            referencedColumn: $$AppointmentsTableReferences
                                ._hospitalIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (hospitalVisitId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.hospitalVisitId,
                            referencedTable: $$AppointmentsTableReferences
                                ._hospitalVisitIdTable(db),
                            referencedColumn: $$AppointmentsTableReferences
                                ._hospitalVisitIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$AppointmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppointmentsTable,
      AppointmentRow,
      $$AppointmentsTableFilterComposer,
      $$AppointmentsTableOrderingComposer,
      $$AppointmentsTableAnnotationComposer,
      $$AppointmentsTableCreateCompanionBuilder,
      $$AppointmentsTableUpdateCompanionBuilder,
      (AppointmentRow, $$AppointmentsTableReferences),
      AppointmentRow,
      PrefetchHooks Function({
        bool personId,
        bool sourceDocumentId,
        bool hospitalId,
        bool hospitalVisitId,
      })
    >;
typedef $$DoseLogTableCreateCompanionBuilder = DoseLogCompanion Function({
  Value<int> id,
  required int planId,
  Value<int?> personId,
  required DateTime scheduledAt,
  required String status,
  Value<DateTime?> actedAt,
  Value<DateTime> createdAt,
});
typedef $$DoseLogTableUpdateCompanionBuilder = DoseLogCompanion Function({
  Value<int> id,
  Value<int> planId,
  Value<int?> personId,
  Value<DateTime> scheduledAt,
  Value<String> status,
  Value<DateTime?> actedAt,
  Value<DateTime> createdAt,
});

final class $$DoseLogTableReferences
    extends BaseReferences<_$AppDatabase, $DoseLogTable, DoseLogRow> {
  $$DoseLogTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $MedicationPlansTable _planIdTable(_$AppDatabase db) =>
      db.medicationPlans.createAlias('dose_log__plan_id__medication_plans__id');

  $$MedicationPlansTableProcessedTableManager get planId {
    final $_column = $_itemColumn<int>('plan_id')!;

    final manager = $$MedicationPlansTableTableManager(
      $_db,
      $_db.medicationPlans,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_planIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PeopleTable _personIdTable(_$AppDatabase db) =>
      db.people.createAlias('dose_log__person_id__people__id');

  $$PeopleTableProcessedTableManager? get personId {
    final $_column = $_itemColumn<int>('person_id');
    if ($_column == null) return null;
    final manager = $$PeopleTableTableManager(
      $_db,
      $_db.people,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_personIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DoseLogTableFilterComposer
    extends Composer<_$AppDatabase, $DoseLogTable> {
  $$DoseLogTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actedAt => $composableBuilder(
    column: $table.actedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$MedicationPlansTableFilterComposer get planId {
    final $$MedicationPlansTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.planId,
      referencedTable: $db.medicationPlans,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicationPlansTableFilterComposer(
            $db: $db,
            $table: $db.medicationPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PeopleTableFilterComposer get personId {
    final $$PeopleTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableFilterComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DoseLogTableOrderingComposer
    extends Composer<_$AppDatabase, $DoseLogTable> {
  $$DoseLogTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actedAt => $composableBuilder(
    column: $table.actedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$MedicationPlansTableOrderingComposer get planId {
    final $$MedicationPlansTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.planId,
      referencedTable: $db.medicationPlans,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicationPlansTableOrderingComposer(
            $db: $db,
            $table: $db.medicationPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PeopleTableOrderingComposer get personId {
    final $$PeopleTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableOrderingComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DoseLogTableAnnotationComposer
    extends Composer<_$AppDatabase, $DoseLogTable> {
  $$DoseLogTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get actedAt =>
      $composableBuilder(column: $table.actedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$MedicationPlansTableAnnotationComposer get planId {
    final $$MedicationPlansTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.planId,
      referencedTable: $db.medicationPlans,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicationPlansTableAnnotationComposer(
            $db: $db,
            $table: $db.medicationPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PeopleTableAnnotationComposer get personId {
    final $$PeopleTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableAnnotationComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DoseLogTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DoseLogTable,
          DoseLogRow,
          $$DoseLogTableFilterComposer,
          $$DoseLogTableOrderingComposer,
          $$DoseLogTableAnnotationComposer,
          $$DoseLogTableCreateCompanionBuilder,
          $$DoseLogTableUpdateCompanionBuilder,
          (DoseLogRow, $$DoseLogTableReferences),
          DoseLogRow,
          PrefetchHooks Function({bool planId, bool personId})
        > {
  $$DoseLogTableTableManager(_$AppDatabase db, $DoseLogTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DoseLogTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DoseLogTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DoseLogTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> planId = const Value.absent(),
                Value<int?> personId = const Value.absent(),
                Value<DateTime> scheduledAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime?> actedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => DoseLogCompanion(
                id: id,
                planId: planId,
                personId: personId,
                scheduledAt: scheduledAt,
                status: status,
                actedAt: actedAt,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int planId,
                Value<int?> personId = const Value.absent(),
                required DateTime scheduledAt,
                required String status,
                Value<DateTime?> actedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => DoseLogCompanion.insert(
                id: id,
                planId: planId,
                personId: personId,
                scheduledAt: scheduledAt,
                status: status,
                actedAt: actedAt,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DoseLogTable, DoseLogRow>(table),
                  $$DoseLogTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({planId = false, personId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (planId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.planId,
                        referencedTable: $$DoseLogTableReferences._planIdTable(
                          db,
                        ),
                        referencedColumn: $$DoseLogTableReferences
                            ._planIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (personId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.personId,
                        referencedTable: $$DoseLogTableReferences
                            ._personIdTable(db),
                        referencedColumn: $$DoseLogTableReferences
                            ._personIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DoseLogTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DoseLogTable,
      DoseLogRow,
      $$DoseLogTableFilterComposer,
      $$DoseLogTableOrderingComposer,
      $$DoseLogTableAnnotationComposer,
      $$DoseLogTableCreateCompanionBuilder,
      $$DoseLogTableUpdateCompanionBuilder,
      (DoseLogRow, $$DoseLogTableReferences),
      DoseLogRow,
      PrefetchHooks Function({bool planId, bool personId})
    >;
typedef $$DocumentPagesTableCreateCompanionBuilder =
    DocumentPagesCompanion Function({
      Value<int> id,
      required int documentId,
      required int position,
      required String filePath,
      required String fileKind,
      Value<int> rotation,
      Value<String?> contentHash,
    });
typedef $$DocumentPagesTableUpdateCompanionBuilder =
    DocumentPagesCompanion Function({
      Value<int> id,
      Value<int> documentId,
      Value<int> position,
      Value<String> filePath,
      Value<String> fileKind,
      Value<int> rotation,
      Value<String?> contentHash,
    });

final class $$DocumentPagesTableReferences
    extends
        BaseReferences<_$AppDatabase, $DocumentPagesTable, DocumentPageRow> {
  $$DocumentPagesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $DocumentsTable _documentIdTable(_$AppDatabase db) =>
      db.documents.createAlias('document_pages__document_id__documents__id');

  $$DocumentsTableProcessedTableManager get documentId {
    final $_column = $_itemColumn<int>('document_id')!;

    final manager = $$DocumentsTableTableManager(
      $_db,
      $_db.documents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_documentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DocumentPagesTableFilterComposer
    extends Composer<_$AppDatabase, $DocumentPagesTable> {
  $$DocumentPagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileKind => $composableBuilder(
    column: $table.fileKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rotation => $composableBuilder(
    column: $table.rotation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnFilters(column),
  );

  $$DocumentsTableFilterComposer get documentId {
    final $$DocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableFilterComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DocumentPagesTableOrderingComposer
    extends Composer<_$AppDatabase, $DocumentPagesTable> {
  $$DocumentPagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileKind => $composableBuilder(
    column: $table.fileKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rotation => $composableBuilder(
    column: $table.rotation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnOrderings(column),
  );

  $$DocumentsTableOrderingComposer get documentId {
    final $$DocumentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableOrderingComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DocumentPagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DocumentPagesTable> {
  $$DocumentPagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<String> get fileKind =>
      $composableBuilder(column: $table.fileKind, builder: (column) => column);

  GeneratedColumn<int> get rotation =>
      $composableBuilder(column: $table.rotation, builder: (column) => column);

  GeneratedColumn<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => column,
  );

  $$DocumentsTableAnnotationComposer get documentId {
    final $$DocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DocumentPagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DocumentPagesTable,
          DocumentPageRow,
          $$DocumentPagesTableFilterComposer,
          $$DocumentPagesTableOrderingComposer,
          $$DocumentPagesTableAnnotationComposer,
          $$DocumentPagesTableCreateCompanionBuilder,
          $$DocumentPagesTableUpdateCompanionBuilder,
          (DocumentPageRow, $$DocumentPagesTableReferences),
          DocumentPageRow,
          PrefetchHooks Function({bool documentId})
        > {
  $$DocumentPagesTableTableManager(_$AppDatabase db, $DocumentPagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DocumentPagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DocumentPagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DocumentPagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> documentId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<String> fileKind = const Value.absent(),
                Value<int> rotation = const Value.absent(),
                Value<String?> contentHash = const Value.absent(),
              }) => DocumentPagesCompanion(
                id: id,
                documentId: documentId,
                position: position,
                filePath: filePath,
                fileKind: fileKind,
                rotation: rotation,
                contentHash: contentHash,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int documentId,
                required int position,
                required String filePath,
                required String fileKind,
                Value<int> rotation = const Value.absent(),
                Value<String?> contentHash = const Value.absent(),
              }) => DocumentPagesCompanion.insert(
                id: id,
                documentId: documentId,
                position: position,
                filePath: filePath,
                fileKind: fileKind,
                rotation: rotation,
                contentHash: contentHash,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DocumentPagesTable, DocumentPageRow>(table),
                  $$DocumentPagesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({documentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (documentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.documentId,
                        referencedTable: $$DocumentPagesTableReferences
                            ._documentIdTable(db),
                        referencedColumn: $$DocumentPagesTableReferences
                            ._documentIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DocumentPagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DocumentPagesTable,
      DocumentPageRow,
      $$DocumentPagesTableFilterComposer,
      $$DocumentPagesTableOrderingComposer,
      $$DocumentPagesTableAnnotationComposer,
      $$DocumentPagesTableCreateCompanionBuilder,
      $$DocumentPagesTableUpdateCompanionBuilder,
      (DocumentPageRow, $$DocumentPagesTableReferences),
      DocumentPageRow,
      PrefetchHooks Function({bool documentId})
    >;
typedef $$FieldReviewsTableCreateCompanionBuilder =
    FieldReviewsCompanion Function({
      Value<int> id,
      required int documentId,
      required String fieldKey,
      required String status,
      Value<String?> originalValue,
      Value<String?> suggestedValue,
      Value<String?> suggestionSource,
      Value<String?> finalValue,
      Value<String?> evidenceText,
      Value<int?> page,
      Value<String?> reason,
      Value<String?> method,
      Value<String?> userAction,
      Value<DateTime?> decidedAt,
      required DateTime createdAt,
      Value<String?> region,
    });
typedef $$FieldReviewsTableUpdateCompanionBuilder =
    FieldReviewsCompanion Function({
      Value<int> id,
      Value<int> documentId,
      Value<String> fieldKey,
      Value<String> status,
      Value<String?> originalValue,
      Value<String?> suggestedValue,
      Value<String?> suggestionSource,
      Value<String?> finalValue,
      Value<String?> evidenceText,
      Value<int?> page,
      Value<String?> reason,
      Value<String?> method,
      Value<String?> userAction,
      Value<DateTime?> decidedAt,
      Value<DateTime> createdAt,
      Value<String?> region,
    });

final class $$FieldReviewsTableReferences
    extends BaseReferences<_$AppDatabase, $FieldReviewsTable, FieldReviewRow> {
  $$FieldReviewsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DocumentsTable _documentIdTable(_$AppDatabase db) =>
      db.documents.createAlias('field_reviews__document_id__documents__id');

  $$DocumentsTableProcessedTableManager get documentId {
    final $_column = $_itemColumn<int>('document_id')!;

    final manager = $$DocumentsTableTableManager(
      $_db,
      $_db.documents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_documentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$FieldReviewsTableFilterComposer
    extends Composer<_$AppDatabase, $FieldReviewsTable> {
  $$FieldReviewsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fieldKey => $composableBuilder(
    column: $table.fieldKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originalValue => $composableBuilder(
    column: $table.originalValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get suggestedValue => $composableBuilder(
    column: $table.suggestedValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get suggestionSource => $composableBuilder(
    column: $table.suggestionSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get finalValue => $composableBuilder(
    column: $table.finalValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get evidenceText => $composableBuilder(
    column: $table.evidenceText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userAction => $composableBuilder(
    column: $table.userAction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get decidedAt => $composableBuilder(
    column: $table.decidedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get region => $composableBuilder(
    column: $table.region,
    builder: (column) => ColumnFilters(column),
  );

  $$DocumentsTableFilterComposer get documentId {
    final $$DocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableFilterComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FieldReviewsTableOrderingComposer
    extends Composer<_$AppDatabase, $FieldReviewsTable> {
  $$FieldReviewsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fieldKey => $composableBuilder(
    column: $table.fieldKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originalValue => $composableBuilder(
    column: $table.originalValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get suggestedValue => $composableBuilder(
    column: $table.suggestedValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get suggestionSource => $composableBuilder(
    column: $table.suggestionSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get finalValue => $composableBuilder(
    column: $table.finalValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get evidenceText => $composableBuilder(
    column: $table.evidenceText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userAction => $composableBuilder(
    column: $table.userAction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get decidedAt => $composableBuilder(
    column: $table.decidedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get region => $composableBuilder(
    column: $table.region,
    builder: (column) => ColumnOrderings(column),
  );

  $$DocumentsTableOrderingComposer get documentId {
    final $$DocumentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableOrderingComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FieldReviewsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FieldReviewsTable> {
  $$FieldReviewsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get fieldKey =>
      $composableBuilder(column: $table.fieldKey, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get originalValue => $composableBuilder(
    column: $table.originalValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get suggestedValue => $composableBuilder(
    column: $table.suggestedValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get suggestionSource => $composableBuilder(
    column: $table.suggestionSource,
    builder: (column) => column,
  );

  GeneratedColumn<String> get finalValue => $composableBuilder(
    column: $table.finalValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get evidenceText => $composableBuilder(
    column: $table.evidenceText,
    builder: (column) => column,
  );

  GeneratedColumn<int> get page =>
      $composableBuilder(column: $table.page, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => column);

  GeneratedColumn<String> get userAction => $composableBuilder(
    column: $table.userAction,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get decidedAt =>
      $composableBuilder(column: $table.decidedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get region =>
      $composableBuilder(column: $table.region, builder: (column) => column);

  $$DocumentsTableAnnotationComposer get documentId {
    final $$DocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FieldReviewsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FieldReviewsTable,
          FieldReviewRow,
          $$FieldReviewsTableFilterComposer,
          $$FieldReviewsTableOrderingComposer,
          $$FieldReviewsTableAnnotationComposer,
          $$FieldReviewsTableCreateCompanionBuilder,
          $$FieldReviewsTableUpdateCompanionBuilder,
          (FieldReviewRow, $$FieldReviewsTableReferences),
          FieldReviewRow,
          PrefetchHooks Function({bool documentId})
        > {
  $$FieldReviewsTableTableManager(_$AppDatabase db, $FieldReviewsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FieldReviewsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FieldReviewsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FieldReviewsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> documentId = const Value.absent(),
                Value<String> fieldKey = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> originalValue = const Value.absent(),
                Value<String?> suggestedValue = const Value.absent(),
                Value<String?> suggestionSource = const Value.absent(),
                Value<String?> finalValue = const Value.absent(),
                Value<String?> evidenceText = const Value.absent(),
                Value<int?> page = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<String?> method = const Value.absent(),
                Value<String?> userAction = const Value.absent(),
                Value<DateTime?> decidedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> region = const Value.absent(),
              }) => FieldReviewsCompanion(
                id: id,
                documentId: documentId,
                fieldKey: fieldKey,
                status: status,
                originalValue: originalValue,
                suggestedValue: suggestedValue,
                suggestionSource: suggestionSource,
                finalValue: finalValue,
                evidenceText: evidenceText,
                page: page,
                reason: reason,
                method: method,
                userAction: userAction,
                decidedAt: decidedAt,
                createdAt: createdAt,
                region: region,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int documentId,
                required String fieldKey,
                required String status,
                Value<String?> originalValue = const Value.absent(),
                Value<String?> suggestedValue = const Value.absent(),
                Value<String?> suggestionSource = const Value.absent(),
                Value<String?> finalValue = const Value.absent(),
                Value<String?> evidenceText = const Value.absent(),
                Value<int?> page = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<String?> method = const Value.absent(),
                Value<String?> userAction = const Value.absent(),
                Value<DateTime?> decidedAt = const Value.absent(),
                required DateTime createdAt,
                Value<String?> region = const Value.absent(),
              }) => FieldReviewsCompanion.insert(
                id: id,
                documentId: documentId,
                fieldKey: fieldKey,
                status: status,
                originalValue: originalValue,
                suggestedValue: suggestedValue,
                suggestionSource: suggestionSource,
                finalValue: finalValue,
                evidenceText: evidenceText,
                page: page,
                reason: reason,
                method: method,
                userAction: userAction,
                decidedAt: decidedAt,
                createdAt: createdAt,
                region: region,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FieldReviewsTable, FieldReviewRow>(table),
                  $$FieldReviewsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({documentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (documentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.documentId,
                        referencedTable: $$FieldReviewsTableReferences
                            ._documentIdTable(db),
                        referencedColumn: $$FieldReviewsTableReferences
                            ._documentIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$FieldReviewsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FieldReviewsTable,
      FieldReviewRow,
      $$FieldReviewsTableFilterComposer,
      $$FieldReviewsTableOrderingComposer,
      $$FieldReviewsTableAnnotationComposer,
      $$FieldReviewsTableCreateCompanionBuilder,
      $$FieldReviewsTableUpdateCompanionBuilder,
      (FieldReviewRow, $$FieldReviewsTableReferences),
      FieldReviewRow,
      PrefetchHooks Function({bool documentId})
    >;
typedef $$PageVerificationsTableCreateCompanionBuilder =
    PageVerificationsCompanion Function({
      Value<int> id,
      required int documentId,
      required int page,
      required String pageHash,
      required int pipelineVersion,
      required String scope,
      required String mode,
      required String status,
      Value<int> attempts,
      Value<String?> errorCode,
      Value<String?> model,
      Value<String?> resultJson,
      Value<String?> targetsJson,
      required DateTime createdAt,
      required DateTime updatedAt,
    });
typedef $$PageVerificationsTableUpdateCompanionBuilder =
    PageVerificationsCompanion Function({
      Value<int> id,
      Value<int> documentId,
      Value<int> page,
      Value<String> pageHash,
      Value<int> pipelineVersion,
      Value<String> scope,
      Value<String> mode,
      Value<String> status,
      Value<int> attempts,
      Value<String?> errorCode,
      Value<String?> model,
      Value<String?> resultJson,
      Value<String?> targetsJson,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });

final class $$PageVerificationsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $PageVerificationsTable,
          PageVerificationRow
        > {
  $$PageVerificationsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $DocumentsTable _documentIdTable(_$AppDatabase db) => db.documents
      .createAlias('page_verifications__document_id__documents__id');

  $$DocumentsTableProcessedTableManager get documentId {
    final $_column = $_itemColumn<int>('document_id')!;

    final manager = $$DocumentsTableTableManager(
      $_db,
      $_db.documents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_documentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PageVerificationsTableFilterComposer
    extends Composer<_$AppDatabase, $PageVerificationsTable> {
  $$PageVerificationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pageHash => $composableBuilder(
    column: $table.pageHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pipelineVersion => $composableBuilder(
    column: $table.pipelineVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorCode => $composableBuilder(
    column: $table.errorCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resultJson => $composableBuilder(
    column: $table.resultJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetsJson => $composableBuilder(
    column: $table.targetsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$DocumentsTableFilterComposer get documentId {
    final $$DocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableFilterComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PageVerificationsTableOrderingComposer
    extends Composer<_$AppDatabase, $PageVerificationsTable> {
  $$PageVerificationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pageHash => $composableBuilder(
    column: $table.pageHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pipelineVersion => $composableBuilder(
    column: $table.pipelineVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorCode => $composableBuilder(
    column: $table.errorCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resultJson => $composableBuilder(
    column: $table.resultJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetsJson => $composableBuilder(
    column: $table.targetsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$DocumentsTableOrderingComposer get documentId {
    final $$DocumentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableOrderingComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PageVerificationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PageVerificationsTable> {
  $$PageVerificationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get page =>
      $composableBuilder(column: $table.page, builder: (column) => column);

  GeneratedColumn<String> get pageHash =>
      $composableBuilder(column: $table.pageHash, builder: (column) => column);

  GeneratedColumn<int> get pipelineVersion => $composableBuilder(
    column: $table.pipelineVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<String> get errorCode =>
      $composableBuilder(column: $table.errorCode, builder: (column) => column);

  GeneratedColumn<String> get model =>
      $composableBuilder(column: $table.model, builder: (column) => column);

  GeneratedColumn<String> get resultJson => $composableBuilder(
    column: $table.resultJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetsJson => $composableBuilder(
    column: $table.targetsJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$DocumentsTableAnnotationComposer get documentId {
    final $$DocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.documentId,
      referencedTable: $db.documents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.documents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PageVerificationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PageVerificationsTable,
          PageVerificationRow,
          $$PageVerificationsTableFilterComposer,
          $$PageVerificationsTableOrderingComposer,
          $$PageVerificationsTableAnnotationComposer,
          $$PageVerificationsTableCreateCompanionBuilder,
          $$PageVerificationsTableUpdateCompanionBuilder,
          (PageVerificationRow, $$PageVerificationsTableReferences),
          PageVerificationRow,
          PrefetchHooks Function({bool documentId})
        > {
  $$PageVerificationsTableTableManager(
    _$AppDatabase db,
    $PageVerificationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PageVerificationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PageVerificationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PageVerificationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> documentId = const Value.absent(),
                Value<int> page = const Value.absent(),
                Value<String> pageHash = const Value.absent(),
                Value<int> pipelineVersion = const Value.absent(),
                Value<String> scope = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<String?> errorCode = const Value.absent(),
                Value<String?> model = const Value.absent(),
                Value<String?> resultJson = const Value.absent(),
                Value<String?> targetsJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => PageVerificationsCompanion(
                id: id,
                documentId: documentId,
                page: page,
                pageHash: pageHash,
                pipelineVersion: pipelineVersion,
                scope: scope,
                mode: mode,
                status: status,
                attempts: attempts,
                errorCode: errorCode,
                model: model,
                resultJson: resultJson,
                targetsJson: targetsJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int documentId,
                required int page,
                required String pageHash,
                required int pipelineVersion,
                required String scope,
                required String mode,
                required String status,
                Value<int> attempts = const Value.absent(),
                Value<String?> errorCode = const Value.absent(),
                Value<String?> model = const Value.absent(),
                Value<String?> resultJson = const Value.absent(),
                Value<String?> targetsJson = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
              }) => PageVerificationsCompanion.insert(
                id: id,
                documentId: documentId,
                page: page,
                pageHash: pageHash,
                pipelineVersion: pipelineVersion,
                scope: scope,
                mode: mode,
                status: status,
                attempts: attempts,
                errorCode: errorCode,
                model: model,
                resultJson: resultJson,
                targetsJson: targetsJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PageVerificationsTable, PageVerificationRow>(
                    table,
                  ),
                  $$PageVerificationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({documentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (documentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.documentId,
                        referencedTable: $$PageVerificationsTableReferences
                            ._documentIdTable(db),
                        referencedColumn: $$PageVerificationsTableReferences
                            ._documentIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PageVerificationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PageVerificationsTable,
      PageVerificationRow,
      $$PageVerificationsTableFilterComposer,
      $$PageVerificationsTableOrderingComposer,
      $$PageVerificationsTableAnnotationComposer,
      $$PageVerificationsTableCreateCompanionBuilder,
      $$PageVerificationsTableUpdateCompanionBuilder,
      (PageVerificationRow, $$PageVerificationsTableReferences),
      PageVerificationRow,
      PrefetchHooks Function({bool documentId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$PeopleTableTableManager get people =>
      $$PeopleTableTableManager(_db, _db.people);
  $$HospitalsTableTableManager get hospitals =>
      $$HospitalsTableTableManager(_db, _db.hospitals);
  $$HospitalVisitsTableTableManager get hospitalVisits =>
      $$HospitalVisitsTableTableManager(_db, _db.hospitalVisits);
  $$DocumentsTableTableManager get documents =>
      $$DocumentsTableTableManager(_db, _db.documents);
  $$ReferenceSectionsTableTableManager get referenceSections =>
      $$ReferenceSectionsTableTableManager(_db, _db.referenceSections);
  $$LabResultsTableTableManager get labResults =>
      $$LabResultsTableTableManager(_db, _db.labResults);
  $$MedicinesTableTableManager get medicines =>
      $$MedicinesTableTableManager(_db, _db.medicines);
  $$ImagingReportsTableTableManager get imagingReports =>
      $$ImagingReportsTableTableManager(_db, _db.imagingReports);
  $$MedicalBillsTableTableManager get medicalBills =>
      $$MedicalBillsTableTableManager(_db, _db.medicalBills);
  $$BillItemsTableTableManager get billItems =>
      $$BillItemsTableTableManager(_db, _db.billItems);
  $$DischargeDetailsTableTableManager get dischargeDetails =>
      $$DischargeDetailsTableTableManager(_db, _db.dischargeDetails);
  $$DischargeItemsTableTableManager get dischargeItems =>
      $$DischargeItemsTableTableManager(_db, _db.dischargeItems);
  $$MedicationPlansTableTableManager get medicationPlans =>
      $$MedicationPlansTableTableManager(_db, _db.medicationPlans);
  $$RemindersTableTableManager get reminders =>
      $$RemindersTableTableManager(_db, _db.reminders);
  $$EmergencyInfoTableTableManager get emergencyInfo =>
      $$EmergencyInfoTableTableManager(_db, _db.emergencyInfo);
  $$AppointmentsTableTableManager get appointments =>
      $$AppointmentsTableTableManager(_db, _db.appointments);
  $$DoseLogTableTableManager get doseLog =>
      $$DoseLogTableTableManager(_db, _db.doseLog);
  $$DocumentPagesTableTableManager get documentPages =>
      $$DocumentPagesTableTableManager(_db, _db.documentPages);
  $$FieldReviewsTableTableManager get fieldReviews =>
      $$FieldReviewsTableTableManager(_db, _db.fieldReviews);
  $$PageVerificationsTableTableManager get pageVerifications =>
      $$PageVerificationsTableTableManager(_db, _db.pageVerifications);
}
