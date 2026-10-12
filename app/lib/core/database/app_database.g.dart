// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CyclesTable extends Cycles with TableInfo<$CyclesTable, Cycle> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CyclesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _flowIntensityMeta = const VerificationMeta(
    'flowIntensity',
  );
  @override
  late final GeneratedColumn<int> flowIntensity = GeneratedColumn<int>(
    'flow_intensity',
    aliasedName,
    true,
    type: DriftSqlType.int,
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
    startDate,
    endDate,
    flowIntensity,
    notes,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cycles';
  @override
  VerificationContext validateIntegrity(
    Insertable<Cycle> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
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
    if (data.containsKey('flow_intensity')) {
      context.handle(
        _flowIntensityMeta,
        flowIntensity.isAcceptableOrUnknown(
          data['flow_intensity']!,
          _flowIntensityMeta,
        ),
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
  Cycle map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Cycle(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_date'],
      )!,
      endDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end_date'],
      ),
      flowIntensity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}flow_intensity'],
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
  $CyclesTable createAlias(String alias) {
    return $CyclesTable(attachedDatabase, alias);
  }
}

class Cycle extends DataClass implements Insertable<Cycle> {
  final int id;
  final DateTime startDate;
  final DateTime? endDate;
  final int? flowIntensity;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  const Cycle({
    required this.id,
    required this.startDate,
    this.endDate,
    this.flowIntensity,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['start_date'] = Variable<DateTime>(startDate);
    if (!nullToAbsent || endDate != null) {
      map['end_date'] = Variable<DateTime>(endDate);
    }
    if (!nullToAbsent || flowIntensity != null) {
      map['flow_intensity'] = Variable<int>(flowIntensity);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CyclesCompanion toCompanion(bool nullToAbsent) {
    return CyclesCompanion(
      id: Value(id),
      startDate: Value(startDate),
      endDate: endDate == null && nullToAbsent
          ? const Value.absent()
          : Value(endDate),
      flowIntensity: flowIntensity == null && nullToAbsent
          ? const Value.absent()
          : Value(flowIntensity),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Cycle.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Cycle(
      id: serializer.fromJson<int>(json['id']),
      startDate: serializer.fromJson<DateTime>(json['startDate']),
      endDate: serializer.fromJson<DateTime?>(json['endDate']),
      flowIntensity: serializer.fromJson<int?>(json['flowIntensity']),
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
      'startDate': serializer.toJson<DateTime>(startDate),
      'endDate': serializer.toJson<DateTime?>(endDate),
      'flowIntensity': serializer.toJson<int?>(flowIntensity),
      'notes': serializer.toJson<String?>(notes),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Cycle copyWith({
    int? id,
    DateTime? startDate,
    Value<DateTime?> endDate = const Value.absent(),
    Value<int?> flowIntensity = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Cycle(
    id: id ?? this.id,
    startDate: startDate ?? this.startDate,
    endDate: endDate.present ? endDate.value : this.endDate,
    flowIntensity: flowIntensity.present
        ? flowIntensity.value
        : this.flowIntensity,
    notes: notes.present ? notes.value : this.notes,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Cycle copyWithCompanion(CyclesCompanion data) {
    return Cycle(
      id: data.id.present ? data.id.value : this.id,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      flowIntensity: data.flowIntensity.present
          ? data.flowIntensity.value
          : this.flowIntensity,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Cycle(')
          ..write('id: $id, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('flowIntensity: $flowIntensity, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    startDate,
    endDate,
    flowIntensity,
    notes,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Cycle &&
          other.id == this.id &&
          other.startDate == this.startDate &&
          other.endDate == this.endDate &&
          other.flowIntensity == this.flowIntensity &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CyclesCompanion extends UpdateCompanion<Cycle> {
  final Value<int> id;
  final Value<DateTime> startDate;
  final Value<DateTime?> endDate;
  final Value<int?> flowIntensity;
  final Value<String?> notes;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const CyclesCompanion({
    this.id = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.flowIntensity = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  CyclesCompanion.insert({
    this.id = const Value.absent(),
    required DateTime startDate,
    this.endDate = const Value.absent(),
    this.flowIntensity = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : startDate = Value(startDate);
  static Insertable<Cycle> custom({
    Expression<int>? id,
    Expression<DateTime>? startDate,
    Expression<DateTime>? endDate,
    Expression<int>? flowIntensity,
    Expression<String>? notes,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (flowIntensity != null) 'flow_intensity': flowIntensity,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  CyclesCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? startDate,
    Value<DateTime?>? endDate,
    Value<int?>? flowIntensity,
    Value<String?>? notes,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return CyclesCompanion(
      id: id ?? this.id,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      flowIntensity: flowIntensity ?? this.flowIntensity,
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
    if (startDate.present) {
      map['start_date'] = Variable<DateTime>(startDate.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<DateTime>(endDate.value);
    }
    if (flowIntensity.present) {
      map['flow_intensity'] = Variable<int>(flowIntensity.value);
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
    return (StringBuffer('CyclesCompanion(')
          ..write('id: $id, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('flowIntensity: $flowIntensity, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $DailyLogsTable extends DailyLogs
    with TableInfo<$DailyLogsTable, DailyLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailyLogsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _cycleIdMeta = const VerificationMeta(
    'cycleId',
  );
  @override
  late final GeneratedColumn<int> cycleId = GeneratedColumn<int>(
    'cycle_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cycles (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _moodMeta = const VerificationMeta('mood');
  @override
  late final GeneratedColumn<int> mood = GeneratedColumn<int>(
    'mood',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _energyMeta = const VerificationMeta('energy');
  @override
  late final GeneratedColumn<int> energy = GeneratedColumn<int>(
    'energy',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sleepHoursMeta = const VerificationMeta(
    'sleepHours',
  );
  @override
  late final GeneratedColumn<double> sleepHours = GeneratedColumn<double>(
    'sleep_hours',
    aliasedName,
    true,
    type: DriftSqlType.double,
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
    date,
    cycleId,
    mood,
    energy,
    sleepHours,
    notes,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<DailyLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('cycle_id')) {
      context.handle(
        _cycleIdMeta,
        cycleId.isAcceptableOrUnknown(data['cycle_id']!, _cycleIdMeta),
      );
    }
    if (data.containsKey('mood')) {
      context.handle(
        _moodMeta,
        mood.isAcceptableOrUnknown(data['mood']!, _moodMeta),
      );
    }
    if (data.containsKey('energy')) {
      context.handle(
        _energyMeta,
        energy.isAcceptableOrUnknown(data['energy']!, _energyMeta),
      );
    }
    if (data.containsKey('sleep_hours')) {
      context.handle(
        _sleepHoursMeta,
        sleepHours.isAcceptableOrUnknown(data['sleep_hours']!, _sleepHoursMeta),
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
  DailyLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailyLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}date'],
      )!,
      cycleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cycle_id'],
      ),
      mood: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}mood'],
      ),
      energy: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}energy'],
      ),
      sleepHours: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sleep_hours'],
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
  $DailyLogsTable createAlias(String alias) {
    return $DailyLogsTable(attachedDatabase, alias);
  }
}

class DailyLog extends DataClass implements Insertable<DailyLog> {
  final int id;
  final DateTime date;
  final int? cycleId;
  final int? mood;
  final int? energy;
  final double? sleepHours;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  const DailyLog({
    required this.id,
    required this.date,
    this.cycleId,
    this.mood,
    this.energy,
    this.sleepHours,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['date'] = Variable<DateTime>(date);
    if (!nullToAbsent || cycleId != null) {
      map['cycle_id'] = Variable<int>(cycleId);
    }
    if (!nullToAbsent || mood != null) {
      map['mood'] = Variable<int>(mood);
    }
    if (!nullToAbsent || energy != null) {
      map['energy'] = Variable<int>(energy);
    }
    if (!nullToAbsent || sleepHours != null) {
      map['sleep_hours'] = Variable<double>(sleepHours);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DailyLogsCompanion toCompanion(bool nullToAbsent) {
    return DailyLogsCompanion(
      id: Value(id),
      date: Value(date),
      cycleId: cycleId == null && nullToAbsent
          ? const Value.absent()
          : Value(cycleId),
      mood: mood == null && nullToAbsent ? const Value.absent() : Value(mood),
      energy: energy == null && nullToAbsent
          ? const Value.absent()
          : Value(energy),
      sleepHours: sleepHours == null && nullToAbsent
          ? const Value.absent()
          : Value(sleepHours),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory DailyLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailyLog(
      id: serializer.fromJson<int>(json['id']),
      date: serializer.fromJson<DateTime>(json['date']),
      cycleId: serializer.fromJson<int?>(json['cycleId']),
      mood: serializer.fromJson<int?>(json['mood']),
      energy: serializer.fromJson<int?>(json['energy']),
      sleepHours: serializer.fromJson<double?>(json['sleepHours']),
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
      'date': serializer.toJson<DateTime>(date),
      'cycleId': serializer.toJson<int?>(cycleId),
      'mood': serializer.toJson<int?>(mood),
      'energy': serializer.toJson<int?>(energy),
      'sleepHours': serializer.toJson<double?>(sleepHours),
      'notes': serializer.toJson<String?>(notes),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  DailyLog copyWith({
    int? id,
    DateTime? date,
    Value<int?> cycleId = const Value.absent(),
    Value<int?> mood = const Value.absent(),
    Value<int?> energy = const Value.absent(),
    Value<double?> sleepHours = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => DailyLog(
    id: id ?? this.id,
    date: date ?? this.date,
    cycleId: cycleId.present ? cycleId.value : this.cycleId,
    mood: mood.present ? mood.value : this.mood,
    energy: energy.present ? energy.value : this.energy,
    sleepHours: sleepHours.present ? sleepHours.value : this.sleepHours,
    notes: notes.present ? notes.value : this.notes,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  DailyLog copyWithCompanion(DailyLogsCompanion data) {
    return DailyLog(
      id: data.id.present ? data.id.value : this.id,
      date: data.date.present ? data.date.value : this.date,
      cycleId: data.cycleId.present ? data.cycleId.value : this.cycleId,
      mood: data.mood.present ? data.mood.value : this.mood,
      energy: data.energy.present ? data.energy.value : this.energy,
      sleepHours: data.sleepHours.present
          ? data.sleepHours.value
          : this.sleepHours,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailyLog(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('cycleId: $cycleId, ')
          ..write('mood: $mood, ')
          ..write('energy: $energy, ')
          ..write('sleepHours: $sleepHours, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    date,
    cycleId,
    mood,
    energy,
    sleepHours,
    notes,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailyLog &&
          other.id == this.id &&
          other.date == this.date &&
          other.cycleId == this.cycleId &&
          other.mood == this.mood &&
          other.energy == this.energy &&
          other.sleepHours == this.sleepHours &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class DailyLogsCompanion extends UpdateCompanion<DailyLog> {
  final Value<int> id;
  final Value<DateTime> date;
  final Value<int?> cycleId;
  final Value<int?> mood;
  final Value<int?> energy;
  final Value<double?> sleepHours;
  final Value<String?> notes;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const DailyLogsCompanion({
    this.id = const Value.absent(),
    this.date = const Value.absent(),
    this.cycleId = const Value.absent(),
    this.mood = const Value.absent(),
    this.energy = const Value.absent(),
    this.sleepHours = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  DailyLogsCompanion.insert({
    this.id = const Value.absent(),
    required DateTime date,
    this.cycleId = const Value.absent(),
    this.mood = const Value.absent(),
    this.energy = const Value.absent(),
    this.sleepHours = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : date = Value(date);
  static Insertable<DailyLog> custom({
    Expression<int>? id,
    Expression<DateTime>? date,
    Expression<int>? cycleId,
    Expression<int>? mood,
    Expression<int>? energy,
    Expression<double>? sleepHours,
    Expression<String>? notes,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (date != null) 'date': date,
      if (cycleId != null) 'cycle_id': cycleId,
      if (mood != null) 'mood': mood,
      if (energy != null) 'energy': energy,
      if (sleepHours != null) 'sleep_hours': sleepHours,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  DailyLogsCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? date,
    Value<int?>? cycleId,
    Value<int?>? mood,
    Value<int?>? energy,
    Value<double?>? sleepHours,
    Value<String?>? notes,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return DailyLogsCompanion(
      id: id ?? this.id,
      date: date ?? this.date,
      cycleId: cycleId ?? this.cycleId,
      mood: mood ?? this.mood,
      energy: energy ?? this.energy,
      sleepHours: sleepHours ?? this.sleepHours,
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
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (cycleId.present) {
      map['cycle_id'] = Variable<int>(cycleId.value);
    }
    if (mood.present) {
      map['mood'] = Variable<int>(mood.value);
    }
    if (energy.present) {
      map['energy'] = Variable<int>(energy.value);
    }
    if (sleepHours.present) {
      map['sleep_hours'] = Variable<double>(sleepHours.value);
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
    return (StringBuffer('DailyLogsCompanion(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('cycleId: $cycleId, ')
          ..write('mood: $mood, ')
          ..write('energy: $energy, ')
          ..write('sleepHours: $sleepHours, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $SymptomsTable extends Symptoms with TableInfo<$SymptomsTable, Symptom> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SymptomsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _dailyLogIdMeta = const VerificationMeta(
    'dailyLogId',
  );
  @override
  late final GeneratedColumn<int> dailyLogId = GeneratedColumn<int>(
    'daily_log_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES daily_logs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _symptomTypeMeta = const VerificationMeta(
    'symptomType',
  );
  @override
  late final GeneratedColumn<String> symptomType = GeneratedColumn<String>(
    'symptom_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _severityMeta = const VerificationMeta(
    'severity',
  );
  @override
  late final GeneratedColumn<int> severity = GeneratedColumn<int>(
    'severity',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  List<GeneratedColumn> get $columns => [id, dailyLogId, symptomType, severity];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'symptoms';
  @override
  VerificationContext validateIntegrity(
    Insertable<Symptom> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('daily_log_id')) {
      context.handle(
        _dailyLogIdMeta,
        dailyLogId.isAcceptableOrUnknown(
          data['daily_log_id']!,
          _dailyLogIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dailyLogIdMeta);
    }
    if (data.containsKey('symptom_type')) {
      context.handle(
        _symptomTypeMeta,
        symptomType.isAcceptableOrUnknown(
          data['symptom_type']!,
          _symptomTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_symptomTypeMeta);
    }
    if (data.containsKey('severity')) {
      context.handle(
        _severityMeta,
        severity.isAcceptableOrUnknown(data['severity']!, _severityMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {dailyLogId, symptomType},
  ];
  @override
  Symptom map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Symptom(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      dailyLogId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}daily_log_id'],
      )!,
      symptomType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}symptom_type'],
      )!,
      severity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}severity'],
      )!,
    );
  }

  @override
  $SymptomsTable createAlias(String alias) {
    return $SymptomsTable(attachedDatabase, alias);
  }
}

class Symptom extends DataClass implements Insertable<Symptom> {
  final int id;
  final int dailyLogId;
  final String symptomType;
  final int severity;
  const Symptom({
    required this.id,
    required this.dailyLogId,
    required this.symptomType,
    required this.severity,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['daily_log_id'] = Variable<int>(dailyLogId);
    map['symptom_type'] = Variable<String>(symptomType);
    map['severity'] = Variable<int>(severity);
    return map;
  }

  SymptomsCompanion toCompanion(bool nullToAbsent) {
    return SymptomsCompanion(
      id: Value(id),
      dailyLogId: Value(dailyLogId),
      symptomType: Value(symptomType),
      severity: Value(severity),
    );
  }

  factory Symptom.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Symptom(
      id: serializer.fromJson<int>(json['id']),
      dailyLogId: serializer.fromJson<int>(json['dailyLogId']),
      symptomType: serializer.fromJson<String>(json['symptomType']),
      severity: serializer.fromJson<int>(json['severity']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'dailyLogId': serializer.toJson<int>(dailyLogId),
      'symptomType': serializer.toJson<String>(symptomType),
      'severity': serializer.toJson<int>(severity),
    };
  }

  Symptom copyWith({
    int? id,
    int? dailyLogId,
    String? symptomType,
    int? severity,
  }) => Symptom(
    id: id ?? this.id,
    dailyLogId: dailyLogId ?? this.dailyLogId,
    symptomType: symptomType ?? this.symptomType,
    severity: severity ?? this.severity,
  );
  Symptom copyWithCompanion(SymptomsCompanion data) {
    return Symptom(
      id: data.id.present ? data.id.value : this.id,
      dailyLogId: data.dailyLogId.present
          ? data.dailyLogId.value
          : this.dailyLogId,
      symptomType: data.symptomType.present
          ? data.symptomType.value
          : this.symptomType,
      severity: data.severity.present ? data.severity.value : this.severity,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Symptom(')
          ..write('id: $id, ')
          ..write('dailyLogId: $dailyLogId, ')
          ..write('symptomType: $symptomType, ')
          ..write('severity: $severity')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, dailyLogId, symptomType, severity);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Symptom &&
          other.id == this.id &&
          other.dailyLogId == this.dailyLogId &&
          other.symptomType == this.symptomType &&
          other.severity == this.severity);
}

class SymptomsCompanion extends UpdateCompanion<Symptom> {
  final Value<int> id;
  final Value<int> dailyLogId;
  final Value<String> symptomType;
  final Value<int> severity;
  const SymptomsCompanion({
    this.id = const Value.absent(),
    this.dailyLogId = const Value.absent(),
    this.symptomType = const Value.absent(),
    this.severity = const Value.absent(),
  });
  SymptomsCompanion.insert({
    this.id = const Value.absent(),
    required int dailyLogId,
    required String symptomType,
    this.severity = const Value.absent(),
  }) : dailyLogId = Value(dailyLogId),
       symptomType = Value(symptomType);
  static Insertable<Symptom> custom({
    Expression<int>? id,
    Expression<int>? dailyLogId,
    Expression<String>? symptomType,
    Expression<int>? severity,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (dailyLogId != null) 'daily_log_id': dailyLogId,
      if (symptomType != null) 'symptom_type': symptomType,
      if (severity != null) 'severity': severity,
    });
  }

  SymptomsCompanion copyWith({
    Value<int>? id,
    Value<int>? dailyLogId,
    Value<String>? symptomType,
    Value<int>? severity,
  }) {
    return SymptomsCompanion(
      id: id ?? this.id,
      dailyLogId: dailyLogId ?? this.dailyLogId,
      symptomType: symptomType ?? this.symptomType,
      severity: severity ?? this.severity,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (dailyLogId.present) {
      map['daily_log_id'] = Variable<int>(dailyLogId.value);
    }
    if (symptomType.present) {
      map['symptom_type'] = Variable<String>(symptomType.value);
    }
    if (severity.present) {
      map['severity'] = Variable<int>(severity.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SymptomsCompanion(')
          ..write('id: $id, ')
          ..write('dailyLogId: $dailyLogId, ')
          ..write('symptomType: $symptomType, ')
          ..write('severity: $severity')
          ..write(')'))
        .toString();
  }
}

class $PartnerConnectionsTable extends PartnerConnections
    with TableInfo<$PartnerConnectionsTable, PartnerConnection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PartnerConnectionsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _partnerDeviceIdMeta = const VerificationMeta(
    'partnerDeviceId',
  );
  @override
  late final GeneratedColumn<String> partnerDeviceId = GeneratedColumn<String>(
    'partner_device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _connectionCodeMeta = const VerificationMeta(
    'connectionCode',
  );
  @override
  late final GeneratedColumn<String> connectionCode = GeneratedColumn<String>(
    'connection_code',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 6,
      maxTextLength: 6,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scopePresetMeta = const VerificationMeta(
    'scopePreset',
  );
  @override
  late final GeneratedColumn<String> scopePreset = GeneratedColumn<String>(
    'scope_preset',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('period_timing'),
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
  static const VerificationMeta _expiresAtMeta = const VerificationMeta(
    'expiresAt',
  );
  @override
  late final GeneratedColumn<DateTime> expiresAt = GeneratedColumn<DateTime>(
    'expires_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('active'),
  );
  static const VerificationMeta _revokedAtMeta = const VerificationMeta(
    'revokedAt',
  );
  @override
  late final GeneratedColumn<DateTime> revokedAt = GeneratedColumn<DateTime>(
    'revoked_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _peerPublicKeyMeta = const VerificationMeta(
    'peerPublicKey',
  );
  @override
  late final GeneratedColumn<String> peerPublicKey = GeneratedColumn<String>(
    'peer_public_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastSyncedAtMeta = const VerificationMeta(
    'lastSyncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSyncedAt = GeneratedColumn<DateTime>(
    'last_synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastSummaryHashMeta = const VerificationMeta(
    'lastSummaryHash',
  );
  @override
  late final GeneratedColumn<String> lastSummaryHash = GeneratedColumn<String>(
    'last_summary_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayName,
    partnerDeviceId,
    connectionCode,
    scopePreset,
    createdAt,
    expiresAt,
    status,
    revokedAt,
    peerPublicKey,
    lastSyncedAt,
    lastSummaryHash,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'partner_connections';
  @override
  VerificationContext validateIntegrity(
    Insertable<PartnerConnection> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    }
    if (data.containsKey('partner_device_id')) {
      context.handle(
        _partnerDeviceIdMeta,
        partnerDeviceId.isAcceptableOrUnknown(
          data['partner_device_id']!,
          _partnerDeviceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_partnerDeviceIdMeta);
    }
    if (data.containsKey('connection_code')) {
      context.handle(
        _connectionCodeMeta,
        connectionCode.isAcceptableOrUnknown(
          data['connection_code']!,
          _connectionCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_connectionCodeMeta);
    }
    if (data.containsKey('scope_preset')) {
      context.handle(
        _scopePresetMeta,
        scopePreset.isAcceptableOrUnknown(
          data['scope_preset']!,
          _scopePresetMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('expires_at')) {
      context.handle(
        _expiresAtMeta,
        expiresAt.isAcceptableOrUnknown(data['expires_at']!, _expiresAtMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('revoked_at')) {
      context.handle(
        _revokedAtMeta,
        revokedAt.isAcceptableOrUnknown(data['revoked_at']!, _revokedAtMeta),
      );
    }
    if (data.containsKey('peer_public_key')) {
      context.handle(
        _peerPublicKeyMeta,
        peerPublicKey.isAcceptableOrUnknown(
          data['peer_public_key']!,
          _peerPublicKeyMeta,
        ),
      );
    }
    if (data.containsKey('last_synced_at')) {
      context.handle(
        _lastSyncedAtMeta,
        lastSyncedAt.isAcceptableOrUnknown(
          data['last_synced_at']!,
          _lastSyncedAtMeta,
        ),
      );
    }
    if (data.containsKey('last_summary_hash')) {
      context.handle(
        _lastSummaryHashMeta,
        lastSummaryHash.isAcceptableOrUnknown(
          data['last_summary_hash']!,
          _lastSummaryHashMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PartnerConnection map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PartnerConnection(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      partnerDeviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}partner_device_id'],
      )!,
      connectionCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}connection_code'],
      )!,
      scopePreset: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope_preset'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      expiresAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}expires_at'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      revokedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}revoked_at'],
      ),
      peerPublicKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}peer_public_key'],
      ),
      lastSyncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_synced_at'],
      ),
      lastSummaryHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_summary_hash'],
      ),
    );
  }

  @override
  $PartnerConnectionsTable createAlias(String alias) {
    return $PartnerConnectionsTable(attachedDatabase, alias);
  }
}

class PartnerConnection extends DataClass
    implements Insertable<PartnerConnection> {
  final int id;

  /// Owner-chosen display name shown to the partner ("Shared by [name]")
  /// and in the owner's dashboard. Free text, never a phone number.
  final String displayName;
  final String partnerDeviceId;

  /// The 6-char manual fallback code for the CURRENT pairing session.
  /// Regenerated for every pairing/QR; verified against the live session,
  /// not just the row.
  final String connectionCode;

  /// Consent scope preset: 'period_timing' | 'cycle_phases' | 'custom'.
  /// Per-field toggles live in shared_scopes.
  final String scopePreset;
  final DateTime createdAt;

  /// Consent expiry. Null = until revoked. Past expiry => sharing stops;
  /// the owner gets a discreet renewal prompt. No auto-renewal, ever.
  final DateTime? expiresAt;

  /// 'active' | 'revoked' | 'expired'. Derived from revokedAt/expiresAt at
  /// read time where possible; stamped here so list queries stay simple.
  final String status;
  final DateTime? revokedAt;

  /// Peer's X25519 public key (base64url) for re-sync sessions.
  final String? peerPublicKey;

  /// Last successful sync time, for the "updated 2h ago" copy.
  final DateTime? lastSyncedAt;

  /// SHA-256 hex of the last sent summary JSON (content never stored —
  /// the summary is visible in the mirror preview anyway).
  final String? lastSummaryHash;
  const PartnerConnection({
    required this.id,
    required this.displayName,
    required this.partnerDeviceId,
    required this.connectionCode,
    required this.scopePreset,
    required this.createdAt,
    this.expiresAt,
    required this.status,
    this.revokedAt,
    this.peerPublicKey,
    this.lastSyncedAt,
    this.lastSummaryHash,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['display_name'] = Variable<String>(displayName);
    map['partner_device_id'] = Variable<String>(partnerDeviceId);
    map['connection_code'] = Variable<String>(connectionCode);
    map['scope_preset'] = Variable<String>(scopePreset);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || expiresAt != null) {
      map['expires_at'] = Variable<DateTime>(expiresAt);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || revokedAt != null) {
      map['revoked_at'] = Variable<DateTime>(revokedAt);
    }
    if (!nullToAbsent || peerPublicKey != null) {
      map['peer_public_key'] = Variable<String>(peerPublicKey);
    }
    if (!nullToAbsent || lastSyncedAt != null) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt);
    }
    if (!nullToAbsent || lastSummaryHash != null) {
      map['last_summary_hash'] = Variable<String>(lastSummaryHash);
    }
    return map;
  }

  PartnerConnectionsCompanion toCompanion(bool nullToAbsent) {
    return PartnerConnectionsCompanion(
      id: Value(id),
      displayName: Value(displayName),
      partnerDeviceId: Value(partnerDeviceId),
      connectionCode: Value(connectionCode),
      scopePreset: Value(scopePreset),
      createdAt: Value(createdAt),
      expiresAt: expiresAt == null && nullToAbsent
          ? const Value.absent()
          : Value(expiresAt),
      status: Value(status),
      revokedAt: revokedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(revokedAt),
      peerPublicKey: peerPublicKey == null && nullToAbsent
          ? const Value.absent()
          : Value(peerPublicKey),
      lastSyncedAt: lastSyncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncedAt),
      lastSummaryHash: lastSummaryHash == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSummaryHash),
    );
  }

  factory PartnerConnection.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PartnerConnection(
      id: serializer.fromJson<int>(json['id']),
      displayName: serializer.fromJson<String>(json['displayName']),
      partnerDeviceId: serializer.fromJson<String>(json['partnerDeviceId']),
      connectionCode: serializer.fromJson<String>(json['connectionCode']),
      scopePreset: serializer.fromJson<String>(json['scopePreset']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      expiresAt: serializer.fromJson<DateTime?>(json['expiresAt']),
      status: serializer.fromJson<String>(json['status']),
      revokedAt: serializer.fromJson<DateTime?>(json['revokedAt']),
      peerPublicKey: serializer.fromJson<String?>(json['peerPublicKey']),
      lastSyncedAt: serializer.fromJson<DateTime?>(json['lastSyncedAt']),
      lastSummaryHash: serializer.fromJson<String?>(json['lastSummaryHash']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'displayName': serializer.toJson<String>(displayName),
      'partnerDeviceId': serializer.toJson<String>(partnerDeviceId),
      'connectionCode': serializer.toJson<String>(connectionCode),
      'scopePreset': serializer.toJson<String>(scopePreset),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'expiresAt': serializer.toJson<DateTime?>(expiresAt),
      'status': serializer.toJson<String>(status),
      'revokedAt': serializer.toJson<DateTime?>(revokedAt),
      'peerPublicKey': serializer.toJson<String?>(peerPublicKey),
      'lastSyncedAt': serializer.toJson<DateTime?>(lastSyncedAt),
      'lastSummaryHash': serializer.toJson<String?>(lastSummaryHash),
    };
  }

  PartnerConnection copyWith({
    int? id,
    String? displayName,
    String? partnerDeviceId,
    String? connectionCode,
    String? scopePreset,
    DateTime? createdAt,
    Value<DateTime?> expiresAt = const Value.absent(),
    String? status,
    Value<DateTime?> revokedAt = const Value.absent(),
    Value<String?> peerPublicKey = const Value.absent(),
    Value<DateTime?> lastSyncedAt = const Value.absent(),
    Value<String?> lastSummaryHash = const Value.absent(),
  }) => PartnerConnection(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    partnerDeviceId: partnerDeviceId ?? this.partnerDeviceId,
    connectionCode: connectionCode ?? this.connectionCode,
    scopePreset: scopePreset ?? this.scopePreset,
    createdAt: createdAt ?? this.createdAt,
    expiresAt: expiresAt.present ? expiresAt.value : this.expiresAt,
    status: status ?? this.status,
    revokedAt: revokedAt.present ? revokedAt.value : this.revokedAt,
    peerPublicKey: peerPublicKey.present
        ? peerPublicKey.value
        : this.peerPublicKey,
    lastSyncedAt: lastSyncedAt.present ? lastSyncedAt.value : this.lastSyncedAt,
    lastSummaryHash: lastSummaryHash.present
        ? lastSummaryHash.value
        : this.lastSummaryHash,
  );
  PartnerConnection copyWithCompanion(PartnerConnectionsCompanion data) {
    return PartnerConnection(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      partnerDeviceId: data.partnerDeviceId.present
          ? data.partnerDeviceId.value
          : this.partnerDeviceId,
      connectionCode: data.connectionCode.present
          ? data.connectionCode.value
          : this.connectionCode,
      scopePreset: data.scopePreset.present
          ? data.scopePreset.value
          : this.scopePreset,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
      status: data.status.present ? data.status.value : this.status,
      revokedAt: data.revokedAt.present ? data.revokedAt.value : this.revokedAt,
      peerPublicKey: data.peerPublicKey.present
          ? data.peerPublicKey.value
          : this.peerPublicKey,
      lastSyncedAt: data.lastSyncedAt.present
          ? data.lastSyncedAt.value
          : this.lastSyncedAt,
      lastSummaryHash: data.lastSummaryHash.present
          ? data.lastSummaryHash.value
          : this.lastSummaryHash,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PartnerConnection(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('partnerDeviceId: $partnerDeviceId, ')
          ..write('connectionCode: $connectionCode, ')
          ..write('scopePreset: $scopePreset, ')
          ..write('createdAt: $createdAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('status: $status, ')
          ..write('revokedAt: $revokedAt, ')
          ..write('peerPublicKey: $peerPublicKey, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('lastSummaryHash: $lastSummaryHash')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    displayName,
    partnerDeviceId,
    connectionCode,
    scopePreset,
    createdAt,
    expiresAt,
    status,
    revokedAt,
    peerPublicKey,
    lastSyncedAt,
    lastSummaryHash,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PartnerConnection &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.partnerDeviceId == this.partnerDeviceId &&
          other.connectionCode == this.connectionCode &&
          other.scopePreset == this.scopePreset &&
          other.createdAt == this.createdAt &&
          other.expiresAt == this.expiresAt &&
          other.status == this.status &&
          other.revokedAt == this.revokedAt &&
          other.peerPublicKey == this.peerPublicKey &&
          other.lastSyncedAt == this.lastSyncedAt &&
          other.lastSummaryHash == this.lastSummaryHash);
}

class PartnerConnectionsCompanion extends UpdateCompanion<PartnerConnection> {
  final Value<int> id;
  final Value<String> displayName;
  final Value<String> partnerDeviceId;
  final Value<String> connectionCode;
  final Value<String> scopePreset;
  final Value<DateTime> createdAt;
  final Value<DateTime?> expiresAt;
  final Value<String> status;
  final Value<DateTime?> revokedAt;
  final Value<String?> peerPublicKey;
  final Value<DateTime?> lastSyncedAt;
  final Value<String?> lastSummaryHash;
  const PartnerConnectionsCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.partnerDeviceId = const Value.absent(),
    this.connectionCode = const Value.absent(),
    this.scopePreset = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.status = const Value.absent(),
    this.revokedAt = const Value.absent(),
    this.peerPublicKey = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.lastSummaryHash = const Value.absent(),
  });
  PartnerConnectionsCompanion.insert({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    required String partnerDeviceId,
    required String connectionCode,
    this.scopePreset = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.status = const Value.absent(),
    this.revokedAt = const Value.absent(),
    this.peerPublicKey = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.lastSummaryHash = const Value.absent(),
  }) : partnerDeviceId = Value(partnerDeviceId),
       connectionCode = Value(connectionCode);
  static Insertable<PartnerConnection> custom({
    Expression<int>? id,
    Expression<String>? displayName,
    Expression<String>? partnerDeviceId,
    Expression<String>? connectionCode,
    Expression<String>? scopePreset,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? expiresAt,
    Expression<String>? status,
    Expression<DateTime>? revokedAt,
    Expression<String>? peerPublicKey,
    Expression<DateTime>? lastSyncedAt,
    Expression<String>? lastSummaryHash,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (partnerDeviceId != null) 'partner_device_id': partnerDeviceId,
      if (connectionCode != null) 'connection_code': connectionCode,
      if (scopePreset != null) 'scope_preset': scopePreset,
      if (createdAt != null) 'created_at': createdAt,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (status != null) 'status': status,
      if (revokedAt != null) 'revoked_at': revokedAt,
      if (peerPublicKey != null) 'peer_public_key': peerPublicKey,
      if (lastSyncedAt != null) 'last_synced_at': lastSyncedAt,
      if (lastSummaryHash != null) 'last_summary_hash': lastSummaryHash,
    });
  }

  PartnerConnectionsCompanion copyWith({
    Value<int>? id,
    Value<String>? displayName,
    Value<String>? partnerDeviceId,
    Value<String>? connectionCode,
    Value<String>? scopePreset,
    Value<DateTime>? createdAt,
    Value<DateTime?>? expiresAt,
    Value<String>? status,
    Value<DateTime?>? revokedAt,
    Value<String?>? peerPublicKey,
    Value<DateTime?>? lastSyncedAt,
    Value<String?>? lastSummaryHash,
  }) {
    return PartnerConnectionsCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      partnerDeviceId: partnerDeviceId ?? this.partnerDeviceId,
      connectionCode: connectionCode ?? this.connectionCode,
      scopePreset: scopePreset ?? this.scopePreset,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      status: status ?? this.status,
      revokedAt: revokedAt ?? this.revokedAt,
      peerPublicKey: peerPublicKey ?? this.peerPublicKey,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastSummaryHash: lastSummaryHash ?? this.lastSummaryHash,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (partnerDeviceId.present) {
      map['partner_device_id'] = Variable<String>(partnerDeviceId.value);
    }
    if (connectionCode.present) {
      map['connection_code'] = Variable<String>(connectionCode.value);
    }
    if (scopePreset.present) {
      map['scope_preset'] = Variable<String>(scopePreset.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<DateTime>(expiresAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (revokedAt.present) {
      map['revoked_at'] = Variable<DateTime>(revokedAt.value);
    }
    if (peerPublicKey.present) {
      map['peer_public_key'] = Variable<String>(peerPublicKey.value);
    }
    if (lastSyncedAt.present) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt.value);
    }
    if (lastSummaryHash.present) {
      map['last_summary_hash'] = Variable<String>(lastSummaryHash.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PartnerConnectionsCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('partnerDeviceId: $partnerDeviceId, ')
          ..write('connectionCode: $connectionCode, ')
          ..write('scopePreset: $scopePreset, ')
          ..write('createdAt: $createdAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('status: $status, ')
          ..write('revokedAt: $revokedAt, ')
          ..write('peerPublicKey: $peerPublicKey, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('lastSummaryHash: $lastSummaryHash')
          ..write(')'))
        .toString();
  }
}

class $SharedScopesTable extends SharedScopes
    with TableInfo<$SharedScopesTable, SharedScope> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SharedScopesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _connectionIdMeta = const VerificationMeta(
    'connectionId',
  );
  @override
  late final GeneratedColumn<int> connectionId = GeneratedColumn<int>(
    'connection_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES partner_connections (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _fieldNameMeta = const VerificationMeta(
    'fieldName',
  );
  @override
  late final GeneratedColumn<String> fieldName = GeneratedColumn<String>(
    'field_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isEnabledMeta = const VerificationMeta(
    'isEnabled',
  );
  @override
  late final GeneratedColumn<bool> isEnabled = GeneratedColumn<bool>(
    'is_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    connectionId,
    fieldName,
    isEnabled,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shared_scopes';
  @override
  VerificationContext validateIntegrity(
    Insertable<SharedScope> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('connection_id')) {
      context.handle(
        _connectionIdMeta,
        connectionId.isAcceptableOrUnknown(
          data['connection_id']!,
          _connectionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_connectionIdMeta);
    }
    if (data.containsKey('field_name')) {
      context.handle(
        _fieldNameMeta,
        fieldName.isAcceptableOrUnknown(data['field_name']!, _fieldNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fieldNameMeta);
    }
    if (data.containsKey('is_enabled')) {
      context.handle(
        _isEnabledMeta,
        isEnabled.isAcceptableOrUnknown(data['is_enabled']!, _isEnabledMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {connectionId, fieldName},
  ];
  @override
  SharedScope map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SharedScope(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      connectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}connection_id'],
      )!,
      fieldName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}field_name'],
      )!,
      isEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_enabled'],
      )!,
    );
  }

  @override
  $SharedScopesTable createAlias(String alias) {
    return $SharedScopesTable(attachedDatabase, alias);
  }
}

class SharedScope extends DataClass implements Insertable<SharedScope> {
  final int id;
  final int connectionId;
  final String fieldName;
  final bool isEnabled;
  const SharedScope({
    required this.id,
    required this.connectionId,
    required this.fieldName,
    required this.isEnabled,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['connection_id'] = Variable<int>(connectionId);
    map['field_name'] = Variable<String>(fieldName);
    map['is_enabled'] = Variable<bool>(isEnabled);
    return map;
  }

  SharedScopesCompanion toCompanion(bool nullToAbsent) {
    return SharedScopesCompanion(
      id: Value(id),
      connectionId: Value(connectionId),
      fieldName: Value(fieldName),
      isEnabled: Value(isEnabled),
    );
  }

  factory SharedScope.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SharedScope(
      id: serializer.fromJson<int>(json['id']),
      connectionId: serializer.fromJson<int>(json['connectionId']),
      fieldName: serializer.fromJson<String>(json['fieldName']),
      isEnabled: serializer.fromJson<bool>(json['isEnabled']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'connectionId': serializer.toJson<int>(connectionId),
      'fieldName': serializer.toJson<String>(fieldName),
      'isEnabled': serializer.toJson<bool>(isEnabled),
    };
  }

  SharedScope copyWith({
    int? id,
    int? connectionId,
    String? fieldName,
    bool? isEnabled,
  }) => SharedScope(
    id: id ?? this.id,
    connectionId: connectionId ?? this.connectionId,
    fieldName: fieldName ?? this.fieldName,
    isEnabled: isEnabled ?? this.isEnabled,
  );
  SharedScope copyWithCompanion(SharedScopesCompanion data) {
    return SharedScope(
      id: data.id.present ? data.id.value : this.id,
      connectionId: data.connectionId.present
          ? data.connectionId.value
          : this.connectionId,
      fieldName: data.fieldName.present ? data.fieldName.value : this.fieldName,
      isEnabled: data.isEnabled.present ? data.isEnabled.value : this.isEnabled,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SharedScope(')
          ..write('id: $id, ')
          ..write('connectionId: $connectionId, ')
          ..write('fieldName: $fieldName, ')
          ..write('isEnabled: $isEnabled')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, connectionId, fieldName, isEnabled);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SharedScope &&
          other.id == this.id &&
          other.connectionId == this.connectionId &&
          other.fieldName == this.fieldName &&
          other.isEnabled == this.isEnabled);
}

class SharedScopesCompanion extends UpdateCompanion<SharedScope> {
  final Value<int> id;
  final Value<int> connectionId;
  final Value<String> fieldName;
  final Value<bool> isEnabled;
  const SharedScopesCompanion({
    this.id = const Value.absent(),
    this.connectionId = const Value.absent(),
    this.fieldName = const Value.absent(),
    this.isEnabled = const Value.absent(),
  });
  SharedScopesCompanion.insert({
    this.id = const Value.absent(),
    required int connectionId,
    required String fieldName,
    this.isEnabled = const Value.absent(),
  }) : connectionId = Value(connectionId),
       fieldName = Value(fieldName);
  static Insertable<SharedScope> custom({
    Expression<int>? id,
    Expression<int>? connectionId,
    Expression<String>? fieldName,
    Expression<bool>? isEnabled,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (connectionId != null) 'connection_id': connectionId,
      if (fieldName != null) 'field_name': fieldName,
      if (isEnabled != null) 'is_enabled': isEnabled,
    });
  }

  SharedScopesCompanion copyWith({
    Value<int>? id,
    Value<int>? connectionId,
    Value<String>? fieldName,
    Value<bool>? isEnabled,
  }) {
    return SharedScopesCompanion(
      id: id ?? this.id,
      connectionId: connectionId ?? this.connectionId,
      fieldName: fieldName ?? this.fieldName,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (connectionId.present) {
      map['connection_id'] = Variable<int>(connectionId.value);
    }
    if (fieldName.present) {
      map['field_name'] = Variable<String>(fieldName.value);
    }
    if (isEnabled.present) {
      map['is_enabled'] = Variable<bool>(isEnabled.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SharedScopesCompanion(')
          ..write('id: $id, ')
          ..write('connectionId: $connectionId, ')
          ..write('fieldName: $fieldName, ')
          ..write('isEnabled: $isEnabled')
          ..write(')'))
        .toString();
  }
}

class $PartnerAuditLogTable extends PartnerAuditLog
    with TableInfo<$PartnerAuditLogTable, PartnerAuditLogData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PartnerAuditLogTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _connectionIdMeta = const VerificationMeta(
    'connectionId',
  );
  @override
  late final GeneratedColumn<int> connectionId = GeneratedColumn<int>(
    'connection_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES partner_connections (id) ON DELETE SET NULL',
    ),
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
  static const VerificationMeta _eventTypeMeta = const VerificationMeta(
    'eventType',
  );
  @override
  late final GeneratedColumn<String> eventType = GeneratedColumn<String>(
    'event_type',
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
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _summaryHashMeta = const VerificationMeta(
    'summaryHash',
  );
  @override
  late final GeneratedColumn<String> summaryHash = GeneratedColumn<String>(
    'summary_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    connectionId,
    createdAt,
    eventType,
    detail,
    summaryHash,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'partner_audit_log';
  @override
  VerificationContext validateIntegrity(
    Insertable<PartnerAuditLogData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('connection_id')) {
      context.handle(
        _connectionIdMeta,
        connectionId.isAcceptableOrUnknown(
          data['connection_id']!,
          _connectionIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('event_type')) {
      context.handle(
        _eventTypeMeta,
        eventType.isAcceptableOrUnknown(data['event_type']!, _eventTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_eventTypeMeta);
    }
    if (data.containsKey('detail')) {
      context.handle(
        _detailMeta,
        detail.isAcceptableOrUnknown(data['detail']!, _detailMeta),
      );
    } else if (isInserting) {
      context.missing(_detailMeta);
    }
    if (data.containsKey('summary_hash')) {
      context.handle(
        _summaryHashMeta,
        summaryHash.isAcceptableOrUnknown(
          data['summary_hash']!,
          _summaryHashMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PartnerAuditLogData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PartnerAuditLogData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      connectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}connection_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      eventType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_type'],
      )!,
      detail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail'],
      )!,
      summaryHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}summary_hash'],
      ),
    );
  }

  @override
  $PartnerAuditLogTable createAlias(String alias) {
    return $PartnerAuditLogTable(attachedDatabase, alias);
  }
}

class PartnerAuditLogData extends DataClass
    implements Insertable<PartnerAuditLogData> {
  final int id;
  final int? connectionId;
  final DateTime createdAt;

  /// 'grant' | 'scope_change' | 'renewal' | 'revoked' | 'expired' |
  /// 'summary_sent' | 'pairing_started' | 'pairing_failed'
  final String eventType;

  /// Plain-language, human-readable detail, e.g.
  /// "Scope changed: fertile_window turned on".
  final String detail;

  /// SHA-256 hex of a sent summary payload (eventType 'summary_sent' only).
  final String? summaryHash;
  const PartnerAuditLogData({
    required this.id,
    this.connectionId,
    required this.createdAt,
    required this.eventType,
    required this.detail,
    this.summaryHash,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || connectionId != null) {
      map['connection_id'] = Variable<int>(connectionId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['event_type'] = Variable<String>(eventType);
    map['detail'] = Variable<String>(detail);
    if (!nullToAbsent || summaryHash != null) {
      map['summary_hash'] = Variable<String>(summaryHash);
    }
    return map;
  }

  PartnerAuditLogCompanion toCompanion(bool nullToAbsent) {
    return PartnerAuditLogCompanion(
      id: Value(id),
      connectionId: connectionId == null && nullToAbsent
          ? const Value.absent()
          : Value(connectionId),
      createdAt: Value(createdAt),
      eventType: Value(eventType),
      detail: Value(detail),
      summaryHash: summaryHash == null && nullToAbsent
          ? const Value.absent()
          : Value(summaryHash),
    );
  }

  factory PartnerAuditLogData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PartnerAuditLogData(
      id: serializer.fromJson<int>(json['id']),
      connectionId: serializer.fromJson<int?>(json['connectionId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      eventType: serializer.fromJson<String>(json['eventType']),
      detail: serializer.fromJson<String>(json['detail']),
      summaryHash: serializer.fromJson<String?>(json['summaryHash']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'connectionId': serializer.toJson<int?>(connectionId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'eventType': serializer.toJson<String>(eventType),
      'detail': serializer.toJson<String>(detail),
      'summaryHash': serializer.toJson<String?>(summaryHash),
    };
  }

  PartnerAuditLogData copyWith({
    int? id,
    Value<int?> connectionId = const Value.absent(),
    DateTime? createdAt,
    String? eventType,
    String? detail,
    Value<String?> summaryHash = const Value.absent(),
  }) => PartnerAuditLogData(
    id: id ?? this.id,
    connectionId: connectionId.present ? connectionId.value : this.connectionId,
    createdAt: createdAt ?? this.createdAt,
    eventType: eventType ?? this.eventType,
    detail: detail ?? this.detail,
    summaryHash: summaryHash.present ? summaryHash.value : this.summaryHash,
  );
  PartnerAuditLogData copyWithCompanion(PartnerAuditLogCompanion data) {
    return PartnerAuditLogData(
      id: data.id.present ? data.id.value : this.id,
      connectionId: data.connectionId.present
          ? data.connectionId.value
          : this.connectionId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      eventType: data.eventType.present ? data.eventType.value : this.eventType,
      detail: data.detail.present ? data.detail.value : this.detail,
      summaryHash: data.summaryHash.present
          ? data.summaryHash.value
          : this.summaryHash,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PartnerAuditLogData(')
          ..write('id: $id, ')
          ..write('connectionId: $connectionId, ')
          ..write('createdAt: $createdAt, ')
          ..write('eventType: $eventType, ')
          ..write('detail: $detail, ')
          ..write('summaryHash: $summaryHash')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, connectionId, createdAt, eventType, detail, summaryHash);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PartnerAuditLogData &&
          other.id == this.id &&
          other.connectionId == this.connectionId &&
          other.createdAt == this.createdAt &&
          other.eventType == this.eventType &&
          other.detail == this.detail &&
          other.summaryHash == this.summaryHash);
}

class PartnerAuditLogCompanion extends UpdateCompanion<PartnerAuditLogData> {
  final Value<int> id;
  final Value<int?> connectionId;
  final Value<DateTime> createdAt;
  final Value<String> eventType;
  final Value<String> detail;
  final Value<String?> summaryHash;
  const PartnerAuditLogCompanion({
    this.id = const Value.absent(),
    this.connectionId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.eventType = const Value.absent(),
    this.detail = const Value.absent(),
    this.summaryHash = const Value.absent(),
  });
  PartnerAuditLogCompanion.insert({
    this.id = const Value.absent(),
    this.connectionId = const Value.absent(),
    this.createdAt = const Value.absent(),
    required String eventType,
    required String detail,
    this.summaryHash = const Value.absent(),
  }) : eventType = Value(eventType),
       detail = Value(detail);
  static Insertable<PartnerAuditLogData> custom({
    Expression<int>? id,
    Expression<int>? connectionId,
    Expression<DateTime>? createdAt,
    Expression<String>? eventType,
    Expression<String>? detail,
    Expression<String>? summaryHash,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (connectionId != null) 'connection_id': connectionId,
      if (createdAt != null) 'created_at': createdAt,
      if (eventType != null) 'event_type': eventType,
      if (detail != null) 'detail': detail,
      if (summaryHash != null) 'summary_hash': summaryHash,
    });
  }

  PartnerAuditLogCompanion copyWith({
    Value<int>? id,
    Value<int?>? connectionId,
    Value<DateTime>? createdAt,
    Value<String>? eventType,
    Value<String>? detail,
    Value<String?>? summaryHash,
  }) {
    return PartnerAuditLogCompanion(
      id: id ?? this.id,
      connectionId: connectionId ?? this.connectionId,
      createdAt: createdAt ?? this.createdAt,
      eventType: eventType ?? this.eventType,
      detail: detail ?? this.detail,
      summaryHash: summaryHash ?? this.summaryHash,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (connectionId.present) {
      map['connection_id'] = Variable<int>(connectionId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (eventType.present) {
      map['event_type'] = Variable<String>(eventType.value);
    }
    if (detail.present) {
      map['detail'] = Variable<String>(detail.value);
    }
    if (summaryHash.present) {
      map['summary_hash'] = Variable<String>(summaryHash.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PartnerAuditLogCompanion(')
          ..write('id: $id, ')
          ..write('connectionId: $connectionId, ')
          ..write('createdAt: $createdAt, ')
          ..write('eventType: $eventType, ')
          ..write('detail: $detail, ')
          ..write('summaryHash: $summaryHash')
          ..write(')'))
        .toString();
  }
}

class $ReceivedSharesTable extends ReceivedShares
    with TableInfo<$ReceivedSharesTable, ReceivedShare> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReceivedSharesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _ownerDisplayNameMeta = const VerificationMeta(
    'ownerDisplayName',
  );
  @override
  late final GeneratedColumn<String> ownerDisplayName = GeneratedColumn<String>(
    'owner_display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerPublicKeyMeta = const VerificationMeta(
    'ownerPublicKey',
  );
  @override
  late final GeneratedColumn<String> ownerPublicKey = GeneratedColumn<String>(
    'owner_public_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _summaryJsonMeta = const VerificationMeta(
    'summaryJson',
  );
  @override
  late final GeneratedColumn<String> summaryJson = GeneratedColumn<String>(
    'summary_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta(
    'receivedAt',
  );
  @override
  late final GeneratedColumn<DateTime> receivedAt = GeneratedColumn<DateTime>(
    'received_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _grantExpiresAtMeta = const VerificationMeta(
    'grantExpiresAt',
  );
  @override
  late final GeneratedColumn<DateTime> grantExpiresAt =
      GeneratedColumn<DateTime>(
        'grant_expires_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _endedAtMeta = const VerificationMeta(
    'endedAt',
  );
  @override
  late final GeneratedColumn<DateTime> endedAt = GeneratedColumn<DateTime>(
    'ended_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerDisplayName,
    ownerPublicKey,
    summaryJson,
    receivedAt,
    grantExpiresAt,
    endedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'received_shares';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReceivedShare> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('owner_display_name')) {
      context.handle(
        _ownerDisplayNameMeta,
        ownerDisplayName.isAcceptableOrUnknown(
          data['owner_display_name']!,
          _ownerDisplayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ownerDisplayNameMeta);
    }
    if (data.containsKey('owner_public_key')) {
      context.handle(
        _ownerPublicKeyMeta,
        ownerPublicKey.isAcceptableOrUnknown(
          data['owner_public_key']!,
          _ownerPublicKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ownerPublicKeyMeta);
    }
    if (data.containsKey('summary_json')) {
      context.handle(
        _summaryJsonMeta,
        summaryJson.isAcceptableOrUnknown(
          data['summary_json']!,
          _summaryJsonMeta,
        ),
      );
    }
    if (data.containsKey('received_at')) {
      context.handle(
        _receivedAtMeta,
        receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta),
      );
    }
    if (data.containsKey('grant_expires_at')) {
      context.handle(
        _grantExpiresAtMeta,
        grantExpiresAt.isAcceptableOrUnknown(
          data['grant_expires_at']!,
          _grantExpiresAtMeta,
        ),
      );
    }
    if (data.containsKey('ended_at')) {
      context.handle(
        _endedAtMeta,
        endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReceivedShare map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReceivedShare(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      ownerDisplayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_display_name'],
      )!,
      ownerPublicKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_public_key'],
      )!,
      summaryJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}summary_json'],
      )!,
      receivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}received_at'],
      )!,
      grantExpiresAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}grant_expires_at'],
      ),
      endedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ended_at'],
      ),
    );
  }

  @override
  $ReceivedSharesTable createAlias(String alias) {
    return $ReceivedSharesTable(attachedDatabase, alias);
  }
}

class ReceivedShare extends DataClass implements Insertable<ReceivedShare> {
  final int id;

  /// Owner-chosen display name, shown in the consent banner:
  /// "Shared by [name]. They can stop sharing anytime."
  final String ownerDisplayName;

  /// Owner's X25519 public key (base64url) for re-sync sessions.
  final String ownerPublicKey;

  /// The decrypted derived summary (PartnerSummary JSON). Derived fields
  /// only — the owner cannot send anything outside the whitelist, and
  /// fromJson strips unknown keys on receipt anyway.
  final String summaryJson;
  final DateTime receivedAt;

  /// Mirror of the grant expiry. Past this, the banner reads
  /// "This share has ended" — the data stays visible (it was already
  /// shown) but no further updates arrive.
  final DateTime? grantExpiresAt;

  /// Set when the owner revokes or the share otherwise ends. Null = live.
  final DateTime? endedAt;
  const ReceivedShare({
    required this.id,
    required this.ownerDisplayName,
    required this.ownerPublicKey,
    required this.summaryJson,
    required this.receivedAt,
    this.grantExpiresAt,
    this.endedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['owner_display_name'] = Variable<String>(ownerDisplayName);
    map['owner_public_key'] = Variable<String>(ownerPublicKey);
    map['summary_json'] = Variable<String>(summaryJson);
    map['received_at'] = Variable<DateTime>(receivedAt);
    if (!nullToAbsent || grantExpiresAt != null) {
      map['grant_expires_at'] = Variable<DateTime>(grantExpiresAt);
    }
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<DateTime>(endedAt);
    }
    return map;
  }

  ReceivedSharesCompanion toCompanion(bool nullToAbsent) {
    return ReceivedSharesCompanion(
      id: Value(id),
      ownerDisplayName: Value(ownerDisplayName),
      ownerPublicKey: Value(ownerPublicKey),
      summaryJson: Value(summaryJson),
      receivedAt: Value(receivedAt),
      grantExpiresAt: grantExpiresAt == null && nullToAbsent
          ? const Value.absent()
          : Value(grantExpiresAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
    );
  }

  factory ReceivedShare.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReceivedShare(
      id: serializer.fromJson<int>(json['id']),
      ownerDisplayName: serializer.fromJson<String>(json['ownerDisplayName']),
      ownerPublicKey: serializer.fromJson<String>(json['ownerPublicKey']),
      summaryJson: serializer.fromJson<String>(json['summaryJson']),
      receivedAt: serializer.fromJson<DateTime>(json['receivedAt']),
      grantExpiresAt: serializer.fromJson<DateTime?>(json['grantExpiresAt']),
      endedAt: serializer.fromJson<DateTime?>(json['endedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'ownerDisplayName': serializer.toJson<String>(ownerDisplayName),
      'ownerPublicKey': serializer.toJson<String>(ownerPublicKey),
      'summaryJson': serializer.toJson<String>(summaryJson),
      'receivedAt': serializer.toJson<DateTime>(receivedAt),
      'grantExpiresAt': serializer.toJson<DateTime?>(grantExpiresAt),
      'endedAt': serializer.toJson<DateTime?>(endedAt),
    };
  }

  ReceivedShare copyWith({
    int? id,
    String? ownerDisplayName,
    String? ownerPublicKey,
    String? summaryJson,
    DateTime? receivedAt,
    Value<DateTime?> grantExpiresAt = const Value.absent(),
    Value<DateTime?> endedAt = const Value.absent(),
  }) => ReceivedShare(
    id: id ?? this.id,
    ownerDisplayName: ownerDisplayName ?? this.ownerDisplayName,
    ownerPublicKey: ownerPublicKey ?? this.ownerPublicKey,
    summaryJson: summaryJson ?? this.summaryJson,
    receivedAt: receivedAt ?? this.receivedAt,
    grantExpiresAt: grantExpiresAt.present
        ? grantExpiresAt.value
        : this.grantExpiresAt,
    endedAt: endedAt.present ? endedAt.value : this.endedAt,
  );
  ReceivedShare copyWithCompanion(ReceivedSharesCompanion data) {
    return ReceivedShare(
      id: data.id.present ? data.id.value : this.id,
      ownerDisplayName: data.ownerDisplayName.present
          ? data.ownerDisplayName.value
          : this.ownerDisplayName,
      ownerPublicKey: data.ownerPublicKey.present
          ? data.ownerPublicKey.value
          : this.ownerPublicKey,
      summaryJson: data.summaryJson.present
          ? data.summaryJson.value
          : this.summaryJson,
      receivedAt: data.receivedAt.present
          ? data.receivedAt.value
          : this.receivedAt,
      grantExpiresAt: data.grantExpiresAt.present
          ? data.grantExpiresAt.value
          : this.grantExpiresAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReceivedShare(')
          ..write('id: $id, ')
          ..write('ownerDisplayName: $ownerDisplayName, ')
          ..write('ownerPublicKey: $ownerPublicKey, ')
          ..write('summaryJson: $summaryJson, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('grantExpiresAt: $grantExpiresAt, ')
          ..write('endedAt: $endedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerDisplayName,
    ownerPublicKey,
    summaryJson,
    receivedAt,
    grantExpiresAt,
    endedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReceivedShare &&
          other.id == this.id &&
          other.ownerDisplayName == this.ownerDisplayName &&
          other.ownerPublicKey == this.ownerPublicKey &&
          other.summaryJson == this.summaryJson &&
          other.receivedAt == this.receivedAt &&
          other.grantExpiresAt == this.grantExpiresAt &&
          other.endedAt == this.endedAt);
}

class ReceivedSharesCompanion extends UpdateCompanion<ReceivedShare> {
  final Value<int> id;
  final Value<String> ownerDisplayName;
  final Value<String> ownerPublicKey;
  final Value<String> summaryJson;
  final Value<DateTime> receivedAt;
  final Value<DateTime?> grantExpiresAt;
  final Value<DateTime?> endedAt;
  const ReceivedSharesCompanion({
    this.id = const Value.absent(),
    this.ownerDisplayName = const Value.absent(),
    this.ownerPublicKey = const Value.absent(),
    this.summaryJson = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.grantExpiresAt = const Value.absent(),
    this.endedAt = const Value.absent(),
  });
  ReceivedSharesCompanion.insert({
    this.id = const Value.absent(),
    required String ownerDisplayName,
    required String ownerPublicKey,
    this.summaryJson = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.grantExpiresAt = const Value.absent(),
    this.endedAt = const Value.absent(),
  }) : ownerDisplayName = Value(ownerDisplayName),
       ownerPublicKey = Value(ownerPublicKey);
  static Insertable<ReceivedShare> custom({
    Expression<int>? id,
    Expression<String>? ownerDisplayName,
    Expression<String>? ownerPublicKey,
    Expression<String>? summaryJson,
    Expression<DateTime>? receivedAt,
    Expression<DateTime>? grantExpiresAt,
    Expression<DateTime>? endedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerDisplayName != null) 'owner_display_name': ownerDisplayName,
      if (ownerPublicKey != null) 'owner_public_key': ownerPublicKey,
      if (summaryJson != null) 'summary_json': summaryJson,
      if (receivedAt != null) 'received_at': receivedAt,
      if (grantExpiresAt != null) 'grant_expires_at': grantExpiresAt,
      if (endedAt != null) 'ended_at': endedAt,
    });
  }

  ReceivedSharesCompanion copyWith({
    Value<int>? id,
    Value<String>? ownerDisplayName,
    Value<String>? ownerPublicKey,
    Value<String>? summaryJson,
    Value<DateTime>? receivedAt,
    Value<DateTime?>? grantExpiresAt,
    Value<DateTime?>? endedAt,
  }) {
    return ReceivedSharesCompanion(
      id: id ?? this.id,
      ownerDisplayName: ownerDisplayName ?? this.ownerDisplayName,
      ownerPublicKey: ownerPublicKey ?? this.ownerPublicKey,
      summaryJson: summaryJson ?? this.summaryJson,
      receivedAt: receivedAt ?? this.receivedAt,
      grantExpiresAt: grantExpiresAt ?? this.grantExpiresAt,
      endedAt: endedAt ?? this.endedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (ownerDisplayName.present) {
      map['owner_display_name'] = Variable<String>(ownerDisplayName.value);
    }
    if (ownerPublicKey.present) {
      map['owner_public_key'] = Variable<String>(ownerPublicKey.value);
    }
    if (summaryJson.present) {
      map['summary_json'] = Variable<String>(summaryJson.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<DateTime>(receivedAt.value);
    }
    if (grantExpiresAt.present) {
      map['grant_expires_at'] = Variable<DateTime>(grantExpiresAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<DateTime>(endedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReceivedSharesCompanion(')
          ..write('id: $id, ')
          ..write('ownerDisplayName: $ownerDisplayName, ')
          ..write('ownerPublicKey: $ownerPublicKey, ')
          ..write('summaryJson: $summaryJson, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('grantExpiresAt: $grantExpiresAt, ')
          ..write('endedAt: $endedAt')
          ..write(')'))
        .toString();
  }
}

class $McpActionsTable extends McpActions
    with TableInfo<$McpActionsTable, McpAction> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $McpActionsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _connectionIdMeta = const VerificationMeta(
    'connectionId',
  );
  @override
  late final GeneratedColumn<int> connectionId = GeneratedColumn<int>(
    'connection_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES partner_connections (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _toolIdMeta = const VerificationMeta('toolId');
  @override
  late final GeneratedColumn<String> toolId = GeneratedColumn<String>(
    'tool_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parametersJsonMeta = const VerificationMeta(
    'parametersJson',
  );
  @override
  late final GeneratedColumn<String> parametersJson = GeneratedColumn<String>(
    'parameters_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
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
    connectionId,
    toolId,
    parametersJson,
    status,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mcp_actions';
  @override
  VerificationContext validateIntegrity(
    Insertable<McpAction> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('connection_id')) {
      context.handle(
        _connectionIdMeta,
        connectionId.isAcceptableOrUnknown(
          data['connection_id']!,
          _connectionIdMeta,
        ),
      );
    }
    if (data.containsKey('tool_id')) {
      context.handle(
        _toolIdMeta,
        toolId.isAcceptableOrUnknown(data['tool_id']!, _toolIdMeta),
      );
    } else if (isInserting) {
      context.missing(_toolIdMeta);
    }
    if (data.containsKey('parameters_json')) {
      context.handle(
        _parametersJsonMeta,
        parametersJson.isAcceptableOrUnknown(
          data['parameters_json']!,
          _parametersJsonMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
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
  McpAction map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return McpAction(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      connectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}connection_id'],
      ),
      toolId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tool_id'],
      )!,
      parametersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parameters_json'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $McpActionsTable createAlias(String alias) {
    return $McpActionsTable(attachedDatabase, alias);
  }
}

class McpAction extends DataClass implements Insertable<McpAction> {
  final int id;
  final int? connectionId;
  final String toolId;
  final String parametersJson;
  final String status;
  final DateTime createdAt;
  const McpAction({
    required this.id,
    this.connectionId,
    required this.toolId,
    required this.parametersJson,
    required this.status,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || connectionId != null) {
      map['connection_id'] = Variable<int>(connectionId);
    }
    map['tool_id'] = Variable<String>(toolId);
    map['parameters_json'] = Variable<String>(parametersJson);
    map['status'] = Variable<String>(status);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  McpActionsCompanion toCompanion(bool nullToAbsent) {
    return McpActionsCompanion(
      id: Value(id),
      connectionId: connectionId == null && nullToAbsent
          ? const Value.absent()
          : Value(connectionId),
      toolId: Value(toolId),
      parametersJson: Value(parametersJson),
      status: Value(status),
      createdAt: Value(createdAt),
    );
  }

  factory McpAction.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return McpAction(
      id: serializer.fromJson<int>(json['id']),
      connectionId: serializer.fromJson<int?>(json['connectionId']),
      toolId: serializer.fromJson<String>(json['toolId']),
      parametersJson: serializer.fromJson<String>(json['parametersJson']),
      status: serializer.fromJson<String>(json['status']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'connectionId': serializer.toJson<int?>(connectionId),
      'toolId': serializer.toJson<String>(toolId),
      'parametersJson': serializer.toJson<String>(parametersJson),
      'status': serializer.toJson<String>(status),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  McpAction copyWith({
    int? id,
    Value<int?> connectionId = const Value.absent(),
    String? toolId,
    String? parametersJson,
    String? status,
    DateTime? createdAt,
  }) => McpAction(
    id: id ?? this.id,
    connectionId: connectionId.present ? connectionId.value : this.connectionId,
    toolId: toolId ?? this.toolId,
    parametersJson: parametersJson ?? this.parametersJson,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
  );
  McpAction copyWithCompanion(McpActionsCompanion data) {
    return McpAction(
      id: data.id.present ? data.id.value : this.id,
      connectionId: data.connectionId.present
          ? data.connectionId.value
          : this.connectionId,
      toolId: data.toolId.present ? data.toolId.value : this.toolId,
      parametersJson: data.parametersJson.present
          ? data.parametersJson.value
          : this.parametersJson,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('McpAction(')
          ..write('id: $id, ')
          ..write('connectionId: $connectionId, ')
          ..write('toolId: $toolId, ')
          ..write('parametersJson: $parametersJson, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, connectionId, toolId, parametersJson, status, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is McpAction &&
          other.id == this.id &&
          other.connectionId == this.connectionId &&
          other.toolId == this.toolId &&
          other.parametersJson == this.parametersJson &&
          other.status == this.status &&
          other.createdAt == this.createdAt);
}

class McpActionsCompanion extends UpdateCompanion<McpAction> {
  final Value<int> id;
  final Value<int?> connectionId;
  final Value<String> toolId;
  final Value<String> parametersJson;
  final Value<String> status;
  final Value<DateTime> createdAt;
  const McpActionsCompanion({
    this.id = const Value.absent(),
    this.connectionId = const Value.absent(),
    this.toolId = const Value.absent(),
    this.parametersJson = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  McpActionsCompanion.insert({
    this.id = const Value.absent(),
    this.connectionId = const Value.absent(),
    required String toolId,
    this.parametersJson = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : toolId = Value(toolId);
  static Insertable<McpAction> custom({
    Expression<int>? id,
    Expression<int>? connectionId,
    Expression<String>? toolId,
    Expression<String>? parametersJson,
    Expression<String>? status,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (connectionId != null) 'connection_id': connectionId,
      if (toolId != null) 'tool_id': toolId,
      if (parametersJson != null) 'parameters_json': parametersJson,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  McpActionsCompanion copyWith({
    Value<int>? id,
    Value<int?>? connectionId,
    Value<String>? toolId,
    Value<String>? parametersJson,
    Value<String>? status,
    Value<DateTime>? createdAt,
  }) {
    return McpActionsCompanion(
      id: id ?? this.id,
      connectionId: connectionId ?? this.connectionId,
      toolId: toolId ?? this.toolId,
      parametersJson: parametersJson ?? this.parametersJson,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (connectionId.present) {
      map['connection_id'] = Variable<int>(connectionId.value);
    }
    if (toolId.present) {
      map['tool_id'] = Variable<String>(toolId.value);
    }
    if (parametersJson.present) {
      map['parameters_json'] = Variable<String>(parametersJson.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('McpActionsCompanion(')
          ..write('id: $id, ')
          ..write('connectionId: $connectionId, ')
          ..write('toolId: $toolId, ')
          ..write('parametersJson: $parametersJson, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $HealthConnectRecordsTable extends HealthConnectRecords
    with TableInfo<$HealthConnectRecordsTable, HealthConnectRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HealthConnectRecordsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _dataTypeMeta = const VerificationMeta(
    'dataType',
  );
  @override
  late final GeneratedColumn<String> dataType = GeneratedColumn<String>(
    'data_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startTimeUtcMsMeta = const VerificationMeta(
    'startTimeUtcMs',
  );
  @override
  late final GeneratedColumn<int> startTimeUtcMs = GeneratedColumn<int>(
    'start_time_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endTimeUtcMsMeta = const VerificationMeta(
    'endTimeUtcMs',
  );
  @override
  late final GeneratedColumn<int> endTimeUtcMs = GeneratedColumn<int>(
    'end_time_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<double> value = GeneratedColumn<double>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourcePackageMeta = const VerificationMeta(
    'sourcePackage',
  );
  @override
  late final GeneratedColumn<String> sourcePackage = GeneratedColumn<String>(
    'source_package',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceAppNameMeta = const VerificationMeta(
    'sourceAppName',
  );
  @override
  late final GeneratedColumn<String> sourceAppName = GeneratedColumn<String>(
    'source_app_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _importedAtMeta = const VerificationMeta(
    'importedAt',
  );
  @override
  late final GeneratedColumn<DateTime> importedAt = GeneratedColumn<DateTime>(
    'imported_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    dataType,
    startTimeUtcMs,
    endTimeUtcMs,
    value,
    unit,
    sourcePackage,
    sourceAppName,
    importedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'health_connect_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<HealthConnectRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('data_type')) {
      context.handle(
        _dataTypeMeta,
        dataType.isAcceptableOrUnknown(data['data_type']!, _dataTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_dataTypeMeta);
    }
    if (data.containsKey('start_time_utc_ms')) {
      context.handle(
        _startTimeUtcMsMeta,
        startTimeUtcMs.isAcceptableOrUnknown(
          data['start_time_utc_ms']!,
          _startTimeUtcMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startTimeUtcMsMeta);
    }
    if (data.containsKey('end_time_utc_ms')) {
      context.handle(
        _endTimeUtcMsMeta,
        endTimeUtcMs.isAcceptableOrUnknown(
          data['end_time_utc_ms']!,
          _endTimeUtcMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_endTimeUtcMsMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    if (data.containsKey('source_package')) {
      context.handle(
        _sourcePackageMeta,
        sourcePackage.isAcceptableOrUnknown(
          data['source_package']!,
          _sourcePackageMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourcePackageMeta);
    }
    if (data.containsKey('source_app_name')) {
      context.handle(
        _sourceAppNameMeta,
        sourceAppName.isAcceptableOrUnknown(
          data['source_app_name']!,
          _sourceAppNameMeta,
        ),
      );
    }
    if (data.containsKey('imported_at')) {
      context.handle(
        _importedAtMeta,
        importedAt.isAcceptableOrUnknown(data['imported_at']!, _importedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {dataType, sourcePackage, startTimeUtcMs, endTimeUtcMs},
  ];
  @override
  HealthConnectRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HealthConnectRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      dataType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}data_type'],
      )!,
      startTimeUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_time_utc_ms'],
      )!,
      endTimeUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_time_utc_ms'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}value'],
      )!,
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      )!,
      sourcePackage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_package'],
      )!,
      sourceAppName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_app_name'],
      )!,
      importedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}imported_at'],
      )!,
    );
  }

  @override
  $HealthConnectRecordsTable createAlias(String alias) {
    return $HealthConnectRecordsTable(attachedDatabase, alias);
  }
}

class HealthConnectRecord extends DataClass
    implements Insertable<HealthConnectRecord> {
  final int id;

  /// One of: 'steps', 'sleep', 'hydration', 'exercise'.
  final String dataType;

  /// UTC epoch millis. Normalized on import (timezone normalization).
  final int startTimeUtcMs;
  final int endTimeUtcMs;

  /// Steps: count. Sleep: hours. Hydration: liters. Exercise: minutes.
  final double value;
  final String unit;

  /// Health Connect source, e.g. 'com.google.android.apps.fitness'.
  /// Part of the dedup key: the same workout recorded by two apps is two
  /// rows, each labeled — never silently merged.
  final String sourcePackage;
  final String sourceAppName;
  final DateTime importedAt;
  const HealthConnectRecord({
    required this.id,
    required this.dataType,
    required this.startTimeUtcMs,
    required this.endTimeUtcMs,
    required this.value,
    required this.unit,
    required this.sourcePackage,
    required this.sourceAppName,
    required this.importedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['data_type'] = Variable<String>(dataType);
    map['start_time_utc_ms'] = Variable<int>(startTimeUtcMs);
    map['end_time_utc_ms'] = Variable<int>(endTimeUtcMs);
    map['value'] = Variable<double>(value);
    map['unit'] = Variable<String>(unit);
    map['source_package'] = Variable<String>(sourcePackage);
    map['source_app_name'] = Variable<String>(sourceAppName);
    map['imported_at'] = Variable<DateTime>(importedAt);
    return map;
  }

  HealthConnectRecordsCompanion toCompanion(bool nullToAbsent) {
    return HealthConnectRecordsCompanion(
      id: Value(id),
      dataType: Value(dataType),
      startTimeUtcMs: Value(startTimeUtcMs),
      endTimeUtcMs: Value(endTimeUtcMs),
      value: Value(value),
      unit: Value(unit),
      sourcePackage: Value(sourcePackage),
      sourceAppName: Value(sourceAppName),
      importedAt: Value(importedAt),
    );
  }

  factory HealthConnectRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HealthConnectRecord(
      id: serializer.fromJson<int>(json['id']),
      dataType: serializer.fromJson<String>(json['dataType']),
      startTimeUtcMs: serializer.fromJson<int>(json['startTimeUtcMs']),
      endTimeUtcMs: serializer.fromJson<int>(json['endTimeUtcMs']),
      value: serializer.fromJson<double>(json['value']),
      unit: serializer.fromJson<String>(json['unit']),
      sourcePackage: serializer.fromJson<String>(json['sourcePackage']),
      sourceAppName: serializer.fromJson<String>(json['sourceAppName']),
      importedAt: serializer.fromJson<DateTime>(json['importedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'dataType': serializer.toJson<String>(dataType),
      'startTimeUtcMs': serializer.toJson<int>(startTimeUtcMs),
      'endTimeUtcMs': serializer.toJson<int>(endTimeUtcMs),
      'value': serializer.toJson<double>(value),
      'unit': serializer.toJson<String>(unit),
      'sourcePackage': serializer.toJson<String>(sourcePackage),
      'sourceAppName': serializer.toJson<String>(sourceAppName),
      'importedAt': serializer.toJson<DateTime>(importedAt),
    };
  }

  HealthConnectRecord copyWith({
    int? id,
    String? dataType,
    int? startTimeUtcMs,
    int? endTimeUtcMs,
    double? value,
    String? unit,
    String? sourcePackage,
    String? sourceAppName,
    DateTime? importedAt,
  }) => HealthConnectRecord(
    id: id ?? this.id,
    dataType: dataType ?? this.dataType,
    startTimeUtcMs: startTimeUtcMs ?? this.startTimeUtcMs,
    endTimeUtcMs: endTimeUtcMs ?? this.endTimeUtcMs,
    value: value ?? this.value,
    unit: unit ?? this.unit,
    sourcePackage: sourcePackage ?? this.sourcePackage,
    sourceAppName: sourceAppName ?? this.sourceAppName,
    importedAt: importedAt ?? this.importedAt,
  );
  HealthConnectRecord copyWithCompanion(HealthConnectRecordsCompanion data) {
    return HealthConnectRecord(
      id: data.id.present ? data.id.value : this.id,
      dataType: data.dataType.present ? data.dataType.value : this.dataType,
      startTimeUtcMs: data.startTimeUtcMs.present
          ? data.startTimeUtcMs.value
          : this.startTimeUtcMs,
      endTimeUtcMs: data.endTimeUtcMs.present
          ? data.endTimeUtcMs.value
          : this.endTimeUtcMs,
      value: data.value.present ? data.value.value : this.value,
      unit: data.unit.present ? data.unit.value : this.unit,
      sourcePackage: data.sourcePackage.present
          ? data.sourcePackage.value
          : this.sourcePackage,
      sourceAppName: data.sourceAppName.present
          ? data.sourceAppName.value
          : this.sourceAppName,
      importedAt: data.importedAt.present
          ? data.importedAt.value
          : this.importedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HealthConnectRecord(')
          ..write('id: $id, ')
          ..write('dataType: $dataType, ')
          ..write('startTimeUtcMs: $startTimeUtcMs, ')
          ..write('endTimeUtcMs: $endTimeUtcMs, ')
          ..write('value: $value, ')
          ..write('unit: $unit, ')
          ..write('sourcePackage: $sourcePackage, ')
          ..write('sourceAppName: $sourceAppName, ')
          ..write('importedAt: $importedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    dataType,
    startTimeUtcMs,
    endTimeUtcMs,
    value,
    unit,
    sourcePackage,
    sourceAppName,
    importedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HealthConnectRecord &&
          other.id == this.id &&
          other.dataType == this.dataType &&
          other.startTimeUtcMs == this.startTimeUtcMs &&
          other.endTimeUtcMs == this.endTimeUtcMs &&
          other.value == this.value &&
          other.unit == this.unit &&
          other.sourcePackage == this.sourcePackage &&
          other.sourceAppName == this.sourceAppName &&
          other.importedAt == this.importedAt);
}

class HealthConnectRecordsCompanion
    extends UpdateCompanion<HealthConnectRecord> {
  final Value<int> id;
  final Value<String> dataType;
  final Value<int> startTimeUtcMs;
  final Value<int> endTimeUtcMs;
  final Value<double> value;
  final Value<String> unit;
  final Value<String> sourcePackage;
  final Value<String> sourceAppName;
  final Value<DateTime> importedAt;
  const HealthConnectRecordsCompanion({
    this.id = const Value.absent(),
    this.dataType = const Value.absent(),
    this.startTimeUtcMs = const Value.absent(),
    this.endTimeUtcMs = const Value.absent(),
    this.value = const Value.absent(),
    this.unit = const Value.absent(),
    this.sourcePackage = const Value.absent(),
    this.sourceAppName = const Value.absent(),
    this.importedAt = const Value.absent(),
  });
  HealthConnectRecordsCompanion.insert({
    this.id = const Value.absent(),
    required String dataType,
    required int startTimeUtcMs,
    required int endTimeUtcMs,
    required double value,
    required String unit,
    required String sourcePackage,
    this.sourceAppName = const Value.absent(),
    this.importedAt = const Value.absent(),
  }) : dataType = Value(dataType),
       startTimeUtcMs = Value(startTimeUtcMs),
       endTimeUtcMs = Value(endTimeUtcMs),
       value = Value(value),
       unit = Value(unit),
       sourcePackage = Value(sourcePackage);
  static Insertable<HealthConnectRecord> custom({
    Expression<int>? id,
    Expression<String>? dataType,
    Expression<int>? startTimeUtcMs,
    Expression<int>? endTimeUtcMs,
    Expression<double>? value,
    Expression<String>? unit,
    Expression<String>? sourcePackage,
    Expression<String>? sourceAppName,
    Expression<DateTime>? importedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (dataType != null) 'data_type': dataType,
      if (startTimeUtcMs != null) 'start_time_utc_ms': startTimeUtcMs,
      if (endTimeUtcMs != null) 'end_time_utc_ms': endTimeUtcMs,
      if (value != null) 'value': value,
      if (unit != null) 'unit': unit,
      if (sourcePackage != null) 'source_package': sourcePackage,
      if (sourceAppName != null) 'source_app_name': sourceAppName,
      if (importedAt != null) 'imported_at': importedAt,
    });
  }

  HealthConnectRecordsCompanion copyWith({
    Value<int>? id,
    Value<String>? dataType,
    Value<int>? startTimeUtcMs,
    Value<int>? endTimeUtcMs,
    Value<double>? value,
    Value<String>? unit,
    Value<String>? sourcePackage,
    Value<String>? sourceAppName,
    Value<DateTime>? importedAt,
  }) {
    return HealthConnectRecordsCompanion(
      id: id ?? this.id,
      dataType: dataType ?? this.dataType,
      startTimeUtcMs: startTimeUtcMs ?? this.startTimeUtcMs,
      endTimeUtcMs: endTimeUtcMs ?? this.endTimeUtcMs,
      value: value ?? this.value,
      unit: unit ?? this.unit,
      sourcePackage: sourcePackage ?? this.sourcePackage,
      sourceAppName: sourceAppName ?? this.sourceAppName,
      importedAt: importedAt ?? this.importedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (dataType.present) {
      map['data_type'] = Variable<String>(dataType.value);
    }
    if (startTimeUtcMs.present) {
      map['start_time_utc_ms'] = Variable<int>(startTimeUtcMs.value);
    }
    if (endTimeUtcMs.present) {
      map['end_time_utc_ms'] = Variable<int>(endTimeUtcMs.value);
    }
    if (value.present) {
      map['value'] = Variable<double>(value.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (sourcePackage.present) {
      map['source_package'] = Variable<String>(sourcePackage.value);
    }
    if (sourceAppName.present) {
      map['source_app_name'] = Variable<String>(sourceAppName.value);
    }
    if (importedAt.present) {
      map['imported_at'] = Variable<DateTime>(importedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HealthConnectRecordsCompanion(')
          ..write('id: $id, ')
          ..write('dataType: $dataType, ')
          ..write('startTimeUtcMs: $startTimeUtcMs, ')
          ..write('endTimeUtcMs: $endTimeUtcMs, ')
          ..write('value: $value, ')
          ..write('unit: $unit, ')
          ..write('sourcePackage: $sourcePackage, ')
          ..write('sourceAppName: $sourceAppName, ')
          ..write('importedAt: $importedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CyclesTable cycles = $CyclesTable(this);
  late final $DailyLogsTable dailyLogs = $DailyLogsTable(this);
  late final $SymptomsTable symptoms = $SymptomsTable(this);
  late final $PartnerConnectionsTable partnerConnections =
      $PartnerConnectionsTable(this);
  late final $SharedScopesTable sharedScopes = $SharedScopesTable(this);
  late final $PartnerAuditLogTable partnerAuditLog = $PartnerAuditLogTable(
    this,
  );
  late final $ReceivedSharesTable receivedShares = $ReceivedSharesTable(this);
  late final $McpActionsTable mcpActions = $McpActionsTable(this);
  late final $HealthConnectRecordsTable healthConnectRecords =
      $HealthConnectRecordsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cycles,
    dailyLogs,
    symptoms,
    partnerConnections,
    sharedScopes,
    partnerAuditLog,
    receivedShares,
    mcpActions,
    healthConnectRecords,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'cycles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('daily_logs', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'daily_logs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('symptoms', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'partner_connections',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('shared_scopes', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'partner_connections',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('partner_audit_log', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'partner_connections',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('mcp_actions', kind: UpdateKind.update)],
    ),
  ]);
}

typedef $$CyclesTableCreateCompanionBuilder = CyclesCompanion Function({
  Value<int> id,
  required DateTime startDate,
  Value<DateTime?> endDate,
  Value<int?> flowIntensity,
  Value<String?> notes,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});
typedef $$CyclesTableUpdateCompanionBuilder = CyclesCompanion Function({
  Value<int> id,
  Value<DateTime> startDate,
  Value<DateTime?> endDate,
  Value<int?> flowIntensity,
  Value<String?> notes,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});

final class $$CyclesTableReferences
    extends BaseReferences<_$AppDatabase, $CyclesTable, Cycle> {
  $$CyclesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$DailyLogsTable, List<DailyLog>>
  _dailyLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.dailyLogs,
    aliasName: 'cycles__id__daily_logs__cycle_id',
  );

  $$DailyLogsTableProcessedTableManager get dailyLogsRefs {
    final manager = $$DailyLogsTableTableManager(
      $_db,
      $_db.dailyLogs,
    ).filter((f) => f.cycleId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_dailyLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CyclesTableFilterComposer
    extends Composer<_$AppDatabase, $CyclesTable> {
  $$CyclesTableFilterComposer({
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

  ColumnFilters<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get flowIntensity => $composableBuilder(
    column: $table.flowIntensity,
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

  Expression<bool> dailyLogsRefs(
    Expression<bool> Function($$DailyLogsTableFilterComposer f) f,
  ) {
    final $$DailyLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dailyLogs,
      getReferencedColumn: (t) => t.cycleId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DailyLogsTableFilterComposer(
            $db: $db,
            $table: $db.dailyLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CyclesTableOrderingComposer
    extends Composer<_$AppDatabase, $CyclesTable> {
  $$CyclesTableOrderingComposer({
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

  ColumnOrderings<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get flowIntensity => $composableBuilder(
    column: $table.flowIntensity,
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
}

class $$CyclesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CyclesTable> {
  $$CyclesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<DateTime> get endDate =>
      $composableBuilder(column: $table.endDate, builder: (column) => column);

  GeneratedColumn<int> get flowIntensity => $composableBuilder(
    column: $table.flowIntensity,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> dailyLogsRefs<T extends Object>(
    Expression<T> Function($$DailyLogsTableAnnotationComposer a) f,
  ) {
    final $$DailyLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dailyLogs,
      getReferencedColumn: (t) => t.cycleId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DailyLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.dailyLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CyclesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CyclesTable,
          Cycle,
          $$CyclesTableFilterComposer,
          $$CyclesTableOrderingComposer,
          $$CyclesTableAnnotationComposer,
          $$CyclesTableCreateCompanionBuilder,
          $$CyclesTableUpdateCompanionBuilder,
          (Cycle, $$CyclesTableReferences),
          Cycle,
          PrefetchHooks Function({bool dailyLogsRefs})
        > {
  $$CyclesTableTableManager(_$AppDatabase db, $CyclesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CyclesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CyclesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CyclesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> startDate = const Value.absent(),
                Value<DateTime?> endDate = const Value.absent(),
                Value<int?> flowIntensity = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => CyclesCompanion(
                id: id,
                startDate: startDate,
                endDate: endDate,
                flowIntensity: flowIntensity,
                notes: notes,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime startDate,
                Value<DateTime?> endDate = const Value.absent(),
                Value<int?> flowIntensity = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => CyclesCompanion.insert(
                id: id,
                startDate: startDate,
                endDate: endDate,
                flowIntensity: flowIntensity,
                notes: notes,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CyclesTable, Cycle>(table),
                  $$CyclesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({dailyLogsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (dailyLogsRefs) db.dailyLogs],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (dailyLogsRefs)
                    await $_getPrefetchedData<Cycle, $CyclesTable, DailyLog>(
                      currentTable: table,
                      referencedTable: $$CyclesTableReferences
                          ._dailyLogsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CyclesTableReferences(db, table, p0).dailyLogsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.cycleId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CyclesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CyclesTable,
      Cycle,
      $$CyclesTableFilterComposer,
      $$CyclesTableOrderingComposer,
      $$CyclesTableAnnotationComposer,
      $$CyclesTableCreateCompanionBuilder,
      $$CyclesTableUpdateCompanionBuilder,
      (Cycle, $$CyclesTableReferences),
      Cycle,
      PrefetchHooks Function({bool dailyLogsRefs})
    >;
typedef $$DailyLogsTableCreateCompanionBuilder = DailyLogsCompanion Function({
  Value<int> id,
  required DateTime date,
  Value<int?> cycleId,
  Value<int?> mood,
  Value<int?> energy,
  Value<double?> sleepHours,
  Value<String?> notes,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});
typedef $$DailyLogsTableUpdateCompanionBuilder = DailyLogsCompanion Function({
  Value<int> id,
  Value<DateTime> date,
  Value<int?> cycleId,
  Value<int?> mood,
  Value<int?> energy,
  Value<double?> sleepHours,
  Value<String?> notes,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});

final class $$DailyLogsTableReferences
    extends BaseReferences<_$AppDatabase, $DailyLogsTable, DailyLog> {
  $$DailyLogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CyclesTable _cycleIdTable(_$AppDatabase db) =>
      db.cycles.createAlias('daily_logs__cycle_id__cycles__id');

  $$CyclesTableProcessedTableManager? get cycleId {
    final $_column = $_itemColumn<int>('cycle_id');
    if ($_column == null) return null;
    final manager = $$CyclesTableTableManager(
      $_db,
      $_db.cycles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_cycleIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SymptomsTable, List<Symptom>> _symptomsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.symptoms,
    aliasName: 'daily_logs__id__symptoms__daily_log_id',
  );

  $$SymptomsTableProcessedTableManager get symptomsRefs {
    final manager = $$SymptomsTableTableManager(
      $_db,
      $_db.symptoms,
    ).filter((f) => f.dailyLogId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_symptomsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DailyLogsTableFilterComposer
    extends Composer<_$AppDatabase, $DailyLogsTable> {
  $$DailyLogsTableFilterComposer({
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

  ColumnFilters<int> get mood => $composableBuilder(
    column: $table.mood,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get energy => $composableBuilder(
    column: $table.energy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get sleepHours => $composableBuilder(
    column: $table.sleepHours,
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

  $$CyclesTableFilterComposer get cycleId {
    final $$CyclesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cycleId,
      referencedTable: $db.cycles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CyclesTableFilterComposer(
            $db: $db,
            $table: $db.cycles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> symptomsRefs(
    Expression<bool> Function($$SymptomsTableFilterComposer f) f,
  ) {
    final $$SymptomsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.symptoms,
      getReferencedColumn: (t) => t.dailyLogId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SymptomsTableFilterComposer(
            $db: $db,
            $table: $db.symptoms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DailyLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $DailyLogsTable> {
  $$DailyLogsTableOrderingComposer({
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

  ColumnOrderings<int> get mood => $composableBuilder(
    column: $table.mood,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get energy => $composableBuilder(
    column: $table.energy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get sleepHours => $composableBuilder(
    column: $table.sleepHours,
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

  $$CyclesTableOrderingComposer get cycleId {
    final $$CyclesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cycleId,
      referencedTable: $db.cycles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CyclesTableOrderingComposer(
            $db: $db,
            $table: $db.cycles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DailyLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DailyLogsTable> {
  $$DailyLogsTableAnnotationComposer({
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

  GeneratedColumn<int> get mood =>
      $composableBuilder(column: $table.mood, builder: (column) => column);

  GeneratedColumn<int> get energy =>
      $composableBuilder(column: $table.energy, builder: (column) => column);

  GeneratedColumn<double> get sleepHours => $composableBuilder(
    column: $table.sleepHours,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$CyclesTableAnnotationComposer get cycleId {
    final $$CyclesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cycleId,
      referencedTable: $db.cycles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CyclesTableAnnotationComposer(
            $db: $db,
            $table: $db.cycles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> symptomsRefs<T extends Object>(
    Expression<T> Function($$SymptomsTableAnnotationComposer a) f,
  ) {
    final $$SymptomsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.symptoms,
      getReferencedColumn: (t) => t.dailyLogId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SymptomsTableAnnotationComposer(
            $db: $db,
            $table: $db.symptoms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DailyLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DailyLogsTable,
          DailyLog,
          $$DailyLogsTableFilterComposer,
          $$DailyLogsTableOrderingComposer,
          $$DailyLogsTableAnnotationComposer,
          $$DailyLogsTableCreateCompanionBuilder,
          $$DailyLogsTableUpdateCompanionBuilder,
          (DailyLog, $$DailyLogsTableReferences),
          DailyLog,
          PrefetchHooks Function({bool cycleId, bool symptomsRefs})
        > {
  $$DailyLogsTableTableManager(_$AppDatabase db, $DailyLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DailyLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DailyLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailyLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<int?> cycleId = const Value.absent(),
                Value<int?> mood = const Value.absent(),
                Value<int?> energy = const Value.absent(),
                Value<double?> sleepHours = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => DailyLogsCompanion(
                id: id,
                date: date,
                cycleId: cycleId,
                mood: mood,
                energy: energy,
                sleepHours: sleepHours,
                notes: notes,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime date,
                Value<int?> cycleId = const Value.absent(),
                Value<int?> mood = const Value.absent(),
                Value<int?> energy = const Value.absent(),
                Value<double?> sleepHours = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => DailyLogsCompanion.insert(
                id: id,
                date: date,
                cycleId: cycleId,
                mood: mood,
                energy: energy,
                sleepHours: sleepHours,
                notes: notes,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DailyLogsTable, DailyLog>(table),
                  $$DailyLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({cycleId = false, symptomsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (symptomsRefs) db.symptoms],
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
                    if (cycleId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.cycleId,
                        referencedTable: $$DailyLogsTableReferences
                            ._cycleIdTable(db),
                        referencedColumn: $$DailyLogsTableReferences
                            ._cycleIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (symptomsRefs)
                    await $_getPrefetchedData<
                      DailyLog,
                      $DailyLogsTable,
                      Symptom
                    >(
                      currentTable: table,
                      referencedTable: $$DailyLogsTableReferences
                          ._symptomsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$DailyLogsTableReferences(
                            db,
                            table,
                            p0,
                          ).symptomsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.dailyLogId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$DailyLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DailyLogsTable,
      DailyLog,
      $$DailyLogsTableFilterComposer,
      $$DailyLogsTableOrderingComposer,
      $$DailyLogsTableAnnotationComposer,
      $$DailyLogsTableCreateCompanionBuilder,
      $$DailyLogsTableUpdateCompanionBuilder,
      (DailyLog, $$DailyLogsTableReferences),
      DailyLog,
      PrefetchHooks Function({bool cycleId, bool symptomsRefs})
    >;
typedef $$SymptomsTableCreateCompanionBuilder = SymptomsCompanion Function({
  Value<int> id,
  required int dailyLogId,
  required String symptomType,
  Value<int> severity,
});
typedef $$SymptomsTableUpdateCompanionBuilder = SymptomsCompanion Function({
  Value<int> id,
  Value<int> dailyLogId,
  Value<String> symptomType,
  Value<int> severity,
});

final class $$SymptomsTableReferences
    extends BaseReferences<_$AppDatabase, $SymptomsTable, Symptom> {
  $$SymptomsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DailyLogsTable _dailyLogIdTable(_$AppDatabase db) =>
      db.dailyLogs.createAlias('symptoms__daily_log_id__daily_logs__id');

  $$DailyLogsTableProcessedTableManager get dailyLogId {
    final $_column = $_itemColumn<int>('daily_log_id')!;

    final manager = $$DailyLogsTableTableManager(
      $_db,
      $_db.dailyLogs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_dailyLogIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SymptomsTableFilterComposer
    extends Composer<_$AppDatabase, $SymptomsTable> {
  $$SymptomsTableFilterComposer({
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

  ColumnFilters<String> get symptomType => $composableBuilder(
    column: $table.symptomType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnFilters(column),
  );

  $$DailyLogsTableFilterComposer get dailyLogId {
    final $$DailyLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.dailyLogId,
      referencedTable: $db.dailyLogs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DailyLogsTableFilterComposer(
            $db: $db,
            $table: $db.dailyLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SymptomsTableOrderingComposer
    extends Composer<_$AppDatabase, $SymptomsTable> {
  $$SymptomsTableOrderingComposer({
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

  ColumnOrderings<String> get symptomType => $composableBuilder(
    column: $table.symptomType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnOrderings(column),
  );

  $$DailyLogsTableOrderingComposer get dailyLogId {
    final $$DailyLogsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.dailyLogId,
      referencedTable: $db.dailyLogs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DailyLogsTableOrderingComposer(
            $db: $db,
            $table: $db.dailyLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SymptomsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SymptomsTable> {
  $$SymptomsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get symptomType => $composableBuilder(
    column: $table.symptomType,
    builder: (column) => column,
  );

  GeneratedColumn<int> get severity =>
      $composableBuilder(column: $table.severity, builder: (column) => column);

  $$DailyLogsTableAnnotationComposer get dailyLogId {
    final $$DailyLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.dailyLogId,
      referencedTable: $db.dailyLogs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DailyLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.dailyLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SymptomsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SymptomsTable,
          Symptom,
          $$SymptomsTableFilterComposer,
          $$SymptomsTableOrderingComposer,
          $$SymptomsTableAnnotationComposer,
          $$SymptomsTableCreateCompanionBuilder,
          $$SymptomsTableUpdateCompanionBuilder,
          (Symptom, $$SymptomsTableReferences),
          Symptom,
          PrefetchHooks Function({bool dailyLogId})
        > {
  $$SymptomsTableTableManager(_$AppDatabase db, $SymptomsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SymptomsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SymptomsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SymptomsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> dailyLogId = const Value.absent(),
                Value<String> symptomType = const Value.absent(),
                Value<int> severity = const Value.absent(),
              }) => SymptomsCompanion(
                id: id,
                dailyLogId: dailyLogId,
                symptomType: symptomType,
                severity: severity,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int dailyLogId,
                required String symptomType,
                Value<int> severity = const Value.absent(),
              }) => SymptomsCompanion.insert(
                id: id,
                dailyLogId: dailyLogId,
                symptomType: symptomType,
                severity: severity,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SymptomsTable, Symptom>(table),
                  $$SymptomsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({dailyLogId = false}) {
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
                    if (dailyLogId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.dailyLogId,
                        referencedTable: $$SymptomsTableReferences
                            ._dailyLogIdTable(db),
                        referencedColumn: $$SymptomsTableReferences
                            ._dailyLogIdTable(db)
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

typedef $$SymptomsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SymptomsTable,
      Symptom,
      $$SymptomsTableFilterComposer,
      $$SymptomsTableOrderingComposer,
      $$SymptomsTableAnnotationComposer,
      $$SymptomsTableCreateCompanionBuilder,
      $$SymptomsTableUpdateCompanionBuilder,
      (Symptom, $$SymptomsTableReferences),
      Symptom,
      PrefetchHooks Function({bool dailyLogId})
    >;
typedef $$PartnerConnectionsTableCreateCompanionBuilder =
    PartnerConnectionsCompanion Function({
      Value<int> id,
      Value<String> displayName,
      required String partnerDeviceId,
      required String connectionCode,
      Value<String> scopePreset,
      Value<DateTime> createdAt,
      Value<DateTime?> expiresAt,
      Value<String> status,
      Value<DateTime?> revokedAt,
      Value<String?> peerPublicKey,
      Value<DateTime?> lastSyncedAt,
      Value<String?> lastSummaryHash,
    });
typedef $$PartnerConnectionsTableUpdateCompanionBuilder =
    PartnerConnectionsCompanion Function({
      Value<int> id,
      Value<String> displayName,
      Value<String> partnerDeviceId,
      Value<String> connectionCode,
      Value<String> scopePreset,
      Value<DateTime> createdAt,
      Value<DateTime?> expiresAt,
      Value<String> status,
      Value<DateTime?> revokedAt,
      Value<String?> peerPublicKey,
      Value<DateTime?> lastSyncedAt,
      Value<String?> lastSummaryHash,
    });

final class $$PartnerConnectionsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $PartnerConnectionsTable,
          PartnerConnection
        > {
  $$PartnerConnectionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$SharedScopesTable, List<SharedScope>>
  _sharedScopesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.sharedScopes,
    aliasName: 'partner_connections__id__shared_scopes__connection_id',
  );

  $$SharedScopesTableProcessedTableManager get sharedScopesRefs {
    final manager = $$SharedScopesTableTableManager(
      $_db,
      $_db.sharedScopes,
    ).filter((f) => f.connectionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_sharedScopesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PartnerAuditLogTable, List<PartnerAuditLogData>>
  _partnerAuditLogRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.partnerAuditLog,
    aliasName: 'partner_connections__id__partner_audit_log__connection_id',
  );

  $$PartnerAuditLogTableProcessedTableManager get partnerAuditLogRefs {
    final manager = $$PartnerAuditLogTableTableManager(
      $_db,
      $_db.partnerAuditLog,
    ).filter((f) => f.connectionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _partnerAuditLogRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$McpActionsTable, List<McpAction>>
  _mcpActionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.mcpActions,
    aliasName: 'partner_connections__id__mcp_actions__connection_id',
  );

  $$McpActionsTableProcessedTableManager get mcpActionsRefs {
    final manager = $$McpActionsTableTableManager(
      $_db,
      $_db.mcpActions,
    ).filter((f) => f.connectionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_mcpActionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PartnerConnectionsTableFilterComposer
    extends Composer<_$AppDatabase, $PartnerConnectionsTable> {
  $$PartnerConnectionsTableFilterComposer({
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

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get partnerDeviceId => $composableBuilder(
    column: $table.partnerDeviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get connectionCode => $composableBuilder(
    column: $table.connectionCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scopePreset => $composableBuilder(
    column: $table.scopePreset,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get revokedAt => $composableBuilder(
    column: $table.revokedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get peerPublicKey => $composableBuilder(
    column: $table.peerPublicKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastSummaryHash => $composableBuilder(
    column: $table.lastSummaryHash,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> sharedScopesRefs(
    Expression<bool> Function($$SharedScopesTableFilterComposer f) f,
  ) {
    final $$SharedScopesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sharedScopes,
      getReferencedColumn: (t) => t.connectionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SharedScopesTableFilterComposer(
            $db: $db,
            $table: $db.sharedScopes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> partnerAuditLogRefs(
    Expression<bool> Function($$PartnerAuditLogTableFilterComposer f) f,
  ) {
    final $$PartnerAuditLogTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.partnerAuditLog,
      getReferencedColumn: (t) => t.connectionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PartnerAuditLogTableFilterComposer(
            $db: $db,
            $table: $db.partnerAuditLog,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> mcpActionsRefs(
    Expression<bool> Function($$McpActionsTableFilterComposer f) f,
  ) {
    final $$McpActionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.mcpActions,
      getReferencedColumn: (t) => t.connectionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$McpActionsTableFilterComposer(
            $db: $db,
            $table: $db.mcpActions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PartnerConnectionsTableOrderingComposer
    extends Composer<_$AppDatabase, $PartnerConnectionsTable> {
  $$PartnerConnectionsTableOrderingComposer({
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

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get partnerDeviceId => $composableBuilder(
    column: $table.partnerDeviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get connectionCode => $composableBuilder(
    column: $table.connectionCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scopePreset => $composableBuilder(
    column: $table.scopePreset,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get revokedAt => $composableBuilder(
    column: $table.revokedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get peerPublicKey => $composableBuilder(
    column: $table.peerPublicKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastSummaryHash => $composableBuilder(
    column: $table.lastSummaryHash,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PartnerConnectionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PartnerConnectionsTable> {
  $$PartnerConnectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get partnerDeviceId => $composableBuilder(
    column: $table.partnerDeviceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get connectionCode => $composableBuilder(
    column: $table.connectionCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get scopePreset => $composableBuilder(
    column: $table.scopePreset,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get revokedAt =>
      $composableBuilder(column: $table.revokedAt, builder: (column) => column);

  GeneratedColumn<String> get peerPublicKey => $composableBuilder(
    column: $table.peerPublicKey,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastSummaryHash => $composableBuilder(
    column: $table.lastSummaryHash,
    builder: (column) => column,
  );

  Expression<T> sharedScopesRefs<T extends Object>(
    Expression<T> Function($$SharedScopesTableAnnotationComposer a) f,
  ) {
    final $$SharedScopesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sharedScopes,
      getReferencedColumn: (t) => t.connectionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SharedScopesTableAnnotationComposer(
            $db: $db,
            $table: $db.sharedScopes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> partnerAuditLogRefs<T extends Object>(
    Expression<T> Function($$PartnerAuditLogTableAnnotationComposer a) f,
  ) {
    final $$PartnerAuditLogTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.partnerAuditLog,
      getReferencedColumn: (t) => t.connectionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PartnerAuditLogTableAnnotationComposer(
            $db: $db,
            $table: $db.partnerAuditLog,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> mcpActionsRefs<T extends Object>(
    Expression<T> Function($$McpActionsTableAnnotationComposer a) f,
  ) {
    final $$McpActionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.mcpActions,
      getReferencedColumn: (t) => t.connectionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$McpActionsTableAnnotationComposer(
            $db: $db,
            $table: $db.mcpActions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PartnerConnectionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PartnerConnectionsTable,
          PartnerConnection,
          $$PartnerConnectionsTableFilterComposer,
          $$PartnerConnectionsTableOrderingComposer,
          $$PartnerConnectionsTableAnnotationComposer,
          $$PartnerConnectionsTableCreateCompanionBuilder,
          $$PartnerConnectionsTableUpdateCompanionBuilder,
          (PartnerConnection, $$PartnerConnectionsTableReferences),
          PartnerConnection,
          PrefetchHooks Function({
            bool sharedScopesRefs,
            bool partnerAuditLogRefs,
            bool mcpActionsRefs,
          })
        > {
  $$PartnerConnectionsTableTableManager(
    _$AppDatabase db,
    $PartnerConnectionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PartnerConnectionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PartnerConnectionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PartnerConnectionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> partnerDeviceId = const Value.absent(),
                Value<String> connectionCode = const Value.absent(),
                Value<String> scopePreset = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> expiresAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime?> revokedAt = const Value.absent(),
                Value<String?> peerPublicKey = const Value.absent(),
                Value<DateTime?> lastSyncedAt = const Value.absent(),
                Value<String?> lastSummaryHash = const Value.absent(),
              }) => PartnerConnectionsCompanion(
                id: id,
                displayName: displayName,
                partnerDeviceId: partnerDeviceId,
                connectionCode: connectionCode,
                scopePreset: scopePreset,
                createdAt: createdAt,
                expiresAt: expiresAt,
                status: status,
                revokedAt: revokedAt,
                peerPublicKey: peerPublicKey,
                lastSyncedAt: lastSyncedAt,
                lastSummaryHash: lastSummaryHash,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                required String partnerDeviceId,
                required String connectionCode,
                Value<String> scopePreset = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> expiresAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime?> revokedAt = const Value.absent(),
                Value<String?> peerPublicKey = const Value.absent(),
                Value<DateTime?> lastSyncedAt = const Value.absent(),
                Value<String?> lastSummaryHash = const Value.absent(),
              }) => PartnerConnectionsCompanion.insert(
                id: id,
                displayName: displayName,
                partnerDeviceId: partnerDeviceId,
                connectionCode: connectionCode,
                scopePreset: scopePreset,
                createdAt: createdAt,
                expiresAt: expiresAt,
                status: status,
                revokedAt: revokedAt,
                peerPublicKey: peerPublicKey,
                lastSyncedAt: lastSyncedAt,
                lastSummaryHash: lastSummaryHash,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PartnerConnectionsTable, PartnerConnection>(
                    table,
                  ),
                  $$PartnerConnectionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                sharedScopesRefs = false,
                partnerAuditLogRefs = false,
                mcpActionsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (sharedScopesRefs) db.sharedScopes,
                    if (partnerAuditLogRefs) db.partnerAuditLog,
                    if (mcpActionsRefs) db.mcpActions,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (sharedScopesRefs)
                        await $_getPrefetchedData<
                          PartnerConnection,
                          $PartnerConnectionsTable,
                          SharedScope
                        >(
                          currentTable: table,
                          referencedTable: $$PartnerConnectionsTableReferences
                              ._sharedScopesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PartnerConnectionsTableReferences(
                                db,
                                table,
                                p0,
                              ).sharedScopesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.connectionId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (partnerAuditLogRefs)
                        await $_getPrefetchedData<
                          PartnerConnection,
                          $PartnerConnectionsTable,
                          PartnerAuditLogData
                        >(
                          currentTable: table,
                          referencedTable: $$PartnerConnectionsTableReferences
                              ._partnerAuditLogRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PartnerConnectionsTableReferences(
                                db,
                                table,
                                p0,
                              ).partnerAuditLogRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.connectionId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (mcpActionsRefs)
                        await $_getPrefetchedData<
                          PartnerConnection,
                          $PartnerConnectionsTable,
                          McpAction
                        >(
                          currentTable: table,
                          referencedTable: $$PartnerConnectionsTableReferences
                              ._mcpActionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PartnerConnectionsTableReferences(
                                db,
                                table,
                                p0,
                              ).mcpActionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.connectionId == item.id,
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

typedef $$PartnerConnectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PartnerConnectionsTable,
      PartnerConnection,
      $$PartnerConnectionsTableFilterComposer,
      $$PartnerConnectionsTableOrderingComposer,
      $$PartnerConnectionsTableAnnotationComposer,
      $$PartnerConnectionsTableCreateCompanionBuilder,
      $$PartnerConnectionsTableUpdateCompanionBuilder,
      (PartnerConnection, $$PartnerConnectionsTableReferences),
      PartnerConnection,
      PrefetchHooks Function({
        bool sharedScopesRefs,
        bool partnerAuditLogRefs,
        bool mcpActionsRefs,
      })
    >;
typedef $$SharedScopesTableCreateCompanionBuilder =
    SharedScopesCompanion Function({
      Value<int> id,
      required int connectionId,
      required String fieldName,
      Value<bool> isEnabled,
    });
typedef $$SharedScopesTableUpdateCompanionBuilder =
    SharedScopesCompanion Function({
      Value<int> id,
      Value<int> connectionId,
      Value<String> fieldName,
      Value<bool> isEnabled,
    });

final class $$SharedScopesTableReferences
    extends BaseReferences<_$AppDatabase, $SharedScopesTable, SharedScope> {
  $$SharedScopesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PartnerConnectionsTable _connectionIdTable(_$AppDatabase db) => db
      .partnerConnections
      .createAlias('shared_scopes__connection_id__partner_connections__id');

  $$PartnerConnectionsTableProcessedTableManager get connectionId {
    final $_column = $_itemColumn<int>('connection_id')!;

    final manager = $$PartnerConnectionsTableTableManager(
      $_db,
      $_db.partnerConnections,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_connectionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SharedScopesTableFilterComposer
    extends Composer<_$AppDatabase, $SharedScopesTable> {
  $$SharedScopesTableFilterComposer({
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

  ColumnFilters<String> get fieldName => $composableBuilder(
    column: $table.fieldName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnFilters(column),
  );

  $$PartnerConnectionsTableFilterComposer get connectionId {
    final $$PartnerConnectionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.connectionId,
      referencedTable: $db.partnerConnections,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PartnerConnectionsTableFilterComposer(
            $db: $db,
            $table: $db.partnerConnections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SharedScopesTableOrderingComposer
    extends Composer<_$AppDatabase, $SharedScopesTable> {
  $$SharedScopesTableOrderingComposer({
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

  ColumnOrderings<String> get fieldName => $composableBuilder(
    column: $table.fieldName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  $$PartnerConnectionsTableOrderingComposer get connectionId {
    final $$PartnerConnectionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.connectionId,
      referencedTable: $db.partnerConnections,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PartnerConnectionsTableOrderingComposer(
            $db: $db,
            $table: $db.partnerConnections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SharedScopesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SharedScopesTable> {
  $$SharedScopesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get fieldName =>
      $composableBuilder(column: $table.fieldName, builder: (column) => column);

  GeneratedColumn<bool> get isEnabled =>
      $composableBuilder(column: $table.isEnabled, builder: (column) => column);

  $$PartnerConnectionsTableAnnotationComposer get connectionId {
    final $$PartnerConnectionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.connectionId,
          referencedTable: $db.partnerConnections,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$PartnerConnectionsTableAnnotationComposer(
                $db: $db,
                $table: $db.partnerConnections,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$SharedScopesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SharedScopesTable,
          SharedScope,
          $$SharedScopesTableFilterComposer,
          $$SharedScopesTableOrderingComposer,
          $$SharedScopesTableAnnotationComposer,
          $$SharedScopesTableCreateCompanionBuilder,
          $$SharedScopesTableUpdateCompanionBuilder,
          (SharedScope, $$SharedScopesTableReferences),
          SharedScope,
          PrefetchHooks Function({bool connectionId})
        > {
  $$SharedScopesTableTableManager(_$AppDatabase db, $SharedScopesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SharedScopesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SharedScopesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SharedScopesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> connectionId = const Value.absent(),
                Value<String> fieldName = const Value.absent(),
                Value<bool> isEnabled = const Value.absent(),
              }) => SharedScopesCompanion(
                id: id,
                connectionId: connectionId,
                fieldName: fieldName,
                isEnabled: isEnabled,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int connectionId,
                required String fieldName,
                Value<bool> isEnabled = const Value.absent(),
              }) => SharedScopesCompanion.insert(
                id: id,
                connectionId: connectionId,
                fieldName: fieldName,
                isEnabled: isEnabled,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SharedScopesTable, SharedScope>(table),
                  $$SharedScopesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({connectionId = false}) {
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
                    if (connectionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.connectionId,
                        referencedTable: $$SharedScopesTableReferences
                            ._connectionIdTable(db),
                        referencedColumn: $$SharedScopesTableReferences
                            ._connectionIdTable(db)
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

typedef $$SharedScopesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SharedScopesTable,
      SharedScope,
      $$SharedScopesTableFilterComposer,
      $$SharedScopesTableOrderingComposer,
      $$SharedScopesTableAnnotationComposer,
      $$SharedScopesTableCreateCompanionBuilder,
      $$SharedScopesTableUpdateCompanionBuilder,
      (SharedScope, $$SharedScopesTableReferences),
      SharedScope,
      PrefetchHooks Function({bool connectionId})
    >;
typedef $$PartnerAuditLogTableCreateCompanionBuilder =
    PartnerAuditLogCompanion Function({
      Value<int> id,
      Value<int?> connectionId,
      Value<DateTime> createdAt,
      required String eventType,
      required String detail,
      Value<String?> summaryHash,
    });
typedef $$PartnerAuditLogTableUpdateCompanionBuilder =
    PartnerAuditLogCompanion Function({
      Value<int> id,
      Value<int?> connectionId,
      Value<DateTime> createdAt,
      Value<String> eventType,
      Value<String> detail,
      Value<String?> summaryHash,
    });

final class $$PartnerAuditLogTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $PartnerAuditLogTable,
          PartnerAuditLogData
        > {
  $$PartnerAuditLogTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PartnerConnectionsTable _connectionIdTable(_$AppDatabase db) => db
      .partnerConnections
      .createAlias('partner_audit_log__connection_id__partner_connections__id');

  $$PartnerConnectionsTableProcessedTableManager? get connectionId {
    final $_column = $_itemColumn<int>('connection_id');
    if ($_column == null) return null;
    final manager = $$PartnerConnectionsTableTableManager(
      $_db,
      $_db.partnerConnections,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_connectionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PartnerAuditLogTableFilterComposer
    extends Composer<_$AppDatabase, $PartnerAuditLogTable> {
  $$PartnerAuditLogTableFilterComposer({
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

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get summaryHash => $composableBuilder(
    column: $table.summaryHash,
    builder: (column) => ColumnFilters(column),
  );

  $$PartnerConnectionsTableFilterComposer get connectionId {
    final $$PartnerConnectionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.connectionId,
      referencedTable: $db.partnerConnections,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PartnerConnectionsTableFilterComposer(
            $db: $db,
            $table: $db.partnerConnections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PartnerAuditLogTableOrderingComposer
    extends Composer<_$AppDatabase, $PartnerAuditLogTable> {
  $$PartnerAuditLogTableOrderingComposer({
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

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get summaryHash => $composableBuilder(
    column: $table.summaryHash,
    builder: (column) => ColumnOrderings(column),
  );

  $$PartnerConnectionsTableOrderingComposer get connectionId {
    final $$PartnerConnectionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.connectionId,
      referencedTable: $db.partnerConnections,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PartnerConnectionsTableOrderingComposer(
            $db: $db,
            $table: $db.partnerConnections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PartnerAuditLogTableAnnotationComposer
    extends Composer<_$AppDatabase, $PartnerAuditLogTable> {
  $$PartnerAuditLogTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get eventType =>
      $composableBuilder(column: $table.eventType, builder: (column) => column);

  GeneratedColumn<String> get detail =>
      $composableBuilder(column: $table.detail, builder: (column) => column);

  GeneratedColumn<String> get summaryHash => $composableBuilder(
    column: $table.summaryHash,
    builder: (column) => column,
  );

  $$PartnerConnectionsTableAnnotationComposer get connectionId {
    final $$PartnerConnectionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.connectionId,
          referencedTable: $db.partnerConnections,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$PartnerConnectionsTableAnnotationComposer(
                $db: $db,
                $table: $db.partnerConnections,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$PartnerAuditLogTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PartnerAuditLogTable,
          PartnerAuditLogData,
          $$PartnerAuditLogTableFilterComposer,
          $$PartnerAuditLogTableOrderingComposer,
          $$PartnerAuditLogTableAnnotationComposer,
          $$PartnerAuditLogTableCreateCompanionBuilder,
          $$PartnerAuditLogTableUpdateCompanionBuilder,
          (PartnerAuditLogData, $$PartnerAuditLogTableReferences),
          PartnerAuditLogData,
          PrefetchHooks Function({bool connectionId})
        > {
  $$PartnerAuditLogTableTableManager(
    _$AppDatabase db,
    $PartnerAuditLogTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PartnerAuditLogTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PartnerAuditLogTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PartnerAuditLogTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> connectionId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> eventType = const Value.absent(),
                Value<String> detail = const Value.absent(),
                Value<String?> summaryHash = const Value.absent(),
              }) => PartnerAuditLogCompanion(
                id: id,
                connectionId: connectionId,
                createdAt: createdAt,
                eventType: eventType,
                detail: detail,
                summaryHash: summaryHash,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> connectionId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                required String eventType,
                required String detail,
                Value<String?> summaryHash = const Value.absent(),
              }) => PartnerAuditLogCompanion.insert(
                id: id,
                connectionId: connectionId,
                createdAt: createdAt,
                eventType: eventType,
                detail: detail,
                summaryHash: summaryHash,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PartnerAuditLogTable, PartnerAuditLogData>(
                    table,
                  ),
                  $$PartnerAuditLogTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({connectionId = false}) {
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
                    if (connectionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.connectionId,
                        referencedTable: $$PartnerAuditLogTableReferences
                            ._connectionIdTable(db),
                        referencedColumn: $$PartnerAuditLogTableReferences
                            ._connectionIdTable(db)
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

typedef $$PartnerAuditLogTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PartnerAuditLogTable,
      PartnerAuditLogData,
      $$PartnerAuditLogTableFilterComposer,
      $$PartnerAuditLogTableOrderingComposer,
      $$PartnerAuditLogTableAnnotationComposer,
      $$PartnerAuditLogTableCreateCompanionBuilder,
      $$PartnerAuditLogTableUpdateCompanionBuilder,
      (PartnerAuditLogData, $$PartnerAuditLogTableReferences),
      PartnerAuditLogData,
      PrefetchHooks Function({bool connectionId})
    >;
typedef $$ReceivedSharesTableCreateCompanionBuilder =
    ReceivedSharesCompanion Function({
      Value<int> id,
      required String ownerDisplayName,
      required String ownerPublicKey,
      Value<String> summaryJson,
      Value<DateTime> receivedAt,
      Value<DateTime?> grantExpiresAt,
      Value<DateTime?> endedAt,
    });
typedef $$ReceivedSharesTableUpdateCompanionBuilder =
    ReceivedSharesCompanion Function({
      Value<int> id,
      Value<String> ownerDisplayName,
      Value<String> ownerPublicKey,
      Value<String> summaryJson,
      Value<DateTime> receivedAt,
      Value<DateTime?> grantExpiresAt,
      Value<DateTime?> endedAt,
    });

class $$ReceivedSharesTableFilterComposer
    extends Composer<_$AppDatabase, $ReceivedSharesTable> {
  $$ReceivedSharesTableFilterComposer({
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

  ColumnFilters<String> get ownerDisplayName => $composableBuilder(
    column: $table.ownerDisplayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerPublicKey => $composableBuilder(
    column: $table.ownerPublicKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get summaryJson => $composableBuilder(
    column: $table.summaryJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get grantExpiresAt => $composableBuilder(
    column: $table.grantExpiresAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReceivedSharesTableOrderingComposer
    extends Composer<_$AppDatabase, $ReceivedSharesTable> {
  $$ReceivedSharesTableOrderingComposer({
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

  ColumnOrderings<String> get ownerDisplayName => $composableBuilder(
    column: $table.ownerDisplayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerPublicKey => $composableBuilder(
    column: $table.ownerPublicKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get summaryJson => $composableBuilder(
    column: $table.summaryJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get grantExpiresAt => $composableBuilder(
    column: $table.grantExpiresAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReceivedSharesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReceivedSharesTable> {
  $$ReceivedSharesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerDisplayName => $composableBuilder(
    column: $table.ownerDisplayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerPublicKey => $composableBuilder(
    column: $table.ownerPublicKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get summaryJson => $composableBuilder(
    column: $table.summaryJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get grantExpiresAt => $composableBuilder(
    column: $table.grantExpiresAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);
}

class $$ReceivedSharesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReceivedSharesTable,
          ReceivedShare,
          $$ReceivedSharesTableFilterComposer,
          $$ReceivedSharesTableOrderingComposer,
          $$ReceivedSharesTableAnnotationComposer,
          $$ReceivedSharesTableCreateCompanionBuilder,
          $$ReceivedSharesTableUpdateCompanionBuilder,
          (
            ReceivedShare,
            BaseReferences<_$AppDatabase, $ReceivedSharesTable, ReceivedShare>,
          ),
          ReceivedShare,
          PrefetchHooks Function()
        > {
  $$ReceivedSharesTableTableManager(
    _$AppDatabase db,
    $ReceivedSharesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReceivedSharesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReceivedSharesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReceivedSharesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> ownerDisplayName = const Value.absent(),
                Value<String> ownerPublicKey = const Value.absent(),
                Value<String> summaryJson = const Value.absent(),
                Value<DateTime> receivedAt = const Value.absent(),
                Value<DateTime?> grantExpiresAt = const Value.absent(),
                Value<DateTime?> endedAt = const Value.absent(),
              }) => ReceivedSharesCompanion(
                id: id,
                ownerDisplayName: ownerDisplayName,
                ownerPublicKey: ownerPublicKey,
                summaryJson: summaryJson,
                receivedAt: receivedAt,
                grantExpiresAt: grantExpiresAt,
                endedAt: endedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String ownerDisplayName,
                required String ownerPublicKey,
                Value<String> summaryJson = const Value.absent(),
                Value<DateTime> receivedAt = const Value.absent(),
                Value<DateTime?> grantExpiresAt = const Value.absent(),
                Value<DateTime?> endedAt = const Value.absent(),
              }) => ReceivedSharesCompanion.insert(
                id: id,
                ownerDisplayName: ownerDisplayName,
                ownerPublicKey: ownerPublicKey,
                summaryJson: summaryJson,
                receivedAt: receivedAt,
                grantExpiresAt: grantExpiresAt,
                endedAt: endedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReceivedSharesTable, ReceivedShare>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ReceivedSharesTable,
                    ReceivedShare
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReceivedSharesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReceivedSharesTable,
      ReceivedShare,
      $$ReceivedSharesTableFilterComposer,
      $$ReceivedSharesTableOrderingComposer,
      $$ReceivedSharesTableAnnotationComposer,
      $$ReceivedSharesTableCreateCompanionBuilder,
      $$ReceivedSharesTableUpdateCompanionBuilder,
      (
        ReceivedShare,
        BaseReferences<_$AppDatabase, $ReceivedSharesTable, ReceivedShare>,
      ),
      ReceivedShare,
      PrefetchHooks Function()
    >;
typedef $$McpActionsTableCreateCompanionBuilder = McpActionsCompanion Function({
  Value<int> id,
  Value<int?> connectionId,
  required String toolId,
  Value<String> parametersJson,
  Value<String> status,
  Value<DateTime> createdAt,
});
typedef $$McpActionsTableUpdateCompanionBuilder = McpActionsCompanion Function({
  Value<int> id,
  Value<int?> connectionId,
  Value<String> toolId,
  Value<String> parametersJson,
  Value<String> status,
  Value<DateTime> createdAt,
});

final class $$McpActionsTableReferences
    extends BaseReferences<_$AppDatabase, $McpActionsTable, McpAction> {
  $$McpActionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PartnerConnectionsTable _connectionIdTable(_$AppDatabase db) => db
      .partnerConnections
      .createAlias('mcp_actions__connection_id__partner_connections__id');

  $$PartnerConnectionsTableProcessedTableManager? get connectionId {
    final $_column = $_itemColumn<int>('connection_id');
    if ($_column == null) return null;
    final manager = $$PartnerConnectionsTableTableManager(
      $_db,
      $_db.partnerConnections,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_connectionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$McpActionsTableFilterComposer
    extends Composer<_$AppDatabase, $McpActionsTable> {
  $$McpActionsTableFilterComposer({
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

  ColumnFilters<String> get toolId => $composableBuilder(
    column: $table.toolId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parametersJson => $composableBuilder(
    column: $table.parametersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$PartnerConnectionsTableFilterComposer get connectionId {
    final $$PartnerConnectionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.connectionId,
      referencedTable: $db.partnerConnections,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PartnerConnectionsTableFilterComposer(
            $db: $db,
            $table: $db.partnerConnections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$McpActionsTableOrderingComposer
    extends Composer<_$AppDatabase, $McpActionsTable> {
  $$McpActionsTableOrderingComposer({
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

  ColumnOrderings<String> get toolId => $composableBuilder(
    column: $table.toolId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parametersJson => $composableBuilder(
    column: $table.parametersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$PartnerConnectionsTableOrderingComposer get connectionId {
    final $$PartnerConnectionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.connectionId,
      referencedTable: $db.partnerConnections,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PartnerConnectionsTableOrderingComposer(
            $db: $db,
            $table: $db.partnerConnections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$McpActionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $McpActionsTable> {
  $$McpActionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get toolId =>
      $composableBuilder(column: $table.toolId, builder: (column) => column);

  GeneratedColumn<String> get parametersJson => $composableBuilder(
    column: $table.parametersJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$PartnerConnectionsTableAnnotationComposer get connectionId {
    final $$PartnerConnectionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.connectionId,
          referencedTable: $db.partnerConnections,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$PartnerConnectionsTableAnnotationComposer(
                $db: $db,
                $table: $db.partnerConnections,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$McpActionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $McpActionsTable,
          McpAction,
          $$McpActionsTableFilterComposer,
          $$McpActionsTableOrderingComposer,
          $$McpActionsTableAnnotationComposer,
          $$McpActionsTableCreateCompanionBuilder,
          $$McpActionsTableUpdateCompanionBuilder,
          (McpAction, $$McpActionsTableReferences),
          McpAction,
          PrefetchHooks Function({bool connectionId})
        > {
  $$McpActionsTableTableManager(_$AppDatabase db, $McpActionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$McpActionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$McpActionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$McpActionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> connectionId = const Value.absent(),
                Value<String> toolId = const Value.absent(),
                Value<String> parametersJson = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => McpActionsCompanion(
                id: id,
                connectionId: connectionId,
                toolId: toolId,
                parametersJson: parametersJson,
                status: status,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> connectionId = const Value.absent(),
                required String toolId,
                Value<String> parametersJson = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => McpActionsCompanion.insert(
                id: id,
                connectionId: connectionId,
                toolId: toolId,
                parametersJson: parametersJson,
                status: status,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$McpActionsTable, McpAction>(table),
                  $$McpActionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({connectionId = false}) {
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
                    if (connectionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.connectionId,
                        referencedTable: $$McpActionsTableReferences
                            ._connectionIdTable(db),
                        referencedColumn: $$McpActionsTableReferences
                            ._connectionIdTable(db)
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

typedef $$McpActionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $McpActionsTable,
      McpAction,
      $$McpActionsTableFilterComposer,
      $$McpActionsTableOrderingComposer,
      $$McpActionsTableAnnotationComposer,
      $$McpActionsTableCreateCompanionBuilder,
      $$McpActionsTableUpdateCompanionBuilder,
      (McpAction, $$McpActionsTableReferences),
      McpAction,
      PrefetchHooks Function({bool connectionId})
    >;
typedef $$HealthConnectRecordsTableCreateCompanionBuilder =
    HealthConnectRecordsCompanion Function({
      Value<int> id,
      required String dataType,
      required int startTimeUtcMs,
      required int endTimeUtcMs,
      required double value,
      required String unit,
      required String sourcePackage,
      Value<String> sourceAppName,
      Value<DateTime> importedAt,
    });
typedef $$HealthConnectRecordsTableUpdateCompanionBuilder =
    HealthConnectRecordsCompanion Function({
      Value<int> id,
      Value<String> dataType,
      Value<int> startTimeUtcMs,
      Value<int> endTimeUtcMs,
      Value<double> value,
      Value<String> unit,
      Value<String> sourcePackage,
      Value<String> sourceAppName,
      Value<DateTime> importedAt,
    });

class $$HealthConnectRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $HealthConnectRecordsTable> {
  $$HealthConnectRecordsTableFilterComposer({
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

  ColumnFilters<String> get dataType => $composableBuilder(
    column: $table.dataType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startTimeUtcMs => $composableBuilder(
    column: $table.startTimeUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endTimeUtcMs => $composableBuilder(
    column: $table.endTimeUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourcePackage => $composableBuilder(
    column: $table.sourcePackage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceAppName => $composableBuilder(
    column: $table.sourceAppName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HealthConnectRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $HealthConnectRecordsTable> {
  $$HealthConnectRecordsTableOrderingComposer({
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

  ColumnOrderings<String> get dataType => $composableBuilder(
    column: $table.dataType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startTimeUtcMs => $composableBuilder(
    column: $table.startTimeUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endTimeUtcMs => $composableBuilder(
    column: $table.endTimeUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourcePackage => $composableBuilder(
    column: $table.sourcePackage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceAppName => $composableBuilder(
    column: $table.sourceAppName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HealthConnectRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $HealthConnectRecordsTable> {
  $$HealthConnectRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get dataType =>
      $composableBuilder(column: $table.dataType, builder: (column) => column);

  GeneratedColumn<int> get startTimeUtcMs => $composableBuilder(
    column: $table.startTimeUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get endTimeUtcMs => $composableBuilder(
    column: $table.endTimeUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<double> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<String> get sourcePackage => $composableBuilder(
    column: $table.sourcePackage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceAppName => $composableBuilder(
    column: $table.sourceAppName,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => column,
  );
}

class $$HealthConnectRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HealthConnectRecordsTable,
          HealthConnectRecord,
          $$HealthConnectRecordsTableFilterComposer,
          $$HealthConnectRecordsTableOrderingComposer,
          $$HealthConnectRecordsTableAnnotationComposer,
          $$HealthConnectRecordsTableCreateCompanionBuilder,
          $$HealthConnectRecordsTableUpdateCompanionBuilder,
          (
            HealthConnectRecord,
            BaseReferences<
              _$AppDatabase,
              $HealthConnectRecordsTable,
              HealthConnectRecord
            >,
          ),
          HealthConnectRecord,
          PrefetchHooks Function()
        > {
  $$HealthConnectRecordsTableTableManager(
    _$AppDatabase db,
    $HealthConnectRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HealthConnectRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HealthConnectRecordsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$HealthConnectRecordsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> dataType = const Value.absent(),
                Value<int> startTimeUtcMs = const Value.absent(),
                Value<int> endTimeUtcMs = const Value.absent(),
                Value<double> value = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<String> sourcePackage = const Value.absent(),
                Value<String> sourceAppName = const Value.absent(),
                Value<DateTime> importedAt = const Value.absent(),
              }) => HealthConnectRecordsCompanion(
                id: id,
                dataType: dataType,
                startTimeUtcMs: startTimeUtcMs,
                endTimeUtcMs: endTimeUtcMs,
                value: value,
                unit: unit,
                sourcePackage: sourcePackage,
                sourceAppName: sourceAppName,
                importedAt: importedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String dataType,
                required int startTimeUtcMs,
                required int endTimeUtcMs,
                required double value,
                required String unit,
                required String sourcePackage,
                Value<String> sourceAppName = const Value.absent(),
                Value<DateTime> importedAt = const Value.absent(),
              }) => HealthConnectRecordsCompanion.insert(
                id: id,
                dataType: dataType,
                startTimeUtcMs: startTimeUtcMs,
                endTimeUtcMs: endTimeUtcMs,
                value: value,
                unit: unit,
                sourcePackage: sourcePackage,
                sourceAppName: sourceAppName,
                importedAt: importedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$HealthConnectRecordsTable, HealthConnectRecord>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $HealthConnectRecordsTable,
                    HealthConnectRecord
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HealthConnectRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HealthConnectRecordsTable,
      HealthConnectRecord,
      $$HealthConnectRecordsTableFilterComposer,
      $$HealthConnectRecordsTableOrderingComposer,
      $$HealthConnectRecordsTableAnnotationComposer,
      $$HealthConnectRecordsTableCreateCompanionBuilder,
      $$HealthConnectRecordsTableUpdateCompanionBuilder,
      (
        HealthConnectRecord,
        BaseReferences<
          _$AppDatabase,
          $HealthConnectRecordsTable,
          HealthConnectRecord
        >,
      ),
      HealthConnectRecord,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CyclesTableTableManager get cycles =>
      $$CyclesTableTableManager(_db, _db.cycles);
  $$DailyLogsTableTableManager get dailyLogs =>
      $$DailyLogsTableTableManager(_db, _db.dailyLogs);
  $$SymptomsTableTableManager get symptoms =>
      $$SymptomsTableTableManager(_db, _db.symptoms);
  $$PartnerConnectionsTableTableManager get partnerConnections =>
      $$PartnerConnectionsTableTableManager(_db, _db.partnerConnections);
  $$SharedScopesTableTableManager get sharedScopes =>
      $$SharedScopesTableTableManager(_db, _db.sharedScopes);
  $$PartnerAuditLogTableTableManager get partnerAuditLog =>
      $$PartnerAuditLogTableTableManager(_db, _db.partnerAuditLog);
  $$ReceivedSharesTableTableManager get receivedShares =>
      $$ReceivedSharesTableTableManager(_db, _db.receivedShares);
  $$McpActionsTableTableManager get mcpActions =>
      $$McpActionsTableTableManager(_db, _db.mcpActions);
  $$HealthConnectRecordsTableTableManager get healthConnectRecords =>
      $$HealthConnectRecordsTableTableManager(_db, _db.healthConnectRecords);
}
